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

echo "#---------------------------------------------------------------------------------------------------------------------#"
echo '# [YDB#1462] Test ONLINE ROLLBACK removes the Receive Pool semaphore set that the rollback created when a process     #'
echo '# that defines custom errors starts while the rollback runs                                                           #'
echo '# On an instance with a Journal Pool and no Receive Pool, ONLINE ROLLBACK creates a Receive Pool semaphore set and    #'
echo '# holds the access control semaphores of both pools. A process that defines custom errors calls jnlpool_init() before #'
echo '# opening the database, so the process holds the ftok semaphore of the replication instance file while the process    #'
echo '# waits for the Journal Pool access control semaphore. White box case 426 (WBTEST_ORLBK_FTOK_HELD_BY_OTHER) makes the #'
echo '# rollback wait until another process holds that ftok semaphore before the rollback tries to get the ftok semaphore   #'
echo '# at the end. Before the fix, the rollback then only released the Receive Pool semaphores, so the Receive Pool        #'
echo '# semaphore set stayed in the system, and MUPIP REPLICATE -SOURCE -SHUTDOWN logged "Receive pool semaphore IDs were   #'
echo '# not removed". With the fix, the rollback waits for the ftok semaphore after releasing the access control semaphores #'
echo '# and removes the semaphore set.                                                                                      #'
echo "#---------------------------------------------------------------------------------------------------------------------#"
echo

# One region and no statistics database. The custom errors file makes jnlpool_init() run before the database is opened,
# and the test framework must not turn on a random fake ENOSPC (which would freeze the instance and hold the rollback).
# The instance file is created without -qdbrundown. No encryption, as Stage 6 creates the database of INSTB in the instb
# directory, which has no encryption configuration file. The subtest loses nothing without encryption, as what it tests
# (ONLINE ROLLBACK releasing the Journal Pool, Receive Pool and instance file semaphores) does not depend on encryption.
setenv gtm_test_spanreg 0
setenv gtm_test_jnl NON_SETJNL
unsetenv gtm_statshare ydb_statshare
unsetenv gtm_db_counter_sem_incr
setenv gtm_test_fake_enospc 0
unsetenv ydb_custom_errors
setenv gtm_custom_errors $gtm_tools/custom_errors_sample.txt
setenv gtm_repl_instance mumps.repl
setenv test_encryption NON_ENCRYPT
echo "setenv gtm_test_spanreg 0"				>> settings.csh
echo "setenv gtm_test_jnl NON_SETJNL"				>> settings.csh
echo "unsetenv gtm_statshare ydb_statshare"			>> settings.csh
echo "unsetenv gtm_db_counter_sem_incr"				>> settings.csh
echo "setenv gtm_test_fake_enospc 0"				>> settings.csh
echo "unsetenv ydb_custom_errors"				>> settings.csh
echo "setenv gtm_custom_errors $gtm_custom_errors"		>> settings.csh
echo "setenv gtm_repl_instance mumps.repl"			>> settings.csh
echo "setenv test_encryption NON_ENCRYPT"			>> settings.csh
# ONLINE ROLLBACK needs before-image journaling and so the BG access method
source $gtm_tst/com/gtm_test_setbeforeimage.csh
$gtm_tst/com/dbcreate.csh mumps >&! dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
source $gtm_tst/com/portno_acquire.csh >>& portno.out

echo '# Stage 1 : make this instance an originating instance with an active source server and 10 updates (no receiver'
echo '#   server runs, so the source server keeps trying to connect)'
echo '# Command : $MUPIP replicate -instance_create -name=INSTA'
$MUPIP replicate -instance_create -name=INSTA >&! instcreate.out
set stat1 = $status
echo '# Command : $MUPIP set -journal=enable,on,before -replication=on -region DEFAULT'
$MUPIP set -journal=enable,on,before -replication=on -region DEFAULT >&! setrepl.out
set stat2 = $status
echo '# Command : $MUPIP replicate -source -start -secondary=<host>:<port> -instsecondary=INSTB -buffsize=1048576 -log=src.log'
$MUPIP replicate -source -start -secondary="$tst_org_host":$portno -instsecondary=INSTB -buffsize=1048576 -log=src.log \
	>&! srcstart.out
