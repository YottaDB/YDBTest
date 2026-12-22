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

echo "#---------------------------------------------------------------------------------------------#"
echo '# [YDB#1489] ZYDECODE into a global variable stores a node that the region of the node allows #'
echo "#---------------------------------------------------------------------------------------------#"
echo
echo '# ZYDECODE into a global variable checked the length of each JSON key against the key size, and of each JSON string'
echo '# value against the record size, of the region that the root of the global variable maps to, and issued PARAMINVALID'
echo '# for a key or value over them, though the global directory can map the node to a region that allows the key or value.'
echo '# ZYDECODE now checks keys and values against the largest key size and string length, as ydb_decode_s() does, and the'
echo '# SET of each node checks the node against the region of the node.'
echo

setenv gtm_test_use_V6_DBs 0	# MUPIP CREATE makes BIG a V7 database, which the MUPIP UPGRADE of dbcheck.csh rejects in V6 mode
# The global directory maps part of ^y to another region, so each region needs standard null collation, which a database
# created by an older version, as the test system can choose, does not have by default.
$gtm_tst/com/dbcreate.csh mumps 1 -key_size=64 -record_size=256 -stdnull >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
# mumps.gld maps ^y(2) to the region BIG, with a key size of 1019 and a record size of 4080.
$GDE >& gde_big.out << GDE_EOF
add -segment BIG -file_name=big.dat
add -region BIG -dynamic_segment=BIG -key_size=1019 -record_size=4080 -stdnullcoll
add -name y(2) -region=BIG
exit
GDE_EOF
$grep -q "GDE-I-GDUPDATE" gde_big.out
if ($status) then
	echo "# GDE did not update mumps.gld. Output follows."
	cat gde_big.out
endif
$MUPIP create -region=BIG >& mupip_create_big.out
if ($status) then
	echo "# MUPIP CREATE of BIG failed. Output follows."
	cat mupip_create_big.out
endif

echo '# Stage 1 : ZYDECODE into ^y of {"1": 1, "2": {<key of 300 bytes>: 2}}, and of {"1": 1, "2": {"a": <value of 1,000'
echo '#           bytes>}}, with ^y in DEFAULT (key size 64, record size 256) and ^y(2) in BIG (key size 1019, record size 4080)'
echo '# Before the fix : expect PARAMINVALID for the key and for the value, which are over the limits of DEFAULT'
echo '# With the fix   : expect ZYDECODE to store each node'
echo '# Command : $ydb_dist/yottadb -run fits^ydb1489'
$ydb_dist/yottadb -run fits^ydb1489
echo

echo '# Stage 2 : ZYDECODE into ^y of a key under "2" that is too long for BIG, of a value under "2" that is too long for BIG,'
echo '#           and of a value under "1" that is too long for DEFAULT'
echo '# Before the fix : expect PARAMINVALID for each'
echo '# With the fix   : expect the GVSUBOFLOW or REC2BIG, and the GVIS, that a SET of the node gets'
echo '# Command : $ydb_dist/yottadb -run toobig^ydb1489'
$ydb_dist/yottadb -run toobig^ydb1489
echo

echo '# Stage 3 : ZYENCODE of ^y with the nodes of stage 1, KILL of ^y, ZYDECODE of the JSON into ^y, and ZYENCODE of ^y again'
echo '# Before the fix : expect PARAMINVALID from the ZYDECODE, so the JSON that ZYENCODE wrote could not be stored back'
echo '# With the fix   : expect ZYDECODE to store the nodes, and the second ZYENCODE to write the same JSON'
echo '# Command : $ydb_dist/yottadb -run roundtrip^ydb1489'
$ydb_dist/yottadb -run roundtrip^ydb1489

$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
