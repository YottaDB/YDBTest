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

echo "#-----------------------------------------------------------------------------------------------#"
echo "# [#1459] A search that reads a child block number of 0 restarts instead of returning a history #"
echo "#         that ends at that 0, which damaged the database                                       #"
echo "#-----------------------------------------------------------------------------------------------#"
echo
echo "# A search outside crit can read the block number of a child as 0 from an index block that another"
echo "# process is changing. If the buffer that the search gets for block 0 (a local bitmap) is reused for"
echo "# another block before its level check, the check passes and the search returns a history whose"
echo "# block number at that level is 0. A history ends at its first block number of 0, so t_end validated"
echo "# none of it, and an update committed through it. With a non-TP SET, that update was written to"
echo "# block 0, or made another leaf block a level 1 block (DBINCLVL)."
echo "#"
echo "# The WBTEST_SEARCH_CHILD_ZERO white box test case makes the first search of a process that reads a"
echo "# leaf block number from a level 1 block read it as 0, and still get the real leaf block, as if the"
echo "# buffer of block 0 had been reused for that leaf."
echo "#"
echo "# The WBTEST_RTSIB_CHILD_ZERO and WBTEST_LFTSIB_CHILD_ZERO white box test cases do the same in the"
echo "# first gvcst_rtsib and the first gvcst_lftsib of a process, which build the path to the right and"
echo '# the left sibling of a leaf block for $ORDER and $ORDER(,-1). A read through such a history returns'
echo "# the right data here, because the white box test cases still get the real block, so these stages"
echo "# check that the read restarts once."
echo

# A process that has statistics sharing on searches ^%YGS in the statistics database first, and the
# white box test case fires only once, so it has to fire for ^x.
source $gtm_tst/com/unset_ydb_env_var.csh ydb_statshare gtm_statshare

$gtm_tst/com/dbcreate.csh mumps

echo
echo "# Stage 1 : create ^x(1) to ^x(5), which fit in one leaf block under the root block of ^x"
echo '# Command : $gtm_dist/mumps -run setup^ydb1459'
$gtm_dist/mumps -run setup^ydb1459

echo
echo '# Stage 2 : SET ^x(3)="new" with the WBTEST_SEARCH_CHILD_ZERO white box test case enabled'
echo '# Command : $gtm_dist/mumps -run update^ydb1459, with gtm_white_box_test_case_number 422'
echo "# Before the fix : the SET went to block 0, and a Debug build failed an assert in bml_status_check.c"
echo "#                  for expression (blk), or in t_end.c for expression"
echo "#                  (cs->blk == cache_start[bufindx].blk), depending on the random test settings"
setenv gtm_white_box_test_case_enable 1
setenv gtm_white_box_test_case_number 422
$gtm_dist/mumps -run update^ydb1459
unsetenv gtm_white_box_test_case_enable gtm_white_box_test_case_number

echo
echo "# Stage 3 : check the contents of ^x"
echo '# Command : $gtm_dist/mumps -run verify^ydb1459'
echo "# Before the fix : FAIL, because ^x(3) was still 3"
$gtm_dist/mumps -run verify^ydb1459

echo
echo "# Stage 4 : create ^y(1) to ^y(1000), 200 bytes each, which need many leaf blocks"
echo '# Command : $gtm_dist/mumps -run setupsib^ydb1459'
$gtm_dist/mumps -run setupsib^ydb1459

echo
echo '# Stage 5 : $ORDER through all of ^y with the WBTEST_RTSIB_CHILD_ZERO white box test case enabled'
echo '# Command : $gtm_dist/mumps -run scanfwd^ydb1459, with gtm_white_box_test_case_number 423'
echo "# Before the fix : FAIL for the restart (NR0 is 0), because the history to the right sibling held"
echo "#                  block 0 and t_end did not validate it"
setenv gtm_white_box_test_case_enable 1
setenv gtm_white_box_test_case_number 423
$gtm_dist/mumps -run scanfwd^ydb1459
unsetenv gtm_white_box_test_case_enable gtm_white_box_test_case_number

echo
echo '# Stage 6 : $ORDER(,-1) through all of ^y with the WBTEST_LFTSIB_CHILD_ZERO white box test case enabled'
echo '# Command : $gtm_dist/mumps -run scanbwd^ydb1459, with gtm_white_box_test_case_number 424'
echo "# Before the fix : FAIL for the restart (NR0 is 0), because the history to the left sibling held"
echo "#                  block 0 and t_end did not validate it"
setenv gtm_white_box_test_case_enable 1
setenv gtm_white_box_test_case_number 424
$gtm_dist/mumps -run scanbwd^ydb1459
unsetenv gtm_white_box_test_case_enable gtm_white_box_test_case_number

echo
echo "# Stage 7 : MUPIP INTEG of the database"
echo '# Command : $gtm_tst/com/dbcheck.csh'
echo "# Before the fix : INTEG reported DBLVLINC and DBMBSIZMN for block 0, the local bitmap that the SET"
echo "#                  of stage 2 overwrote"
$gtm_tst/com/dbcheck.csh
