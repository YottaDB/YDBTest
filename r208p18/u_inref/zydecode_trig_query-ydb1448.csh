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

echo "#-----------------------------------------------------------------------------------------------------------------#"
echo '# [YDB#1448] Test $QUERY of a "" last subscript in a trigger that ZYDECODE fires, with GT.M null collation        #'
echo "#-----------------------------------------------------------------------------------------------------------------#"
echo
echo '# With GT.M null collation, $QUERY() of a node whose last subscript is "" gives the first node at that level. Check this'
echo '# in a SET trigger on ^b, for a local variable and a global variable that each have the subscripts 1, 2 and "a".'
echo

setenv gtm_test_trigger 1
echo '# Create a database with GT.M null collation'
$gtm_tst/com/dbcreate.csh mumps 1 -null_subscripts=TRUE -nostdnull >&! dbcreate.out
echo

foreach cmd (set zydecode)
	if ("set" == "$cmd") then
		echo '# Stage 1 : SET fires the trigger'
	else
		echo '# Stage 2 : ZYDECODE fires the trigger'
		echo '# Before the fix : FAIL, $QUERY() skips the numeric subscripts and gives the node with the subscript "a"'
	endif
	echo '# Command : env ydb_lct_stdnull=0 $gtm_dist/mumps -run '"$cmd"'^ydb1448query'
	env ydb_lct_stdnull=0 $gtm_dist/mumps -run ${cmd}^ydb1448query >&! $cmd.out
	cat $cmd.out
	echo
end
echo '# Check the database'
$gtm_tst/com/dbcheck.csh >&! dbcheck.out
if ($status) then
	echo "FAIL: dbcheck.csh found errors. See dbcheck.out"
else
	echo "PASS: dbcheck.csh found no errors"
endif
