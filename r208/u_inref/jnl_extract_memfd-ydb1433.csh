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
echo '# [YDB#1433] A MUPIP JOURNAL -EXTRACT -PARALLEL killed after its worker processes finish does not leave #'
echo '# shared memory segments that MUPIP RUNDOWN cannot remove                                               #'
echo "#----------------------------------------------------------------------------------------------------#"
echo
echo '# In a MUPIP JOURNAL -EXTRACT that uses more than one process, each worker process passes the list of its extract'
echo '# records to MUPIP. The workers used to create an IPC_PRIVATE shared memory segment each for this, which MUPIP'
echo '# attached to only in mur_merge_sort_extfmt(), after all the workers had exited. A MUPIP killed in between left'
echo '# the segments, and no MUPIP RUNDOWN removes such a segment (the segment is not tied to a file). The workers now'
echo '# write the list into an anonymous memory file (memfd_create()) that MUPIP creates before forking them, which'
echo '# the system frees when no process has the file open or mapped any more.'
echo '# Stage 1 kills MUPIP at the start of mur_merge_sort_extfmt() and checks that no segment created by MUPIP or by'
echo '# a worker is left after MUPIP RUNDOWN. Stage 2 makes the ftruncate() of a worker on its memory file fail and'
echo '# checks that MUPIP reports the error and that MUPIP and the workers exit.'
echo

# One region per global below, and no statistics database (MUPIP RUNDOWN -REGION does not run down a statistics
# database, so the segment of a statistics database would be counted as left). Journaling is turned on below.
setenv gtm_test_spanreg 0
setenv gtm_test_jnl NON_SETJNL
unsetenv gtm_statshare ydb_statshare
echo "setenv gtm_test_spanreg 0"		>> settings.csh
echo "setenv gtm_test_jnl NON_SETJNL"		>> settings.csh
echo "unsetenv gtm_statshare ydb_statshare"	>> settings.csh
# No encryption. With encryption, the encryption setup forks before MUPIP forks the workers (for example, to run
# gpgconf), so the gdb of stage 2, which follows the child at each fork(), would follow that process and lose MUPIP.
# Those forks happen inside GnuPG, not in YottaDB code, so the number of fork() calls before the first worker is not
# fixed, and gdb has no reliable way to skip them. What the subtest checks, the anonymous memory file through which
# each worker passes the list of its extract records to MUPIP, works the same way with or without encryption.
# Therefore we disable encryption for this subtest.
setenv test_encryption NON_ENCRYPT
echo "setenv test_encryption NON_ENCRYPT"	>> settings.csh

$gtm_tst/com/dbcreate.csh mumps 3 >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
echo '# Check that ^a, ^b and ^c map to three different regions'
$gtm_dist/mumps -run regions^ydb1433
echo '# Turn journaling on, save a copy of the database files, and do updates in the three regions'
$MUPIP set -journal=enable,on,nobefore -region "*" >& jnlon.out
if ($status) then
	echo "# MUPIP SET -JOURNAL failed. Output follows."
	cat jnlon.out
