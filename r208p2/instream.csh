#!/usr/local/bin/tcsh -f
#################################################################
#								#
# Copyright (c) 2026 YottaDB LLC and/or its subsidiaries.	#
# All rights reserved.						#
#								#
#	This source code contains the intellectual property	#
#	of its copyright holder(s), and is made available	#
#	under a license.  If you do not know the terms of	#
#	the license, please stop and do not read further.	#
#								#
#################################################################
#
#----------------------------------------------------------------------------------------------------------------------------------
# List of subtests of the form "subtestname [author] description"
#----------------------------------------------------------------------------------------------------------------------------------
# search_index-ydb1143			[nars]	Test MUPIP SET -SEARCH_INDEX_SIZE and that searches using the index find the same records
# search_index_mm-ydb1143		[nars]	Test the MM search index, where a block number picks one of a fixed number of slots
# search_index_upgrade-ydb1143		[nars]	Test that a database created by an older release picks up search index characteristics on upgrade
# search_index_slots-ydb1143		[nars]	Test MUPIP SET -SEARCH_INDEX_SIZE=bytes keeps the slot count the database already has
# search_index_gde-ydb1143		[nars]	Test the SEARCH_INDEX_SIZE and SEARCH_INDEX_SLOTS global directory characteristics, the format label change and that segment templates survive a reopen
# search_index_misc-ydb1143		[nars]	Test MUPIP SET standalone access, MUPIP REORG with the feature on, and that a statsDB gets no search index
# zsigproc_pid0-ydb1256			[nars]	Test $ZSIGPROC() and %YDBPROCSTUCKEXEC do not signal a process when the pid is not positive
# jnl_horolog_time-ydb1258		[nars]	Test a journal record time is never behind a $HOROLOG read that preceded the update
# ydbenv_mkdir_stderr-ydb1267		[nars]	Test %YDBENV reports the stderr of a failed "mkdir -p" in its CREATEFAIL error
#----------------------------------------------------------------------------------------------------------------------------------

echo "r208p2 test starts..."

# List the subtests seperated by spaces under the appropriate environment variable name
setenv subtest_list_common	""
setenv subtest_list_non_replic	""
setenv subtest_list_non_replic	"$subtest_list_non_replic search_index-ydb1143"
setenv subtest_list_non_replic	"$subtest_list_non_replic search_index_mm-ydb1143"
setenv subtest_list_non_replic	"$subtest_list_non_replic search_index_upgrade-ydb1143"
setenv subtest_list_non_replic	"$subtest_list_non_replic search_index_slots-ydb1143"
setenv subtest_list_non_replic	"$subtest_list_non_replic search_index_gde-ydb1143"
setenv subtest_list_non_replic	"$subtest_list_non_replic search_index_misc-ydb1143"
setenv subtest_list_non_replic	"$subtest_list_non_replic zsigproc_pid0-ydb1256"
setenv subtest_list_non_replic	"$subtest_list_non_replic jnl_horolog_time-ydb1258"
setenv subtest_list_non_replic	"$subtest_list_non_replic ydbenv_mkdir_stderr-ydb1267"
setenv subtest_list_replic	""

if ($?test_replic == 1) then
	setenv subtest_list "$subtest_list_common $subtest_list_replic"
else
	setenv subtest_list "$subtest_list_common $subtest_list_non_replic"
endif

setenv subtest_exclude_list ""

# Submit the list of subtests
$gtm_tst/com/submit_subtest.csh

echo "r208p2 test DONE."
