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
echo '# [YDB#1465] Test MUPIP BACKUP -REPLINSTANCE and a concurrent ONLINE ROLLBACK both finish                             #'
echo '# Without custom errors, ONLINE ROLLBACK held the access control semaphore of the Journal Pool while the rollback     #'
echo '# waited for a region freeze to end. MUPIP BACKUP -NOONLINE -REPLINSTANCE freezes the regions and then waits for that #'
echo '# semaphore, so both commands hung. Separately, with no source server running, the rollback left that semaphore in  #'
echo '# the system if a backup waited for it, and MUPIP BACKUP -REPLINSTANCE then looped until a source server started.     #'
echo '# Each stage freezes AREG so that the rollback waits while holding the semaphore, starts a backup of DEFAULT, and     #'
echo '# then turns off the freeze of AREG.                                                                                  #'
echo "#---------------------------------------------------------------------------------------------------------------------#"
echo

# No custom errors, as the rollback then released its locks before the fix too. No statistics database, and no random
# fake ENOSPC, which would freeze the instance.
unsetenv gtm_custom_errors ydb_custom_errors
setenv gtm_test_freeze_on_error 0
setenv gtm_test_fake_enospc 0
setenv gtm_test_spanreg 0
setenv gtm_test_jnl NON_SETJNL
unsetenv gtm_statshare ydb_statshare
unsetenv gtm_db_counter_sem_incr
setenv gtm_repl_instance mumps.repl
echo "unsetenv gtm_custom_errors ydb_custom_errors"		>> settings.csh
echo "setenv gtm_test_freeze_on_error 0"			>> settings.csh
echo "setenv gtm_test_fake_enospc 0"				>> settings.csh
echo "setenv gtm_test_spanreg 0"				>> settings.csh
echo "setenv gtm_test_jnl NON_SETJNL"				>> settings.csh
echo "unsetenv gtm_statshare ydb_statshare"			>> settings.csh
echo "unsetenv gtm_db_counter_sem_incr"				>> settings.csh
echo "setenv gtm_repl_instance mumps.repl"			>> settings.csh
# ONLINE ROLLBACK needs before-image journaling and so the BG access method
source $gtm_tst/com/gtm_test_setbeforeimage.csh
$gtm_tst/com/dbcreate.csh mumps 2 >&! dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
# The source server connects to this port, where nothing listens
source $gtm_tst/com/portno_acquire.csh >>& portno.out

echo '# Stage 1 : create an instance with two regions'
echo '# Command : $MUPIP replicate -instance_create -name=INSTA'
$MUPIP replicate -instance_create -name=INSTA >&! instcreate.out
set stat1 = $status
echo '# Command : $MUPIP set -journal=enable,on,before -replication=on -region "*"'
$MUPIP set -journal=enable,on,before -replication=on -region "*" >&! setrepl.out
set stat2 = $status
if ((0 == $stat1) && (0 == $stat2)) then
	echo "PASS : the instance was created and replication is on"
else
	echo "FAIL : the setup failed - see instcreate.out and setrepl.out"
	cat instcreate.out setrepl.out
endif
echo

