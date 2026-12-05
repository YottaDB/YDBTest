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

echo "#-----------------------------------------------------------------------------------------------------------#"
echo "# [YDB#1429] MUPIP REORG -UPGRADE works when ydb_app_ensures_isolation names a global that spans regions     #"
echo "#-----------------------------------------------------------------------------------------------------------#"
echo

# A V6 database has three regions AREG, BREG and DEFAULT, and the global ^x spans AREG and BREG.
# MUPIP REORG -UPGRADE with ydb_app_ensures_isolation="^x" used to terminate with a SIG-11 (Release build) or fail
# the assert (cs_addrs == gv_target->gd_csa) in sr_port/gvcst_root_search.c (Debug build), leaving BREG and DEFAULT
# not upgraded. This subtest checks that all three regions are upgraded.

setenv gtm_test_spanreg 0		# This subtest sets up its own global spanning regions
setenv gtm_test_use_V6_DBs 0		# This subtest creates its V6 database itself
setenv gtm_test_jnl NON_SETJNL
setenv test_encryption NON_ENCRYPT	# The database is created without dbcreate.csh, so with no encryption setup
source $gtm_tst/com/unset_ydb_env_var.csh ydb_statshare gtm_statshare
unsetenv ydb_app_ensures_isolation		# Stage 3 sets it for the one command that needs it

echo '# Stage 1 : create a V6 database with a prior V6 version, with ^x(1:50) in AREG and the rest of ^x in BREG'
$gtm_tst/com/random_ver.csh -gte V62000 -lt V70000 >&! prior_ver.txt
if (0 != $status) then
	echo "FAIL : no prior V6 version is available - see prior_ver.txt"
	exit 1
endif
set prior_ver = `cat prior_ver.txt`
source $gtm_tst/com/ydb_prior_ver_check.csh $prior_ver
source $gtm_tst/com/switch_gtm_version.csh $prior_ver $tst_image
# A global that spans regions needs standard null collation in those regions, which is not the default of every
# prior V6 version (for example GT.M V6.3-003A)
cat > gde.cmd << EOF
change -segment DEFAULT -file_name=mumps.dat
change -region DEFAULT -stdnullcoll
add -segment ASEG -file_name=a.dat
add -region AREG -dynamic_segment=ASEG -stdnullcoll
add -segment BSEG -file_name=b.dat
add -region BREG -dynamic_segment=BSEG -stdnullcoll
add -name x(1:50) -region=AREG
add -name x -region=BREG
EOF
echo '# Command : $GDE @gde.cmd   (with the prior version)'
$GDE @gde.cmd >&! gde.out
set stat1 = $status
echo '# Command : $MUPIP create   (with the prior version)'
$MUPIP create >&! create.out
set stat2 = $status
# GT.M versions older than V6.3-001 report each database file with "Created file <path>", later versions with a
# DBFILECREATED message that ends in "created"
if ((0 == $stat1) && (0 == $stat2) && (3 == `$grep -cE '^Created file |created$' create.out`)) then
	echo "PASS : the global directory and the 3 database files were created"
else
	echo "FAIL : could not create the global directory or the database files - see gde.out and create.out"
	cat gde.out create.out
endif
echo '# Command : $gtm_exe/mumps -run %XCMD '"'"'for i=1:1:100 set ^x(i)=$justify(i,200)'"'"'   (with the prior version)'
$gtm_exe/mumps -run %XCMD 'for i=1:1:100 set ^x(i)=$justify(i,200)' >&! fill.out
if ((0 == $status) && (-z fill.out)) then
	echo "PASS : ^x(1) to ^x(100) were set, so ^x has nodes in both AREG and BREG"
else
	echo "FAIL : the updates failed - see fill.out"
	cat fill.out
endif
echo

echo '# Stage 2 : run MUPIP UPGRADE with this version'
source $gtm_tst/com/switch_gtm_version.csh $tst_ver $tst_image
echo '# Command : $GDE exit   (converts the global directory)'
$GDE exit >&! gde_exit.out
echo y >&! yes.txt
echo '# Command : $MUPIP upgrade -region "*"'
$MUPIP upgrade -region "*" < yes.txt >&! upgrade.out
if (3 == `$grep -c 'MUPIP MASTERMAP UPGRADE of .* completed' upgrade.out`) then
	echo "PASS : MUPIP UPGRADE completed for all 3 regions"
else
	echo "FAIL : MUPIP UPGRADE did not complete for all 3 regions - see upgrade.out"
	cat upgrade.out
endif
echo

echo '# Stage 3 : run MUPIP REORG -UPGRADE with ydb_app_ensures_isolation naming ^x'
echo '# Command : env ydb_app_ensures_isolation="^x" $MUPIP reorg -upgrade -region "*"'
env ydb_app_ensures_isolation="^x" $MUPIP reorg -upgrade -region "*" < yes.txt >&! reorg_upgrade.out
set stat = $status
$grep '^%' reorg_upgrade.out >&! reorg_upgrade_msgs.log
$tst_awk '/^%YDB-S-MUPGRDSUCC, Database file .* successfully upgraded / {n++} END {exit !((3 == NR) && (3 == n))}' reorg_upgrade_msgs.log
if ((0 == $status) && (0 == $stat)) then
	echo "PASS : MUPIP REORG -UPGRADE upgraded all 3 regions (MUPGRDSUCC for each), with no other message"
else
	echo "FAIL : expected exactly 3 MUPGRDSUCC messages and exit status 0 (got $stat) - see reorg_upgrade.out"
	cat reorg_upgrade_msgs.log
endif
echo

$gtm_tst/com/dbcheck.csh >&! dbcheck.out
if (0 == $status) then
	echo "PASS : dbcheck.csh found no integrity errors"
else
	echo "FAIL : dbcheck.csh failed - see dbcheck.out"
	cat dbcheck.out
endif