set stat3 = $status
echo '# Command : $gtm_dist/mumps -run %XCMD '"'"'for i=1:1:10 set ^x(i)=i'"'"
echo '# Before the fix : the same result'
$gtm_dist/mumps -run %XCMD 'for i=1:1:10 set ^x(i)=i' >&! upd1.out
set stat4 = $status
if ((0 == $stat1) && (0 == $stat2) && (0 == $stat3) && (0 == $stat4)) then
	echo "PASS : the instance was created, replication is on, the source server started and the updates committed"
else
	echo "FAIL : the setup failed - see instcreate.out, setrepl.out, srcstart.out and upd1.out"
	cat instcreate.out setrepl.out srcstart.out upd1.out
endif
echo

echo '# Stage 2 : start ONLINE ROLLBACK with white box case 426, in the background'
echo '# Command : $MUPIP journal -rollback -backward -online "*"'
echo '# Before the fix : the same result'
(env gtm_white_box_test_case_enable=1 gtm_white_box_test_case_number=426 $MUPIP journal -rollback -backward -online "*" \
	>& orlbk.out & ; echo $! >&! orlbk.pid) >&! orlbk_bg.out
set orlbkpid = `cat orlbk.pid`
$gtm_tst/com/wait_for_log.csh -log orlbk.out -message "WBTEST_ORLBK_FTOK_HELD_BY_OTHER waiting" -duration 300
if (0 == $status) then
	echo "PASS : the rollback waits for another process to hold the ftok semaphore of the replication instance file"
else
	echo "FAIL : the rollback did not reach the white box wait - see orlbk.out"
endif
set rcvsem = `$MUPIP replicate -editinstance -show mumps.repl |& $tst_awk '/HDR Receive Pool Sem Id/ {print $6}'`
if ("INVALID" != "$rcvsem") then
	echo "PASS : the instance file header has the Receive Pool semaphore id that the rollback created"
else
	echo "FAIL : the instance file header has no Receive Pool semaphore id"
endif
echo

echo '# Stage 3 : start a process that defines custom errors, in the background. The process holds the ftok semaphore'
echo '#   while the process waits for the rollback, and the rollback then continues'
echo '# Command : $gtm_dist/mumps -run %XCMD '"'"'set ^y=1'"'"
echo '# Before the fix : the same result'
($gtm_dist/mumps -run %XCMD 'set ^y=1' >& upd2.out & ; echo $! >&! upd2.pid) >&! upd2_bg.out
set updpid = `cat upd2.pid`
$gtm_tst/com/wait_for_proc_to_die.csh $orlbkpid 300 >&! orlbk_wait.out
if (0 == $status) then
	echo "PASS : the rollback finished"
else
	echo "FAIL : the rollback did not finish - see orlbk.out"
endif
$grep -q "ORLBKCMPLT" orlbk.out
if (0 == $status) then
	echo "PASS : the rollback reported ORLBKCMPLT"
else
	echo "FAIL : the rollback did not report ORLBKCMPLT - see orlbk.out"
endif
$gtm_tst/com/wait_for_proc_to_die.csh $updpid 300 >&! upd2_wait.out
set ystat = `$gtm_dist/mumps -run %XCMD 'write $get(^y,"none")'`
if ((! -s upd2.out) && ("1" == "$ystat")) then
	echo "PASS : the process that defines custom errors committed its update"
else
	echo "FAIL : the process that defines custom errors did not commit its update (^y is $ystat) - see upd2.out"
endif
echo

echo '# Stage 4 : check the rollback removed the Receive Pool semaphore set'
echo '# Before the fix : the instance file header still had the Receive Pool semaphore id, and the semaphore set still'
echo '#                  existed'
echo '# With the fix   : the rollback removed the semaphore set and reset the id in the instance file header'
set ids = `$MUPIP replicate -editinstance -show mumps.repl |& $tst_awk '/HDR Receive Pool Sem Id/ {print $6}'`
if ("INVALID" == "$ids") then
	echo "PASS : the instance file header has no Receive Pool semaphore id"
else
	echo "FAIL : the instance file header has Receive Pool semaphore id [$ids], expected INVALID"
