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

echo "# [YDB#1411] Test a TP transaction whose first update of a replicated region happens during an online rollback"
echo "# commits. A process attaches to the journal pool at its first update of a replicated region, and only if the"
echo "# database file header in shared memory says the region is replicated. An online rollback marks the region as not"
echo "# replicated in the file header for its duration, so a first update in that window does not attach the journal"
echo "# pool. Before the fix, the TCOMMIT of such a TP transaction used the missing journal pool and the process"
echo "# terminated with a SIG-11 (a Debug build failed an assert in tp_tend.c)."
echo "# This subtest stops a MUPIP JOURNAL -ROLLBACK -BACKWARD -ONLINE in gdb right after it marks the region as not"
echo "# replicated (at its call of dbfilop() from mur_open_files()), lets a process that already has the database open"
echo "# do its first update in a TP transaction, and then lets the rollback finish."
echo

# With gtm_custom_errors set (for instance freeze), a process attaches to the journal pool already when it opens a
# replicated region, so the first update does not attach it and the TCOMMIT of this subtest would not use a missing
# journal pool. Also, dbcheck.csh at the end runs MUPIP INTEG on INST2, whose instance file is created only when the
# receiver server of INST2 starts, which this subtest never does, and with gtm_custom_errors set MUPIP INTEG of a
# replicated region attaches the journal pool, which needs the instance file, and so would fail with FTOKERR/ENO2.
# So unsetenv gtm_custom_errors for the whole subtest.
unsetenv gtm_custom_errors
# With a 16K counter semaphore bump per process, the 32K counter overflow happens with just 2 processes. The shared
# memory of the database is then left around when the last process exits, and the MUPIP RUNDOWN at the end of this
# subtest fails with a MUUSERLBK error. So disable counter overflows.
unsetenv gtm_db_counter_sem_incr
# The online_rollback test sets these for its subtests. ROLLBACK needs before-image journaling.
setenv gtm_test_jnl "SETJNL"
setenv gtm_test_mupip_set_version "disable"	# ONLINE ROLLBACK cannot work with V4 format databases
source $gtm_tst/com/gtm_test_setbeforeimage.csh

$MULTISITE_REPLIC_PREPARE 2
$gtm_tst/com/dbcreate.csh mumps 1 >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
$MSR STARTSRC INST1 INST2 RP >& startsrc.out
$gtm_dist/mumps -run init^ydb1411

echo '# Start a process that opens the database and then waits'
(($gtm_dist/mumps -run upd^ydb1411 >& upd.out ; touch upd.done) &)
set n = 0
while ((! -e ready.txt) && (600 > $n))
	sleep 0.1
	@ n++
end

echo '# Run the online rollback under gdb. While the rollback is stopped, the process does its first update in a TP transaction.'
printf 'set pagination off\nset breakpoint pending on\nhandle SIGALRM SIGUSR1 SIGCHLD nostop noprint pass\n' > rollback.gdb
printf 'break dbfilop if $_caller_is("mur_open_files")\nrun journal -rollback -backward -online "*"\n' >> rollback.gdb
printf 'shell touch go.txt\nshell sleep 3\ndelete\ncontinue\n' >> rollback.gdb
gdb -nx -q -batch -x rollback.gdb $gtm_dist/mupip >& rollback_gdb.outx
set n = 0
while ((! -e upd.done) && (1200 > $n))
	sleep 0.1
	@ n++
end
echo '# Result of the online rollback'
grep -E "ORLBKCMPLT|ORLBKTERMNTD" rollback_gdb.outx | $tst_awk '{print $1}'
echo '# Output of the process. Expect the TP transaction to commit.'
cat upd.out

$MSR STOPSRC INST1 INST2 >& stopsrc.out
# At its end, the online rollback removes the semaphores of the journal and receive pools only if it gets the ftok
# semaphore of the instance file at once, and the process of this subtest, which restarts its TP transaction while
# the rollback finishes, can hold that ftok semaphore at that moment. Run down the instance so that a semaphore that
# the rollback left behind does not fail the check for leftover IPCs at the end of the subtest.
$MUPIP rundown -region "*" >& rundown.out
$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
