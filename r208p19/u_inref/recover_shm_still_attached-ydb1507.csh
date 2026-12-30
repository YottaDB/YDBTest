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
echo "#----------------------------------------------------------------------------------------------------------------------#"
echo "# [YDB#1507] Test a MUPIP JOURNAL RECOVER leaves a usable database if a child process still has shared memory attached #"
echo "#----------------------------------------------------------------------------------------------------------------------#"
echo
echo '# A child process of a MUPIP JOURNAL RECOVER with the PARALLEL qualifier has the shared memory of the database attached,'
echo '# and the attach can last for a short time after the child process exited. If RECOVER closed the database at that time,'
echo '# RECOVER did not remove the shared memory.'
echo '#'
echo '# White-box case 432 (WBTEST_RECOVER_SHM_STILL_ATTACHED) makes RECOVER fork a child process that has the shared memory'
echo '# attached for 3 seconds, right before RECOVER checks if another process has the shared memory attached.'
echo '#'
echo '# Before the fix : RECOVER -FORWARD reports success, but the shared memory still has a file header that says the database is'
echo '#                  corrupt, so every update fails with a DBFLCORRP error (a Debug build fails an assert in RECOVER instead)'
echo '# With the fix   : RECOVER removes the shared memory, and updates work'
echo '#'
echo '# A MUPIP JOURNAL ROLLBACK did the same with the shared memory of the Journal Pool, if instance freeze on error is configured'
echo '# and a killed Source Server left the Journal Pool behind. The white-box case makes ROLLBACK fork a child process at that'
echo '# point too.'
echo

# One region, with before image journaling for RECOVER -BACKWARD, and no random fake ENOSPC. A big random value of
# gtm_db_counter_sem_incr could make the counter semaphore overflow when the Source Server of stage 3 starts.
setenv gtm_test_spanreg 0
setenv gtm_test_jnl NON_SETJNL
setenv gtm_test_fake_enospc 0
unsetenv gtm_statshare ydb_statshare
unsetenv gtm_db_counter_sem_incr
echo "setenv gtm_test_spanreg 0"		>> settings.csh
echo "setenv gtm_test_jnl NON_SETJNL"		>> settings.csh
echo "setenv gtm_test_fake_enospc 0"		>> settings.csh
echo "unsetenv gtm_statshare ydb_statshare"	>> settings.csh
echo "unsetenv gtm_db_counter_sem_incr"	>> settings.csh
source $gtm_tst/com/gtm_test_setbeforeimage.csh
$gtm_tst/com/dbcreate.csh mumps >&! dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
echo '# Command : $MUPIP set -journal=enable,on,before -region DEFAULT'
$MUPIP set -journal=enable,on,before -region DEFAULT >&! jnlon.out
if ($status) then
	echo "FAIL : MUPIP SET -JOURNAL failed. Output follows."
	cat jnlon.out
endif
echo '# Save a copy of the database file, for RECOVER -FORWARD to start from, and then do 100 updates'
cp mumps.dat bak_mumps.dat
$gtm_dist/mumps -run updates^ydb1507 1 100
echo

@ stage = 0
foreach direction (forward backward)
	@ stage = $stage + 1
	echo "# Stage $stage : MUPIP JOURNAL RECOVER -${direction}"
	if ("forward" == $direction) then
		cp bak_mumps.dat mumps.dat
		set qual = "-forward"
		set journal = "mumps.mjl"
	else
		# RECOVER -FORWARD turned journaling off
		$MUPIP set -journal=enable,on,before -region DEFAULT >&! jnlon2.out
		set since = `$gtm_dist/mumps -run %XCMD 'write $zdate($horolog,"DD-MON-YEAR 24:60:SS")'`
		$gtm_dist/mumps -run updates^ydb1507 101 200
		set qual = "-backward -since="'"'"$since"'"'
		set journal = '*'
	endif
	echo '# Command : $MUPIP journal -recover '"-$direction"
	setenv gtm_white_box_test_case_enable 1
	setenv gtm_white_box_test_case_number 432
	set noglob
	eval '$MUPIP journal -recover '"$qual"' "'"$journal"'"' >&! recover_$direction.out
	set stat = $status
	unset noglob
	unsetenv gtm_white_box_test_case_enable
	unsetenv gtm_white_box_test_case_number
	$grep -q "YDB-S-JNLSUCCESS, Recover successful" recover_$direction.out
	if ((0 == $stat) && (0 == $status)) then
		echo "PASS : RECOVER was successful"
	else
		echo "FAIL : RECOVER failed with exit status $stat - see recover_$direction.out"
	endif
	$grep -q "YDB-I-IPCNOTDEL" recover_$direction.out
	if (0 != $status) then
		echo "PASS : no IPCNOTDEL message"
	else
		echo "FAIL : IPCNOTDEL message - see recover_$direction.out"
	endif
	@ last = $stage * 100
	echo '# Check the recovered updates, do an update, and check that a later process sees the update'
	$gtm_dist/mumps -run verify^ydb1507 $last >&! update_$direction.out
	$gtm_dist/mumps -run check^ydb1507 $last >&! check_$direction.out
	if (("OK" == "`cat update_$direction.out`") && ("OK" == "`cat check_$direction.out`")) then
		echo "PASS : exactly the $last recovered nodes of each global are there, and the update after RECOVER worked"
	else
		echo "FAIL : see update_$direction.out and check_$direction.out. Output follows."
		cat update_$direction.out check_$direction.out
		$MUPIP rundown -region DEFAULT -override >&! rundown_$direction.outx
	endif
	echo
