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

echo "#--------------------------------------------------------------------------------------------------------#"
echo "# [YDB#1212] Source server commands do not treat a process that reused a source server pid as the server #"
echo "#--------------------------------------------------------------------------------------------------------#"
echo

# A source server records its pid in the journal pool. Another process can later get the same pid, either after the
# source server exits during a MUPIP REPLICATE -SOURCE -SHUTDOWN, or after the source server is killed and leaves its pid
# in the journal pool. The commands that check whether a source server is alive used to check only that a process with
# the pid exists, so they treated the other process as the source server: the shutdown waited for its full timeout,
# CHECKHEALTH and SHOWBACKLOG reported the source server alive, a START for the same secondary instance failed with
# SRCSRVEXISTS, a START that needs the slot of a dead source server failed with SRCSRVTOOMANY, and EDITINSTANCE
# CLEANSLOTS did not clean the slot. They now also compare the start time of the process with the start time that the
# source server recorded.
#
# A reused pid cannot be arranged on demand, so white box case 417 (WBTEST_SRCSRV_PID_REUSED) substitutes the pid in
# gtm_white_box_test_case_count, of an M process that this subtest starts (standin^ydb1212). That process is alive and
# started at a different time, as a process that reused the pid would be. The shutdown waits for each source server to
# exit and then waits on that pid instead. The other commands check that pid instead of the pid of a source server that
# no longer exists, so the subtest first kills a source server with SIGKILL, which leaves its pid in the journal pool.
# It is an M process because a shutdown that times out runs $ydb_procstuckexec on the pid it waits on, which sends it
# SIGUSR1, and an M process handles SIGUSR1 as MUPIP INTRPT.
#
# Stage 8 shuts down one source server (-instsecondary) and stage 9 shuts down all source servers (no -instsecondary),
# as the shutdown saves the pids in a different place for each. On a build without the fix, the stages after a failed
# stage still run, and if the shutdown in stage 9 times out, the stage runs the shutdown again without the white box
# case, to remove the journal pool.

setenv gtm_test_spanreg 0
setenv gtm_test_jnl NON_SETJNL
unsetenv gtm_db_counter_sem_incr	# the instance file is created without -qdbrundown
setenv gtm_repl_instance mumps.repl
$gtm_tst/com/dbcreate.csh mumps >&! dbcreate.out

# wbox_on makes the next command treat the M process as a process that reused the pid of a source server
alias wbox_on 'setenv gtm_white_box_test_case_enable 1; setenv gtm_white_box_test_case_number 417'
alias wbox_off 'unsetenv gtm_white_box_test_case_enable gtm_white_box_test_case_number'

echo '# Stage 1 : start passive source servers for secondary instances INSTB and INSTC'
echo '# Command : $MUPIP replicate -instance_create -name=INSTA'
$MUPIP replicate -instance_create -name=INSTA >&! instcreate.out
set stat1 = $status
echo '# Command : $MUPIP set -replication=on -region DEFAULT'
$MUPIP set -replication=on -region DEFAULT >&! setrepl.out
set stat2 = $status
if ((0 == $stat1) && (0 == $stat2)) then
	echo "PASS : the instance file was created and replication is on"
else
	echo "FAIL : the replication setup failed - see instcreate.out and setrepl.out"
	cat instcreate.out setrepl.out
endif
foreach inst (INSTB INSTC)
	echo '# Command : $MUPIP replicate -source -start -passive -instsecondary='$inst' -log=src_'$inst'.log'
	$MUPIP replicate -source -start -passive -instsecondary=$inst -log=src_$inst.log >&! srcstart_$inst.out
	if (0 != $status) then
		echo "FAIL : the source server for $inst did not start - see srcstart_$inst.out"
		cat srcstart_$inst.out
	endif
end
echo '# Command : $MUPIP replicate -source -checkhealth'
$MUPIP replicate -source -checkhealth >&! checkhealth.out
set nalive = `$grep -c "Source server is alive in PASSIVE mode" checkhealth.out`
if (2 == $nalive) then
	echo "PASS : MUPIP REPLICATE -SOURCE -CHECKHEALTH reports both source servers alive"
else
	echo "FAIL : MUPIP REPLICATE -SOURCE -CHECKHEALTH reports $nalive source servers alive, expected 2 - see checkhealth.out"
	cat checkhealth.out
endif
echo

