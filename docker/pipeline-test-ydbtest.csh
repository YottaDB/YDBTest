#!/bin/tcsh
#################################################################
#								#
# Copyright (c) 2024-2026 YottaDB LLC and/or its subsidiaries.	#
# All rights reserved.						#
#								#
#	This source code contains the intellectual property	#
#	of its copyright holder(s), and is made available	#
#	under a license.  If you do not know the terms of	#
#	the license, please stop and do not read further.	#
#								#
#################################################################
source /usr/library/gtm_test/T999/docker/shared-setup.csh

# Note that some echo commands below include only a space since the GitLab CI
# will not emit newlines unless they are preceded by a printable character.
# So, include a space in the echos that are meant to generate newlines to create the
# desired effect.

echo " "
pushd /usr/library/gtm_test/T999 >& /dev/null

# https://forum.gitlab.com/t/why-i-cant-get-the-branch-name/72462/6
# Gitlab detaches the git tree (i.e. a checkout creates a detached tree, so rev-parse of HEAD just returns HEAD)
# The rev-parse way is left in order to be able to test this pipeline locally.
if ( $?CI_COMMIT_BRANCH ) then
	set ydbtest_branch = $CI_COMMIT_BRANCH
else
	set ydbtest_branch = `git rev-parse --abbrev-ref HEAD`
endif
echo "# ydbtest_branch: $ydbtest_branch"

set filter = ".[] | select(.source_branch == \"$ydbtest_branch\") | .iid"
# A YDBTest change for a YDB issue (its commit title names one, e.g. "[YDB#NNNN]") usually goes with a YDB MR from a
# branch of the same name. That YDB MR is often created a few seconds after this pipeline starts, in which case the
# lookups below miss it and the test runs against YottaDB master instead. So, for such a change, keep retrying the
# lookups for a while before falling back to master.
if ( $?CI_COMMIT_TITLE ) then
	set ydb_issue_in_title = `printenv CI_COMMIT_TITLE | grep -c 'YDB#[0-9]'`
else
	set ydb_issue_in_title = `git log -1 --format=%s | grep -c 'YDB#[0-9]'`
endif
set waited_secs = 0
set max_wait_secs = 60
while (1)
	echo "# Get the open MR that matches the name of the current YDBTest MR:"
	curl -s -k "https://gitlab.com/api/v4/projects/7957109/merge_requests?scope=all&state=opened&source_branch=${ydbtest_branch}" > ydb_mr.json
	set ydb_branch = `jq -r '.[].source_branch' ydb_mr.json`
	if ( "$ydb_branch" != "" ) then
		set mr_id = `jq -r "$filter" ydb_mr.json`
		echo "# MR ID for open branch is $mr_id"
		break
	endif
	echo "# Branch name matching YDB open branch not found..."
	echo "# Get the merged MR that matches the name of the current YDBTest MR:"
	# Ask for merged MRs from this exact source branch. Listing all merged MRs instead returns only the most recent
	# page of them, and matching the branch name against that list as a pattern also matches longer branch names
	# that contain it. If more than one merged MR came from this branch, the API lists the newest first.
	curl -s -k "https://gitlab.com/api/v4/projects/7957109/merge_requests?scope=all&state=merged&source_branch=${ydbtest_branch}" > ydb_mr.json
	set merged_mr_id = `jq -r "$filter" ydb_mr.json | head -1`
	if ( "$merged_mr_id" != "" ) then
		set mr_id = $merged_mr_id
		echo "# MR ID for merged branch is $mr_id"
		break
	endif
	echo "# Branch name matching YDB merged branch not found..."
	if ( ("$ydbtest_branch" == "master") || ($ydb_issue_in_title == 0) || ($waited_secs >= $max_wait_secs) ) then
		break
	endif
	echo "# Commit title names a YDB issue: wait 30 seconds for a YDB MR from this branch to be created (waited $waited_secs of $max_wait_secs seconds so far)"
	sleep 30
	@ waited_secs += 30
