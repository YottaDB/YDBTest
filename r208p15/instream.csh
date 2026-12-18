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
# orlbk_rcvpool_sem-ydb1462		[nars]	Test ONLINE ROLLBACK removes the Receive Pool semaphore set it created when a process that defines custom errors starts during the rollback
# orlbk_srcstart_deadlock-ydb1464	[nars]	Test ONLINE ROLLBACK and a MUPIP REPLICATE -SOURCE -START that runs during the rollback both complete
# orlbk_stale_recvsem-ydb1467		[nars]	Test a receiver server starts on a supplementary instance after an ONLINE ROLLBACK and an activate command that enables updates
# orlbk_upgrdreq_srcstart-ydb1464	[nars]	Test ONLINE ROLLBACK that stops with ORLBKDBUPGRDREQ, and a MUPIP REPLICATE -SOURCE -START that runs during the rollback, both complete
# orlbk_backup_deadlock-ydb1465		[nars]	Test MUPIP BACKUP -REPLINSTANCE and a concurrent ONLINE ROLLBACK both finish
# indr_frame_glvn_target-ydb1306	[nars]	Test SET @, FOR @ and $ORDER(@) use the variable that the indirect reference names if a subscript in it uses $GET(@)
# jnl_latch_live_holder-ydb1212		[nars]	Test a process that waits for a journal write does not take the phase2_commit_latch from a live process
# for_mupip_stop-ydb1468		[nars]	Test a FOR does all its iterations if a MUPIP STOP in a final retry or a SIGWINCH is pending
# json_simpleapi_nest-ydb1448		[david]	Test SimpleAPI calls, ZYDECODE, and ZYENCODE in triggers that they fire, and ZYDECODE and ZYENCODE in SimpleThreadAPI processes
# json_trigger_state-ydb1448		[david]	Test ZYDECODE and ZYENCODE keep their state when a trigger that they fire handles an error, gets a MUPIP INTRPT, or restarts
# enospc_mupip_stop-ydb1300		[nars]	Test a MUPIP STOP of a process waiting for disk space does not make it exit holding the journal pool lock
# tptend_null_jnlpool-ydb1411		[nars]	Test a TP transaction whose first update of a replicated region happens during an online rollback commits
# xoffack_heartbeat-ydb1442		[nars]	Test the Source Server completes the replication handshake after an Update Process restart when a heartbeat is due right after the REPL_XOFF_ACK
# tls_reject_alert-ydb1449		[nars]	Test a Source Server whose certificate the Receiver Server rejects under TLS 1.3 reads the alert and falls back to plaintext
#----------------------------------------------------------------------------------------------------------------------------------

echo "r208p15 test starts..."

# List the subtests seperated by spaces under the appropriate environment variable name
setenv subtest_list_common	""
setenv subtest_list_non_replic	""
setenv subtest_list_non_replic	"$subtest_list_non_replic orlbk_rcvpool_sem-ydb1462"
setenv subtest_list_non_replic	"$subtest_list_non_replic orlbk_srcstart_deadlock-ydb1464"
setenv subtest_list_non_replic	"$subtest_list_non_replic orlbk_stale_recvsem-ydb1467"
setenv subtest_list_non_replic	"$subtest_list_non_replic orlbk_upgrdreq_srcstart-ydb1464"
setenv subtest_list_non_replic	"$subtest_list_non_replic orlbk_backup_deadlock-ydb1465"
setenv subtest_list_non_replic	"$subtest_list_non_replic indr_frame_glvn_target-ydb1306"
setenv subtest_list_non_replic	"$subtest_list_non_replic jnl_latch_live_holder-ydb1212"
setenv subtest_list_non_replic	"$subtest_list_non_replic for_mupip_stop-ydb1468"
setenv subtest_list_non_replic	"$subtest_list_non_replic json_simpleapi_nest-ydb1448"
setenv subtest_list_non_replic	"$subtest_list_non_replic json_trigger_state-ydb1448"
setenv subtest_list_replic	""
setenv subtest_list_replic	"$subtest_list_replic enospc_mupip_stop-ydb1300"
setenv subtest_list_replic	"$subtest_list_replic tptend_null_jnlpool-ydb1411"
setenv subtest_list_replic	"$subtest_list_replic xoffack_heartbeat-ydb1442"
setenv subtest_list_replic	"$subtest_list_replic tls_reject_alert-ydb1449"

if ($?test_replic == 1) then
	setenv subtest_list "$subtest_list_common $subtest_list_replic"
else
	setenv subtest_list "$subtest_list_common $subtest_list_non_replic"
endif

setenv subtest_exclude_list ""

# Use $subtest_exclude_list to remove subtests that are to be disabled on a particular host or OS
if ("pro" == "$tst_image") then
	# enospc_mupip_stop-ydb1300 uses gdb to turn on fake ENOSPC, which exists only in Debug builds
	setenv subtest_exclude_list "$subtest_exclude_list enospc_mupip_stop-ydb1300"
	# xoffack_heartbeat-ydb1442 needs white box case 415, which only a Debug build has
	setenv subtest_exclude_list "$subtest_exclude_list xoffack_heartbeat-ydb1442"
	# tls_reject_alert-ydb1449 needs white-box case 419, which only Debug builds have
	setenv subtest_exclude_list "$subtest_exclude_list tls_reject_alert-ydb1449"
	# orlbk_rcvpool_sem-ydb1462 needs white-box case 426, which only Debug builds have
	setenv subtest_exclude_list "$subtest_exclude_list orlbk_rcvpool_sem-ydb1462"
	# orlbk_srcstart_deadlock-ydb1464 needs white-box case 426, which only Debug builds have
	setenv subtest_exclude_list "$subtest_exclude_list orlbk_srcstart_deadlock-ydb1464"
	# orlbk_upgrdreq_srcstart-ydb1464 needs white-box case 426, which only Debug builds have
	setenv subtest_exclude_list "$subtest_exclude_list orlbk_upgrdreq_srcstart-ydb1464"
endif

# Submit the list of subtests
$gtm_tst/com/submit_subtest.csh

echo "r208p15 test DONE."
