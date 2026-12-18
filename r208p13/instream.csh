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
# rundown_killed_frozen-ydb1438		[nars]	Test processes, MUPIP JOURNAL ROLLBACK and MUPIP RUNDOWN work on a database after a process that ran down the database was killed while waiting for an instance freeze
# reorg_trunc_scan_gbuffs-ydb1245	[nars]	Test MUPIP REORG -TRUNCATE finishes on a database with few global buffers whose last local bitmap maps only busy blocks
# tt_read_outofband_wait-ydb1443	[nars]	Test a terminal READ handles a Ctrl-C, MUPIP INTRPT or $ZTIMEOUT that arrives just before it waits for input at once
# socket_wait_outofband-ydb1444		[nars]	Test a socket WRITE /WAIT with no timeout handles a MUPIP INTRPT or $ZTIMEOUT that arrives just before it waits at once
# srcshut_pid_reused-ydb1212		[nars]	Test source server commands do not treat a process that reused the pid of a source server as the source server
# zyencode_record_size-ydb1440		[nars]	Test ZYENCODE to a global variable issues REC2BIG, and stores nothing, when a record is too small for a chunk or for the number of chunks
# zroutines_parse_error_free-ydb1445	[nars]	Test an error while parsing $ZROUTINES in $TEXT(), $ZJOBEXAM(), ydb_set_s() or ydb_ci() frees the copy of the string being parsed
# final_retry_bufownerstuck-ydb1446	[nars]	Test a TP final retry keeps crit while it waits long enough for another process's disk read to report BUFOWNERSTUCK
# socket_pass_zstatus-ydb1450		[nars]	Test $ZSTATUS has the message text and nothing goes to stderr when WRITE /ACCEPT or WRITE /PASS on a LOCAL socket fails
#----------------------------------------------------------------------------------------------------------------------------------

echo "r208p13 test starts..."

# List the subtests seperated by spaces under the appropriate environment variable name
setenv subtest_list_common	""
setenv subtest_list_non_replic	""
setenv subtest_list_non_replic	"$subtest_list_non_replic rundown_killed_frozen-ydb1438"
setenv subtest_list_non_replic	"$subtest_list_non_replic reorg_trunc_scan_gbuffs-ydb1245"
setenv subtest_list_non_replic	"$subtest_list_non_replic tt_read_outofband_wait-ydb1443"
setenv subtest_list_non_replic	"$subtest_list_non_replic socket_wait_outofband-ydb1444"
setenv subtest_list_non_replic	"$subtest_list_non_replic srcshut_pid_reused-ydb1212"
setenv subtest_list_non_replic	"$subtest_list_non_replic zyencode_record_size-ydb1440"
setenv subtest_list_non_replic	"$subtest_list_non_replic zroutines_parse_error_free-ydb1445"
setenv subtest_list_non_replic	"$subtest_list_non_replic final_retry_bufownerstuck-ydb1446"
setenv subtest_list_non_replic	"$subtest_list_non_replic socket_pass_zstatus-ydb1450"
setenv subtest_list_replic	""

if ($?test_replic == 1) then
	setenv subtest_list "$subtest_list_common $subtest_list_replic"
else
	setenv subtest_list "$subtest_list_common $subtest_list_non_replic"
endif

setenv subtest_exclude_list ""

# Use $subtest_exclude_list to remove subtests that are to be disabled on a particular host or OS
if ("pro" == "$tst_image") then
	# tt_read_outofband_wait-ydb1443 needs white-box case 416, which only Debug builds have
	setenv subtest_exclude_list "$subtest_exclude_list tt_read_outofband_wait-ydb1443"
	# socket_wait_outofband-ydb1444 needs white-box case 416, which only Debug builds have
	setenv subtest_exclude_list "$subtest_exclude_list socket_wait_outofband-ydb1444"
	# srcshut_pid_reused-ydb1212 needs white box case 417, which only a Debug build has
	setenv subtest_exclude_list "$subtest_exclude_list srcshut_pid_reused-ydb1212"
	# final_retry_bufownerstuck-ydb1446 needs white-box case 418, which only a Debug build has
	setenv subtest_exclude_list "$subtest_exclude_list final_retry_bufownerstuck-ydb1446"
endif

# Submit the list of subtests
$gtm_tst/com/submit_subtest.csh

echo "r208p13 test DONE."
