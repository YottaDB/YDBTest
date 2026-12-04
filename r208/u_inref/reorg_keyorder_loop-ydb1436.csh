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
echo "# [YDB#1436] MUPIP REORG reports MUREORGFAIL instead of looping on a database whose index keys are out of order #"
echo "#-----------------------------------------------------------------------------------------------------------#"
echo

# The REORG that MUPIP REORG -UPGRADE runs to split index blocks (NOCOALESCE and NOSWAP, minimum level 1) moves from
# one index block to the next using the first key of the right sibling. If the index keys are out of order, the search
# for that key can lead back to a block already processed, and the REORG used to loop forever, without acting on
# MUPIP STOP. This subtest makes the first key of the third level-1 block of ^x smaller than every key in the first
# two level-1 blocks, and checks that the same kind of REORG reports MUREORGFAIL instead.

setenv gtm_test_spanreg 0		# The DSE changes below need ^x in a single region
setenv gtm_test_use_V6_DBs 0		# The tree layout parsed below is that of a V7 database
setenv ydb_test_4g_db_blks 0		# Keep the database small
source $gtm_tst/com/unset_ydb_env_var.csh ydb_statshare gtm_statshare

echo '# Stage 1 : create a database where ^x has a root block at level 2 and several level-1 blocks'
echo '# Command : $gtm_tst/com/dbcreate.csh mumps 1 -key=100 -rec=900 -blk=1024'
$gtm_tst/com/dbcreate.csh mumps 1 -key=100 -rec=900 -blk=1024 >&! dbcreate.out
if (0 == $status) then
	echo "PASS : the database was created"
else
	echo "FAIL : dbcreate.csh failed - see dbcreate.out"
	cat dbcreate.out
endif
echo '# Command : $gtm_exe/mumps -run %XCMD '"'"'for i=1:1:3000 set ^x(i)=$justify(i,200)'"'"
$gtm_exe/mumps -run %XCMD 'for i=1:1:3000 set ^x(i)=$justify(i,200)' >&! fill.out
if ((0 == $status) && (-z fill.out)) then
	echo "PASS : ^x(1) to ^x(3000) were set"
else
	echo "FAIL : the updates failed - see fill.out"
	cat fill.out
endif
echo '# Command : $DSE find -key="^x(1)"'
$DSE << EOF >&! dse_find.out
find -key="^x(1)"
EOF
# The global tree path is the line after "Global tree path" and "Path--blk:off", e.g. "4:10, 45:10, 3:10,"
set gtpath = `$tst_awk '/Global tree path/ {g = 1; next} g && /^[ \t]*[0-9A-Fa-f]+:[0-9A-Fa-f]+,/ {gsub(/[ \t]/, ""); print; exit}' dse_find.out`
set depth = `echo "$gtpath" | $tst_awk -F, '{print NF - 2}'`
set root = `echo "$gtpath" | cut -d: -f1`
if (2 == $depth) then
	echo "PASS : the root block of ^x is at level 2"
else
	echo "FAIL : expected the root block of ^x at level 2, got global tree path [$gtpath] - see dse_find.out"
endif
echo "# Command : DSE dump -block=<root of ^x>   (and take the block pointer in the third record of the root)"
$DSE << EOF >&! dse_dump_root.out
dump -block=$root
EOF
set blk3 = `$tst_awk '/^Rec:3 / {for (i = 1; i < NF; i++) if ("Ptr" == $i) print $(i + 1)}' dse_dump_root.out`
echo "# Command : DSE dump -block=<third level-1 block> -count=1   (and take the block pointer in the first record of that block)"
$DSE << EOF >&! dse_dump_blk3.out
dump -block=$blk3 -count=1
EOF
set ptr = `$tst_awk '/^Rec:1 / {for (i = 1; i < NF; i++) if ("Ptr" == $i) print $(i + 1)}' dse_dump_blk3.out`
if (("" != "$blk3") && ("" != "$ptr")) then
	echo "PASS : found the third level-1 block of ^x and the block pointer in the first record of that block"
