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

echo "# [YDB#1442] Test the Source Server completes the replication handshake after the Update Process restarts, even"
echo "# when a heartbeat is due right after the Source Server sends the REPL_XOFF_ACK. When the Receiver Server finds"
echo "# that the Update Process is no longer alive, the Receiver Server sends a REPL_XOFF_ACK_ME, drains the replication"
echo "# pipe up to the REPL_XOFF_ACK that the Source Server sends in reply, and waits for the Update Process to be"
echo "# restarted. Before the fix, the Source Server could still send a heartbeat after the REPL_XOFF_ACK. The Receiver"
echo "# Server replied to the heartbeat after the restart of the Update Process, in the middle of the replication"
echo "# handshake, and the Source Server closed the connection with an UNKNOWN msg message (a Debug build failed an"
echo "# assert in gtmsource_process_ops.c)."
echo "# White box test case 415 (WBTEST_REPL_HEARTBEAT_AFTER_XOFF_ACK) makes the Source Server make a heartbeat due"
echo "# right after the REPL_XOFF_ACK and do what the main loop of the Source Server does next (gtmsource_poll_actions())."
echo

# The subtest kills the Update Process of INST2. A random fake ENOSPC can freeze INST2 just before that, and then the
# freeze is never lifted, so the restarted Update Process waits forever. So the framework must not turn one on.
setenv gtm_test_fake_enospc 0
echo "setenv gtm_test_fake_enospc 0"	>> settings.csh
$MULTISITE_REPLIC_PREPARE 2
$gtm_tst/com/dbcreate.csh mumps 1 >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif

echo '# Start replication from INST1 to INST2 with white box test case 415 enabled in the Source Server of INST1'
setenv gtm_white_box_test_case_enable 1
setenv gtm_white_box_test_case_number 415	# WBTEST_REPL_HEARTBEAT_AFTER_XOFF_ACK
setenv gtm_white_box_test_case_count 1
$MSR START INST1 INST2 >& start.out
get_msrtime	# store timestamp in time_msr
# White box testing is enabled by the mere PRESENCE of the enable variable, so all three must be unsetenv'd
unsetenv gtm_white_box_test_case_enable
unsetenv gtm_white_box_test_case_number
unsetenv gtm_white_box_test_case_count
set srclog = SRC_$time_msr.log

echo '# Command : $gtm_dist/mumps -run %XCMD '"'"'for i=1:1:1000 set ^x(i)=i'"'"
$gtm_dist/mumps -run %XCMD 'for i=1:1:1000 set ^x(i)=i'
$MSR SYNC INST1 INST2 >& sync1.out

echo '# Kill the Update Process of INST2 with kill -9 and wait for the Receiver Server to reap the process'
$MSR RUN INST2 "cat RCVR_$time_msr.log" >& RCVR.log
set updatePID = `$grep -e "Update Process started." RCVR.log | tail -1 | $tst_awk '{ print $11 }'`
$MSR RUN INST2 "kill -9 $updatePID; $gtm_tst/com/wait_for_proc_to_die.csh $updatePID 300" >& kill.out

echo '# Wait for the Source Server of INST1 to send the REPL_XOFF_ACK (and run the white box test code)'
$gtm_tst/com/wait_for_log.csh -log $srclog -message "WBTEST_REPL_HEARTBEAT_AFTER_XOFF_ACK : making a heartbeat due" -duration 300
if ($status) then
	echo "FAIL : the Source Server did not run the white box test code in 300 seconds. See $srclog."
endif

echo '# Restart the Update Process of INST2 with MUPIP REPLICATE -RECEIVE -START -UPDATEONLY'
$MSR RUN INST2 '$MUPIP replicate -receive -start -updateonly' >& updateonly.out

echo '# Command : $gtm_dist/mumps -run %XCMD '"'"'for i=1001:1:2000 set ^x(i)=i'"'"
$gtm_dist/mumps -run %XCMD 'for i=1001:1:2000 set ^x(i)=i'
$MSR SYNC INST1 INST2 >& sync2.out

echo '# Check the Source Server log of INST1 shows the REPL_START_JNL_SEQNO sent after the Update Process restart'
$grep -q "Received REPL_START_JNL_SEQNO message with SEQNO .* Possible crash of recvr/update process" $srclog
if ($status) then
	echo "FAIL : no REPL_START_JNL_SEQNO after the Update Process restart in $srclog"
else
	echo "PASS : REPL_START_JNL_SEQNO after the Update Process restart found"
endif
echo '# Check the Source Server log of INST1 has no UNKNOWN msg message (the reply to a heartbeat in the handshake)'
$grep -q "UNKNOWN msg" $srclog
if ($status) then
	echo "PASS : no UNKNOWN msg message"
else
	echo "FAIL : UNKNOWN msg message found in $srclog"
endif
echo '# Check INST2 has the same data as INST1 (dbcheck.csh -extract)'
$gtm_tst/com/dbcheck.csh -extract INST1 INST2 >& dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