end

if ( $ydbtest_branch != "master" && $?mr_id ) then
	# We have a match... grab corresponding YDB MR number
	echo " "
	echo -n "### Building YottaDB branch $ydbtest_branch to match the current branch (MR ID: "
	echo "$mr_id)"
	# Check for a matching YDBEncrypt MR and check it out before building
	echo "### Checking for matching YDBEncrypt MR for branch: $ydbtest_branch"
	curl -s -k "https://gitlab.com/api/v4/projects/15234426/merge_requests?scope=all&state=opened&source_branch=${ydbtest_branch}" > /tmp/ydbencrypt_mr.json
	set encrypt_mr_id = `jq -r '.[].iid' /tmp/ydbencrypt_mr.json`
	rm /tmp/ydbencrypt_mr.json
	if ( "$encrypt_mr_id" != "" ) then
		git -C /Distrib/YDBEncrypt fetch origin merge-requests/${encrypt_mr_id}/head:mr-${encrypt_mr_id}
		git -C /Distrib/YDBEncrypt checkout mr-${encrypt_mr_id}
	endif
	if ( $?CI_PROJECT_DIR ) then
		# If running in the pipeline, make sure the build output is in a location that can be included in the artifacts
		/usr/library/gtm_test/build_and_install_yottadb.csh V999_R999 master dbg $mr_id >& $CI_PROJECT_DIR/pipeline-test-ydbtest-build.out
	else
		# Otherwise, just use the current directory
		/usr/library/gtm_test/build_and_install_yottadb.csh V999_R999 master dbg $mr_id >& pipeline-test-ydbtest-build.out
	endif
else
	echo "### YottaDB master branch already built"
endif
rm ydb_mr.json
popd >& /dev/null
echo " "
echo "### YottaDB build being tested"
# This reports the commit compiled into the installed binary, along with its build date and build type. A "(dirty)"
# after the commit SHA is expected, because build_and_install_yottadb.csh edits sr_linux/platform.cmake,
# sr_unix/configure.gtc and sr_unix/ydbinstall.sh before it builds.
/usr/library/V999_R999/dbg/yottadb -version
echo " "

# Sudo tests rely on the source code for ydbinstall to be in a specific location
ln -s /Distrib/YottaDB /Distrib/YottaDB/V999_R999
echo " "

echo "### Adding YDBTest remote"
if ( ! -f /YDBTest/com/gtmtest.csh ) then
	# Get list of changed files
	# See also: https://forum.gitlab.com/t/ci-cd-pipeline-get-list-of-changed-files/26847.
	set upstream_repo = "https://gitlab.com/YottaDB/DB/YDBTest.git"
	echo "# YDBTest not found: adding $upstream_repo as remote:"
	git remote -v
	git remote | grep -q upstream_repo
	if ($status) git remote add upstream_repo "$upstream_repo"
	git fetch upstream_repo
	set basecommit = `git merge-base HEAD upstream_repo/master`
	setenv filelist `git diff --name-only --diff-filter=d $basecommit ':(exclude)docker' ':(exclude)com'`
	# pipeline-run-changed-tests.csh uses these to tell whether a change only adds subtests
	setenv ydbtest_basecommit $basecommit
	setenv ydbtest_gitdir $cwd
else
	echo "# YDBTest already present at /YDBTest: no fetch needed"
	git config --global --add safe.directory /YDBTest
	set basecommit = `git merge-base HEAD master`
	setenv filelist `git diff --name-only --diff-filter=d $basecommit | grep -v "docker/"`
	setenv ydbtest_basecommit $basecommit
	setenv ydbtest_gitdir $cwd
endif
echo " "

echo "### Show currently available versions"
ver
echo " "

exec /usr/library/gtm_test/T999/docker/pipeline-run-changed-tests.csh