@ stage = 1
foreach scenario ("noonline src" "noonline nosrc" "online nosrc")
	@ stage = $stage + 1
	set words = ($scenario)
	set type = $words[1]
	if ("src" == $words[2]) then
		set srctext = "with a source server"
	else
		set srctext = "with no source server"
	endif
	echo "# Stage $stage : MUPIP BACKUP -$type -REPLINSTANCE during ONLINE ROLLBACK, $srctext"
	echo '# Command : $MUPIP freeze -on AREG'
	echo '# Command : $MUPIP journal -rollback -backward -online "*"'
	echo '# Command : $MUPIP backup -'$type' -replinstance=bak'$stage' DEFAULT bak'$stage
	echo '# Command : $MUPIP freeze -off AREG'
	if ("noonline" == $type) then
		echo '# Before the fix : the backup and the rollback hung'
	else
		echo '# Before the fix : the rollback finished, and the backup looped (Release) or failed with an assert (Debug)'
	endif
	echo '# With the fix   : the rollback releases its locks while waiting for the freeze, and both commands finish'
	# The source server runs only in the first scenario, but each scenario starts one for the updates
	$MUPIP replicate -source -start -secondary="$tst_org_host":$portno -instsecondary=INSTB -buffsize=1048576 \
		-log=src$stage.log >&! srcstart$stage.out
	set stat1 = $status
	$gtm_dist/mumps -run %XCMD 'for i=1:1:10 set ^a(i)=i,^x(i)=i' >&! upd$stage.out
	set stat2 = $status
	set stat3 = 0
	if ("nosrc" == $words[2]) then
		$MUPIP replicate -source -shutdown -timeout=0 >&! srcstop$stage.out
		set stat3 = $status
	endif
	mkdir bak$stage
	$MUPIP freeze -on AREG >&! freezeon$stage.out
	set stat4 = $status
	if ((0 != $stat1) || (0 != $stat2) || (0 != $stat3) || (0 != $stat4)) then
		echo "FAIL : the setup failed - see srcstart$stage.out, upd$stage.out, srcstop$stage.out and freezeon$stage.out"
	endif
	($MUPIP journal -rollback -backward -online "*" >& rollback$stage.out & ; echo $! >&! rollback$stage.pid) >&! rollback_bg$stage.out
	set orlbkpid = `cat rollback$stage.pid`
	$gtm_tst/com/wait_for_log.csh -log rollback$stage.out -message "ORLBKFRZPROG" -duration 120 >&! frzprog$stage.outx
	if (0 == $status) then
		echo "PASS : the rollback waits for the freeze of AREG to end"
	else
		echo "FAIL : the rollback did not report ORLBKFRZPROG - see rollback$stage.out"
	endif
	($MUPIP backup -$type -replinstance=bak$stage DEFAULT bak$stage >& backup$stage.out & ; echo $! >&! backup$stage.pid) \
		>&! backup_bg$stage.out
	set bakpid = `cat backup$stage.pid`
	# Without the fix, the rollback does not release its locks, and this wait lets the backup reach the semaphore
	$gtm_tst/com/wait_for_log.csh -log rollback$stage.out -message "ORLBKREL" -duration 30 >&! orlbkrel$stage.outx
	if (0 == $status) then
		echo "PASS : the rollback released its locks (ORLBKREL)"
		# Let the backup finish while the rollback still waits for the freeze of AREG to end. Otherwise an online
		# backup could fail with DBROLLEDBACK, as the rollback would run while the backup copies the database.
		$gtm_tst/com/wait_for_proc_to_die.csh $bakpid 120 >&! backup_wait_frozen$stage.outx
		if (0 == $status) then
			echo "PASS : the backup finished while the rollback waits for the freeze of AREG to end"
		else
			echo "FAIL : the backup did not finish while the rollback waits - see backup$stage.out"
		endif
	else
		echo "FAIL : the rollback did not release its locks (no ORLBKREL) - see rollback$stage.out"
	endif
	$MUPIP freeze -off AREG >&! freezeoff$stage.out
	if (0 != $status) then
		echo "FAIL : MUPIP FREEZE -OFF failed - see freezeoff$stage.out"
	endif
	set hung = 0
	foreach cmd ("backup $bakpid BACKUPSUCCESS" "rollback $orlbkpid ORLBKCMPLT")
		set words2 = ($cmd)
		$gtm_tst/com/wait_for_proc_to_die.csh $words2[2] 60 >&! $words2[1]_wait$stage.outx
		if (0 != $status) then
			echo "FAIL : the $words2[1] did not finish - see $words2[1]$stage.out"
			set hung = 1
		else
			$grep -q $words2[3] $words2[1]$stage.out
			if (0 == $status) then
				echo "PASS : the $words2[1] finished and reported $words2[3]"
			else
				echo "FAIL : the $words2[1] did not report $words2[3] - see $words2[1]$stage.out"
			endif
		endif
	end
	if ($hung) then
		# Stop the hung commands and remove the freeze of the backup, so that the next stage can run
		$MUPIP stop $bakpid >&! stop_backup$stage.outx
		$gtm_tst/com/wait_for_proc_to_die.csh $bakpid 60 >>&! backup_wait$stage.outx
		$MUPIP freeze -off "*" >&! freezeoffall$stage.outx
		$gtm_tst/com/wait_for_proc_to_die.csh $orlbkpid 60 >>&! rollback_wait$stage.outx
	endif
	# The live instance file has the ids of the Journal Pool if a source server runs, so check that file only without one
	set files = "bak$stage/mumps.repl"
	if ("nosrc" == $words[2]) set files = "mumps.repl $files"
	foreach file ($files)
		set ids = (`$MUPIP replicate -editinstance -show $file |& $tst_awk '/HDR (Journal|Receive) Pool Sem Id/ {print $6}'`)
		if ("INVALID INVALID" == "$ids") then
			echo "PASS : $file has no Journal Pool and no Receive Pool semaphore id"
		else
			echo "FAIL : $file has pool semaphore ids [$ids], expected INVALID INVALID"
		endif
	end
	if ("src" == $words[2]) then
		$MUPIP replicate -source -shutdown -timeout=0 >&! srcstop$stage.out
		if (0 != $status) then
			echo "FAIL : the source server did not shut down - see srcstop$stage.out"
		endif
	endif
	echo
end

@ stage = $stage + 1
echo "# Stage $stage : check the database"
$gtm_tst/com/portno_release.csh
$gtm_tst/com/dbcheck.csh >&! dbcheck.out
if (0 == $status) then
	echo "PASS : dbcheck.csh found no integrity errors"
else
	echo "FAIL : dbcheck.csh failed - see dbcheck.out"
	cat dbcheck.out
endif
