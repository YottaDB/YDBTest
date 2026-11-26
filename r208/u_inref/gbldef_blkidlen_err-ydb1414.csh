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
echo '# [YDB#1414] $$set^%GBLDEF() does not damage the database if an error occurs while it determines the    #'
echo '# block number size (4 or 8 bytes)                                                                    #'
echo "#----------------------------------------------------------------------------------------------------#"
echo
echo '# $$set^%GBLDEF() calls %PEEKBYNAME to find out whether a block number is 4 or 8 bytes long, and writes the'
echo '# directory tree record of the global as that many bytes of the root block number followed by the collation'
echo '# information. An error in %PEEKBYNAME made that length 0, so the record had no root block number, and'
echo '# $$set^%GBLDEF() still returned 1. MUPIP INTEG then reported DBBADPNTR and DBRBNTOOLRG.'
echo '# Stage 1 makes %PEEKBYNAME fail (%PEEKBYNAME reads $ydb_dist/gtmhelp.gld) and checks that $$set^%GBLDEF()'
echo '# returns 0 and that the database has no integrity errors.'
echo '# Stage 2 checks that VIEW "YDIRTREE", which %GBLDEF uses to write the record, now rejects a value whose'
echo '# length is neither that of a root block number nor that of a root block number and collation information.'
echo '# The database has 8-byte block numbers, so a value of 4 bytes, which would be a root block number with 4-byte'
echo '# block numbers, is rejected.'
echo '# Stage 3 does the same for a V6 format database, which has 4-byte block numbers. There a value of 12 bytes,'
echo '# which would be a root block number and collation information with 8-byte block numbers, is rejected.'
echo

# The record lengths below assume 8-byte block numbers, so do not let the test framework create a V6 database. And
# %GBLDEF does not work with a global that spans regions.
setenv gtm_test_use_V6_DBs 0
setenv gtm_test_spanreg 0
echo "setenv gtm_test_use_V6_DBs 0"	>> settings.csh
echo "setenv gtm_test_spanreg 0"	>> settings.csh

$gtm_tst/com/dbcreate.csh mumps >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif

foreach stage (1 2)
	echo "# Stage $stage : Run [mumps -run stage${stage}^ydb1414]"
	$gtm_dist/mumps -run stage${stage}^ydb1414
	echo "# Stage $stage : Run [mupip integ -region DEFAULT]. Expect no integrity errors."
	$MUPIP integ -region DEFAULT >& integ${stage}.out
	$grep -E -- 'No errors|-[EWF]-' integ${stage}.out
	echo
end
# Stage 3 uses a second global directory and database in the v6 subdirectory, created with MUPIP CREATE -V6. Each
# command of stage 3 gets that global directory through env, so the global directory of the subtest stays as it is.
mkdir v6
set v6gld = "ydb_gbldir=$PWD/v6/v6.gld gtmgbldir=$PWD/v6/v6.gld"
echo '# Stage 3 : Create a V6 format database (4-byte block numbers) with [mupip create -v6]'
env $v6gld $gtm_dist/mumps -run GDE "change -segment DEFAULT -file=$PWD/v6/v6.dat" >& v6/gde.out
env $v6gld $MUPIP create -v6 >& v6/create.out
if ($status) then
	echo "# MUPIP CREATE -V6 failed. Output follows."
	cat v6/create.out
endif
echo "# Stage 3 : Run [mumps -run stage3^ydb1414]"
env $v6gld $gtm_dist/mumps -run stage3^ydb1414
echo "# Stage 3 : Run [mupip integ -region DEFAULT]. Expect no integrity errors."
env $v6gld $MUPIP integ -region DEFAULT >& v6/integ3.out
$grep -E -- 'No errors|-[EWF]-' v6/integ3.out
echo

$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
