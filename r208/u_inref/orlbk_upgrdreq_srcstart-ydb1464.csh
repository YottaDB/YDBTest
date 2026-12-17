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
echo '# [YDB#1464] Test ONLINE ROLLBACK that stops with ORLBKDBUPGRDREQ, and a MUPIP REPLICATE -SOURCE -START that runs     #'
echo '# during the rollback, both complete                                                                                  #'
echo '# The database has two regions, AREG and DEFAULT. DSE CHANGE -FILEHEADER -DB_WRITE_FMT=V6 makes DEFAULT not fully     #'
echo '# upgraded, so ONLINE ROLLBACK opens AREG for the rollback, then opens DEFAULT and stops with ORLBKDBUPGRDREQ. MUPIP  #'
echo '# REPLICATE -SOURCE -START holds the ftok semaphore of the replication instance file while the command waits for the  #'
echo '# Journal Pool access control semaphore that the rollback holds, and later while the command waits for the source     #'
echo '# server to start. White box case 426 (WBTEST_ORLBK_FTOK_HELD_BY_OTHER) makes the rollback wait until the command     #'
echo '# holds that ftok semaphore before the end of the rollback. Before the fix, the rollback kept the access control      #'
echo '# semaphore of AREG until the rollback exited, because a source server is attached to AREG, and waited for the ftok   #'
echo '# semaphore after releasing the Journal Pool access control semaphore. The source server that the command started     #'
echo '# waited in db_init() for the access control semaphore of AREG, so the three processes waited for each other forever. #'
echo '# With the fix, the rollback releases the access control semaphore of AREG after the rundown of AREG. The source      #'
echo '# server then opens AREG and stops with DBUPGRDREQ when it opens DEFAULT, and the command reports that the source     #'
echo '# server did not start.                                                                                               #'
echo "#---------------------------------------------------------------------------------------------------------------------#"
echo

# Two regions (AREG and DEFAULT) created by this version, and no statistics database. No custom errors, so that only the
# MUPIP REPLICATE -SOURCE -START command holds the ftok semaphore of the replication instance file, and the test framework
# must not turn on a random fake ENOSPC (which would freeze the instance and hold the rollback). The instance file is
# created without -qdbrundown.
setenv gtm_test_spanreg 0
setenv gtm_test_use_V6_DBs 0
setenv gtm_test_jnl NON_SETJNL
unsetenv gtm_statshare ydb_statshare
unsetenv gtm_db_counter_sem_incr
setenv gtm_test_fake_enospc 0
unsetenv gtm_custom_errors ydb_custom_errors
setenv gtm_repl_instance mumps.repl
echo "setenv gtm_test_spanreg 0"				>> settings.csh
echo "setenv gtm_test_use_V6_DBs 0"				>> settings.csh
echo "setenv gtm_test_jnl NON_SETJNL"				>> settings.csh
echo "unsetenv gtm_statshare ydb_statshare"			>> settings.csh
echo "unsetenv gtm_db_counter_sem_incr"				>> settings.csh
echo "setenv gtm_test_fake_enospc 0"				>> settings.csh
echo "unsetenv gtm_custom_errors ydb_custom_errors"		>> settings.csh
echo "setenv gtm_repl_instance mumps.repl"			>> settings.csh
# ONLINE ROLLBACK needs before-image journaling and so the BG access method
source $gtm_tst/com/gtm_test_setbeforeimage.csh
$gtm_tst/com/dbcreate.csh mumps 2 >&! dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
source $gtm_tst/com/portno_acquire.csh >>& portno.out

echo '# Stage 1 : make this instance an originating instance with an active source server and 10 updates in each region (no'
echo '#   receiver server runs, so the source server keeps trying to connect)'
echo '# Command : $MUPIP replicate -instance_create -name=INSTA'
$MUPIP replicate -instance_create -name=INSTA >&! instcreate.out
set stat1 = $status
echo '# Command : $MUPIP set -journal=enable,on,before -replication=on -region "*"'
$MUPIP set -journal=enable,on,before -replication=on -region "*" >&! setrepl.out
set stat2 = $status
echo '# Command : $MUPIP replicate -source -start -secondary=<host>:<port> -instsecondary=INSTB -buffsize=1048576 -log=src.log'
$MUPIP replicate -source -start -secondary="$tst_org_host":$portno -instsecondary=INSTB -buffsize=1048576 -log=src.log \
	>&! srcstart.out
set stat3 = $status
echo '# Command : $gtm_dist/mumps -run %XCMD '"'"'for i=1:1:10 set ^a(i)=i,^x(i)=i'"'"
$gtm_dist/mumps -run %XCMD 'for i=1:1:10 set ^a(i)=i,^x(i)=i' >&! upd1.out
set stat4 = $status
if ((0 == $stat1) && (0 == $stat2) && (0 == $stat3) && (0 == $stat4)) then
	echo "PASS : the instance was created, replication is on, the source server started and the updates committed"
else
	echo "FAIL : the setup failed - see instcreate.out, setrepl.out, srcstart.out and upd1.out"
	cat instcreate.out setrepl.out srcstart.out upd1.out
endif
echo

