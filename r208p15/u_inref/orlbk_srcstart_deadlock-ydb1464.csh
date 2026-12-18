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
echo '# [YDB#1464] Test ONLINE ROLLBACK and a MUPIP REPLICATE -SOURCE -START that runs during the rollback both complete    #'
echo '# MUPIP REPLICATE -SOURCE -START holds the ftok semaphore of the replication instance file while the command waits    #'
echo '# for the Journal Pool access control semaphore that ONLINE ROLLBACK holds, and later while the command waits for the #'
echo '# source server to start. White box case 426 (WBTEST_ORLBK_FTOK_HELD_BY_OTHER) makes the rollback wait until the      #'
echo '# command holds that ftok semaphore before the end of the rollback. Before the fix, the rollback kept the access      #'
echo '# control semaphore of the database until the rollback exited, and waited for the ftok semaphore after releasing the  #'
echo '# Journal Pool access control semaphore. The source server that the command started waited in db_init() for the       #'
echo '# access control semaphore of the database, so the three processes waited for each other forever. With the fix, the   #'
echo '# rollback releases the access control semaphore of the database after the rundown of the database.                   #'
echo "#---------------------------------------------------------------------------------------------------------------------#"
echo

# One region and no statistics database. No custom errors, so that only the MUPIP REPLICATE -SOURCE -START command holds the
# ftok semaphore of the replication instance file, and the test framework must not turn on a random fake ENOSPC (which would
# freeze the instance and hold the rollback). The instance file is created without -qdbrundown.
setenv gtm_test_spanreg 0
setenv gtm_test_jnl NON_SETJNL
unsetenv gtm_statshare ydb_statshare
unsetenv gtm_db_counter_sem_incr
setenv gtm_test_fake_enospc 0
unsetenv gtm_custom_errors ydb_custom_errors
setenv gtm_repl_instance mumps.repl
echo "setenv gtm_test_spanreg 0"				>> settings.csh
echo "setenv gtm_test_jnl NON_SETJNL"				>> settings.csh
echo "unsetenv gtm_statshare ydb_statshare"			>> settings.csh
echo "unsetenv gtm_db_counter_sem_incr"				>> settings.csh
echo "setenv gtm_test_fake_enospc 0"				>> settings.csh
echo "unsetenv gtm_custom_errors ydb_custom_errors"		>> settings.csh
echo "setenv gtm_repl_instance mumps.repl"			>> settings.csh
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
echo

echo '# Stage 3 : start a source server for INSTC, in the background. The command holds the ftok semaphore while the command'
echo '#   waits for the rollback, and the rollback then continues'
echo '# Command : $MUPIP replicate -source -start -secondary=<host>:<port> -instsecondary=INSTC -buffsize=1048576 -log=src2.log'
echo '# Before the fix : the rollback did not finish, and the command and the source server that the command started'
echo '#                  waited too, until the subtest stopped the command with MUPIP STOP after 120 seconds'
echo '# With the fix   : the rollback finishes, and the command starts the source server'
($MUPIP replicate -source -start -secondary="$tst_org_host":$portno -instsecondary=INSTC -buffsize=1048576 -log=src2.log \
	>& srcstart2.outx & ; echo $! >&! srcstart2.pid) >&! srcstart2_bg.out
set srcpid = `cat srcstart2.pid`
$gtm_tst/com/wait_for_proc_to_die.csh $orlbkpid 120 >&! orlbk_wait.out
if (0 == $status) then
	echo "PASS : the rollback finished"
else
	echo "FAIL : the rollback did not finish in 120 seconds - see orlbk.out"
	# Stop the command so that the rollback and the source server can finish
	$MUPIP stop $srcpid >&! mupip_stop.outx
	$gtm_tst/com/wait_for_proc_to_die.csh $orlbkpid 300 >&! orlbk_wait2.out
endif
$grep -q "ORLBKCMPLT" orlbk.out
if (0 == $status) then
	echo "PASS : the rollback reported ORLBKCMPLT"
else
	echo "FAIL : the rollback did not report ORLBKCMPLT - see orlbk.out"
endif
$gtm_tst/com/wait_for_proc_to_die.csh $srcpid 120 >&! srcstart2_wait.out
$grep -E -- "-[EF]-" srcstart2.outx >&! srcstart2_errors.outx
if (! -s srcstart2_errors.outx) then
	echo "PASS : the command finished with no error"
else
	echo "FAIL : the command reported an error - see srcstart2.outx"
endif
echo '# Command : $MUPIP replicate -source -checkhealth -instsecondary=INSTC'
$MUPIP replicate -source -checkhealth -instsecondary=INSTC >&! checkhealth2.outx
if (0 == $status) then
	echo "PASS : the source server for INSTC is alive"
else
	echo "FAIL : the source server for INSTC is not alive - see checkhealth2.outx"
endif
echo

echo '# Stage 4 : shut down the source servers'
echo '# Command : $MUPIP replicate -source -shutdown -timeout=0'
$MUPIP replicate -source -shutdown -timeout=0 >&! srcstop.out
if (0 == $status) then
	echo "PASS : the source servers shut down"
else
	echo "FAIL : the source server shutdown failed - see srcstop.out"
endif
echo

$gtm_tst/com/portno_release.csh
$gtm_tst/com/dbcheck.csh >&! dbcheck.out
if (0 == $status) then
	echo "PASS : dbcheck.csh found no integrity errors"
else
	echo "FAIL : dbcheck.csh failed - see dbcheck.out"
	cat dbcheck.out
endif
