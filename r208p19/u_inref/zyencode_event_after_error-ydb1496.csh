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
echo '# [YDB#1496] Test ZYENCODE or ZYDECODE that fails with an event pending issues its error, then acts on the event #'
echo "#----------------------------------------------------------------------------------------------------------------#"
echo
echo '# When ZYENCODE or ZYDECODE failed in the encode or decode while a $ZTIMEOUT, MUPIP INTRPT, or SIGWINCH was pending, it'
echo '# acted on the event before it issued the error. That restarted the command, which ran again from its start after the'
echo '# $ZTIMEOUT vector, $ZINTERRUPT, or the SIGWINCH handler, and the error of the first run was never issued. A ZYDECODE'
echo '# then set the nodes from the first run again, and an error that is issued only once, such as STPCRIT, was lost, so the'
echo '# second run got the fatal STPOFLOW.'
echo '#'
echo '# Each stage makes the event pending as the command starts, with a $ZTIMEOUT of 0, a MUPIP INTRPT that a ZSYSTEM runs on'
echo '# the same line, or a SIGWINCH that $ZSIGPROC() sends on the same line, and checks that the error goes to the error'
echo '# trap, and that the event is acted on after it.'
echo

# ^s(1,"") needs null subscripts, and stage 3 needs a key size below the length of its 100-byte key
echo '# Create a database, and set the sources of the stages'
$gtm_tst/com/dbcreate.csh mumps 1 -key_size=64 -null_subscripts=TRUE >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
$ydb_dist/yottadb -run init^ydb1496
echo

echo '# Stage 1 : each of the 8 forms of ZYENCODE and ZYDECODE, with a global or local source and destination, failing in the'
echo '#           encode or decode with a $ZTIMEOUT pending'
echo '# Before the fix : the $ZTIMEOUT vector, then the error, from the second run of the command'
echo '# With the fix   : expect the error, then the $ZTIMEOUT vector'
echo '# Command : $ydb_dist/yottadb -run ztimeout^ydb1496'
$ydb_dist/yottadb -run ztimeout^ydb1496
echo

echo '# Stage 2 : the same 8 forms, with a MUPIP INTRPT pending'
echo '# Before the fix : $ZINTERRUPT, then the error, from the second run of the command'
echo '# With the fix   : expect the error, then $ZINTERRUPT'
echo '# Command : $ydb_dist/yottadb -run intrpt^ydb1496'
$ydb_dist/yottadb -run intrpt^ydb1496
echo

echo '# Stage 3 : ZYDECODE ^d=j, which fails at its last node, whose key is too long for ^d, with a $ZTIMEOUT vector that sets'
echo '#           ^d(1) to "vector"'
echo '# Before the fix : the vector ran first, and the second run set ^d(1) back to 1'
echo '# With the fix   : expect ZYDECODEINCOMPL and GVSUBOFLOW, then the vector, and ^d(1) still "vector" after the command'
echo '# Command : $ydb_dist/yottadb -run nodes^ydb1496'
$ydb_dist/yottadb -run nodes^ydb1496
echo

echo '# Stage 4 : ZYENCODE x=^b, which fails with STPCRIT in the encode, with a $ZTIMEOUT pending'
echo '# Before the fix : the vector ran, and then the second run got STPOFLOW'
echo '# With the fix   : expect ZYENCODEINCOMPL and STPCRIT, then the vector'
echo '# Command : $ydb_dist/yottadb -run stpcrit^ydb1496'
$ydb_dist/yottadb -run stpcrit^ydb1496
echo

echo '# Stage 5 : the same 8 forms, with a SIGWINCH pending, and a SIGWINCH device parameter with code to run'
echo '# Before the fix : the SIGWINCH handler, then the error, from the second run of the command'
echo '# With the fix   : expect the error, then the SIGWINCH handler'
echo '# Command : expect zyencode_event_after_error-ydb1496.exp, which runs $ydb_dist/yottadb -run sigwinch^ydb1496 on a pty'
# Use .outx (not .out) file names so the test framework error scan does not pick up raw expect output
(expect -d $gtm_tst/$tst/u_inref/zyencode_event_after_error-ydb1496.exp > sigwinch.outx) >& sigwinch.dbg
cat sigwinch.txt
echo

echo '# Check the database'
$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "FAIL: dbcheck.csh found errors. See dbcheck.out"
else
	echo "PASS: dbcheck.csh found no errors"
endif