endif
$gtm_tst/com/ipcs -s | $tst_awk -v id=$rcvsem '$2 == id' >&! rcvsem_ipcs.out
if (! -s rcvsem_ipcs.out) then
	echo "PASS : the Receive Pool semaphore set no longer exists"
else
	echo "FAIL : the Receive Pool semaphore set still exists"
endif
echo

echo '# Stage 5 : check MUPIP REPLICATE -SOURCE -SHUTDOWN does not log "Receive pool semaphore IDs were not removed"'
echo '# Command : $MUPIP replicate -source -shutdown -timeout=0'
echo '# Before the fix : the source server shutdown logged that message after every ONLINE ROLLBACK on this instance, even'
echo '#                  when the rollback had removed the semaphore set'
echo '# With the fix   : the source server shutdown logs that message only for a Receive Pool that still exists'
$MUPIP replicate -source -shutdown -timeout=0 >&! srcstop.out
$grep -q "Receive pool semaphore IDs were not removed" srcstop.out
if (0 != $status) then
	echo "PASS : the source server shutdown did not log that message"
else
	echo "FAIL : the source server shutdown logged that message - see srcstop.out"
endif
# Remove a semaphore set that a build without the fix left behind, so that the test framework does not report the semaphore set
if (-s rcvsem_ipcs.out) then
	$gtm_tst/com/ipcrm -s $rcvsem >&! ipcrm.out
endif

echo

echo '# Stage 6 : ONLINE ROLLBACK keeps the Receive Pool semaphore set on an instance whose Receive Pool exists. A second'
echo '#   instance INSTB (in the instb directory) runs a passive source server and a receiver server, so INSTB has a'
echo '#   Receive Pool that the receiver server owns. Stages 2 and 3 then run again on INSTB, with a process that only'
echo '#   reads a global in place of the update, as INSTB is a secondary.'
echo '# Before the fix : the same result (the rollback did not remove any Receive Pool semaphore set)'
echo '# With the fix   : the rollback still does not wait for the ftok semaphore to remove the semaphore set, as the'
echo '#                  instance file header names a Receive Pool'
mkdir instb
cp mumps.gld instb
cd instb
echo '# Command : $MUPIP create'
$MUPIP create >&! create.out
set stat1 = $status
echo '# Command : $MUPIP replicate -instance_create -name=INSTB'
$MUPIP replicate -instance_create -name=INSTB >&! instcreate.out
set stat2 = $status
echo '# Command : $MUPIP set -journal=enable,on,before -replication=on -region DEFAULT'
$MUPIP set -journal=enable,on,before -replication=on -region DEFAULT >&! setrepl.out
set stat3 = $status
echo '# Command : $MUPIP replicate -source -start -passive -instsecondary=INSTA -buffsize=1048576 -log=passive.log'
$MUPIP replicate -source -start -passive -instsecondary=INSTA -buffsize=1048576 -log=passive.log >&! passivestart.out
set stat4 = $status
echo '# Command : $MUPIP replicate -receiver -start -listenport=<port> -buffsize=1048576 -log=rcvr.log'
$MUPIP replicate -receiver -start -listenport=$portno -buffsize=1048576 -log=rcvr.log >&! rcvrstart.out
set stat5 = $status
if ((0 == $stat1) && (0 == $stat2) && (0 == $stat3) && (0 == $stat4) && (0 == $stat5) && (-e mumps.dat)) then
	echo "PASS : INSTB was created in the instb directory, and the passive source server and the receiver server started"
else
	echo "FAIL : the INSTB setup failed - see create.out, instcreate.out, setrepl.out, passivestart.out and rcvrstart.out"
	cat create.out instcreate.out setrepl.out passivestart.out rcvrstart.out
endif
set ids6 = (`$MUPIP replicate -editinstance -show mumps.repl |& $tst_awk '/HDR Receive Pool (Sem|Shm) Id/ {print $6}'`)
if (("INVALID" != "$ids6[1]") && ("INVALID" != "$ids6[2]")) then
	echo "PASS : the instance file header of INSTB names a Receive Pool semaphore set and a Receive Pool"
else
	echo "FAIL : the instance file header of INSTB has Receive Pool ids [$ids6], expected valid ids"
