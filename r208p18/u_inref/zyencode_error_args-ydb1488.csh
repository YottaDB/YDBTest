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

echo "#----------------------------------------------------------------------------------------------------------------#"
echo '# [YDB#1488] ZYENCODE and ZYDECODE issue an error of a database operation with all of the arguments of the error #'
echo "#----------------------------------------------------------------------------------------------------------------#"
echo
echo '# ZYENCODE and ZYDECODE issue an error that ydb_encode_s() or ydb_decode_s() returns after ZYENCODEINCOMPL or'
echo '# ZYDECODEINCOMPL, with arguments that they find in the text of $ZSTATUS. They issued DBFILERR, REC2BIG, NULSUBSC and'
echo '# DBPRIVERR, which had no case of their own, without arguments and without the errors after them, and GVSUBOFLOW'
echo '# without lengths and a region, and with "Global variable: " twice in the GVIS after the GVSUBOFLOW. Each stage'
echo '# compares the errors after ZYENCODEINCOMPL or ZYDECODEINCOMPL with those of a SET of the same node.'
echo

setenv gtm_test_use_V6_DBs 0	# MUPIP CREATE makes SMALL a V7 database, which the MUPIP UPGRADE of dbcheck.csh rejects in V6 mode
setenv ydb_test_4g_db_blks 0	# The huge database scheme of Debug builds is incompatible with the MM region RDONLY
# The global directory maps part of ^g and ^y to other regions, so each region needs standard null collation, which a
# database created by an older version, as the test system can choose, does not have by default.
$gtm_tst/com/dbcreate.csh mumps 1 -key_size=1019 -record_size=4080 -stdnull >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
# mumps.gld maps ^y(2) to the region SMALL, with a key size of 64, a record size of 256 and no null subscripts, and ^r
# to the region RDONLY, an MM database that MUPIP SET -READ_ONLY makes read-only. noreg.gld also maps ^g(5:) to the
# region NOREG, whose database file noreg.dat is never created.
$GDE >& gde_small.out << GDE_EOF
add -segment SMALL -file_name=small.dat
add -region SMALL -dynamic_segment=SMALL -key_size=64 -record_size=256 -stdnullcoll -null_subscripts=never
add -name y(2) -region=SMALL
add -segment RDONLY -access_method=MM -file_name=rdonly.dat
add -region RDONLY -dynamic_segment=RDONLY -stdnullcoll -nostats
add -name r -region=RDONLY
exit
GDE_EOF
$grep -q "GDE-I-GDUPDATE" gde_small.out
if ($status) then
	echo "# GDE did not update mumps.gld. Output follows."
	cat gde_small.out
endif
foreach reg (SMALL RDONLY)
	$MUPIP create -region=$reg >& mupip_create_$reg.out
	if ($status) then
		echo "# MUPIP CREATE of $reg failed. Output follows."
		cat mupip_create_$reg.out
	endif
end
$MUPIP set -read_only -region RDONLY >& mupip_set_rdonly.out
if ($status) then
	echo "# MUPIP SET -READ_ONLY of RDONLY failed. Output follows."
	cat mupip_set_rdonly.out
endif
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

echo '# Stage 1 : ZYENCODE of ^g(4), which looks in ^g(5:) for the node after the last node of ^g(4), and ZYDECODE of'
echo '#           {"5": 1} into ^g, with ^g(5:) mapped to a region whose database file does not exist'
echo '# Before the fix : expect DBFILERR with no file name and without the ENO2 after the DBFILERR'
echo '# With the fix   : expect the DBFILERR and ENO2 of a SET of ^g(5)'
echo '# Command : env ydb_gbldir=noreg.gld $ydb_dist/yottadb -run dbfilerr^ydb1488'
env ydb_gbldir=noreg.gld $ydb_dist/yottadb -run dbfilerr^ydb1488
echo

