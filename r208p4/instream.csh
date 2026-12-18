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
# pthread_exit_nomem-ydb1292		[nars]	Test a MUPIP JOURNAL worker thread that exits when no more memory can be mapped does not abort the process
# pipe_read_timer_pop-ydb1296		[nars]	Test a timed READ of a PIPE device returns when its timeout expires even if the timer pops between two read() calls
# fork_core_in_malloc-ydb1293		[nars]	Test a process sent a fatal signal while inside malloc() dies with a core instead of hanging
# lock_err_cleanup-ydb1302		[nars]	Test an error inside a LOCK does not make a later LOCK + report success without acquiring the lock, or the next simpleAPI lock call issue BADLOCKNEST
# zydecode_numeric_values-ydb1304	[david]	Test ZYDECODE of a local variable accepts a computed number, which has no string form, in its root or a chunk
# zbfsize_abbrev-ydb1248		[nars]	Test every abbreviation of the ZBFSIZE deviceparameter is accepted
# rollback_endseqno_zero-ydb1276	[nars]	Test a failed MUPIP JOURNAL -ROLLBACK leaves no journal file with start seqno > end seqno
#----------------------------------------------------------------------------------------------------------------------------------

echo "r208p4 test starts..."

# List the subtests seperated by spaces under the appropriate environment variable name
setenv subtest_list_common	""
setenv subtest_list_non_replic	""
setenv subtest_list_non_replic	"$subtest_list_non_replic pthread_exit_nomem-ydb1292"
setenv subtest_list_non_replic	"$subtest_list_non_replic pipe_read_timer_pop-ydb1296"
setenv subtest_list_non_replic	"$subtest_list_non_replic fork_core_in_malloc-ydb1293"
setenv subtest_list_non_replic	"$subtest_list_non_replic lock_err_cleanup-ydb1302"
setenv subtest_list_non_replic	"$subtest_list_non_replic zydecode_numeric_values-ydb1304"
setenv subtest_list_non_replic	"$subtest_list_non_replic zbfsize_abbrev-ydb1248"
setenv subtest_list_non_replic	"$subtest_list_non_replic rollback_endseqno_zero-ydb1276"
setenv subtest_list_replic	""

if ($?test_replic == 1) then
	setenv subtest_list "$subtest_list_common $subtest_list_replic"
else
	setenv subtest_list "$subtest_list_common $subtest_list_non_replic"
endif

setenv subtest_exclude_list ""

source $gtm_tst/com/is_libyottadb_asan_enabled.csh	# detect asan build into $gtm_test_libyottadb_asan_enabled
if ($gtm_test_libyottadb_asan_enabled) then
	# pthread_exit_nomem-ydb1292 limits the address space of a MUPIP process to what it is using, which leaves the
	# ASAN allocator no room to map memory, so exclude it.
	setenv subtest_exclude_list "$subtest_exclude_list pthread_exit_nomem-ydb1292"
endif

# Use $subtest_exclude_list to remove subtests that are to be disabled on a particular host or OS
if ("pro" == "$tst_image") then
	# pipe_read_timer_pop-ydb1296 needs white-box case 412, which only Debug builds have
	setenv subtest_exclude_list "$subtest_exclude_list pipe_read_timer_pop-ydb1296"
	# fork_core_in_malloc-ydb1293 needs a white box test case, which only a Debug build has
	setenv subtest_exclude_list "$subtest_exclude_list fork_core_in_malloc-ydb1293"
endif

# Submit the list of subtests
$gtm_tst/com/submit_subtest.csh

echo "r208p4 test DONE."