endif
echo '# Command : $MUPIP journal -rollback -backward -online "*"'
(env gtm_white_box_test_case_enable=1 gtm_white_box_test_case_number=426 $MUPIP journal -rollback -backward -online "*" \
	>& orlbk.out & ; echo $! >&! orlbk.pid) >&! orlbk_bg.out
set orlbkpid = `cat orlbk.pid`
$gtm_tst/com/wait_for_log.csh -log orlbk.out -message "WBTEST_ORLBK_FTOK_HELD_BY_OTHER waiting" -duration 300
if (0 == $status) then
	echo "PASS : the rollback waits for another process to hold the ftok semaphore of the replication instance file"
else
	echo "FAIL : the rollback did not reach the white box wait - see instb/orlbk.out"
endif
echo '# Command : $gtm_dist/mumps -run %XCMD '"'"'write $get(^x(1),"none"),!'"'"
($gtm_dist/mumps -run %XCMD 'write $get(^x(1),"none"),!' >& read.out & ; echo $! >&! read.pid) >&! read_bg.out
set readpid = `cat read.pid`
$gtm_tst/com/wait_for_proc_to_die.csh $orlbkpid 300 >&! orlbk_wait.out
if (0 == $status) then
	echo "PASS : the rollback finished"
else
	echo "FAIL : the rollback did not finish - see instb/orlbk.out"
endif
$grep -q "ORLBKCMPLT" orlbk.out
if (0 == $status) then
	echo "PASS : the rollback reported ORLBKCMPLT"
else
	echo "FAIL : the rollback did not report ORLBKCMPLT - see instb/orlbk.out"
endif
$gtm_tst/com/wait_for_proc_to_die.csh $readpid 300 >&! read_wait.out
if ("none" == "`cat read.out`") then
	echo "PASS : the process that defines custom errors read the global"
else
	echo "FAIL : the process that defines custom errors did not read the global - see instb/read.out"
endif
set ids = (`$MUPIP replicate -editinstance -show mumps.repl |& $tst_awk '/HDR Receive Pool (Sem|Shm) Id/ {print $6}'`)
if (("$ids[1]" == "$ids6[1]") && ("$ids[2]" == "$ids6[2]")) then
	echo "PASS : the instance file header of INSTB still names the Receive Pool semaphore set and the Receive Pool"
else
	echo "FAIL : the instance file header of INSTB has Receive Pool ids [$ids], expected [$ids6]"
endif
$gtm_tst/com/ipcs -s | $tst_awk -v id=$ids6[1] '$2 == id' >&! rcvsem_ipcs.out
if (-s rcvsem_ipcs.out) then
	echo "PASS : the Receive Pool semaphore set still exists"
else
	echo "FAIL : the Receive Pool semaphore set no longer exists"
endif
echo '# Command : $MUPIP replicate -receiver -checkhealth'
$MUPIP replicate -receiver -checkhealth >&! rcvrhealth.out
if (0 == $status) then
	echo "PASS : the receiver server is alive"
else
	echo "FAIL : the receiver server is not alive - see instb/rcvrhealth.out"
endif
echo '# Command : $MUPIP replicate -receiver -shutdown -timeout=0'
$MUPIP replicate -receiver -shutdown -timeout=0 >&! rcvrstop.out
set stat1 = $status
echo '# Command : $MUPIP replicate -source -shutdown -timeout=0'
$MUPIP replicate -source -shutdown -timeout=0 >&! passivestop.out
set stat2 = $status
$MUPIP integ -region DEFAULT >&! integ.out
set stat3 = $status
if ((0 == $stat1) && (0 == $stat2) && (0 == $stat3)) then
	echo "PASS : the receiver server and the passive source server shut down, and MUPIP INTEG found no errors in INSTB"
else
	echo "FAIL : see instb/rcvrstop.out, instb/passivestop.out and instb/integ.out"
endif
cd ..
echo

$gtm_tst/com/portno_release.csh
$gtm_tst/com/dbcheck.csh >&! dbcheck.out
if (0 == $status) then
	echo "PASS : dbcheck.csh found no integrity errors"
else
	echo "FAIL : dbcheck.csh failed - see dbcheck.out"
	cat dbcheck.out
endif
