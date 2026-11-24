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
cat << CAT_EOF | sed 's/^/# /;'
********************************************************************************************
GTM-10541 - Test the following release note
********************************************************************************************

Release note (from http://tinco.pair.com/bhaskar/gtm/doc/articles/GTM_V7.1-004_Release_Notes.html#GTM-DE1959410541)

GT.M appropriately manages the journal pool resource control (ftok semaphore IPC) after tracked events lose accuracy for example after simultaneous access of a journal pool by more than more than 32Ki processes. Previously, such a situation could cause inappropriate EINVAL errors when subsequently accessing the journal pool. This was only seen in development environments and was never reported by a customer. (GTM-10541)

CAT_EOF
echo

echo '# The ftok semaphore of the replication instance file has a counter of the processes that use the journal pool. The'
echo '# counter can hold 32767. A debug build adds gtm_db_counter_sem_incr (and not 1) to the counter for each process, so'
echo '# with a value of 16384 the counter overflows at the second process and the journal pool is marked as "ftok counter'
echo '# halted". After that, a count of 0 no longer means that no process uses the journal pool.'
echo '# Before V7.1-004, a MUPIP JOURNAL -ROLLBACK -ONLINE that found the counter at 0 when done removed the ftok semaphore'
echo '# even though a Source Server or Receiver Server was still running. A Source Server or Receiver Server that then'
echo '# shut down on its own (for example because of a MUPIP STOP) got an EINVAL error on the removed semaphore.'
echo '# This subtest does the following for a Source Server (steps 1 to 3) and then for a Receiver Server (steps 4 to 6)'
echo '#   1. starts the server with gtm_db_counter_sem_incr set to 16384 and checks that the ftok counter is halted,'
echo '#   2. runs an online rollback and checks that the ftok semaphore of the instance file still exists, and'
echo '#   3. stops the server with a MUPIP STOP and checks that the log of the server has no error other than the'
echo '#      FORCEDHALT of the MUPIP STOP.'
echo

# This subtest needs the counter to overflow at the second process, so set the increment and do not leave the choice
# (none, 4096, 8192 or 16384) to the test framework. A halted counter needs QDBRUNDOWN.
setenv gtm_db_counter_sem_incr 16384
setenv gtm_test_qdbrundown 1
setenv gtm_test_qdbrundown_parms "-qdbrundown"
# An online rollback needs before-image journaling, which needs the BG access method
source $gtm_tst/com/gtm_test_setbgaccess.csh
setenv gtm_test_jnl NON_SETJNL
setenv gtm_test_spanreg 0
setenv gtm_repl_instance mumps.repl

echo '# Create database'
$gtm_tst/com/dbcreate.csh mumps >& dbcreate.out
if ($status) then
	echo "TEST-E-DBCREATE, dbcreate.csh failed. Output of dbcreate.out follows"
	cat dbcreate.out
endif
echo '# Turn on before-image journaling, replication and QDBRUNDOWN, and create the replication instance file'
$MUPIP set -journal=enable,on,before -replication=on -reg "*" >& replon.out
if ($status) then
	echo "TEST-E-REPLON, MUPIP SET -JOURNAL -REPLICATION failed. Output of replon.out follows"
	cat replon.out
endif
$MUPIP set -qdbrundown -reg "*" >& qdbrundown.out
if ($status) then
	echo "TEST-E-QDBRUNDOWN, MUPIP SET -QDBRUNDOWN failed. Output of qdbrundown.out follows"
	cat qdbrundown.out
endif
$MUPIP replicate -instance_create -name=INSTA -qdbrundown >& instcreate.out
if ($status) then
	echo "TEST-E-INSTCREATE, MUPIP REPLICATE -INSTANCE_CREATE failed. Output of instcreate.out follows"
	cat instcreate.out
endif
echo

echo '# Step 1 : Start an active Source Server (no Receiver Server is needed)'
source $gtm_tst/com/portno_acquire.csh >& portno.out
# The log file has a .logx extension as the log is expected to have a FORCEDHALT error (from the MUPIP STOP below)
$MUPIP replicate -source -start -secondary=${HOST}:$portno -instsecondary=INSTB -log=src.logx -buffsize=1048576 >& srcstart.out
if ($status) then
	echo "TEST-E-SRCSTART, MUPIP REPLICATE -SOURCE -START failed. Output of srcstart.out follows"
	cat srcstart.out
endif
$MUPIP replicate -source -checkhealth >& checkhealth.out
set srcpid = `$tst_awk '/Source server is alive/ {print $2; exit}' checkhealth.out`
echo "GTM_TEST_DEBUGINFO : Source Server pid is [$srcpid]" >& debuginfo.txt
echo '# Check that the journal pool has the ftok counter halted'
$MUPIP replicate -source -jnlpool -show >& jnlpoolshow.out
set halted = `$tst_awk 'tolower($0) ~ /ftok counter halted/ {print $NF; exit}' jnlpoolshow.out`
if ("TRUE" == "$halted") then
	echo "Ftok counter is halted : PASS"
else
	echo "Ftok counter is halted : FAIL [$halted] (see jnlpoolshow.out)"
endif
echo '# Do 10 updates'
$gtm_dist/mumps -run %XCMD 'for i=1:1:10 set ^a(i)=i'
echo

echo '# Step 2 : Run [mupip journal -rollback -backward -online "*"]'
$MUPIP journal -rollback -backward -online "*" >& orlbk.out
if ($status) then
	echo "Online rollback succeeded : FAIL (see orlbk.out)"
else
	echo "Online rollback succeeded : PASS"
endif
echo '# Check that the ftok semaphore of the replication instance file still exists'
# The 3rd [0x...] field of the instance file line of MUPIP FTOK -JNLPOOL is the ftok key of the instance file
$MUPIP ftok -jnlpool mumps.repl >& ftok.out
set ftokkey = `$tst_awk '/mumps.repl ::/ {n = 0; for (i = 1; i <= NF; i++) if ($i ~ /^\[0x/) {n++; if (3 == n) {gsub(/[][]/, "", $i); print $i}}}' ftok.out`
$gtm_tst/com/ipcs -s >& ipcs_after_orlbk.out
set ftoksemid = `$tst_awk -v key=$ftokkey '("s" == $1) && ($3 == key) {print $2}' ipcs_after_orlbk.out`
echo "GTM_TEST_DEBUGINFO : ftok key is [$ftokkey] and ftok semid after the online rollback is [$ftoksemid]" >>& debuginfo.txt
if ("" != "$ftoksemid") then
	echo "Ftok semaphore of the instance file exists after the online rollback : PASS"
else
	echo "Ftok semaphore of the instance file exists after the online rollback : FAIL (see ftok.out and ipcs_after_orlbk.out)"
endif
echo

echo '# Step 3 : Stop the Source Server with a MUPIP STOP and wait for the Source Server to terminate'
$MUPIP stop $srcpid >& mupipstop.out
$gtm_tst/com/wait_for_proc_to_die.csh $srcpid 300
echo '# Show the errors in the Source Server log. Expect only the FORCEDHALT of the MUPIP STOP.'
echo '# Before V7.1-004, there was also an assert failure (EINVAL != save_errno).'
$grep -E -- '-[EF]-|EINVAL' src.logx | sed 's/^.* 20[0-9][0-9] : //'
echo

# In case of a failure above, the journal pool is still there. Run the journal pool down so that the subtest leaves no ipcs behind.
$MUPIP rundown -reg "*" >& rundown.outx

# The Receiver Server uses the same ftok semaphore of the instance file as the Source Server, and locks it by the id it
# got at startup when it shuts down, the same as the Source Server. No primary is needed: the Receiver Server only
# listens. The second instance is in the rcv subdirectory.
mkdir rcv
cd rcv
echo '# Step 4 : In the rcv subdirectory, create a database and a replication instance file INSTB the same way, and start'
echo '#          a passive Source Server and a Receiver Server'
$gtm_tst/com/dbcreate.csh mumps >& dbcreate.out
if ($status) then
	echo "TEST-E-DBCREATE, dbcreate.csh failed in rcv. Output of rcv/dbcreate.out follows"
	cat dbcreate.out
endif
$MUPIP set -journal=enable,on,before -replication=on -reg "*" >& replon.out
if ($status) then
	echo "TEST-E-REPLON, MUPIP SET -JOURNAL -REPLICATION failed in rcv. Output of rcv/replon.out follows"
	cat replon.out
endif
$MUPIP set -qdbrundown -reg "*" >& qdbrundown.out
if ($status) then
	echo "TEST-E-QDBRUNDOWN, MUPIP SET -QDBRUNDOWN failed in rcv. Output of rcv/qdbrundown.out follows"
	cat qdbrundown.out
endif
$MUPIP replicate -instance_create -name=INSTB -qdbrundown >& instcreate.out
if ($status) then
	echo "TEST-E-INSTCREATE, MUPIP REPLICATE -INSTANCE_CREATE failed in rcv. Output of rcv/instcreate.out follows"
	cat instcreate.out
endif
$MUPIP replicate -source -start -passive -instsecondary=INSTA -log=passive.log -buffsize=1048576 >& passivestart.out
if ($status) then
	echo "TEST-E-PASSIVESTART, MUPIP REPLICATE -SOURCE -START -PASSIVE failed in rcv. Output of rcv/passivestart.out follows"
	cat passivestart.out
endif
# The log file has a .logx extension as the log is expected to have a FORCEDHALT error (from the MUPIP STOP below)
$MUPIP replicate -receiver -start -listenport=$portno -log=rcv.logx -buffsize=1048576 >& rcvstart.out
if ($status) then
	echo "TEST-E-RCVSTART, MUPIP REPLICATE -RECEIVER -START failed in rcv. Output of rcv/rcvstart.out follows"
	cat rcvstart.out
endif
$MUPIP replicate -receiver -checkhealth >& rcvcheckhealth.out
set rcvpid = `$tst_awk '/Receiver server is alive/ {print $2; exit}' rcvcheckhealth.out`
echo "GTM_TEST_DEBUGINFO : Receiver Server pid is [$rcvpid]" >>& ../debuginfo.txt
echo '# Check that the journal pool has the ftok counter halted'
$MUPIP replicate -source -jnlpool -show >& jnlpoolshow.out
set halted = `$tst_awk 'tolower($0) ~ /ftok counter halted/ {print $NF; exit}' jnlpoolshow.out`
if ("TRUE" == "$halted") then
	echo "Ftok counter is halted : PASS"
else
	echo "Ftok counter is halted : FAIL [$halted] (see rcv/jnlpoolshow.out)"
endif
echo

echo '# Step 5 : Run [mupip journal -rollback -backward -online "*"]'
$MUPIP journal -rollback -backward -online "*" >& orlbk.out
if ($status) then
	echo "Online rollback succeeded : FAIL (see rcv/orlbk.out)"
else
	echo "Online rollback succeeded : PASS"
endif
echo '# Check that the ftok semaphore of the replication instance file still exists'
$MUPIP ftok -jnlpool mumps.repl >& ftok.out
set ftokkey = `$tst_awk '/mumps.repl ::/ {n = 0; for (i = 1; i <= NF; i++) if ($i ~ /^\[0x/) {n++; if (3 == n) {gsub(/[][]/, "", $i); print $i}}}' ftok.out`
$gtm_tst/com/ipcs -s >& ipcs_after_orlbk.out
set ftoksemid = `$tst_awk -v key=$ftokkey '("s" == $1) && ($3 == key) {print $2}' ipcs_after_orlbk.out`
echo "GTM_TEST_DEBUGINFO : rcv ftok key is [$ftokkey] and ftok semid after the online rollback is [$ftoksemid]" >>& ../debuginfo.txt
if ("" != "$ftoksemid") then
	echo "Ftok semaphore of the instance file exists after the online rollback : PASS"
else
	echo "Ftok semaphore of the instance file exists after the online rollback : FAIL (see rcv/ftok.out and rcv/ipcs_after_orlbk.out)"
endif
echo

echo '# Step 6 : Stop the Receiver Server with a MUPIP STOP and wait for the Receiver Server to terminate'
$MUPIP stop $rcvpid >& mupipstop.out
$gtm_tst/com/wait_for_proc_to_die.csh $rcvpid 300
echo '# Show the errors in the Receiver Server log. Expect only the FORCEDHALT of the MUPIP STOP.'
echo '# Before V7.1-004, there was also an assert failure (EINVAL != save_errno).'
$grep -E -- '-[EF]-|EINVAL' rcv.logx | sed 's/^.* 20[0-9][0-9] : //'
echo

# Shut down the update process (if the MUPIP STOP left it) and the passive Source Server, and run the journal pool and
# the receive pool down so that the subtest leaves no ipcs behind
$MUPIP replicate -receiver -shutdown -timeout=0 >& rcvshut.outx
$MUPIP replicate -source -shutdown -timeout=0 >& passiveshut.outx
$MUPIP rundown -reg "*" >& rundown.outx
echo '# Check database integrity in rcv'
$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "TEST-E-DBCHECK, dbcheck.csh failed in rcv. Output of rcv/dbcheck.out follows"
	cat dbcheck.out
endif
cd ..
$gtm_tst/com/portno_release.csh
echo '# Check database integrity'
$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "TEST-E-DBCHECK, dbcheck.csh failed. Output of dbcheck.out follows"
	cat dbcheck.out
endif
