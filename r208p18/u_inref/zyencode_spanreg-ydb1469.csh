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
echo "#------------------------------------------------------------------------------------------------------------#"
echo '# [YDB#1469] Test ZYENCODE and ZYDECODE use the correct region for each chunk of a global that spans regions #'
echo "#------------------------------------------------------------------------------------------------------------#"
echo
echo '# ZYENCODE to a global stores the JSON string in chunks one subscript level below the destination node, and the'
echo '# number of chunks in the destination node. Each chunk should be in the region that the global directory maps the'
echo '# chunk to, and be at most as long as the maximum record size of that region.'
echo

cp $gtm_tst/$tst/inref/ydb1469.m .
# The global directory below maps subscripts to regions itself, so do not let dbcreate.csh add random mappings
setenv gtm_test_spanreg 0

echo '# Create a database with these GDE commands'
cat > ydb1469.gde << CAT_EOF
template -region -stdnullcoll -key_size=64 -record_size=100
change -region DEFAULT -stdnullcoll -key_size=64 -record_size=100
change -segment DEFAULT -file=mumps.dat
add -segment R2 -file=r2.dat
add -region R2 -dyn=R2 -record_size=40
add -segment R3 -file=r3.dat
add -region R3 -dyn=R3 -record_size=60
add -segment REC0 -file=rec0.dat
add -region REC0 -dyn=REC0 -record_size=0
add -segment REC1 -file=rec1.dat
add -region REC1 -dyn=REC1 -record_size=1
add -segment KEY20 -file=key20.dat
add -region KEY20 -dyn=KEY20 -key_size=20
add -name y(1:3) -region=R2
add -name y(3:1000) -region=R3
add -name z(2:1000) -region=REC0
add -name c -region=REC1
add -name c(1:1000) -region=R2
add -name k("abcdefghijklmn",2:1000) -region=KEY20
add -name w(1:3) -region=R2
add -name w(3:7) -region=R3
add -name w(7:8) -region=R2
add -name w(8:20) -region=R3
add -name w(20:21) -region=R2
add -name w(21:30) -region=R3
add -name w(30:40) -region=R2
add -name w(40:1000) -region=R3
CAT_EOF
cat ydb1469.gde
setenv test_specific_gde `pwd`/ydb1469.gde
$gtm_tst/com/dbcreate.csh mumps >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
unsetenv test_specific_gde
echo '# Create the global directory one.gld, which maps all globals to the database file of region DEFAULT. The stages use'
echo '# this global directory to look for chunks that are in DEFAULT but should be in another region.'
cat > one.gde << CAT_EOF
change -region DEFAULT -stdnullcoll -key_size=64 -record_size=100
change -segment DEFAULT -file=mumps.dat
exit
CAT_EOF
setenv gtmgbldir_save $gtmgbldir
setenv gtmgbldir one.gld
$gtm_dist/mumps -run GDE < one.gde >& one_gde.out
setenv gtmgbldir $gtmgbldir_save
unsetenv gtmgbldir_save

foreach stage (1 2 3 4 5 6 7 8 9)
	echo
	switch ($stage)
	case 1:
		echo '# Stage 1 : ZYENCODE ^gvn=lvn. Chunks 1 and 2 map to R2, and the others to R3'
		echo '# Before the fix : FAIL, all chunks are in DEFAULT'
		echo '# With the fix   : PASS, chunks 1 and 2 are in R2, and the others in R3'
		breaksw
	case 2:
		echo '# Stage 2 : ZYENCODE ^gvn=^gvn, the same as stage 1 with a global as the source'
		echo '# Before the fix : FAIL, all chunks are in DEFAULT'
		echo '# With the fix   : PASS, chunks 1 and 2 are in R2, and the others in R3'
		breaksw
	case 3:
		echo '# Stage 3 : ZYDECODE lvn=^gvn, with chunks that SET stored in R2 and R3'
		echo '# Before the fix : FAIL, GVUNDEF error'
		echo '# With the fix   : PASS, ZYDECODE reads the chunks from R2 and R3'
		breaksw
	case 4:
		echo '# Stage 4 : ZYDECODE ^gvn=^gvn, the same as stage 3 with a global as the destination'
		echo '# Before the fix : FAIL, GVUNDEF error'
		echo '# With the fix   : PASS, ZYDECODE reads the chunks from R2 and R3'
		breaksw
	case 5:
		echo '# Stage 5 : ZYENCODE where chunk 2 maps to REC0, which has a maximum record size of 0. Expect a REC2BIG'
		echo '# error and that ZYENCODE stores nothing'
		echo '# Before the fix : FAIL, no error, and all chunks are in DEFAULT'
		echo '# With the fix   : PASS, REC2BIG error for REC0, and nothing stored'
		breaksw
	case 6:
		echo '# Stage 6 : ZYENCODE where the key of chunk 2 is too long for KEY20, the region of that chunk. Expect a'
		echo '# GVSUBOFLOW error and that ZYENCODE stores nothing'
		echo '# Before the fix : FAIL, no error, and all chunks are in DEFAULT'
		echo '# With the fix   : PASS, GVSUBOFLOW error for KEY20, and nothing stored'
		breaksw
	case 7:
		echo '# Stage 7 : ZYENCODE with 13 chunks in R2, where the destination node maps to REC1, which has a maximum'
		echo '# record size of 1 and so no room for the number 13. Expect a REC2BIG error and that ZYENCODE stores nothing'
		echo '# Before the fix : FAIL, the error is for a longer record, as ZYENCODE splits the JSON string for REC1'
		echo '# With the fix   : PASS, REC2BIG error for the record of 2 bytes in REC1, and nothing stored'
		breaksw
	case 8:
		echo '# Stage 8 : Move a chunk that a release without the fix stored in DEFAULT to R2 with MUPIP EXTRACT, KILL and'
		echo '# MUPIP LOAD, and then ZYDECODE'
		echo '# Before the fix : FAIL, GVUNDEF error from ZYDECODE'
		echo '# With the fix   : PASS, ZYDECODE reads the moved chunk from R2'
		$gtm_dist/mumps -run before8^ydb1469
		$gtm_dist/mupip extract -select=y y.ext >& extract.out
		$gtm_dist/mumps -run %XCMD 'kill ^y'
		$gtm_dist/mupip load y.ext >& load.out
		breaksw
	case 9:
		echo '# Stage 9 : ZYENCODE ^gvn=lvn, where the chunks map to 8 map entries that alternate between R2 and R3'
		echo '# Before the fix : FAIL, all chunks are in DEFAULT'
		echo '# With the fix   : PASS, the chunks are in R2 and R3, as their map entries say'
		breaksw
	endsw
	$gtm_dist/mumps -run stage$stage^ydb1469
end
echo

echo '# Check the databases'
$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "FAIL: dbcheck.csh found errors. See dbcheck.out"
else
	echo "PASS: dbcheck.csh found no errors"
endif