end
echo "# Stage 3 : MUPIP JOURNAL ROLLBACK -backward -parallel=2 with a Journal Pool that a killed Source Server left behind"
mkdir stage3
cd stage3
echo '# Set up a replication instance with 2 regions, instance freeze on error, and a passive Source Server. Then do 100 updates.'
setenv gtm_repl_instance mumps.repl
setenv gtmgbldir mumps.gld
if ($?gtm_custom_errors) then
	set save_custom_errors = "$gtm_custom_errors"
endif
setenv gtm_custom_errors $gtm_tools/custom_errors_sample.txt
cat >&! gde.cmd << GDE_EOF
change -segment DEFAULT -file=mumps.dat
add -name y* -region=AREG
add -region AREG -dynamic=ASEG
add -segment ASEG -file=a.dat
exit
GDE_EOF
$GDE < gde.cmd >&! gde.out
set stat = $status
$MUPIP create >&! create.out
@ stat = $stat + $status
$MUPIP replicate -instance_create -name=INSTA >&! instcreate.out
@ stat = $stat + $status
$MUPIP set -journal=enable,on,before -replication=on -region "*" >&! setrepl.out
@ stat = $stat + $status
$MUPIP set -inst_freeze_on_error -region "*" >&! setfreeze.out
@ stat = $stat + $status
$MUPIP replicate -source -start -passive -updok -instsecondary=INSTB -buffsize=1048576 -log=src.log >&! srcstart.out
@ stat = $stat + $status
$gtm_dist/mumps -run updates^ydb1507 1 100 >&! updates.out
@ stat = $stat + $status
set srcpid = `$MUPIP replicate -source -checkhealth |& $tst_awk '/Source server is alive/ {print $2; exit}'`
if ((0 == $stat) && ("$srcpid" =~ [1-9]*)) then
	echo "PASS : the instance is set up and the Source Server is running"
	echo '# Command : kill -9 of the Source Server'
	kill -9 $srcpid
	$gtm_tst/com/wait_for_proc_to_die.csh $srcpid 60 >&! wait_src.logx
else
	echo "FAIL : the setup failed. Output follows."
	cat gde.out create.out instcreate.out setrepl.out setfreeze.out srcstart.out updates.out
endif
echo '# Command : $MUPIP journal -rollback -backward -parallel=2 "*"'
setenv gtm_white_box_test_case_enable 1
setenv gtm_white_box_test_case_number 432
$MUPIP journal -rollback -backward -parallel=2 "*" >&! rollback.out
set stat = $status
unsetenv gtm_white_box_test_case_enable
unsetenv gtm_white_box_test_case_number
$grep -q "YDB-S-JNLSUCCESS, Rollback successful" rollback.out
if ((0 == $stat) && (0 == $status)) then
	echo "PASS : ROLLBACK was successful"
else
	echo "FAIL : ROLLBACK failed with exit status $stat - see stage3/rollback.out"
endif
$grep -q "YDB-I-IPCNOTDEL" rollback.out
if (0 != $status) then
	echo "PASS : no IPCNOTDEL message"
else
	echo "FAIL : IPCNOTDEL message - see stage3/rollback.out"
endif
$grep -q "YDB-I-MUJPOOLRNDWNSUC" rollback.out
if (0 == $status) then
	echo "PASS : ROLLBACK removed the Journal Pool"
else
	echo "FAIL : ROLLBACK did not remove the Journal Pool - see stage3/rollback.out"
endif
$MUPIP replicate -editinstance -show mumps.repl >&! show.out
$grep -qE "HDR +Crash +FALSE|^ *Crash +FALSE" show.out
if (0 == $status) then
	echo "PASS : the replication instance file is not marked as crashed"
else
	echo "FAIL : the replication instance file is marked as crashed - see stage3/show.out"
endif
echo '# Start the Source Server, check the updates, do an update, and check that a later process sees the update'
$MUPIP replicate -source -start -passive -updok -instsecondary=INSTB -buffsize=1048576 -log=src2.log >&! srcstart2.out
if (0 == $status) then
	echo "PASS : the Source Server started"
else
	echo "FAIL : the Source Server did not start. Output follows."
	cat srcstart2.out
endif
$gtm_dist/mumps -run verify^ydb1507 100 >&! update.out
$gtm_dist/mumps -run check^ydb1507 100 >&! check.out
if (("OK" == "`cat update.out`") && ("OK" == "`cat check.out`")) then
	echo "PASS : exactly the 100 nodes of each global are there, and the update after ROLLBACK worked"
else
	echo "FAIL : see stage3/update.out and stage3/check.out. Output follows."
	cat update.out check.out
endif
$MUPIP replicate -source -shutdown -timeout=0 >&! srcshut.out
$MUPIP integ -region "*" >&! integ.out
if (0 == $status) then
	echo "PASS : no database integrity errors"
else
	echo "FAIL : database integrity errors - see stage3/integ.out"
	$MUPIP rundown -region "*" -override >&! rundown.outx
endif
cd ..
unsetenv gtm_repl_instance
unsetenv gtm_custom_errors
if ($?save_custom_errors) then
	setenv gtm_custom_errors "$save_custom_errors"
endif
setenv gtmgbldir mumps.gld
echo
# The last child process of RECOVER or ROLLBACK exits after 3 seconds. Wait for that, so that no process of this subtest is
# left at the end.
sleep 4
$gtm_tst/com/dbcheck.csh >&! dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
