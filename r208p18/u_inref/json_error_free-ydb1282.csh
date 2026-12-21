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

echo "#------------------------------------------------------------------------------------------#"
echo '# [YDB#1282] ZYENCODE, ydb_encode_s(), and ZYDECODE free what they allocate after an error #'
echo "#------------------------------------------------------------------------------------------#"
echo
echo '# ZYENCODE and ydb_encode_s() built their Jansson tree in a local variable of C that changed after the setjmp() in'
echo '# ESTABLISH_NORET, which C leaves indeterminate after the longjmp() back for an error. So in Release builds, the code'
echo '# that frees the tree after an error freed the NULL from before the setjmp(), and the tree leaked. ZYDECODE into a local'
echo '# variable with subscripts copied the subscripts before it read the JSON, so an error while it read the JSON left the'
echo '# copies allocated, with nothing to free them.'
echo '#'
echo '# Stage 1 runs ydb1282leak, a C program that has Jansson allocate through functions that count its allocations, and that'
echo '# counts the errors of its calls. Stage 2 runs noreg^ydb1282err with a global directory that maps ^g(5:) to a region'
echo '# whose database file does not exist. Stage 3 runs leakdec^ydb1282err, which compares $ZUSEDSTOR before and after 1,000'
echo '# ZYDECODEs that fail in each of 4 ways.'
echo

# The subtest runs in M mode, where $char(255) is a byte that is not valid UTF-8, so that the encodes of stage 1 fail.
$switch_chset M >& switch_chset.out
# The global directory of stage 2 maps part of ^g to another region, so each region needs standard null collation, which
# a database created by an older version, as the test system can choose, does not have by default.
$gtm_tst/com/dbcreate.csh mumps 1 -stdnull >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
# noreg.gld maps ^g(5:) to the region NOREG, whose database file noreg.dat is never created.
cp mumps.gld noreg.gld
env ydb_gbldir=noreg.gld $GDE >& gde_noreg.out << GDE_EOF
add -segment NOREG -file_name=noreg.dat
add -region NOREG -dynamic_segment=NOREG -stdnullcoll
add -name g(5:) -region=NOREG
exit
GDE_EOF
$grep -q "GDE-I-GDUPDATE" gde_noreg.out
if ($status) then
	echo "# GDE did not update noreg.gld. Output follows."
	cat gde_noreg.out
endif
$gt_cc_compiler $gtt_cc_shl_options -I$ydb_dist $gtm_tst/$tst/inref/ydb1282leak.c
$gt_ld_linker $gt_ld_option_output ydb1282leak $gt_ld_options_common ydb1282leak.o $gt_ld_sysrtns $ci_ldpath$ydb_dist -L$ydb_dist $tst_ld_yottadb $gt_ld_syslibs -ldl >& ydb1282leak.map
echo "zyenc: void zyenc^ydb1282err()" > ydb1282.ci
setenv ydb_ci $PWD/ydb1282.ci

echo '# Stage 1 : 1,000 ydb_encode_s() calls on a local variable with a value that is not valid UTF-8 under long subscripts,'
echo '#           each of which builds a Jansson tree before it fails, then 1,000 call-ins that run ZYENCODE of the same tree'
echo '# Before the fix : in Release builds, the allocations of each tree stayed in use after the calls and after the call-ins,'
echo '#                  8,000 more for each with Jansson 2.14. Debug builds had the same results as with the fix.'
echo '# With the fix   : expect JANSSONENCODEERROR from each call and each call-in, and no more allocations in use after the'
echo '#                  calls or after the call-ins'
echo '# Command : ./ydb1282leak'
./ydb1282leak
echo

echo '# Stage 2 : ZYENCODE of ^g(4), which gets an error when it looks in ^g(5:) for the node after its last one, and then'
echo '#           ZYENCODE of ^g(4,1) in the same process'
echo '# Before the fix : the same results as with the fix, as no assert checked that the first ZYENCODE left no tree'
echo '# With the fix   : expect DBFILERR after ZYENCODEINCOMPL, and then the JSON of ^g(4,1), for which a Debug build'
echo '#                  asserts that the first ZYENCODE left no tree'
echo '# Command : env ydb_gbldir=noreg.gld $ydb_dist/yottadb -run noreg^ydb1282err'
env ydb_gbldir=noreg.gld $ydb_dist/yottadb -run noreg^ydb1282err
echo

# $ZUSEDSTOR counts only the memory of the YottaDB memory manager, so gtmdbglvl must not select the system malloc(), as
# the test system can in ASAN builds.
source $gtm_tst/com/set_gtmdbglvl_to_use_yottadb_malloc_free.csh
echo '# Stage 3 : ZYDECODE into a(1,"two"), 1,000 times from each of these sources, which make it fail as it reads the JSON:'
echo '#             - a global variable whose count of chunks is not a positive integer'
echo '#             - a global variable that lacks a chunk'
echo '#             - a local variable whose count of chunks is not a positive integer'
echo '#             - a local variable that lacks a chunk'
echo '#           Then ZYDECODE into a(1,"two") from a global variable and a local variable that hold the JSON.'
echo '# Before the fix : $ZUSEDSTOR grew by the copies of the subscripts of a(1,"two") in each of the 4 cases'
echo '# With the fix   : expect ZYDECODEWRONGCNT, GVUNDEF, ZYDECODEWRONGCNT, and LVUNDEF, with $ZUSEDSTOR the same after'
echo '#                  each 1,000, and then the nodes that each JSON gives under a(1,"two")'
echo '# Command : $ydb_dist/yottadb -run leakdec^ydb1282err'
$ydb_dist/yottadb -run leakdec^ydb1282err

$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
