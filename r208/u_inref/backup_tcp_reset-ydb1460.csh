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

echo "#---------------------------------------------------------------------------------------------------------#"
echo '# [YDB#1460] MUPIP BACKUP to a TCP destination completes when MUPIP RESTORE has received the whole backup #'
echo "#---------------------------------------------------------------------------------------------------------#"
echo
echo '# At the end of a TCP backup, MUPIP BACKUP sends an end marker and then zeros up to the next 512-byte'
echo '# boundary, and closes the connection. MUPIP RESTORE used to exit as soon as MUPIP RESTORE had read the end'
echo '# marker, without reading the zeros. Closing a TCP socket with unread data resets the connection, so if part'
echo '# of the zeros had arrived and MUPIP BACKUP then sent the rest in a second send(), that send() failed with'
echo '# ECONNRESET and MUPIP BACKUP reported MUNOFINISH, although MUPIP RESTORE had received the whole backup. This'
echo '# subtest runs MUPIP BACKUP under gdb, which cuts the send() of the zeros to 1 byte, so that MUPIP BACKUP'
echo '# sends the rest in a retry, and holds that retry for 3 seconds, long enough for MUPIP RESTORE to exit if'
echo '# MUPIP RESTORE does not wait for the end of the connection.'
echo

# The restore target is created below with a separate global directory, outside dbcreate.csh, so keep to one
# unencrypted region in the current database format.
setenv test_encryption NON_ENCRYPT
setenv gtm_test_spanreg 0
setenv gtm_test_use_V6_DBs 0
$gtm_tst/com/dbcreate.csh mumps 1 >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
$gtm_dist/mumps -run %XCMD 'for i=1:1:20000 set ^x(i)=$justify(i,200)'

echo '# Create the database restore.dat, with the global directory restore.gld, for MUPIP RESTORE to restore into'
setenv gtmgbldir restore.gld
$GDE change -segment DEFAULT -file_name=restore.dat >& gde_restore.out
$MUPIP create >& create_restore.out
setenv gtmgbldir mumps.gld

source $gtm_tst/com/portno_acquire.csh >>& portno.out

echo '# Start [mupip restore -nettimeout=120 restore.dat "tcp://<host>:<port>"] in the background'
(env gtmgbldir=restore.gld $MUPIP restore -nettimeout=120 restore.dat "tcp://${tst_org_host}:$portno" >& restore.outx & ; echo $! >& restore_pid.out) >& restore_bg.out
set restorepid = `cat restore_pid.out`

echo '# Run [mupip backup -online -incremental -transaction=1 -nettimeout=60 DEFAULT "tcp://<host>:<port>"] under gdb'
# The breakpoint is in send() of libc, as tcp_write() of YottaDB can be inlined in a Release build. The send() of the
# zeros is the one after the send() of the MAP_MSG marker ("END OF MASTER MAP") and the send() of the 4-byte end
# marker. In an ASAN build, send() of libasan calls send() of libc, so the breakpoint stops only in libc.
# The breakpoint is in Python, not in gdb commands, because the breakpoint needs a state machine across calls, a compare
# of the buffer with "END OF MASTER MAP", a check of the shared library of the stop, and registers that depend on the
# architecture. The gdb helpers for the compare and for the caller check ($_memeq, $_caller_is) are themselves written in
# Python. A stop() that returns False also lets MUPIP BACKUP run on without gdb printing each stop.
cat > gdb.cmd << 'CAT_EOF'
set breakpoint pending on
set confirm off
set pagination off
handle SIGALRM SIGUSR1 SIGCHLD SIGPIPE nostop noprint pass
python
import gdb, time
class SplitPadding(gdb.Breakpoint):
	state = 0
	def stop(self):
		frame = gdb.selected_frame()
		if "asan" in (gdb.solib_name(frame.pc()) or ""):
			return False
		buf, nbytes = ("$x1", "$x2") if "aarch64" in frame.architecture().name() else ("$rsi", "$rdx")
		n = int(gdb.parse_and_eval(nbytes))
		if 0 == self.state:
			addr = int(gdb.parse_and_eval(buf))
			if (18 == n) and (b"END OF MASTER MAP" == bytes(gdb.selected_inferior().read_memory(addr, 17))):
				self.state = 1
		elif 1 == self.state:
			self.state = 2 if (4 == n) else 9
		elif 2 == self.state:
			open("split.log", "a").write("send() of the zeros cut to 1 byte\n")
			gdb.execute("set var %s = 1" % nbytes)
			self.state = 3
		elif 3 == self.state:
			open("split.log", "a").write("send() of the rest of the zeros held for 3 seconds\n")
			time.sleep(3)
			self.state = 4
		return False
SplitPadding("send")
end
run
quit
'CAT_EOF'
# The output of gdb has the output of MUPIP BACKUP, and lines of gdb that change from run to run, so that output goes
# to a .outx file
gdb -batch -x gdb.cmd --args $MUPIP backup -online -incremental -transaction=1 -nettimeout=60 DEFAULT "tcp://${tst_org_host}:$portno" >& gdb.outx
$gtm_tst/com/wait_for_proc_to_die.csh $restorepid 120
$gtm_tst/com/portno_release.csh

echo '# Check that gdb cut the send() of the zeros, and held the retry'
if (2 == `cat split.log |& $grep -c "send() of"`) then
	echo "gdb cut the send() of the zeros to 1 byte and held the retry for 3 seconds : PASS"
else
	echo "gdb cut the send() of the zeros to 1 byte and held the retry for 3 seconds : FAIL"
endif

echo '# Check MUPIP RESTORE'
$grep -q "YDB-I-RESTORESUCCESS" restore.outx
if (0 == $status) then
	echo "MUPIP RESTORE completed : PASS"
else
	echo "MUPIP RESTORE completed : FAIL"
endif

echo '# Check MUPIP BACKUP'
echo '# Before the fix : %SYSTEM-E-ENO104, Connection reset by peer, then %YDB-E-MUNOFINISH'
$grep -q "YDB-I-BACKUPSUCCESS" gdb.outx
if (0 == $status) then
	echo "MUPIP BACKUP completed : PASS"
else
	echo "MUPIP BACKUP completed : FAIL"
endif
$grep -E "YDB-E-|SYSTEM-E-" gdb.outx

echo '# Check that restore.dat has the data of mumps.dat'
setenv gtmgbldir restore.gld
$gtm_dist/mumps -run %XCMD 'set n=0,i="" for  set i=$order(^x(i)) quit:i=""  set n=n+($get(^x(i))=$justify(i,200))  write:i=20000 "Nodes of ^x restored : ",$select(20000=n:"PASS",1:"FAIL ["_n_"]"),!'
setenv gtmgbldir mumps.gld

$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
