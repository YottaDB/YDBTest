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

echo "#---------------------------------------------------------------------------#"
echo '# [YDB#1482] Test ZYENCODE does not leak memory when an error stops it      #'
echo "#---------------------------------------------------------------------------#"
echo
echo '# ZYENCODE copies each subscript of its source variable into a buffer for the encode. Each stage runs a ZYENCODE that'
echo '# fails with an error many times, and checks that every run fails with that error and that $ZUSEDSTOR grows by less than'
echo '# 1 byte per failure after the first. The source variables have 3 or 10 subscripts.'
echo

# $ZUSEDSTOR counts only the memory of the YottaDB memory manager, which the framework can randomly replace with the system malloc()
source $gtm_tst/com/set_gtmdbglvl_to_use_yottadb_malloc_free.csh
setenv gtm_test_trigger 1
echo '# Create a database, and load a trigger on ^dst whose code is: set $ecode=",U1482,"'
$gtm_tst/com/dbcreate.csh mumps 1 >&! dbcreate.out
$gtm_dist/mumps -run init^ydb1482leak >&! init.out
cat init.out
echo

set stage = 0
foreach entry (encgbl enclcl encstp encztim)
	@ stage++
	switch ($entry)
	case encgbl:
		echo "# Stage $stage : 500 times, ZYENCODE ^dst("'"k"'")=^src(1,2,3), which fails in the trigger on ^dst"
		breaksw
	case enclcl:
		echo "# Stage $stage : 500 times, ZYENCODE ^dst("'"k"'")=l(1,2,3), which fails in the trigger on ^dst"
		breaksw
	case encstp:
		echo "# Stage $stage : 100 times, SET "'$ZSTRPLLIM'"=1 then ZYENCODE x=s(1,...,10), which fails with STPCRIT"
		echo "#           while it stores the JSON in x"
		breaksw
	case encztim:
		echo "# Stage $stage : 300 times, SET "'$ZTIMEOUT'" to 1 millisecond then ZYENCODE x=s(1,...,10) of 5001"
		echo "#           nodes, which fails with JANSSONENCODEERROR at the last node, with the "'$ZTIMEOUT'" pending,"
		echo "#           as the encode takes about 6 milliseconds in a Release build"
		breaksw
	endsw
	echo '# Command : $gtm_dist/mumps -run '"$entry"'^ydb1482leak'
	echo '# Before the fix : the second line was a FAIL line, as $ZUSEDSTOR grew by the total length of the subscripts'
	echo '#                  per failure'
	$gtm_dist/mumps -run ${entry}^ydb1482leak >&! $entry.out
	cat $entry.out
	echo
end

echo '# Check the database'
$gtm_tst/com/dbcheck.csh >&! dbcheck.out
if ($status) then
	echo "FAIL: dbcheck.csh found errors. See dbcheck.out"
else
	echo "PASS: dbcheck.csh found no errors"
endif
