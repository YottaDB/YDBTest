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
echo '# [YDB#1500] A MUPIP JOURNAL RECOVER or ROLLBACK that follows an interrupted one leaves no database  #'
echo '# integrity errors                                                                                   #'
echo "#----------------------------------------------------------------------------------------------------#"
echo
echo '# A MUPIP JOURNAL RECOVER or ROLLBACK runs down the shared memory that an interrupted MUPIP JOURNAL RECOVER'
echo '# or ROLLBACK left behind. That rundown discards the database blocks in the cache, as the recovery restores'
echo '# the database from the journal files, but wrote the file header and the master map from shared memory to'
echo '# the database file. Those reflect updates of the interrupted forward phase whose blocks were discarded: a'
echo '# KILL-in-progress count, and a master map that marks a local bitmap that is full on disk as having free'
echo '# blocks. After the recovery, MUPIP INTEG then reported MUKILLIP and INTEGERRS.'
echo '# Each stage fills local bitmap block 0 with ^a, does a KILL ^a, runs a recovery under gdb that gdb kills once'
echo '# the forward phase has replayed the KILL (at the end of gvcst_bmp_mark_free()), runs the same recovery again,'
echo '# and checks that MUPIP INTEG reports no errors. Stage 1 runs MUPIP JOURNAL RECOVER, stage 2 MUPIP JOURNAL'
echo '# ROLLBACK. Each stage runs in its own directory with its own database.'
echo

# One region with 1024-byte blocks, so that 512 blocks (one local bitmap) fill quickly, and enough blocks that the
# database does not need to extend. No statistics database. Recovery in one process, so that gdb stops the process
# that replays the KILL. No random fake ENOSPC in the source server of stage 2.
setenv gtm_test_spanreg 0
setenv gtm_test_jnl NON_SETJNL
setenv test_encryption NON_ENCRYPT	# The stages run in subdirectories, which have no encryption configuration file
unsetenv gtm_statshare ydb_statshare
unsetenv ydb_mupjnl_parallel
setenv gtm_mupjnl_parallel 1
setenv gtm_test_fake_enospc 0
setenv gtmgbldir mumps.gld
echo "setenv gtm_test_spanreg 0"		>> settings.csh
echo "setenv gtm_test_jnl NON_SETJNL"		>> settings.csh
echo "setenv test_encryption NON_ENCRYPT"	>> settings.csh
echo "unsetenv gtm_statshare ydb_statshare"	>> settings.csh
echo "unsetenv ydb_mupjnl_parallel"		>> settings.csh
echo "setenv gtm_mupjnl_parallel 1"		>> settings.csh
echo "setenv gtm_test_fake_enospc 0"		>> settings.csh
echo "setenv gtmgbldir mumps.gld"		>> settings.csh
source $gtm_tst/com/gtm_test_setbeforeimage.csh	# BG access method, as MM does not allow BEFORE_IMAGE journaling
$gtm_tst/com/dbcreate.csh mumps 1 -block_size=1024 -record_size=900 -allocation=2000 >&! dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
# The active source server of stage 2 connects to this port, where no receiver server listens
source $gtm_tst/com/portno_acquire.csh >>& portno.out
# Each stage starts from a copy of the new database. The global directory names the database file relative to the
# current directory, so the copy in each stage directory uses the database file of that directory.
foreach stage (1 2)
	mkdir stage$stage
	cp mumps.gld mumps.dat stage$stage
end

# gdb kills the recovery with SIGKILL once the forward phase has replayed the KILL
cat > gdb.cmd << CAT_EOF
set breakpoint pending on
set confirm off
set pagination off
handle SIGALRM SIGUSR1 SIGCHLD nostop noprint pass
break gvcst_bmp_mark_free
run
finish
kill
quit
CAT_EOF

