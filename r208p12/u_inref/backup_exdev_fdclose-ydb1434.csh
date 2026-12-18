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
echo '# [YDB#1434] A MUPIP BACKUP to a directory on another file system closes the files of its first copy  #'
echo '# attempt before removing the temporary directory of that attempt                                     #'
echo "#----------------------------------------------------------------------------------------------------#"
echo
echo '# MUPIP BACKUP first copies the database file with copy_file_range() into a temporary directory in the backup'
echo '# directory. When the backup directory is on another file system, copy_file_range() fails with EXDEV, and MUPIP'
echo '# removes the temporary directory with "rm -r" and retries the copy with cp. MUPIP used to leave the database file'
echo '# and the temporary file of the first attempt open, at the rm and until MUPIP exits. On NFS, the rm of a file that'
echo '# is still open leaves a .nfsXXXX file, so the rm failed with "Directory not empty" and the temporary directory'
echo '# was left in the backup directory. This subtest does not need NFS, as the subtest checks under gdb, at the fork()'
echo '# of that rm, which files MUPIP still has open.'
echo

# The backup directory goes in /dev/shm (tmpfs), which is a different file system from the subtest directory unless
# the subtest directory is in /dev/shm too.
set bakdir = `mktemp -d /dev/shm/backup_exdev_XXXXXX`
if (`stat -c %d .` == `stat -c %d $bakdir`) then
	echo "# The subtest directory and $bakdir are on the same file system, so the copy cannot get EXDEV : FAIL"
endif

$gtm_tst/com/dbcreate.csh mumps 1 >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
$gtm_dist/mumps -run %XCMD 'for i=1:1:1000 set ^x(i)=$justify(i,200)'

echo '# Run [mupip backup DEFAULT <a directory in /dev/shm>] under gdb, and stop MUPIP at the fork() of the "rm -r" of'
echo '# the temporary directory of the first copy attempt'
# The breakpoint is in fork() of libc, as a function of YottaDB can be inlined in a Release build, and then gdb cannot
# stop at the function. The temporary directory of the first attempt exists in the backup directory only until its
# "rm -r", and nothing else forks in that time, so the first fork() while a *.tmp directory exists is the fork() of
# that "rm -r". The earlier fork() of the encryption setup (gpgconf) is not stopped. At the stop, gdb lists the open
# files of MUPIP from /proc/<pid>/fd.
setenv bakdir $bakdir
cat > gdb.cmd << 'CAT_EOF'
set breakpoint pending on
set confirm off
set pagination off
handle SIGALRM SIGUSR1 SIGCHLD nostop noprint pass
python
import glob, os
class RmFork(gdb.Breakpoint):
	done = False
	def stop(self):
		if self.done or not glob.glob(os.environ["bakdir"] + "/*.tmp"):
			return False
		d = "/proc/%d/fd" % gdb.selected_inferior().pid
		files = "".join(os.readlink(d + "/" + f) + "\n" for f in os.listdir(d))
		open("openfiles.txt", "w").write(files)
		self.done = True
		return False
RmFork("fork")
end
run
quit
'CAT_EOF'
# The output of gdb has the output of MUPIP, and lines of gdb that change from run to run, so it goes to a .outx file
gdb -batch -x gdb.cmd --args $MUPIP backup DEFAULT $bakdir >& gdb.outx
$grep -q "YDB-I-BKUPRETRY" gdb.outx
if (0 == $status) then
	echo "The first copy attempt failed (EXDEV) and MUPIP retried the copy : PASS"
else
	echo "The first copy attempt failed (EXDEV) and MUPIP retried the copy : FAIL"
endif
$grep -q "YDB-I-BACKUPSUCCESS" gdb.outx
if (0 == $status) then
	echo "The backup completed : PASS"
else
	echo "The backup completed : FAIL"
endif

echo '# Check the open files of MUPIP at the fork() of the rm of the temporary directory of the first attempt'
if (! -e openfiles.txt) then
	echo "gdb listed the open files of MUPIP at the fork() of the rm : FAIL"
else
	set dbfile = `realpath mumps.dat`
	# The database file is open once for the region. The first attempt opened the database file again, and the
	# temporary file in its temporary directory.
	@ dbopens = `$grep -c "^$dbfile"'$' openfiles.txt`
	@ tmpopens = `$grep -c '\.tmp/mumps\.dat' openfiles.txt`
	if (1 == $dbopens) then
		echo "The database file is open only for the region : PASS"
	else
		echo "The database file is open only for the region : FAIL [open $dbopens times]"
	endif
	if (0 == $tmpopens) then
		echo "No file of the temporary directory of the first attempt is open : PASS"
	else
		echo "No file of the temporary directory of the first attempt is open : FAIL [$tmpopens open]"
	endif
endif
echo '# Check that MUPIP left no temporary directory in the backup directory'
ls -d $bakdir/*.tmp >& /dev/null
if ($status) then
	echo "No temporary directory left : PASS"
else
	echo "No temporary directory left : FAIL"
	ls -la $bakdir >>& debuginfo.txt
endif
rm -rf $bakdir

$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