else
	echo "FAIL : could not find the third level-1 block of ^x - see dse_dump_root.out and dse_dump_blk3.out"
endif
cp mumps.dat mumps.dat.good
echo

echo '# Stage 2 : with DSE, replace the first key of the third level-1 block with ^x(1), keeping the block pointer of that record'
echo '# Command : DSE remove -block=<third level-1 block> -record=1'
echo '# Command : DSE add -block=<third level-1 block> -record=1 -key="^x(1)" -pointer=<same block pointer>'
$DSE << EOF >&! dse_damage.out
remove -block=$blk3 -record=1
add -block=$blk3 -record=1 -key="^x(1)" -pointer=$ptr
dump -block=$blk3 -count=1
EOF
if (1 == `$grep -c '^Rec:1 .* Ptr '$ptr'  *Key \^x(1)$' dse_damage.out`) then
	echo "PASS : the first record of the third level-1 block has key ^x(1)"
else
	echo "FAIL : the DSE change did not take effect - see dse_damage.out"
	cat dse_damage.out
endif
echo '# Command : $MUPIP integ -region DEFAULT'
$MUPIP integ -region DEFAULT >&! integ_damaged.out
# Besides DBKEYORD, the damaged block makes MUPIP INTEG report DBLOCMBINC and DBMRKBUSY for the blocks that MUPIP INTEG no longer reaches
$gtm_tst/com/check_error_exist.csh integ_damaged.out YDB-E-DBKEYORD YDB-E-INTEGERRS YDB-W-DBLOCMBINC YDB-W-DBMRKBUSY >&! integ_damaged_check.logx
if (0 == $status) then
	echo "PASS : MUPIP INTEG reports DBKEYORD for the damaged block"
else
	echo "FAIL : MUPIP INTEG did not report DBKEYORD - see integ_damaged.out"
endif
echo

echo '# Stage 3 : run the kind of REORG that MUPIP REORG -UPGRADE runs to split index blocks'
echo '# Before the fix : the REORG loops forever (killed after 120 seconds here)'
echo '# With the fix   : the REORG reports MUREORGFAIL with failure code CCCC (next key not greater than the current key)'
echo '# Command : $MUPIP reorg -select=x -min_level=1 -user_defined_reorg="NOCOALESCE,NOSWAP" -region DEFAULT'
set t0 = `date +%s`
timeout --signal=KILL 120 $MUPIP reorg -select=x -min_level=1 -user_defined_reorg="NOCOALESCE,NOSWAP" -region DEFAULT >&! reorg.out
set stat = $status
set t1 = `date +%s`
@ secs = $t1 - $t0
# A REORG that fails in the final retry writes a core file, which is expected here
rm -f core*
if (137 == $stat) then
	echo "FAIL : the REORG was still running after 120 seconds and was killed - see reorg.out"
	$MUPIP rundown -region DEFAULT -override >&! rundown_after_kill.out
else
	echo "PASS : the REORG finished within 120 seconds"
endif
$gtm_tst/com/check_error_exist.csh reorg.out YDB-E-MUREORGFAIL >&! reorg_check.logx
if ((0 == $status) && (1 == `$grep -c 'MUREORGFAIL, MUPIP REORG failed.  Failure code: CCCC\.$' reorg_check.logx`)) then
	echo "PASS : the REORG reports MUREORGFAIL with failure code CCCC"
else
	echo "FAIL : expected MUREORGFAIL with failure code CCCC (REORG exit status $stat after $secs seconds) - see reorg.out"
	cat reorg.out
endif
echo

echo '# Stage 4 : restore the database saved before the DSE change and check the database'
cp mumps.dat.good mumps.dat
$gtm_tst/com/dbcheck.csh >&! dbcheck.out
if (0 == $status) then
	echo "PASS : dbcheck.csh found no integrity errors"
else
	echo "FAIL : dbcheck.csh failed - see dbcheck.out"
	cat dbcheck.out
endif
