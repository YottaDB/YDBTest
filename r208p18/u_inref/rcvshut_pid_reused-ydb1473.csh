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

echo "#-----------------------------------------------------------------------------------------------------------------#"
echo '# [YDB#1473] Test RECEIVER -SHUTDOWN does not wait for an unrelated process that reused the pid of a process that #'
echo '# was killed                                                                                                      #'
echo "#-----------------------------------------------------------------------------------------------------------------#"
echo
echo '# The Receiver Server, the Update Process and the helper processes store their pids in the Receive Pool. Each stage'
echo '# kills the Receiver Server, and the process that the stage tests, with SIGKILL. The stage then runs the shutdown in'
echo '# gdb, which replaces the stored pid of the killed process with the pid of a [sleep] process, as if the OS had given'
echo '# the pid to that process. The shutdown should not wait for the [sleep] process to end. Before the shutdown, each'
echo '# stage runs MUPIP REPLICATE -RECEIVER -CHECKHEALTH -HELPERS in gdb, which replaces the same pid, and checks that'
echo '# CHECKHEALTH does not report the [sleep] process as the killed process.'
echo

setenv gtm_test_spanreg 0
setenv gtm_test_jnl NON_SETJNL
unsetenv gtm_db_counter_sem_incr	# the instance file is created without -qdbrundown
setenv gtm_repl_instance mumps.repl
# The leak check of an ASAN build does not work for a process that runs under gdb
if ($?ASAN_OPTIONS) then
	setenv ASAN_OPTIONS "${ASAN_OPTIONS}:detect_leaks=0"
else
	setenv ASAN_OPTIONS "detect_leaks=0"
endif
# MUPIP SET -REPLICATION=ON below enables before-image journaling, which needs the BG access method
source $gtm_tst/com/gtm_test_setbeforeimage.csh
echo '# Create a database, and make this instance a secondary'
$gtm_tst/com/dbcreate.csh mumps >&! dbcreate.out
$MUPIP replicate -instance_create -name=INSTB >&! instcreate.out
set stat1 = $status
$MUPIP set -replication=on -region DEFAULT >&! setrepl.out
set stat2 = $status
if ((0 != $stat1) || (0 != $stat2)) then
	echo "FAIL: the replication setup failed. See dbcreate.out, instcreate.out and setrepl.out"
endif
source $gtm_tst/com/portno_acquire.csh >>& portno.out

foreach stage (1 2 3)
	echo
	switch ($stage)
	case 1:
		echo '# Stage 1 : the pid of the Receiver Server is reused'
		set who = "Receiver server"
		set field = "recvpool.gtmrecv_local->recv_serv_pid"
		breaksw
	case 2:
		echo '# Stage 2 : the pid of the Update Process is reused'
		set who = "Update process"
		set field = "recvpool.upd_proc_local->upd_proc_pid"
		breaksw
	case 3:
		echo '# Stage 3 : the pid of a helper process is reused'
		set who = "Helper writer"
		set field = "recvpool.upd_helper_ctl->helper_list[0].helper_pid_prev"
		breaksw
	endsw
	echo '# Before the fix : FAIL, the shutdown waits until the [sleep] process ends'
	if (3 == $stage) then
		echo '# Before the fix : FAIL, CHECKHEALTH reports the [sleep] process as an alive helper process'
	else
		echo '# Before the fix : PASS for CHECKHEALTH, as CHECKHEALTH also checks the count semaphore of the process'
	endif
	$MUPIP replicate -source -start -passive -instsecondary=INSTA -log=src_$stage.log >&! srcstart_$stage.out
	$MUPIP replicate -receiver -start -listenport=$portno -helpers=1,0 -log=rcv_$stage.log >&! rcvstart_$stage.out
	if ($status) then
		echo "FAIL: the Receiver Server did not start. See rcvstart_$stage.out"
	endif
	$MUPIP replicate -receiver -checkhealth -helpers >&! health_$stage.out
	set rcvpid = `$grep "Receiver server is alive" health_$stage.out | $tst_awk '{print $2}'`
	set killpid = `$grep "$who is alive" health_$stage.out | $tst_awk '{print $2}'`
	if (("" == "$rcvpid") || ("" == "$killpid")) then
		echo "FAIL: did not find the pids. See health_$stage.out"
		$MUPIP replicate -receiver -shutdown -timeout=0 >&! rcvstop_$stage.out
		$MUPIP replicate -source -shutdown -timeout=0 >&! srcstop_$stage.out
		continue
	endif
	$kill9 $rcvpid
	if ($killpid != $rcvpid) $kill9 $killpid
	$gtm_tst/com/wait_for_proc_to_die.csh $rcvpid 120 >&! wait_rcv_$stage.out
	$gtm_tst/com/wait_for_proc_to_die.csh $killpid 120 >&! wait_kill_$stage.out
	(sleep 3600 & ; echo $! >&! sleep_$stage.pid) >&! sleep_$stage.out
	set sleeppid = `cat sleep_$stage.pid`
	cat > health2_$stage.cmd << CAT_EOF