echo '# Stage 2 : ZYDECODE into ^y of a key under "2" whose node is too long for the key size of SMALL'
echo '# Before the fix : expect GVSUBOFLOW with lengths of 0 and no region, and "Global variable: " twice in the GVIS after'
echo '#                  the GVSUBOFLOW'
echo '# With the fix   : expect the GVSUBOFLOW and GVIS of a SET of the node'
echo '# Command : $ydb_dist/yottadb -run gvsuboflow^ydb1488'
$ydb_dist/yottadb -run gvsuboflow^ydb1488
echo

echo '# Stage 3 : ZYDECODE into ^y of a value under "2" that is too long for the record size of SMALL'
echo '# Before the fix : expect REC2BIG with no sizes and no region, and without the GVIS after the REC2BIG'
echo '# With the fix   : expect the REC2BIG and GVIS of a SET of the node'
echo '# Command : $ydb_dist/yottadb -run rec2big^ydb1488'
$ydb_dist/yottadb -run rec2big^ydb1488
echo

echo '# Stage 4 : ZYDECODE into ^w of a key of 1,018 bytes, which is too long for the key size of DEFAULT, so that the GVIS of'
echo '#           the GVSUBOFLOW makes the $ZSTATUS of the ydb_decode_s() call longer than the 1,183 bytes that ZYDECODE read'
echo '# Before the fix : expect the errors of stage 2, with the GVIS cut short'
echo '# With the fix   : expect the GVSUBOFLOW and GVIS of a SET of the node, with all of the global variable'
echo '# Command : $ydb_dist/yottadb -run longkey^ydb1488'
$ydb_dist/yottadb -run longkey^ydb1488
echo

echo '# Stage 5 : ZYDECODE into ^y of a node under "2" with a null subscript, which SMALL does not allow'
echo '# Before the fix : expect NULSUBSC with no operation and no file name, and without the GVIS after the NULSUBSC'
echo '# With the fix   : expect the NULSUBSC and GVIS of a SET of the node'
echo '# Command : $ydb_dist/yottadb -run nulsubsc^ydb1488'
$ydb_dist/yottadb -run nulsubsc^ydb1488
echo

echo '# Stage 6 : ZYDECODE into ^r, which maps to the read-only database of RDONLY'
echo '# Before the fix : expect DBPRIVERR with no file name'
echo '# With the fix   : expect the DBPRIVERR of a SET of the node'
echo '# Command : $ydb_dist/yottadb -run dbpriverr^ydb1488'
$ydb_dist/yottadb -run dbpriverr^ydb1488

if ("dbg" == "$tst_image") then
	echo
	echo '# Stage 7 : ZYDECODE into ^y of a node under "2", with white box test case 44 (WBTEST_FAIL_ON_SHMGET) making the'
	echo '#           second database shmget() of a process fail. ZYDECODE opens DEFAULT for ^y, and then SMALL for'
	echo '#           ^y(2,"a"), whose shmget() fails. The SET and the ZYDECODE each run in a process of their own, as the'
	echo '#           count of the white box test case is per process. Statistics databases are turned off, as opening one'
	echo '#           also calls shmget(). White box test cases need a Debug build.'
	echo '# Before the fix : expect DBFILERR with no file name, and without the TEXT and the ENO22 after the DBFILERR'
	echo '# With the fix   : expect the DBFILERR, TEXT and ENO22 of a SET of ^y(1) and then ^y(2,"a")'
	echo '# Command : $ydb_dist/yottadb -run settext^ydb1488, and then $ydb_dist/yottadb -run dbfilerrtext^ydb1488'
	setenv gtm_white_box_test_case_enable 1
	setenv gtm_white_box_test_case_number 44	# WBTEST_FAIL_ON_SHMGET
	setenv gtm_white_box_test_case_count 2
	env ydb_statshare=0 gtm_statshare=0 $ydb_dist/yottadb -run settext^ydb1488
	env ydb_statshare=0 gtm_statshare=0 $ydb_dist/yottadb -run dbfilerrtext^ydb1488
	unsetenv gtm_white_box_test_case_enable gtm_white_box_test_case_number gtm_white_box_test_case_count
endif

$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
