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
#
# Helper for the updproc_trigfail_*-ydb1477 subtests.
# Usage : updproc_trigfail_pair-ydb1477.csh <dir> <version of A> <version of B> <B is supplementary: 0 or 1> <label> <reason> <port>
# Creates the originating instance INSTA in <dir>/A and the replicating instance INSTB in <dir>/B, starts replication from A
# to B, runs <label>^ydb1477 on A (a trigger definition change that B cannot apply, followed by a SET of ^last), and checks
# that the update process of B stops with an UPDTRIGFAIL error after writing <reason> to its log, and applies nothing.

set dir = $1
set verA = $2
set verB = $3
set suppl = $4
set label = $5
set reason = "$6"
set port = $7
set top = `pwd`

mkdir $dir $dir/A $dir/B
setenv gtm_repl_instance mumps.repl
setenv gtmgbldir mumps.gld

foreach side (A B)
	cd $top/$dir/$side
	if ("A" == $side) then
		set ver = $verA
	else
		set ver = $verB
	endif
	source $gtm_tst/com/switch_gtm_version.csh $ver $tst_image
	cp $gtm_tst/$tst/inref/ydb1477.m .
	$GDE change -segment DEFAULT -file=mumps.dat >&! gde.out
	$MUPIP create >&! create.out
	if (("B" == $side) && $suppl) then
		$MUPIP replicate -instance_create -name=INST$side -supplementary >&! instcreate.out
	else
		$MUPIP replicate -instance_create -name=INST$side >&! instcreate.out
	endif
	$MUPIP set -journal=enable,on,before -replication=on -region DEFAULT >&! setrepl.out
	if ("A" == $side) then
		$MUPIP replicate -source -start -secondary="$tst_org_host":$port -instsecondary=INSTB -buffsize=1048576	\
			-log=src.log >&! srcstart.out
	else if ($suppl) then
		# A supplementary instance can have its own updates, so it gets its own trigger named dd before replication starts
		$MUPIP replicate -source -start -passive -instsecondary=INSTC -updok -buffsize=1048576 -log=src.log	\
			>&! srcstart.out
		$gtm_exe/mumps -run local^ydb1477 >&! local.out
		echo "B (before replication starts) : `cat local.out`"
		cd $top/$dir/A
		source $gtm_tst/com/switch_gtm_version.csh $verA $tst_image
		$MUPIP backup -replinstance=$top/$dir/B/A.repl >&! backup.out
		cd $top/$dir/B
		source $gtm_tst/com/switch_gtm_version.csh $verB $tst_image
		$MUPIP replicate -receiver -start -listenport=$port -buffsize=1048576 -log=rcvr.log -updateresync=A.repl	\
			-initialize >&! rcvrstart.out
	else
		$MUPIP replicate -source -start -passive -instsecondary=INSTC -buffsize=1048576 -log=src.log >&! srcstart.out
		$MUPIP replicate -receiver -start -listenport=$port -buffsize=1048576 -log=rcvr.log >&! rcvrstart.out
	endif
end
cd $top/$dir
foreach f (A/create.out A/instcreate.out A/setrepl.out A/srcstart.out B/create.out B/instcreate.out B/setrepl.out	\
		B/srcstart.out B/rcvrstart.out)
	$grep -E -- "-[EF]-" $f >& /dev/null
	if (! $status) then
		echo "FAIL : the replication setup failed - see $dir/$f. Output follows."
		cat $f
	endif
end

cd $top/$dir/A
source $gtm_tst/com/switch_gtm_version.csh $verA $tst_image
$gtm_exe/mumps -run $label^ydb1477 >&! $label.out
echo "A : `cat $label.out`"

# Wait until the update process of B stops, or until B has ^last (what happens before the fix in some cases)
cd $top/$dir/B
source $gtm_tst/com/switch_gtm_version.csh $verB $tst_image
@ i = 0
while ($i < 120)
	$grep -qE "UPDTRIGFAIL|GTMASSERT|Update process exiting" rcvr.log.updproc >& /dev/null
	if (! $status) break
	$gtm_exe/mumps -run applied^ydb1477 >& /dev/null
	if (! $status) break
	sleep 1
	@ i++
end
sleep 1
$gtm_exe/mumps -run check^ydb1477 >&! check.out
$grep -q '^$data(^z)=0 $data(^last)=0$' check.out
if (! $status) then
	echo "PASS : B applied neither ^last nor any update of the failing transaction"
else
	echo "FAIL : B applied updates from A - see $dir/B/check.out. Output follows."
	cat check.out
endif
$grep -q '^triggers on ^x1, ^a and ^e : (end of list)$' check.out
if (! $status) then
	echo "PASS : B has none of the triggers of A"
else
	echo "FAIL : B has a trigger of A - see $dir/B/check.out. Output follows."
	cat check.out
endif
$grep -qF "$reason" rcvr.log.updproc
if (! $status) then
	echo "PASS : the update process log has the reason : $reason"
else
	echo "FAIL : the update process log does not have the reason : $reason"
endif
set nbad = `$grep -c "> Bad trans :: bad_trans_type" rcvr.log.updproc`
if (2 == $nbad) then
	echo "PASS : the update process rejected the transaction twice (the first time asking for it to be sent again)"
else
	echo "FAIL : the update process rejected the transaction $nbad times, expected 2 - see $dir/B/rcvr.log.updproc"
endif
$grep -q "YDB-E-UPDTRIGFAIL, Update Process could not apply the trigger definition change in the transaction with journal sequence number 0x0000000000000001" rcvr.log.updproc
if (! $status) then
	echo "PASS : the update process stopped with an UPDTRIGFAIL error for journal sequence number 1"
	$gtm_tst/com/check_error_exist.csh rcvr.log.updproc UPDTRIGFAIL >& /dev/null
else
	echo "FAIL : the update process log has no UPDTRIGFAIL error - see $dir/B/rcvr.log.updproc. Its errors follow."
	$grep -E -- "-[EF]-" rcvr.log.updproc
endif

# Shut down the servers and run down the databases
$MUPIP replicate -receiver -shutdown -timeout=0 >&! rcvrstop.out
$MUPIP replicate -source -shutdown -timeout=0 >&! srcstop.out
$MUPIP rundown -region DEFAULT >&! rundown.out
cd $top/$dir/A
source $gtm_tst/com/switch_gtm_version.csh $verA $tst_image
$MUPIP replicate -source -shutdown -timeout=0 >&! srcstop.out
$MUPIP rundown -region DEFAULT >&! rundown.out
cd $top
source $gtm_tst/com/switch_gtm_version.csh $tst_ver $tst_image
