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
echo '# [YDB#1467] Test MUPIP REPLICATE -RECEIVER -START works on a supplementary instance after an ONLINE ROLLBACK and a   #'
echo '# MUPIP REPLICATE -SOURCE -ACTIVATE -UPDOK                                                                            #'
echo '# On an instance with a Journal Pool and no Receive Pool, ONLINE ROLLBACK creates a Receive Pool semaphore set, records#'
echo '# its id in the instance file header and in the copy of the file header in the Journal Pool, and removes the semaphore#'
echo '# set at the end. The rollback resets the id only in the instance file header. Before the fix, the activate command   #'
echo '# then wrote the copy in the Journal Pool, with the id of the removed semaphore set, to the instance file header, and #'
echo '# the next MUPIP REPLICATE -RECEIVER -START failed with a REPLREQROLLBACK error.                                      #'
echo "#---------------------------------------------------------------------------------------------------------------------#"
echo

# One region, no statistics database, and no random fake ENOSPC, which would freeze the instance and hold the rollback
setenv gtm_test_spanreg 0
setenv gtm_test_jnl NON_SETJNL
unsetenv gtm_statshare ydb_statshare
unsetenv gtm_db_counter_sem_incr
setenv gtm_test_fake_enospc 0
setenv gtm_repl_instance mumps.repl
echo "setenv gtm_test_spanreg 0"				>> settings.csh
echo "setenv gtm_test_jnl NON_SETJNL"				>> settings.csh
echo "unsetenv gtm_statshare ydb_statshare"			>> settings.csh
echo "unsetenv gtm_db_counter_sem_incr"				>> settings.csh
echo "setenv gtm_test_fake_enospc 0"				>> settings.csh
echo "setenv gtm_repl_instance mumps.repl"			>> settings.csh
# ONLINE ROLLBACK needs before-image journaling and so the BG access method
source $gtm_tst/com/gtm_test_setbeforeimage.csh
$gtm_tst/com/dbcreate.csh mumps >&! dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
# The source server connects to the first port, where nothing listens, and the receiver server listens on the second
source $gtm_tst/com/portno_acquire.csh >>& portno.out
set srcport = $portno
source $gtm_tst/com/portno_acquire.csh >>& portno.out
set rcvport = $portno

echo '# Stage 1 : make this instance a supplementary instance with updates disabled and a passive source server'
echo '# Command : $MUPIP replicate -instance_create -name=INSTP -supplementary'
$MUPIP replicate -instance_create -name=INSTP -supplementary >&! instcreate.out
set stat1 = $status
echo '# Command : $MUPIP set -journal=enable,on,before -replication=on -region DEFAULT'
$MUPIP set -journal=enable,on,before -replication=on -region DEFAULT >&! setrepl.out
set stat2 = $status
echo '# Command : $MUPIP replicate -source -start -passive -instsecondary=INSTQ -updnotok -buffsize=1048576 -log=src.log'
echo '# Before the fix : the same result'
$MUPIP replicate -source -start -passive -instsecondary=INSTQ -updnotok -buffsize=1048576 -log=src.log >&! srcstart.out
set stat3 = $status
if ((0 == $stat1) && (0 == $stat2) && (0 == $stat3)) then
	echo "PASS : the instance was created, replication is on and the passive source server started"
else
	echo "FAIL : the setup failed - see instcreate.out, setrepl.out and srcstart.out"
	cat instcreate.out setrepl.out srcstart.out
endif
echo

echo '# Stage 2 : run ONLINE ROLLBACK'
echo '# Command : $MUPIP journal -rollback -backward -online "*"'
echo '# Before the fix : the same result'
$MUPIP journal -rollback -backward -online "*" >&! orlbk.out
set stat1 = $status
$grep -q "ORLBKCMPLT" orlbk.out
if ((0 == $stat1) && (0 == $status)) then
	echo "PASS : the rollback reported ORLBKCMPLT"
else
	echo "FAIL : the rollback did not report ORLBKCMPLT - see orlbk.out"
endif
set id = `$MUPIP replicate -editinstance -show mumps.repl |& $tst_awk '/HDR Receive Pool Sem Id/ {print $6}'`
if ("INVALID" == "$id") then
	echo "PASS : the instance file header has no Receive Pool semaphore id"
else
	echo "FAIL : the instance file header has Receive Pool semaphore id [$id], expected INVALID"
endif
echo

echo '# Stage 3 : activate the source server and enable updates'
echo '# Command : $MUPIP replicate -source -activate -secondary=<host>:<port> -instsecondary=INSTQ -updok -log=src2.log'
echo '# Before the fix : the instance file header had the id of the semaphore set that the rollback had removed'
echo '# With the fix   : the instance file header still has no Receive Pool semaphore id'
$MUPIP replicate -source -activate -secondary="$tst_org_host":$srcport -instsecondary=INSTQ -updok -log=src2.log \
	>&! activate.out
if (0 == $status) then
	echo "PASS : the activate command succeeded"
else
	echo "FAIL : the activate command failed - see activate.out"
endif
set id = `$MUPIP replicate -editinstance -show mumps.repl |& $tst_awk '/HDR Receive Pool Sem Id/ {print $6}'`
if ("INVALID" == "$id") then
	echo "PASS : the instance file header has no Receive Pool semaphore id"
else
	echo "FAIL : the instance file header has Receive Pool semaphore id [$id], expected INVALID"
endif
echo

echo '# Stage 4 : start a receiver server'
echo '# Command : $MUPIP replicate -receiver -start -listenport=<port> -buffsize=1048576 -log=rcvr.log'
echo '# Before the fix : the command failed with a REPLREQROLLBACK error'
echo '# With the fix   : the receiver server starts'
$MUPIP replicate -receiver -start -listenport=$rcvport -buffsize=1048576 -log=rcvr.log >&! rcvrstart.out
if (0 == $status) then
	echo "PASS : the receiver server started"
	set rcvr_started = 1
else
	echo "FAIL : the receiver server did not start. Output follows."
	cat rcvrstart.out
	set rcvr_started = 0
endif
set ids = (`$MUPIP replicate -editinstance -show mumps.repl |& $tst_awk '/HDR Receive Pool (Sem|Shm) Id/ {print $6}'`)
if (("INVALID" != "$ids[1]") && ("INVALID" != "$ids[2]")) then
	echo "PASS : the instance file header names the Receive Pool semaphore set and the Receive Pool of the receiver server"
else
	echo "FAIL : the instance file header has Receive Pool ids [$ids], expected valid ids"
endif
echo

echo '# Stage 5 : shut down the servers'
if ($rcvr_started) then
	$MUPIP replicate -receiver -shutdown -timeout=0 >&! rcvrstop.out
	if (0 == $status) then
		echo "PASS : the receiver server shut down"
	else
		echo "FAIL : the receiver server did not shut down - see rcvrstop.out"
	endif
endif
$MUPIP replicate -source -shutdown -timeout=0 >&! srcstop.out
if (0 == $status) then
	echo "PASS : the source server shut down"
else
	echo "FAIL : the source server did not shut down - see srcstop.out"
endif
# This releases both ports, as portno.out has both
$gtm_tst/com/portno_release.csh
$gtm_tst/com/dbcheck.csh >&! dbcheck.out
if (0 == $status) then
	echo "PASS : dbcheck.csh found no integrity errors"
else
	echo "FAIL : dbcheck.csh failed - see dbcheck.out"
	cat dbcheck.out
endif
