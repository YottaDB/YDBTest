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
echo '# [YDB#1437] A process waiting for a critical section salvages it when the process that held it was  #'
echo '# killed while the instance was frozen                                                               #'
echo "#----------------------------------------------------------------------------------------------------#"
echo
echo '# A process that waits for a critical section salvages the critical section when its holder is dead. With the'
echo '# YottaDB mutex (used for the journal pool, and by default for database files) the waiting process skipped that'
echo '# salvage while the instance was frozen, so it waited until something lifted the freeze, and forever if the dead'
echo '# holder was the process that froze the instance.'
echo '# Stage 1 kills a MUPIP REPLICATE -SOURCE -FREEZE=ON that holds the journal pool critical section after setting'
echo '# the freeze. Stage 2 runs another one, which waits for that critical section. Stage 3 kills a DSE that holds the'
echo '# critical section of DEFAULT, and stage 4 runs a process that waits for that critical section.'
echo

# One region and no statistics database. The source server must not turn on a random fake ENOSPC (which would
# freeze the instance by itself). The instance file is created without -qdbrundown.
setenv gtm_test_spanreg 0
setenv gtm_test_jnl NON_SETJNL
unsetenv gtm_statshare ydb_statshare
unsetenv gtm_db_counter_sem_incr
setenv gtm_test_fake_enospc 0
setenv gtm_custom_errors $gtm_tools/custom_errors_sample.txt
setenv gtm_repl_instance mumps.repl
echo "setenv gtm_test_spanreg 0"				>> settings.csh
echo "setenv gtm_test_jnl NON_SETJNL"				>> settings.csh
echo "unsetenv gtm_statshare ydb_statshare"			>> settings.csh
echo "unsetenv gtm_db_counter_sem_incr"				>> settings.csh
echo "setenv gtm_test_fake_enospc 0"				>> settings.csh
echo "setenv gtm_custom_errors $gtm_custom_errors"		>> settings.csh
echo "setenv gtm_repl_instance mumps.repl"			>> settings.csh
source $gtm_tst/com/gtm_test_setbeforeimage.csh
$gtm_tst/com/dbcreate.csh mumps >&! dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif

echo '# Set up a replication instance with a passive source server, and turn on instance freeze for DEFAULT'
echo '# Command : $MUPIP replicate -instance_create -name=INSTA'
$MUPIP replicate -instance_create -name=INSTA >&! instcreate.out
set stat1 = $status
echo '# Command : $MUPIP set -journal=enable,on,before -replication=on -region DEFAULT'
$MUPIP set -journal=enable,on,before -replication=on -region DEFAULT >&! setrepl.out
set stat2 = $status
echo '# Command : $MUPIP set -inst_freeze_on_error -region DEFAULT'
$MUPIP set -inst_freeze_on_error -region DEFAULT >&! setfreeze.out
set stat3 = $status
echo '# Command : $MUPIP replicate -source -start -passive -instsecondary=INSTB -buffsize=1048576 -log=src.log'
$MUPIP replicate -source -start -passive -instsecondary=INSTB -buffsize=1048576 -log=src.log >&! srcstart.out
set stat4 = $status
if ((0 == $stat1) && (0 == $stat2) && (0 == $stat3) && (0 == $stat4)) then
	echo "PASS : the instance is set up and the source server is running"
else
	echo "FAIL : the setup failed - see instcreate.out, setrepl.out, setfreeze.out and srcstart.out"
	cat instcreate.out setrepl.out setfreeze.out srcstart.out
endif
echo

echo '# Stage 1 : kill a MUPIP REPLICATE -SOURCE -FREEZE=ON while it holds the journal pool critical section, after it'
echo '#           has set the freeze'
echo '# Command : $MUPIP replicate -source -freeze=on -comment="stage 1" under gdb, killed at its call of rel_lock()'
echo '#           that releases the journal pool critical section after setting the freeze'
# gdb stops in rel_lock() only when called from gtmsource_setfreeze() (or from gtmsource(), into which a Release
# build can inline gtmsource_setfreeze()), and kills MUPIP there. Only function names are used, as Release builds
# have no debug information for gdb.
cat > gdb_freeze.cmd << 'CAT_EOF'
set breakpoint pending on
set confirm off
set pagination off
python
class FreezeRelLock(gdb.Breakpoint):
	def stop(self):
		caller = gdb.selected_frame().older()
		return (caller is not None) and (caller.name() in ("gtmsource_setfreeze", "gtmsource"))
FreezeRelLock("rel_lock")
end
run
python open("freezer.pid", "w").write(str(gdb.selected_inferior().pid) + "\n")
kill
quit
'CAT_EOF'
# The output of gdb changes from run to run and is not compared, so it goes to a .outx file
gdb -batch -x gdb_freeze.cmd --args $MUPIP replicate -source -freeze=on -comment="stage 1" >&! gdb_freeze.outx
echo '# Command : $MUPIP replicate -source -freeze'
$MUPIP replicate -source -freeze >&! showfreeze1.out
set freezerpid = `cat freezer.pid`
$gtm_tst/com/is_proc_alive.csh $freezerpid isprocalive_freezer.logx
set alive = $status
$grep -q "Instance Freeze: ON" showfreeze1.out
set frozen = $status
$grep -q "Freeze Comment: stage 1" showfreeze1.out
set comment = $status
if (("0" != "$freezerpid") && (0 != $alive) && (0 == $frozen) && (0 == $comment)) then
	echo "PASS : the instance is frozen with comment [stage 1], and the MUPIP that froze it was killed"
else
	echo "FAIL : expected a frozen instance with comment [stage 1] and a killed MUPIP - see showfreeze1.out and"
	echo "       gdb_freeze.outx"
	cat showfreeze1.out
