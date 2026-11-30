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
echo '# A MUPIP JOURNAL -EXTRACT that uses more than one process also creates one IPC_PRIVATE segment per worker, in'
echo '# which the worker passes its extract records to MUPIP. Stage 2 kills MUPIP after MUPIP has attached to those'
echo '# segments, and stage 3 makes the attach of a worker to its own segment fail. Neither may leave a segment.'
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

echo '# Stage 2 : Run [mupip journal -recover -forward -extract=ext.mjf -parallel=3 "*"] under gdb, and kill MUPIP when'
echo '# MUPIP has attached to the extract segments of the three workers (which have exited by then)'
source $gtm_tst/com/leftover_ipc_cleanup_if_needed.csh $0
cp bak/*.dat .
# gdb stops MUPIP at the start of mur_merge_sort_extfmt(), which attaches to the segment of each worker with shmat(),
# then at the third shmat() (the segment of the last worker), lets that shmat() return, and stops MUPIP at the next
# gtm_malloc(), which comes after the loop that attaches to the segments. Only function names are used, as Release
# builds have no debug information for gdb. The "shell" command notes the segments that MUPIP created or attached to.
cat > gdb2.cmd << CAT_EOF
set breakpoint pending on
set confirm off
set pagination off
handle SIGALRM SIGUSR1 SIGCHLD nostop noprint pass
break mur_merge_sort_extfmt
run
python open("mupip.pid", "w").write(str(gdb.selected_inferior().pid) + "\n")
delete
break shmat
ignore 2 2
continue
delete
finish
break gtm_malloc
continue
shell $gtm_tst/$tst/u_inref/multi_proc_shm_leftover_note-ydb1426.csh
kill
quit
CAT_EOF
# Same reason for the .outx file as for gdb.outx above
gdb -batch -x gdb2.cmd --args $MUPIP journal -recover -forward -extract=ext.mjf -parallel=3 "*" >& gdb2.outx
cat attached.out
echo '# Run [mupip rundown -region "*"]'
# Same reason for the .outx file as for rundown.outx above
$MUPIP rundown -region "*" >& rundown2.outx
echo '# Check that none of the segments that MUPIP created or attached to is left'
@ left = 0
foreach id (`cat mupip_segments2.txt`)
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

echo '# Stage 3 : Run [mupip journal -recover -forward -extract=ext3.mjf -parallel=3 "*"] under gdb, and make the'
echo '# shmat() of the first worker to its own extract segment fail'
source $gtm_tst/com/leftover_ipc_cleanup_if_needed.csh $0
cp bak/*.dat .
rm -f mupip.pid worker.pid
# gdb follows the first worker (the first child that MUPIP forks) and lets MUPIP run on. The worker attaches to its
# extract segment with a shmat() whose third argument (shmflg) is 0, while an attach to a database segment passes
# SHM_RND, and MUPIP itself calls shmat() with 0 before it forks. So the breakpoint stops only in a child of MUPIP, at
# a shmat() with 0 as third argument, which is read from the register of the third argument (shmat() has no debug
# information). gdb then makes that shmat() return -1 (failure) without running it, and lets the worker run on.
cat > gdb3.cmd << 'CAT_EOF'
set breakpoint pending on
set confirm off
set pagination off
set follow-fork-mode child
set detach-on-fork on
handle SIGALRM SIGUSR1 SIGCHLD SIGTERM nostop noprint pass
python
class ExtractAttach(gdb.Breakpoint):
    def stop(self):
        reg = "$x2" if "aarch64" in gdb.selected_frame().architecture().name() else "$rdx"
        if 0 != int(gdb.parse_and_eval(reg)):
            return False
        ppid = open("/proc/%d/stat" % gdb.selected_inferior().pid).read().rsplit(")", 1)[1].split()[1]
        if "mupip" != open("/proc/%s/comm" % ppid).read().strip():
            return False
        open("mupip.pid", "w").write(ppid + "\n")
        return True
ExtractAttach("shmat")
end
run
python open("worker.pid", "w").write(str(gdb.selected_inferior().pid) + "\n")
delete
return (void *)-1
continue
quit
'CAT_EOF'
# The output of gdb has the expected SYSCALL error of MUPIP, which the framework would report if it were in a .out
# file
gdb -batch -x gdb3.cmd --args $MUPIP journal -recover -forward -extract=ext3.mjf -parallel=3 "*" >& gdb3.outx
# gdb follows only the worker, so wait for MUPIP to exit too
$gtm_tst/com/wait_for_proc_to_die.csh `cat mupip.pid` 300
$grep -q "YDB-E-SYSCALL, Error received from system call shmat().*mur_forward.c" gdb3.outx
if (0 == $status) then
	echo "MUPIP reports the failed shmat() of the worker (SYSCALL from mur_forward.c) : PASS"
else
	echo "MUPIP reports the failed shmat() of the worker (SYSCALL from mur_forward.c) : FAIL"
endif
echo '# Check that no segment created by that worker is left'
set worker = `cat worker.pid`
@ left = `$tst_awk -v p=$worker '$5 == p' /proc/sysvipc/shm | wc -l`
if (0 == $left) then
	echo "Segments of the worker that could not attach left : PASS"
else
	echo "Segments of the worker that could not attach left : FAIL [$left]"
	$tst_awk -v p=$worker '$5 == p' /proc/sysvipc/shm >>& debuginfo.txt
	foreach id (`$tst_awk -v p=$worker '$5 == p {print $2}' /proc/sysvipc/shm`)
		ipcrm -m $id
	end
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