echo '# Stage 2 : make the DEFAULT region not fully upgraded'
echo '# Command : $DSE (find -region=DEFAULT ; change -fileheader -db_write_fmt=V6)'
$DSE >&! dsechange1.out << DSE_EOF
find -region=DEFAULT
change -fileheader -db_write_fmt=V6
DSE_EOF
set stat1 = $status
$DSE >&! dsedump1.out << DSE_EOF
find -region=AREG
dump -fileheader -all
find -region=DEFAULT
dump -fileheader -all
DSE_EOF
$grep -oE "Desired DB Format +V[0-9a-z]+|Database is Fully Upgraded +: +[A-Z]+" dsedump1.out | sed 's/  */ /g' >&! dsedump1_fmt.txt
set dumpfmt = `cat dsedump1_fmt.txt`
set expfmt = "Desired DB Format V7 Database is Fully Upgraded : TRUE"
set expfmt = "$expfmt Desired DB Format V6 Database is Fully Upgraded : FALSE"
if ((0 == $stat1) && ("$dumpfmt" == "$expfmt")) then
	echo "PASS : AREG is fully upgraded, and DEFAULT has the desired database format V6 and is not fully upgraded"
else
	echo "FAIL : the file headers are not as expected - see dsechange1.out, dsedump1.out and dsedump1_fmt.txt"
endif
echo

echo '# Stage 3 : start ONLINE ROLLBACK with white box case 426, in the background'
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

echo '# Stage 4 : start a source server for INSTC, in the background. The command holds the ftok semaphore while the command'
echo '#   waits for the rollback, and the rollback then continues'
echo '# Command : $MUPIP replicate -source -start -secondary=<host>:<port> -instsecondary=INSTC -buffsize=1048576 -log=src2.log'
echo '# Before the fix : the rollback did not finish, and the command and the source server that the command started'
echo '#                  waited too, until the subtest stopped the command with MUPIP STOP after 120 seconds'
echo '# With the fix   : the rollback finishes, the source server stops with DBUPGRDREQ for DEFAULT, and the command'
echo '#                  finishes'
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
$gtm_tst/com/check_error_exist.csh orlbk.out ORLBKDBUPGRDREQ MUNOACTION ORLBKTERMNTD >&! orlbk_errors.logx
if ((0 == $status) && (0 != `$grep -c "ORLBKDBUPGRDREQ, Region DEFAULT " orlbk.outx`)) then
	echo "PASS : the rollback stopped with ORLBKDBUPGRDREQ for DEFAULT"
else
	echo "FAIL : the rollback did not stop with ORLBKDBUPGRDREQ for DEFAULT - see orlbk.outx and orlbk_errors.logx"
endif
$gtm_tst/com/wait_for_proc_to_die.csh $srcpid 120 >&! srcstart2_wait.out
if (0 == $status) then
	echo "PASS : the command finished"
else
	echo "FAIL : the command did not finish in 120 seconds - see srcstart2.outx"
endif
$gtm_tst/com/wait_for_log.csh -log src2.log -message "Source server exiting" -duration 120 >&! src2_wait.out
$gtm_tst/com/check_error_exist.csh src2.log DBUPGRDREQ NOTALLDBOPN >&! src2_errors.logx
if ((0 == $status) && (0 != `$grep -c "DBUPGRDREQ, Database file .*/mumps.dat " src2.logx`)) then
	echo "PASS : the source server for INSTC stopped with DBUPGRDREQ for DEFAULT"
else
	echo "FAIL : the source server for INSTC did not stop with DBUPGRDREQ for DEFAULT - see src2.logx and src2_errors.logx"
endif
echo

echo '# Stage 5 : shut down the source server for INSTB'
echo '# Command : $MUPIP replicate -source -shutdown -timeout=0'
$MUPIP replicate -source -shutdown -timeout=0 >&! srcstop.out
if (0 == $status) then
	echo "PASS : the source server shut down"
else
	echo "FAIL : the source server shutdown failed - see srcstop.out"
endif
echo

echo '# Stage 6 : make DEFAULT fully upgraded again, for the database check at the end of the subtest'
echo '# Command : $DSE (find -region=DEFAULT ; change -fileheader -db_write_fmt=V7 -fully_upgraded=1)'
$DSE >&! dsechange2.out << DSE_EOF
find -region=DEFAULT
change -fileheader -db_write_fmt=V7 -fully_upgraded=1
DSE_EOF
set stat1 = $status
$DSE >&! dsedump2.out << DSE_EOF
find -region=DEFAULT
dump -fileheader -all
DSE_EOF
$grep -oE "Desired DB Format +V[0-9a-z]+|Database is Fully Upgraded +: +[A-Z]+" dsedump2.out | sed 's/  */ /g' >&! dsedump2_fmt.txt
set dumpfmt = `cat dsedump2_fmt.txt`
if ((0 == $stat1) && ("$dumpfmt" == "Desired DB Format V7 Database is Fully Upgraded : TRUE")) then
	echo "PASS : DEFAULT has the desired database format V7 and is fully upgraded"
else
	echo "FAIL : the file header of DEFAULT is not as expected - see dsechange2.out, dsedump2.out and dsedump2_fmt.txt"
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