echo '# Start an M process (standin^ydb1212) that stands in for a process that reused the pid of a source server'
($gtm_exe/mumps -run standin^ydb1212 >& standin.out &) >& standin_bg.out
$gtm_tst/com/wait_for_log.csh -log standin.pid -message "[0-9]" -duration 60 >& wait_standin.out
set standinpid = `cat standin.pid`
setenv gtm_white_box_test_case_count $standinpid	# the white box case takes effect only with wbox_on
if ("" != "$standinpid") then
	echo "PASS : the M process started"
else
	echo "FAIL : the M process did not write its pid to standin.pid"
endif
echo

echo '# Stage 2 : kill the source server for INSTB with SIGKILL, which leaves its pid in the journal pool'
$MUPIP replicate -source -checkhealth -instsecondary=INSTB >&! killpid_2.out
set srcpid = `$grep "PID.*Source server is alive" killpid_2.out | cut -d " " -f 2`
$kill9 $srcpid
$gtm_tst/com/wait_for_proc_to_die.csh $srcpid 120 >&! wait_kill_2.out
if (("" != "$srcpid") && (0 == $status)) then
	echo "PASS : the source server for INSTB was killed"
else
	echo "FAIL : the source server for INSTB was not killed - see killpid_2.out and wait_kill_2.out"
endif
echo

echo '# Stage 3 : CHECKHEALTH for INSTB, with white box case 417'
echo '# Command : $MUPIP replicate -source -checkhealth -instsecondary=INSTB'
wbox_on
$MUPIP replicate -source -checkhealth -instsecondary=INSTB >&! checkhealth_3.out
wbox_off
$grep -q "Source server is NOT alive" checkhealth_3.out
if (0 == $status) then
	echo "PASS : CHECKHEALTH reports that the source server for INSTB is not alive"
	$gtm_tst/com/check_error_exist.csh checkhealth_3.out SRCSRVNOTEXIST >&! check_error_3.logx
else
	echo "FAIL : CHECKHEALTH does not report that the source server for INSTB is not alive - see checkhealth_3.out"
	cat checkhealth_3.out
endif
echo

echo '# Stage 4 : SHOWBACKLOG for INSTB, with white box case 417'
echo '# Command : $MUPIP replicate -source -showbacklog -instsecondary=INSTB'
wbox_on
$MUPIP replicate -source -showbacklog -instsecondary=INSTB >&! showbacklog_4.out
wbox_off
$grep -q "SRCBACKLOGSTATUS" showbacklog_4.out
set stat1 = $status
$grep -q "source server is in passive mode" showbacklog_4.out
set stat2 = $status
if ((0 == $stat1) && (0 != $stat2)) then
	echo "PASS : SHOWBACKLOG does not report a passive source server for INSTB"
	$gtm_tst/com/check_error_exist.csh showbacklog_4.out SRCSRVNOTEXIST >&! check_error_4.logx
else
	echo "FAIL : SHOWBACKLOG reports a passive source server for INSTB, or no backlog status - see showbacklog_4.out"
	cat showbacklog_4.out
endif
echo

echo '# Stage 5 : START a passive source server for INSTB, with white box case 417'
echo '# Command : $MUPIP replicate -source -start -passive -instsecondary=INSTB -log=src_INSTB_5.log'
wbox_on
$MUPIP replicate -source -start -passive -instsecondary=INSTB -log=src_INSTB_5.log >&! srcstart_5.out
set stat = $status
wbox_off
if (0 == $stat) then
	echo "PASS : the source server for INSTB started"
	set started5 = 1
else
	echo "FAIL : the source server for INSTB did not start - see srcstart_5.out"
	cat srcstart_5.out
	set started5 = 0
endif
echo

echo '# Stage 6 : kill the source server for INSTB again, then EDITINSTANCE CLEANSLOTS, with white box case 417'
if ($started5) then
	# Without the fix, stage 5 started no source server, and the slot still has the pid that stage 2 left
	$MUPIP replicate -source -checkhealth -instsecondary=INSTB >&! killpid_6.out
	set srcpid = `$grep "PID.*Source server is alive" killpid_6.out | cut -d " " -f 2`
	$kill9 $srcpid
	$gtm_tst/com/wait_for_proc_to_die.csh $srcpid 120 >&! wait_kill_6.out
	if (("" == "$srcpid") || (0 != $status)) then
		echo "FAIL : the source server for INSTB was not killed - see killpid_6.out and wait_kill_6.out"
	endif
