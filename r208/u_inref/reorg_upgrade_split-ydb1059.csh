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
echo "# [YDB#1059] MUPIP REORG -UPGRADE works when the MUPIP REORG it invokes splits an index block whose right   #"
echo "# half would not fit in a block if the left half stopped at the fill factor                                 #"
echo "#-----------------------------------------------------------------------------------------------------------#"
echo

# A V6 database has the ^intp tree of a test run where MUPIP REORG -UPGRADE invokes
# MUPIP REORG -select=intp -min_level=1 -index_fill_factor=62, which needs to split a level 2 index block whose
# right half would not fit in a block if the left half stopped at the fill factor. MUPIP REORG -UPGRADE used to fail
# with MUREORGFAIL (Release build) or an assert in sr_port/mu_split.c (Debug build).

setenv gtm_test_use_V6_DBs 0		# This subtest creates its V6 database itself
setenv gtm_test_jnl NON_SETJNL
setenv test_encryption NON_ENCRYPT	# The database is created without dbcreate.csh, so with no encryption setup
source $gtm_tst/com/unset_ydb_env_var.csh ydb_statshare gtm_statshare
$switch_chset M >& switch_chset_m.out	# The keys and values of ^intp have bytes that are not valid UTF-8
cp $gtm_tst/$tst/inref/ydb1059split.m $gtm_tst/$tst/inref/ydb1059split.txt $gtm_tst/com/genstr.m .

echo '# Stage 1 : create a V6 database with a prior V6 version and set the nodes of ^intp in the order of the test run'
# Every V6 version from V63005 to V63014 builds the ^intp tree that needs the split
$gtm_tst/com/random_ver.csh -gte V63005 -lt V70000 >&! prior_ver.txt
if (0 != $status) then
	echo "FAIL : no prior V6 version is available - see prior_ver.txt"
	exit 1
endif
set prior_ver = `cat prior_ver.txt`
source $gtm_tst/com/ydb_prior_ver_check.csh $prior_ver
source $gtm_tst/com/switch_gtm_version.csh $prior_ver $tst_image
cat > gde.cmd << EOF
change -segment DEFAULT -block_size=1024 -file_name=mumps.dat
change -region DEFAULT -key_size=419 -record_size=978
EOF
echo '# Command : $GDE @gde.cmd   (with the prior version)'
$GDE @gde.cmd >&! gde.out
set stat1 = $status
echo '# Command : $MUPIP create   (with the prior version)'
$MUPIP create >&! create.out
set stat2 = $status
# Older prior versions report the database file with "Created file <path>", the others with a DBFILECREATED message
# that ends in "created"
if ((0 == $stat1) && (0 == $stat2) && (1 == `$grep -cE '^Created file |created$' create.out`)) then
	echo "PASS : the global directory and the database file were created"
else
	echo "FAIL : could not create the global directory or the database file - see gde.out and create.out"
	cat gde.out create.out
endif
echo '# Command : $gtm_exe/mumps -run ydb1059split   (with the prior version)'
echo '# Before the fix : same output as below'
$gtm_exe/mumps -run ydb1059split >&! fill.out
set stat = $status
$gtm_exe/mumps -run %XCMD 'set n=0,k="^intp" for  set k=$query(@k) write:""=k n,! quit:""=k  set n=n+1' >&! count.out
if ((0 == $stat) && (-z fill.out) && ("10150" == `cat count.out`)) then
	echo "PASS : the 10150 nodes of ^intp were set"
else
	echo "FAIL : the updates failed - see fill.out and count.out"
	cat fill.out count.out
endif
echo

echo '# Stage 2 : run MUPIP UPGRADE with this version'
source $gtm_tst/com/switch_gtm_version.csh $tst_ver $tst_image
echo '# Command : $GDE exit   (converts the global directory)'
$GDE exit >&! gde_exit.out
echo y >&! yes.txt
echo '# Command : $MUPIP upgrade -region DEFAULT'
echo '# Before the fix : same output as below'
$MUPIP upgrade -region DEFAULT < yes.txt >&! upgrade.out
if (1 == `$grep -c 'MUPIP MASTERMAP UPGRADE of .* completed' upgrade.out`) then
	echo "PASS : MUPIP UPGRADE completed"
else
	echo "FAIL : MUPIP UPGRADE did not complete - see upgrade.out"
	cat upgrade.out
endif
echo

echo '# Stage 3 : run MUPIP REORG -UPGRADE, which invokes MUPIP REORG -select=intp with -index_fill_factor=67 and then 62'
echo '# Command : $MUPIP reorg -upgrade -region DEFAULT'
echo '# Before the fix : the MUPIP REORG with -index_fill_factor=62 failed, with MUREORGFAIL (Release build) or an'
echo '#                  assert in sr_port/mu_split.c (Debug build), so the second line below was a FAIL line'
echo '# With the fix   : expect both MUPIP REORG invocations, then MUPGRDSUCC'
$MUPIP reorg -upgrade -region DEFAULT < yes.txt >&! reorg_upgrade.out
set stat = $status
$grep -o 'Invoking \[mupip reorg -select=intp -min_level=1 -index_fill_factor=[0-9]* -reg DEFAULT\]' reorg_upgrade.out >&! invoked.out
$tst_awk -F'[= ]' '{print $(NF-2)}' invoked.out >&! fill_factors.out
set fill_factors = `cat fill_factors.out`
if ("67 62" == "$fill_factors") then
	echo "PASS : MUPIP REORG -UPGRADE invoked MUPIP REORG -select=intp with -index_fill_factor=67 and then 62"
else
	echo "FAIL : expected MUPIP REORG -select=intp with -index_fill_factor=67 and then 62 - see invoked.out"
	cat invoked.out
endif
$grep '^%' reorg_upgrade.out >&! reorg_upgrade_msgs.log
$tst_awk '/^%YDB-S-MUPGRDSUCC, Database file .* successfully upgraded / {n++} END {exit !((1 == NR) && (1 == n))}' reorg_upgrade_msgs.log
if ((0 == $status) && (0 == $stat)) then
	echo "PASS : MUPIP REORG -UPGRADE upgraded the database (MUPGRDSUCC), with no other message"
else
	echo "FAIL : expected one MUPGRDSUCC message and exit status 0 (got $stat) - see reorg_upgrade.out"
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
