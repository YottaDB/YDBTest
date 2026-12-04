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
echo '# [YDB#1438] Processes, MUPIP JOURNAL ROLLBACK and MUPIP RUNDOWN work on a database after a process  #'
echo '# that ran down the database was killed while it waited for an instance freeze to be lifted          #'
echo "#----------------------------------------------------------------------------------------------------#"
echo
echo '# MUPIP RUNDOWN of a database whose shared memory exists, and the last process that closes the database, reset'
echo '# the shmid and semid fields of the file header and write the file header, which waits while the instance is'
echo '# frozen. Both reset those fields in the shared memory copy of the file header. So if the process was killed'
echo '# while it waited, the shared memory held invalid shmid and semid values while the file header on disk still'
echo '# named the shared memory and the semaphore.'
echo '# Each stage runs in its own directory with its own database and replication instance file. Each stage kills a'
echo '# process that waits for the freeze to be lifted, lifts the freeze, and then runs a different command first on'
echo '# that database: M processes in stages 1 and 4, MUPIP JOURNAL ROLLBACK in stages 2 and 5, MUPIP RUNDOWN in'
echo '# stages 3 and 6. Stages 1 to 3 kill a MUPIP RUNDOWN. Stages 4 to 6 kill the last M process that has the database'
echo '# open while it exits, and run only with a Debug build, as they use a white box test case to make that process'
echo '# sleep before it writes the file header, so the instance can be frozen at that point.'
echo

# One region, BG with before-image journaling, and no statistics database. The source server must not turn on a
# random fake ENOSPC (which would freeze the instance by itself).
setenv gtm_test_spanreg 0
setenv gtm_test_jnl NON_SETJNL
setenv test_encryption NON_ENCRYPT	# The stages run in subdirectories, which have no encryption configuration file
unsetenv gtm_statshare ydb_statshare
unsetenv gtm_db_counter_sem_incr
setenv gtm_test_fake_enospc 0
setenv gtm_custom_errors $gtm_tools/custom_errors_sample.txt
setenv gtm_repl_instance mumps.repl
setenv gtmgbldir mumps.gld
echo "setenv gtm_test_spanreg 0"				>> settings.csh
echo "setenv gtm_test_jnl NON_SETJNL"				>> settings.csh
echo "setenv test_encryption NON_ENCRYPT"			>> settings.csh
echo "unsetenv gtm_statshare ydb_statshare"			>> settings.csh
echo "unsetenv gtm_db_counter_sem_incr"				>> settings.csh
echo "setenv gtm_test_fake_enospc 0"				>> settings.csh
echo "setenv gtm_custom_errors $gtm_custom_errors"		>> settings.csh
echo "setenv gtm_repl_instance mumps.repl"			>> settings.csh
echo "setenv gtmgbldir mumps.gld"				>> settings.csh
source $gtm_tst/com/gtm_test_setbeforeimage.csh
$gtm_tst/com/dbcreate.csh mumps >&! dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
# The active source server of each stage connects to this port, where no receiver server listens
source $gtm_tst/com/portno_acquire.csh >>& portno.out
# Each stage starts from a copy of the new database. The global directory names the database file relative to the
# current directory, so the copy in each stage directory uses the database file of that directory.
set stages = (1 2 3)
if ("dbg" == "$tst_image") set stages = (1 2 3 4 5 6)
foreach stage ($stages)
	mkdir stage$stage
	cp mumps.gld mumps.dat stage$stage
end

