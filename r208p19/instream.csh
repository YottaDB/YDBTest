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
# lvtree_many_subtrees-ydb1492		[nars]	Test creating local variable subtrees does not get slower as the number of subtrees grows
# zyencode_stpcrit-ydb1495		[david]	Test ZYENCODE into a local variable leaves no node pointing to freed memory after an error
# zyencode_event_after_error-ydb1496	[david]	Test ZYENCODE or ZYDECODE that fails with an event pending issues its error, then acts on the event
# ztimeout_vector_gcol-ydb1498		[nars]	Test $ZTIMEOUT with a vector works when a SET or an expiry garbage collects the string pool
# termread_eio_hangup-ydb1499		[nars]	Test a READ from a terminal handles a read() that fails with EIO as a hangup, not as an ENO5 error
# rundown_intrpt_recov-ydb1500		[nars]	Test a MUPIP JOURNAL RECOVER or ROLLBACK that follows an interrupted one leaves no integrity errors
# lvn_1to3_subscripts-ydb1493		[nars]	Test references to subscripted local variables with 1 to 5 subscripts
# sidx_recycled_buffer-ydb1143		[nars]	Test the search index slot of a block is not built from a cache record that holds another block
# notimeout_literal			[nars]	Test the object file of a routine has the string of the timeout literal of a command without a timeout
# tptimeout_zinterrupt-ydb1501		[nars]	Test a TP timeout that expires while a $ZINTERRUPT runs takes effect once the $ZINTERRUPT ends
# ztimeout_requeue-ydb1501		[nars]	Test a $ZTIMEOUT taken off the queue just before a job interrupt arrives still takes effect
# simpleapi_intrpt_tptimeout-ydb1503	[nars]	Test a process that uses the SimpleAPI gets TP timeouts after a SIGUSR1 (MUPIP INTRPT)
# event_in_handler-ydb1504		[nars]	Test events that arrive while the code of a $ZINTERRUPT or a $ZTIMEOUT vector runs
# filter_stop_at_start-ydb1505		[nars]	Test a replication server does not exit if its filter is stopped while the server starts it
# recover_shm_still_attached-ydb1507	[nars]	Test a MUPIP JOURNAL RECOVER leaves a usable database if a child process still has shared memory attached
# mupip_stop_pid_zero-ydb1508		[nars]	Test MUPIP STOP and MUPIP INTRPT reject a process id that is empty, 0, or too big
#----------------------------------------------------------------------------------------------------------------------------------

echo "r208p19 test starts..."

# List the subtests seperated by spaces under the appropriate environment variable name
setenv subtest_list_common	""
setenv subtest_list_non_replic	""
setenv subtest_list_non_replic	"$subtest_list_non_replic lvtree_many_subtrees-ydb1492"
setenv subtest_list_non_replic	"$subtest_list_non_replic zyencode_stpcrit-ydb1495"
setenv subtest_list_non_replic	"$subtest_list_non_replic zyencode_event_after_error-ydb1496"
setenv subtest_list_non_replic	"$subtest_list_non_replic ztimeout_vector_gcol-ydb1498"
setenv subtest_list_non_replic	"$subtest_list_non_replic termread_eio_hangup-ydb1499"
setenv subtest_list_non_replic	"$subtest_list_non_replic rundown_intrpt_recov-ydb1500"
setenv subtest_list_non_replic	"$subtest_list_non_replic lvn_1to3_subscripts-ydb1493"
setenv subtest_list_non_replic	"$subtest_list_non_replic sidx_recycled_buffer-ydb1143"
setenv subtest_list_non_replic	"$subtest_list_non_replic notimeout_literal"
setenv subtest_list_non_replic	"$subtest_list_non_replic tptimeout_zinterrupt-ydb1501"
setenv subtest_list_non_replic	"$subtest_list_non_replic ztimeout_requeue-ydb1501"
setenv subtest_list_non_replic	"$subtest_list_non_replic simpleapi_intrpt_tptimeout-ydb1503"
setenv subtest_list_non_replic	"$subtest_list_non_replic event_in_handler-ydb1504"
setenv subtest_list_non_replic	"$subtest_list_non_replic filter_stop_at_start-ydb1505"
setenv subtest_list_non_replic	"$subtest_list_non_replic recover_shm_still_attached-ydb1507"
setenv subtest_list_non_replic	"$subtest_list_non_replic mupip_stop_pid_zero-ydb1508"
setenv subtest_list_replic	""

if ($?test_replic == 1) then
	setenv subtest_list "$subtest_list_common $subtest_list_replic"
else
	setenv subtest_list "$subtest_list_common $subtest_list_non_replic"
endif

setenv subtest_exclude_list ""

# Use $subtest_exclude_list to remove subtests that are to be disabled on a particular host or OS
if ("pro" == "$tst_image") then
	# termread_eio_hangup-ydb1499 needs white-box case 428, which only Debug builds have
	setenv subtest_exclude_list "$subtest_exclude_list termread_eio_hangup-ydb1499"
	# sidx_recycled_buffer-ydb1143 uses gdb on variables of YottaDB, and a Release build has no debug information
	setenv subtest_exclude_list "$subtest_exclude_list sidx_recycled_buffer-ydb1143"
	# ztimeout_requeue-ydb1501 needs white-box case 429, which only Debug builds have
	setenv subtest_exclude_list "$subtest_exclude_list ztimeout_requeue-ydb1501"
	# filter_stop_at_start-ydb1505 needs white-box case 430, which only Debug builds have
	setenv subtest_exclude_list "$subtest_exclude_list filter_stop_at_start-ydb1505"
	# recover_shm_still_attached-ydb1507 needs white-box case 432, which only Debug builds have
	setenv subtest_exclude_list "$subtest_exclude_list recover_shm_still_attached-ydb1507"
endif
if ("ENCRYPT" != $test_encryption) then
	# sidx_recycled_buffer-ydb1143 needs an encrypted database, so it runs only when the test runs with encryption
	setenv subtest_exclude_list "$subtest_exclude_list sidx_recycled_buffer-ydb1143"
endif

# Submit the list of subtests
$gtm_tst/com/submit_subtest.csh

echo "r208p19 test DONE."
