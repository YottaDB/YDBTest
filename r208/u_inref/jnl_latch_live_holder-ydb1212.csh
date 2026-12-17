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
echo '# [YDB#1212] Test a process that waits for a journal write does not take phase2_commit_latch from a live process  #'
echo "#-----------------------------------------------------------------------------------------------------------------#"
echo
echo '# A process that has waited for a journal write for a million passes checks if the process that holds the'
echo '# phase2_commit_latch is alive, and releases the latch only if that process is gone. Each stage runs VIEW "JNLFLUSH" in'
echo '# gdb, which stores in the latch the pid of a process that runs the [sleep] command, as a stand-in for the process that'
echo '# holds the latch, and sets the number of passes to just below a million.'
echo

setenv gtm_test_jnl NON_SETJNL
# The leak check of an ASAN build does not work for a process that runs under gdb
if ($?ASAN_OPTIONS) then
	setenv ASAN_OPTIONS "${ASAN_OPTIONS}:detect_leaks=0"
else
	setenv ASAN_OPTIONS "detect_leaks=0"
endif
echo '# Create a database, and turn on journaling'
$gtm_tst/com/dbcreate.csh mumps >&! dbcreate.out
$MUPIP set -journal=enable,on,nobefore -region DEFAULT >&! setjnl.out
if ($status) then
	echo "FAIL: MUPIP SET -JOURNAL failed. See dbcreate.out and setjnl.out"
endif

foreach stage (1 2)
	echo
	if (1 == $stage) then
		echo '# Stage 1 : the process that holds the latch is alive'
		echo '# Before the fix : FAIL, the waiting process releases the latch of the live process'
	else
		echo '# Stage 2 : the process that holds the latch was killed'
	endif
	(sleep 3600 & ; echo $! >&! sleep_$stage.pid) >&! sleep_$stage.out
	set sleeppid = `cat sleep_$stage.pid`
	if (2 == $stage) then
		$kill9 $sleeppid
		$gtm_tst/com/wait_for_proc_to_die.csh $sleeppid 120 >&! wait_sleep_$stage.out
	endif
	# The first stop in jnl_sub_write_attempt() is in the first pass of the wait loop in jnl_write_attempt(). Return 0
	# (SS_NORMAL) from there without a write, so the loop does another pass, which checks the latch before the second stop.
	cat > latch_$stage.cmd << CAT_EOF
set pagination off
set confirm off
set breakpoint pending on
handle SIGALRM SIGCHLD SIGUSR1 nostop noprint pass
break jnl_sub_write_attempt
run -run ydb1212latch
set var jpc->jnl_buff->phase2_commit_latch.u.parts.latch_pid = $sleeppid
set var *lcnt = 999999
return (unsigned int)0
continue
printf "passes = %d : latch_pid = %d\n", *lcnt, jpc->jnl_buff->phase2_commit_latch.u.parts.latch_pid
set var jpc->jnl_buff->phase2_commit_latch.u.parts.latch_pid = 0
delete
continue
CAT_EOF
	gdb -nx -batch -x latch_$stage.cmd $gtm_dist/mumps < /dev/null >&! latch_$stage.outx
	set latchpid = `$grep "^passes = 1000000 : latch_pid = " latch_$stage.outx | $tst_awk '{print $NF}'`
	if ("" == "$latchpid") then
		echo "FAIL: gdb did not reach the check of the latch. See latch_$stage.outx"
	else if (1 == $stage) then
		if ($sleeppid == $latchpid) then
			echo "PASS: the live process still holds the latch"
		else
			echo "FAIL: the live process lost the latch. See latch_$stage.outx"
		endif
	else
		if (0 == $latchpid) then
			echo "PASS: the latch of the killed process was released"
		else
			echo "FAIL: the latch of the killed process was not released. See latch_$stage.outx"
		endif
	endif
	if (! `$grep -c "JNLFLUSH done" latch_$stage.outx`) then
		echo "FAIL: the journal flush did not finish. See latch_$stage.outx"
	endif
	if (1 == $stage) $kill9 $sleeppid
end
echo
echo '# Check the database'
$gtm_tst/com/dbcheck.csh >&! dbcheck.out
if ($status) then
	echo "FAIL: dbcheck.csh found errors. See dbcheck.out"
else
	echo "PASS: dbcheck.csh found no errors"
endif