endif
echo '# Command : $MUPIP replicate -editinstance -cleanslots mumps.repl'
wbox_on
$MUPIP replicate -editinstance -cleanslots mumps.repl >&! cleanslots_6.out
wbox_off
$grep -qE "Cleaned +1 inactive source server slot" cleanslots_6.out
if (0 == $status) then
	echo "PASS : CLEANSLOTS cleaned the slot of the source server for INSTB"
else
	echo "FAIL : CLEANSLOTS did not clean exactly one slot - see cleanslots_6.out"
	cat cleanslots_6.out
endif
echo

echo '# Stage 7 : START a source server that needs the slot of a killed source server, with white box case 417'
echo '# Start passive source servers for INSTD to INSTR, so that all 16 slots are in use, and kill the one for INSTR'
foreach inst (INSTD INSTE INSTF INSTG INSTH INSTI INSTJ INSTK INSTL INSTM INSTN INSTO INSTP INSTQ INSTR)
	$MUPIP replicate -source -start -passive -instsecondary=$inst -log=src_$inst.log >&! srcstart_$inst.out
	if (0 != $status) then
		echo "FAIL : the source server for $inst did not start - see srcstart_$inst.out"
		cat srcstart_$inst.out
	endif
end
$MUPIP replicate -source -checkhealth -instsecondary=INSTR >&! killpid_7.out
set srcpid = `$grep "PID.*Source server is alive" killpid_7.out | cut -d " " -f 2`
$kill9 $srcpid
$gtm_tst/com/wait_for_proc_to_die.csh $srcpid 120 >&! wait_kill_7.out
if (("" == "$srcpid") || (0 != $status)) then
	echo "FAIL : the source server for INSTR was not killed - see killpid_7.out and wait_kill_7.out"
endif
echo '# Command : $MUPIP replicate -source -start -passive -instsecondary=INSTS -log=src_INSTS.log'
wbox_on
$MUPIP replicate -source -start -passive -instsecondary=INSTS -log=src_INSTS.log >&! srcstart_INSTS.out
set stat = $status
wbox_off
if (0 == $stat) then
	echo "PASS : the source server for INSTS started in the slot of the killed source server"
else
	echo "FAIL : the source server for INSTS did not start - see srcstart_INSTS.out"
	cat srcstart_INSTS.out
endif
echo

set stage = 7
foreach qual ("-instsecondary=INSTC " "")
	@ stage = $stage + 1
	if ("" == "$qual") then
		echo "# Stage $stage : shut down all source servers, with white box case 417"
	else
		echo "# Stage $stage : shut down the source server for INSTC, with white box case 417"
	endif
	echo '# Command : $MUPIP replicate -source -shutdown '"$qual"'-timeout=0'
	wbox_on
	set start = `date +%s`
	$MUPIP replicate -source -shutdown $qual -timeout=0 >&! srcshut_$stage.out
	set stat = $status
	set end = `date +%s`
	wbox_off
	@ elapsed = $end - $start
	if (0 == $stat) then
		echo "PASS : the shutdown command exited with status 0"
	else
		echo "FAIL : the shutdown command exited with status $stat - see srcshut_$stage.out"
		cat srcshut_$stage.out
	endif
	$grep -q "Finished source server SHUTDOWN operation" srcshut_$stage.out
	if (0 == $status) then
		echo "PASS : the shutdown command reported that the shutdown finished"
	else
		echo "FAIL : the shutdown command did not report that the shutdown finished"
	endif
	if (60 > $elapsed) then
		echo "PASS : the shutdown took less than 60 seconds"
	else
		echo "FAIL : the shutdown took $elapsed seconds"
	endif
	if ((0 != $stat) && ("" == "$qual")) then
		# Remove the journal pool that the failed shutdown left, now that the source servers have exited
		$MUPIP replicate -source -shutdown $qual -timeout=0 >&! srcshut_${stage}_cleanup.out
	endif
	echo
end

unsetenv gtm_white_box_test_case_count
echo '# Stop the M process (standin^ydb1212)'
touch standin.stop
$gtm_tst/com/wait_for_proc_to_die.csh $standinpid 120 >& wait_standin_die.out
if (0 == $status) then
	echo "PASS : the M process exited"
else
	echo "FAIL : the M process did not exit - see wait_standin_die.out"
endif

$gtm_tst/com/dbcheck.csh >&! dbcheck.out
if (0 != $status) then
	echo "FAIL : dbcheck.csh failed - see dbcheck.out"
	cat dbcheck.out
endif