endif
mkdir bak
cp *.dat bak/
$gtm_dist/mumps -run updates^ydb1433
echo '# Restore the saved database files, which the forward recovery below starts from'
source $gtm_tst/com/leftover_ipc_cleanup_if_needed.csh $0
cp bak/*.dat .

echo '# Stage 1 : Run [mupip journal -recover -forward -extract=ext1.mjf -parallel=3 "*"] under gdb, and kill MUPIP'
echo '# at the start of mur_merge_sort_extfmt(), when the three workers have exited'
# gdb stops MUPIP at the start of gtm_multi_proc_finish(), where the workers are running, to note their pids, then at
# the start of mur_merge_sort_extfmt(), where gtm_multi_proc_finish() has waited for the workers to exit, then kills
# MUPIP with SIGKILL. Only function names are used, as Release builds have no debug information for gdb.
cat > gdb1.cmd << CAT_EOF
set breakpoint pending on
set confirm off
set pagination off
handle SIGALRM SIGUSR1 SIGCHLD nostop noprint pass
break gtm_multi_proc_finish
run
python open("mupip.pid", "w").write(str(gdb.selected_inferior().pid) + "\n")
shell $gtm_tst/$tst/u_inref/jnl_extract_memfd_note-ydb1433.csh workers
delete
break mur_merge_sort_extfmt
continue
shell $gtm_tst/$tst/u_inref/jnl_extract_memfd_note-ydb1433.csh exited
kill
quit
CAT_EOF
# The output of gdb has the output of MUPIP, which is not compared, and lines of gdb that change from run to run, so it
# goes to a .outx file and not a .out file (the framework scans .out files for errors).
gdb -batch -x gdb1.cmd --args $MUPIP journal -recover -forward -extract=ext1.mjf -parallel=3 "*" >& gdb1.outx
cat workers.out exited.out
echo '# Run [mupip rundown -region "*"]'
# MUPIP RUNDOWN reports on the database files of the killed MUPIP, which can include warnings, and the check below
# is what this subtest tests, so the output goes to a .outx file and not a .out file.
$MUPIP rundown -region "*" >& rundown1.outx
echo '# Check that no segment created by MUPIP or by a worker is left'
# /proc/sysvipc/shm has the id of each segment in column 2 and the pid of the creator in column 5
set pids = `cat mupip.pid workers.txt`
@ left = 0
foreach pid ($pids)
	foreach id (`$tst_awk -v p=$pid '$5 == p {print $2}' /proc/sysvipc/shm`)
		@ left++
		echo "GTM_TEST_DEBUGINFO : segment $id created by pid $pid is left" >>& debuginfo.txt
		$tst_awk -v id=$id '$2 == id' /proc/sysvipc/shm >>& debuginfo.txt
		ipcrm -m $id
	end
end
if (0 == $left) then
	echo "Segments of the killed MUPIP and its workers left after MUPIP RUNDOWN : PASS"
else
	echo "Segments of the killed MUPIP and its workers left after MUPIP RUNDOWN : FAIL [$left]"
endif
echo

echo '# Stage 2 : Run [mupip journal -recover -forward -extract=ext2.mjf -parallel=3 "*"] under gdb, and make the'
echo '# ftruncate() of the first worker on its memory file fail'
source $gtm_tst/com/leftover_ipc_cleanup_if_needed.csh $0
cp bak/*.dat .
rm -f mupip.pid worker.pid
# gdb notes the pid of MUPIP at its first instruction, then follows the first worker (the first child that MUPIP forks)
# and lets MUPIP run on. The breakpoint on ftruncate()
# stops only in a child of MUPIP, and only when the first argument (the file descriptor, read from the register of
# the first argument as ftruncate() has no debug information) is the memory file of the worker. gdb then makes that
# ftruncate() return -1 (failure) without running it, and lets the worker run on.
cat > gdb2.cmd << 'CAT_EOF'
set breakpoint pending on
set confirm off
set pagination off
set follow-fork-mode child
set detach-on-fork on
handle SIGALRM SIGUSR1 SIGCHLD SIGTERM nostop noprint pass
python
import os
class MemfdTruncate(gdb.Breakpoint):
	def stop(self):
		pid = gdb.selected_inferior().pid
		reg = "$x0" if "aarch64" in gdb.selected_frame().architecture().name() else "$rdi"
		try:
			target = os.readlink("/proc/%d/fd/%d" % (pid, int(gdb.parse_and_eval(reg))))
		except OSError:
			return False
		if not target.startswith("/memfd:ydb_mur_jnlext"):
			return False
		ppid = open("/proc/%d/stat" % pid).read().rsplit(")", 1)[1].split()[1]
		if "mupip" != open("/proc/%s/comm" % ppid).read().strip():
			return False
		open("worker.pid", "w").write(str(pid) + "\n")
		return True
MemfdTruncate("ftruncate")
end
starti
python open("mupip.pid", "w").write(str(gdb.selected_inferior().pid) + "\n")
continue
delete
return (int)-1
continue
quit
'CAT_EOF'
# The output of gdb has the expected SYSCALL error of MUPIP, which the framework would report if it were in a .out
# file
gdb -batch -x gdb2.cmd --args $MUPIP journal -recover -forward -extract=ext2.mjf -parallel=3 "*" >& gdb2.outx
# gdb follows only the worker, so wait for MUPIP (and so its other workers) to exit too, before the database files are
# restored below
$gtm_tst/com/wait_for_proc_to_die.csh `cat mupip.pid` 300
if (-e worker.pid) then
	echo "gdb stopped a worker at the ftruncate() on its memory file : PASS"
else
	echo "gdb stopped a worker at the ftruncate() on its memory file : FAIL"
endif
$grep -q "YDB-E-SYSCALL, Error received from system call ftruncate().*mur_forward.c" gdb2.outx
if (0 == $status) then
	echo "MUPIP reports the failed ftruncate() of the worker (SYSCALL from mur_forward.c) : PASS"
else
	echo "MUPIP reports the failed ftruncate() of the worker (SYSCALL from mur_forward.c) : FAIL"
endif
echo

echo '# Restore the saved database files again and run the recovery to the end, so the database is in a good state'
source $gtm_tst/com/leftover_ipc_cleanup_if_needed.csh $0
cp bak/*.dat .
$MUPIP journal -recover -forward -parallel=3 "*" >& recover.out
$grep -E "JNLSUCCESS|-[EF]-" recover.out | $grep -v MUJNLSTAT
$gtm_dist/mumps -run check^ydb1433

$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
