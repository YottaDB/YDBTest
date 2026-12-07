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

echo "#----------------------------------------------------------------------------------------------------#"
echo '# [YDB#1426] A MUPIP JOURNAL -PARALLEL killed before finishing does not leave a shared memory segment  #'
echo '# that MUPIP RUNDOWN cannot remove                                                                     #'
echo "#----------------------------------------------------------------------------------------------------#"
echo
echo '# The forward phase of a MUPIP JOURNAL that uses more than one process (and a MUPIP FREEZE -ONLINE of more'
echo '# than one region) creates a shared memory segment with key IPC_PRIVATE and forks worker processes that use the'
echo '# segment. The segment was removed only after the workers finished, so killing MUPIP and the workers before'
echo '# that left the segment behind, and no MUPIP RUNDOWN removes such a segment (the segment is not tied to a file).'
echo '# This subtest runs MUPIP JOURNAL -RECOVER -FORWARD -PARALLEL=3 on three regions under gdb, stops MUPIP when'
echo '# the three workers have started (at the start of gtm_multi_proc_finish()), notes the shared memory segments that'
echo '# MUPIP created, kills the workers and MUPIP with kill -9, runs MUPIP RUNDOWN (which removes the database'
echo '# segments), and checks that none of the segments that MUPIP created is left.'
echo

# One region per global below, and no statistics database (MUPIP RUNDOWN -REGION does not run down a statistics
# database, so the segment of a statistics database would be counted as left). Journaling is turned on below.
setenv gtm_test_spanreg 0
setenv gtm_test_jnl NON_SETJNL
unsetenv gtm_statshare ydb_statshare
echo "setenv gtm_test_spanreg 0"		>> settings.csh
echo "setenv gtm_test_jnl NON_SETJNL"		>> settings.csh
echo "unsetenv gtm_statshare ydb_statshare"	>> settings.csh

$gtm_tst/com/dbcreate.csh mumps 3 >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
echo '# Check that ^a, ^b and ^c map to three different regions'
$gtm_dist/mumps -run regions^ydb1426
echo '# Turn journaling on, save a copy of the database files, and do updates in the three regions'
$MUPIP set -journal=enable,on,nobefore -region "*" >& jnlon.out
if ($status) then
	echo "# MUPIP SET -JOURNAL failed. Output follows."
	cat jnlon.out
endif
mkdir bak
cp *.dat bak/
$gtm_dist/mumps -run updates^ydb1426
echo '# Restore the saved database files, which the forward recovery below starts from'
source $gtm_tst/com/leftover_ipc_cleanup_if_needed.csh $0
cp bak/*.dat .

# The workers are children of MUPIP. gdb writes the pid of MUPIP to mupip.pid, then the "shell" command notes the
# segments that MUPIP created and kills the workers, and the "kill" command kills MUPIP with SIGKILL.
cat > gdb.cmd << CAT_EOF
set breakpoint pending on
set confirm off
set pagination off
handle SIGALRM SIGUSR1 SIGCHLD nostop noprint pass
break gtm_multi_proc_finish
run
python open("mupip.pid", "w").write(str(gdb.selected_inferior().pid) + "\n")
shell $gtm_tst/$tst/u_inref/multi_proc_shm_leftover_kill-ydb1426.csh
kill
quit
CAT_EOF
echo '# Stage 1 : Run [mupip journal -recover -forward -parallel=3 "*"] under gdb, and kill MUPIP and the workers when'
echo '# gdb stops MUPIP at the start of gtm_multi_proc_finish()'
# The output of gdb has the output of MUPIP, which is not compared, and lines of gdb that change from run to run, so it
# goes to a .outx file and not a .out file (the framework scans .out files for errors).
gdb -batch -x gdb.cmd --args $MUPIP journal -recover -forward -parallel=3 "*" >& gdb.outx
# kill -9 does not end a process that is waiting for disk I/O until the I/O completes, and MUPIP RUNDOWN reports a
# database file that a worker is still attached to as in use by another process and leaves the segment of that file.
# So wait for the workers to end before MUPIP RUNDOWN. A process detaches from its shared memory segments when it
# exits, before it becomes a zombie, so a worker that is a zombie (not yet reaped) counts as ended. That is why the
# wait below passes "treat_defunct_as_dead".
foreach pid (`cat workers.pid`)
	$gtm_tst/com/wait_for_proc_to_die.csh $pid 300 . nolog treat_defunct_as_dead >>& wait_for_workers.out
end
cat workers.out
# The segments are the 3 database segments and the segment of the workers (which, with the fix, is already marked for
# removal but still exists, as the processes that are stopped are still attached to the segment)
@ created = `cat mupip_segments.txt | wc -l`
echo "GTM_TEST_DEBUGINFO : MUPIP created $created segments" >>& debuginfo.txt
if (4 <= $created) then
	echo "MUPIP created at least 4 shared memory segments : PASS"
else
	echo "MUPIP created at least 4 shared memory segments : FAIL [$created]"
endif
echo '# Run [mupip rundown -region "*"]'
# MUPIP RUNDOWN reports on the database files of the killed MUPIP, which can include warnings, and the check below
# is what this subtest tests, so the output goes to a .outx file and not a .out file.
$MUPIP rundown -region "*" >& rundown.outx
echo '# Check that none of the segments that MUPIP created is left'
@ left = 0
foreach id (`cat mupip_segments.txt`)
	$tst_awk '{print $2}' /proc/sysvipc/shm | $grep -qx $id
	if (0 == $status) then
		@ left++
		echo "GTM_TEST_DEBUGINFO : segment $id is left" >>& debuginfo.txt
		$tst_awk -v id=$id '$2 == id' /proc/sysvipc/shm >>& debuginfo.txt
		ipcrm -m $id
	endif
end
if (0 == $left) then
	echo "Segments of the killed MUPIP left after MUPIP RUNDOWN : PASS"
else
	echo "Segments of the killed MUPIP left after MUPIP RUNDOWN : FAIL [$left]"
endif
echo

echo '# Restore the saved database files again and run the recovery to the end, so the database is in a good state'
source $gtm_tst/com/leftover_ipc_cleanup_if_needed.csh $0
cp bak/*.dat .
$MUPIP journal -recover -forward -parallel=3 "*" >& recover.out
$grep -E "JNLSUCCESS|-[EF]-" recover.out | $grep -v MUJNLSTAT
$gtm_dist/mumps -run check^ydb1426

$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