endif
echo

echo '# Stage 2 : another process waits for the journal pool critical section held by the killed MUPIP'
echo '# Command : $MUPIP replicate -source -freeze=on -comment="stage 2", waiting up to 120 seconds for it to finish'
echo '# Before the fix : MUPIP waited for the critical section until something lifted the freeze, so it was still'
echo '#                  running after 120 seconds and the line below was a FAIL line'
echo '# With the fix   : MUPIP salvages the critical section, sets the freeze comment and exits'
($MUPIP replicate -source -freeze=on -comment="stage 2" >&! freeze2.out & ; echo $! >&! freeze2.pid) >&! /dev/null
set freeze2pid = `cat freeze2.pid`
$gtm_tst/com/wait_for_proc_to_die.csh $freeze2pid 120 >&! wait_freeze2.logx
if (0 == $status) then
	echo "PASS : MUPIP REPLICATE -SOURCE -FREEZE=ON finished"
else
	echo "FAIL : MUPIP REPLICATE -SOURCE -FREEZE=ON was still waiting after 120 seconds"
	# Lift the freeze from here, so the waiting MUPIP salvages the critical section and the later stages can run
	$MUPIP replicate -source -freeze=off >&! freezeoff2.out
	$gtm_tst/com/wait_for_proc_to_die.csh $freeze2pid 120 >&! wait_freeze2b.logx
	$MUPIP replicate -source -freeze=on -comment="stage 2" >&! freeze2b.out
endif
echo '# Command : $MUPIP replicate -source -freeze'
$MUPIP replicate -source -freeze >&! showfreeze2.out
$grep -q "Freeze Comment: stage 2" showfreeze2.out
if (0 == $status) then
	echo "PASS : the instance is frozen with comment [stage 2]"
else
	echo "FAIL : the instance is not frozen with comment [stage 2] - see showfreeze2.out"
	cat showfreeze2.out
endif
echo

echo '# Stage 3 : kill a DSE that holds the critical section of DEFAULT, while the instance is frozen'
echo '# Command : $DSE with [crit -seize] and then [spawn "exec sleep 600"], killed with kill -9 once DSE has seized'
echo '#           the critical section'
cat > dse_holder.cmd << CAT_EOF
crit -seize
spawn "exec sleep 600"
CAT_EOF
# The output of DSE has prompts that end without a new line when DSE is killed, so it goes to a .outx file
($DSE < dse_holder.cmd >&! dse_holder.outx & ; echo $! >&! dse_holder.pid) >&! /dev/null
set dsepid = `cat dse_holder.pid`
@ waited = 0
# The background DSE can create dse_holder.outx after the first check, so -s suppresses the message for a missing file
while (($waited < 120) && ! { $grep -qs "Seized write critical section" dse_holder.outx })
	sleep 1
	@ waited++
end
# The shell that SPAWN runs exec()s sleep, so the only child of DSE is the sleep process
set sleeppid = `pgrep -P $dsepid`
kill -9 $dsepid $sleeppid
$gtm_tst/com/wait_for_proc_to_die.csh $dsepid 60 >&! wait_dse.logx
set dead = $status
$grep -q "Seized write critical section" dse_holder.outx
if ((0 == $status) && (0 == $dead)) then
	echo "PASS : DSE seized the critical section of DEFAULT and was killed"
else
	echo "FAIL : DSE did not seize the critical section of DEFAULT or was not killed - see dse_holder.outx"
endif
echo

echo '# Stage 4 : another process waits for the critical section of DEFAULT held by the killed DSE'
echo '# Command : $gtm_dist/mumps -run probe^ydb1437 ($VIEW("PROBECRIT","DEFAULT"), which takes and releases the'
echo '#           critical section), then $DSE dump -fileheader -all every second for up to 120 seconds, until the'
echo '#           [WcBlocked mutexsalvage] counter of the file header (salvages of the critical section) is 1'
echo '# Before the fix : the process waited for the critical section until something lifted the freeze, so the counter'
echo '#                  stayed 0 and the first line below was a FAIL line'
echo '# With the fix   : the process salvages the critical section, then waits for the freeze to be lifted before it'
echo '#                  opens the journal file, and finishes once MUPIP REPLICATE -SOURCE -FREEZE=OFF has run'
($gtm_dist/mumps -run probe^ydb1437 >&! probe.out & ; echo $! >&! probe.pid) >&! /dev/null
set probepid = `cat probe.pid`
@ waited = 0
set salvaged = 0
while ($waited < 120)
	$DSE dump -fileheader -all >&! dse_dump.outx
	set salvaged = `$tst_awk '/WcBlocked mutexsalvage/ {print strtonum($3)}' dse_dump.outx`
	if ("" == "$salvaged") set salvaged = 0
	if (0 != $salvaged) break
	sleep 1
	@ waited++
end
if (1 == $salvaged) then
	echo "PASS : the waiting process salvaged the critical section of DEFAULT"
else
	echo "FAIL : the [WcBlocked mutexsalvage] counter is [$salvaged] after $waited seconds, expected 1"
endif
echo '# Command : $MUPIP replicate -source -freeze=off'
$MUPIP replicate -source -freeze=off >&! freezeoff4.out
$gtm_tst/com/wait_for_proc_to_die.csh $probepid 120 >&! wait_probe.logx
if (0 == $status) then
	cat probe.out
	echo "PASS : the process finished after the freeze was lifted"
else
	echo "FAIL : the process was still running 120 seconds after the freeze was lifted"
endif
echo

echo '# Command : $MUPIP replicate -source -shutdown -timeout=0'
$MUPIP replicate -source -shutdown -timeout=0 >&! srcstop.out
$gtm_tst/com/dbcheck.csh >&! dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
echo "# Done"