foreach stage ($stages)
	cd stage$stage
	# The command that runs first after the killed process : 1 = M processes, 2 = MUPIP JOURNAL ROLLBACK, 3 = MUPIP RUNDOWN
	@ first = (($stage - 1) % 3) + 1
	switch ($stage)
	case 1:
		echo '# Stage 1 : M processes access the database first after the killed MUPIP RUNDOWN'
		breaksw
	case 2:
		echo '# Stage 2 : MUPIP JOURNAL ROLLBACK runs first after the killed MUPIP RUNDOWN'
		breaksw
	case 3:
		echo '# Stage 3 : MUPIP RUNDOWN runs first after the killed MUPIP RUNDOWN'
		breaksw
	case 4:
		echo '# Stage 4 : M processes access the database first after the killed last M process'
		breaksw
	case 5:
		echo '# Stage 5 : MUPIP JOURNAL ROLLBACK runs first after the killed last M process'
		breaksw
	case 6:
		echo '# Stage 6 : MUPIP RUNDOWN runs first after the killed last M process'
		breaksw
	endsw
	echo "# Command : cd stage$stage"
	echo '# Set up a replication instance with an active source server, and turn on instance freeze for DEFAULT'
	echo '# Command : $MUPIP replicate -instance_create -name=INSTA'
	$MUPIP replicate -instance_create -name=INSTA >&! instcreate.out
	set stat1 = $status
	echo '# Command : $MUPIP set -journal=enable,on,before -replication=on -region DEFAULT'
	$MUPIP set -journal=enable,on,before -replication=on -region DEFAULT >&! setrepl.out
	set stat2 = $status
	echo '# Command : $MUPIP set -inst_freeze_on_error -region DEFAULT'
	$MUPIP set -inst_freeze_on_error -region DEFAULT >&! setfreeze.out
	set stat3 = $status
	echo '# Command : $MUPIP replicate -source -start -secondary=localhost:$portno -instsecondary=INSTB'
	echo '#           -buffsize=1048576 -log=src.log'
	$MUPIP replicate -source -start -secondary=localhost:$portno -instsecondary=INSTB -buffsize=1048576	\
		-log=src.log >&! srcstart.out
	set stat4 = $status
	set srcpid = `$MUPIP replicate -source -checkhealth |& $tst_awk '/Source server is alive/ {print $2; exit}'`
	if ((0 == $stat1) && (0 == $stat2) && (0 == $stat3) && (0 == $stat4) && ("" != "$srcpid")) then
		echo "PASS : the instance is set up and the source server is running"
	else
		echo "FAIL : the setup failed - see instcreate.out, setrepl.out, setfreeze.out and srcstart.out"
		cat instcreate.out setrepl.out setfreeze.out srcstart.out
		set srcpid = 0
	endif

	if (3 >= $stage) then
		echo '# Freeze the instance, and kill the source server, which would otherwise keep MUPIP RUNDOWN from running'
		echo '# down the database'
		echo '# Command : $MUPIP replicate -source -freeze=on -comment=ydb1438'
		$MUPIP replicate -source -freeze=on -comment=ydb1438 >&! freezeon.out
		set stat1 = $status
		echo '# Command : kill -9 of the source server'
		# Kill only a real process id. "kill -9 0" would kill every process of this subtest, which then hangs.
		set stat2 = 1
		if ("$srcpid" =~ [1-9]*) then
			kill -9 $srcpid
			$gtm_tst/com/wait_for_proc_to_die.csh $srcpid 60 >&! wait_src.logx
			set stat2 = $status
		endif
		if ((0 == $stat1) && (0 == $stat2)) then
			echo "PASS : the instance is frozen and the source server was killed"
		else
			echo "FAIL : the instance is not frozen or the source server is alive - see freezeon.out"
			cat freezeon.out
		endif

		echo '# Command : $MUPIP rundown -file mumps.dat in the background, killed with kill -9 once it prints MUINSTFROZEN'
		($MUPIP rundown -file mumps.dat >&! rundown_killed.outx & ; echo $! >&! rundown_killed.pid) >&! /dev/null
		set rndwnpid = `cat rundown_killed.pid`
		@ waited = 0
		while (($waited < 120) && ! { $grep -qs MUINSTFROZEN rundown_killed.outx })
			sleep 1
			@ waited++
		end
		$grep -qs MUINSTFROZEN rundown_killed.outx
		set waiting = $status
		set stat1 = 1
		if ("$rndwnpid" =~ [1-9]*) then
			kill -9 $rndwnpid
			$gtm_tst/com/wait_for_proc_to_die.csh $rndwnpid 60 >&! wait_rundown.logx
			set stat1 = $status
		endif
		if ((0 == $waiting) && (0 == $stat1)) then
			echo "PASS : MUPIP RUNDOWN waited for the freeze to be lifted and was killed"
		else
			echo "FAIL : MUPIP RUNDOWN did not print MUINSTFROZEN within 120 seconds - see rundown_killed.outx"
		endif
	else
		echo '# Kill the source server, which would otherwise keep the M process below from being the last process that'
		echo '# has the database open'
		echo '# Command : kill -9 of the source server'
		# Kill only a real process id. "kill -9 0" would kill every process of this subtest, which then hangs.
		set stat1 = 1
		if ("$srcpid" =~ [1-9]*) then
			kill -9 $srcpid
			$gtm_tst/com/wait_for_proc_to_die.csh $srcpid 60 >&! wait_src.logx
			set stat1 = $status
		endif
		if (0 == $stat1) then
			echo "PASS : the source server was killed"
		else
			echo "FAIL : the source server is alive"
		endif
		echo '# Command : $gtm_dist/mumps -run procX^ydb1438 in the background (process X : one update followed by'
		echo '#           VIEW "EPOCH", then exits) with white box test case 414 (WBTEST_SLEEP_BEFORE_RUNDOWN_HDR_FLUSH),'
		echo '#           which makes process X sleep 15 seconds while it exits, before it writes the file header'
		echo '# Command : $MUPIP replicate -source -freeze=on -comment=ydb1438 once process X sleeps'
		echo '# Command : kill -9 of process X once its sleep is done and it waits for the freeze to be lifted'
		setenv gtm_white_box_test_case_enable 1
		setenv gtm_white_box_test_case_number 414
		($gtm_dist/mumps -run procX^ydb1438 >&! procX.outx & ; echo $! >&! procX.pid) >&! /dev/null
		unsetenv gtm_white_box_test_case_enable gtm_white_box_test_case_number gtm_white_box_test_case_count
		set procXpid = `cat procX.pid`
		@ waited = 0
		while (($waited < 120) && ! { $grep -qs "WBTEST_SLEEP_BEFORE_RUNDOWN_HDR_FLUSH : sleeping" procX.outx })
			sleep 1
			@ waited++
		end
		$grep -qs "WBTEST_SLEEP_BEFORE_RUNDOWN_HDR_FLUSH : sleeping" procX.outx
		set stat1 = $status
		$MUPIP replicate -source -freeze=on -comment=ydb1438 >&! freezeon.out
		set stat2 = $status
		@ waited = 0
		while (($waited < 120) && ! { $grep -q "WBTEST_SLEEP_BEFORE_RUNDOWN_HDR_FLUSH : sleep done" procX.outx })
			sleep 1
			@ waited++
		end
		$grep -q "WBTEST_SLEEP_BEFORE_RUNDOWN_HDR_FLUSH : sleep done" procX.outx
		set stat3 = $status
		# Process X now waits for the freeze to be lifted. Make sure it is still alive a few seconds later.
		sleep 3
		set stat4 = 1
		set stat5 = 1
		if ("$procXpid" =~ [1-9]*) then
			kill -0 $procXpid >& /dev/null
			set stat4 = $status
			kill -9 $procXpid
			$gtm_tst/com/wait_for_proc_to_die.csh $procXpid 60 >&! wait_procX.logx
			set stat5 = $status
		endif
		if ((0 == $stat1) && (0 == $stat2) && (0 == $stat3) && (0 == $stat4) && (0 == $stat5)) then
			echo "PASS : process X waited for the freeze to be lifted while it exited, and was killed"
		else
			echo "FAIL : process X did not sleep, the freeze failed, or process X was not waiting - see procX.outx"
			echo "       and freezeon.out"
			cat procX.outx freezeon.out
		endif
	endif
	echo '# Command : $MUPIP replicate -source -freeze=off'
	$MUPIP replicate -source -freeze=off >&! freezeoff.out
	if (0 == $status) then
		echo "PASS : the freeze is lifted"
	else
		echo "FAIL : MUPIP REPLICATE -SOURCE -FREEZE=OFF failed - see freezeoff.out"
		cat freezeoff.out
	endif

	switch ($first)
	case 1:
		echo '# Command : $gtm_dist/mumps -run procA^ydb1438 in the background (process A : two updates, each followed'
		echo '#           by VIEW "EPOCH", which flushes the file header, then keeps the database open)'
		echo '# Command : $gtm_dist/mumps -run procB^ydb1438 once process A has done its updates (process B : one'
		echo '#           update followed by VIEW "EPOCH")'
		echo '# Before the fix : process A wrote the invalid shmid and semid of the shared memory copy of the file header'
		echo '#                  to the database file, so process B created a second shared memory for the database,'
		echo '#                  and MUPIP JOURNAL ROLLBACK and MUPIP INTEG below failed with JNLDBTNNOMATCH and'
		echo '#                  DBTNLTCTN errors'
		echo '# With the fix   : both processes use the same shared memory, and MUPIP JOURNAL ROLLBACK and MUPIP INTEG'
		echo '#                  succeed'
		($gtm_dist/mumps -run procA^ydb1438 >&! procA.out & ; echo $! >&! procA.pid) >&! /dev/null
		set procApid = `cat procA.pid`
		@ waited = 0
		while (($waited < 120) && ! -e a.done)
			sleep 1
			@ waited++
		end
		$gtm_dist/mumps -run procB^ydb1438 >&! procB.out
		set stat1 = $status
		touch b.done
		$gtm_tst/com/wait_for_proc_to_die.csh $procApid 300 >&! wait_procA.logx
		set stat2 = $status
		cat procA.out procB.out
		$grep -q "^process A : " procA.out
		set stat3 = $status
		$grep -q "^process B : " procB.out
		if ((0 == $stat1) && (0 == $stat2) && (0 == $stat3) && (0 == $status)) then
			echo "PASS : processes A and B finished"
		else
			echo "FAIL : process A or process B failed - see procA.out and procB.out"
		endif
		breaksw
	case 2:
		echo '# Before the fix : MUPIP JOURNAL ROLLBACK failed with GTMASSERT2 in a Release build, and with an assert'
		echo '#                  failure in mu_rndwn_file.c in a Debug build'
		echo '# With the fix   : MUPIP JOURNAL ROLLBACK succeeds'
		breaksw
	case 3:
		echo '# Command : $MUPIP rundown -region DEFAULT'
		echo '# Before the fix : MUPIP RUNDOWN succeeded in a Release build, and failed with an assert failure in'
		echo '#                  mu_rndwn_file.c in a Debug build'
		echo '# With the fix   : MUPIP RUNDOWN succeeds'
		$MUPIP rundown -region DEFAULT >&! rundown.out
		set stat1 = $status
		$grep -q MUFILRNDWNSUC rundown.out
		if ((0 == $stat1) && (0 == $status)) then
			echo "PASS : MUPIP RUNDOWN succeeded"
		else
			echo "FAIL : MUPIP RUNDOWN failed - see rundown.out"
			cat rundown.out
		endif
		breaksw
	endsw

	echo '# Command : $MUPIP journal -rollback -backward "*"'
	$MUPIP journal -rollback -backward "*" >&! rollback.out
	set stat1 = $status
	$grep -q "Rollback successful" rollback.out
	if ((0 == $stat1) && (0 == $status)) then
		echo "PASS : MUPIP JOURNAL ROLLBACK succeeded"
	else
		echo "FAIL : MUPIP JOURNAL ROLLBACK failed - see rollback.out"
		$grep -E -- "-[EF]-" rollback.out
	endif
	echo '# Command : $MUPIP integ -region DEFAULT'
	$MUPIP integ -region DEFAULT >&! integ.out
	set stat1 = $status
	$grep -q "No errors detected by integ" integ.out
	if ((0 == $stat1) && (0 == $status)) then
		echo "PASS : MUPIP INTEG reports no errors"
	else
		echo "FAIL : MUPIP INTEG reports errors - see integ.out"
		$grep -E -- "-[EF]-" integ.out
	endif
	if (3 < $stage) then
		# Process X was attached to the relinkctl files of the auto-relink directories (if any) and to the
		# statistics database file (if any) when it was killed, so run those down
		$gtm_tst/com/rundown_statsdb_relinkctl.csh
	endif
	cd ..
	echo
end

$gtm_tst/com/portno_release.csh
$gtm_tst/com/dbcheck.csh >&! dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
echo "# Done"