foreach stage (1 2)
	cd stage$stage
	echo "# Command : cd stage$stage"
	if (1 == $stage) then
		echo '# Stage 1 : MUPIP JOURNAL RECOVER after an interrupted MUPIP JOURNAL RECOVER'
		echo '# Command : $MUPIP set -journal=enable,on,before -region DEFAULT'
		$MUPIP set -journal=enable,on,before -region DEFAULT >&! jnlon.out
		set stat1 = $status
		set stat2 = 0
	else
		echo '# Stage 2 : MUPIP JOURNAL ROLLBACK after an interrupted MUPIP JOURNAL ROLLBACK'
		setenv gtm_repl_instance mumps.repl
		echo '# Set up a replication instance with an active source server'
		echo '# Command : $MUPIP replicate -instance_create -name=INSTA'
		$MUPIP replicate -instance_create -name=INSTA >&! instcreate.out
		set stat1 = $status
		echo '# Command : $MUPIP set -journal=enable,on,before -replication=on -region DEFAULT'
		$MUPIP set -journal=enable,on,before -replication=on -region DEFAULT >&! jnlon.out
		@ stat1 = $stat1 + $status
		echo '# Command : $MUPIP replicate -source -start -secondary=localhost:$portno -instsecondary=INSTB'
		echo '#           -buffsize=1048576 -log=src.log'
		$MUPIP replicate -source -start -secondary=localhost:$portno -instsecondary=INSTB -buffsize=1048576	\
			-log=src.log >&! srcstart.out
		set stat2 = $status
	endif
	if ((0 == $stat1) && (0 == $stat2)) then
		echo "PASS : journaling is on"
	else
		echo "FAIL : the setup failed - see jnlon.out, instcreate.out and srcstart.out"
		cat jnlon.out
		if (-e instcreate.out) cat instcreate.out
		if (-e srcstart.out) cat srcstart.out
	endif

	echo '# Fill local bitmap block 0 with ^a (1600 nodes of 300 bytes)'
	echo '# Command : $gtm_dist/mumps -run %XCMD '"'"'for i=1:1:1600 set ^a(i)=$justify(i,300)'"'"
	$gtm_dist/mumps -run %XCMD 'for i=1:1:1600 set ^a(i)=$justify(i,300)'
	if (1 == $stage) then
		# The recovery starts at a time between the SETs and the KILL, so the forward phase replays only the KILL
		sleep 2
		set since = `date +"%d-%b-%Y %H:%M:%S"`
		sleep 2
		echo '# Command : $gtm_dist/mumps -run %XCMD '"'"'kill ^a'"'"
		$gtm_dist/mumps -run %XCMD 'kill ^a'
		set recname = "MUPIP JOURNAL RECOVER"
		set rectext = "Recover successful"
	else
		# A journal file switch, so the backward phase of the rollback turns around after the SETs. The SETs have
		# sequence numbers 1 to 1600, the KILL 1601 and the SET of ^z 1602, so a rollback to sequence number 1602
		# replays the KILL in its forward phase.
		echo '# Command : $MUPIP set -journal=enable,on,before -region DEFAULT'
		$MUPIP set -journal=enable,on,before -region DEFAULT >&! jnlswitch.out
		if ($status) then
			echo "# The journal file switch failed. Output follows."
			cat jnlswitch.out
		endif
		echo '# Command : $gtm_dist/mumps -run %XCMD '"'"'kill ^a  set ^z=1'"'"
		$gtm_dist/mumps -run %XCMD 'kill ^a  set ^z=1'
		echo '# Command : $MUPIP replicate -source -shutdown -timeout=0'
		$MUPIP replicate -source -shutdown -timeout=0 >&! srcstop.out
		if ($status) then
			echo "# The source server shutdown failed. Output follows."
			cat srcstop.out
		endif
		set recname = "MUPIP JOURNAL ROLLBACK"
		set rectext = "Rollback successful"
	endif

	echo "# Run [$recname] under gdb, which kills the process once the forward phase has replayed the KILL"
	# The output of gdb has the output of MUPIP, which is not compared, and lines of gdb that change from run to
	# run, so it goes to a .outx file and not a .out file (the framework scans .out files for errors).
	if (1 == $stage) then
		gdb -batch -x ../gdb.cmd --args $MUPIP journal -recover -backward -since="$since" "*" >&! gdb.outx
	else
		gdb -batch -x ../gdb.cmd --args $MUPIP journal -rollback -backward -resync=1602 "*" >&! gdb.outx
	endif
	$grep -q "^Breakpoint 1, gvcst_bmp_mark_free" gdb.outx
	if (0 == $status) then
		echo "PASS : gdb stopped $recname in gvcst_bmp_mark_free() and killed the process"
	else
		echo "FAIL : gdb did not stop $recname in gvcst_bmp_mark_free() - see stage$stage/gdb.outx"
	endif

	echo "# Run [$recname] again"
	if (1 == $stage) then
		$MUPIP journal -recover -backward -since="$since" "*" >&! recover.outx
	else
		$MUPIP journal -rollback -backward -resync=1602 "*" >&! recover.outx
	endif
	$grep -q "%YDB-S-JNLSUCCESS, $rectext" recover.outx
	if (0 == $status) then
		echo "PASS : $recname succeeded"
	else
		echo "FAIL : $recname did not succeed. Output follows."
		cat recover.outx
	endif

	echo '# Before the fix : MUPIP INTEG reported MUKILLIP and INTEGERRS here'
	echo '# With the fix : MUPIP INTEG reports no errors'
	echo '# Command : $MUPIP integ -region DEFAULT'
	# Before the fix, MUPIP INTEG reports MUKILLIP and INTEGERRS here, which this check reports, so the output goes
	# to a .outx file and not a .out file.
	$MUPIP integ -region DEFAULT >&! integ.outx
	$grep -q "No errors detected by integ" integ.outx
	if (0 == $status) then
		echo "PASS : MUPIP INTEG reports no errors"
	else
		echo "FAIL : MUPIP INTEG reports errors. Output follows."
		$grep -E "%YDB-[EWF]-" integ.outx
	endif
	unsetenv gtm_repl_instance
	cd ..
	echo
end

$gtm_tst/com/dbcheck.csh >&! dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