set pagination off
set confirm off
set breakpoint pending on
handle SIGALRM SIGCHLD SIGUSR1 nostop noprint pass
break recvpool_init
run replicate -receiver -checkhealth -helpers
finish
set var $field = $sleeppid
print $field
continue
CAT_EOF
	gdb -nx -batch -x health2_$stage.cmd $gtm_dist/mupip < /dev/null >&! health2_$stage.outx
	if (! `$grep -c "= $sleeppid" health2_$stage.outx`) then
		echo "FAIL: gdb did not replace the pid for CHECKHEALTH. See health2_$stage.outx"
	else if (`$grep -c "PID $sleeppid $who is NOT alive" health2_$stage.outx`) then
		echo "PASS: CHECKHEALTH reports that the $who is NOT alive"
	else
		echo "FAIL: CHECKHEALTH does not report that the $who is NOT alive"
		echo "See health2_$stage.outx"
	endif
	cat > shut_$stage.cmd << CAT_EOF
set pagination off
set confirm off
set breakpoint pending on
handle SIGALRM SIGCHLD SIGUSR1 nostop noprint pass
break gtmrecv_shutdown
run replicate -receiver -shutdown -timeout=0
set var $field = $sleeppid
print $field
continue
CAT_EOF
	# The outer parentheses keep the messages of the shell about the background job out of the reference file
	set shut = shut_$stage
	((gdb -nx -batch -x $shut.cmd $gtm_dist/mupip < /dev/null >&! $shut.outx ; echo done >&! $shut.done) &) >&! ${shut}_bg.out
	@ i = 0
	while (($i < 60) && (! -e shut_$stage.done))
		sleep 1
		@ i = $i + 1
	end
	if (! `$grep -c "= $sleeppid" shut_$stage.outx`) then
		echo "FAIL: gdb did not replace the pid. See shut_$stage.outx"
	endif
	if (-e shut_$stage.done) then
		$gtm_tst/com/is_proc_alive.csh $sleeppid
		if ($status) then
			echo "FAIL: the [sleep] process ended before the shutdown"
		else
			echo "PASS: the shutdown finished while the [sleep] process still runs"
		endif
	else
		echo "FAIL: the shutdown still waits after 60 seconds"
	endif
	# If the shutdown still waits for the [sleep] process, this ends the wait
	$kill9 $sleeppid
	$gtm_tst/com/wait_for_log.csh -log shut_$stage.done -message done -duration 300 >&! wait_shut_$stage.out
	if (`$grep -c "Receive pool semaphore removed" shut_$stage.outx`) then
		echo "PASS: the shutdown completed"
	else
		echo "FAIL: the shutdown did not complete. See shut_$stage.outx"
	endif
	$MUPIP replicate -source -shutdown -timeout=0 >&! srcstop_$stage.out
end
echo

$gtm_tst/com/portno_release.csh
# Remove the shared memory that the killed processes left behind
$MUPIP rundown -region "*" >&! rundown.out
echo '# Check the database'
$gtm_tst/com/dbcheck.csh >&! dbcheck.out
if ($status) then
	echo "FAIL: dbcheck.csh found errors. See dbcheck.out"
else
	echo "PASS: dbcheck.csh found no errors"
endif
