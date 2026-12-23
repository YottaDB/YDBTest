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

echo "#-------------------------------------------------------------------------------------------------------#"
echo '# [YDB#1495] Test ZYENCODE into a local variable leaves no node pointing to freed memory after an error #'
echo "#-------------------------------------------------------------------------------------------------------#"
echo
echo '# ZYENCODE into a local variable x stores the JSON in chunks of up to 1 MiB, in the nodes x(1), x(2), and so on. It set'
echo '# each node to point to its chunk in the JSON buffer, and then copied the chunk to the string pool. So when the copy got'
echo '# an error, such as STPCRIT, the node was left pointing to the JSON buffer, which the error handling then freed. Code'
echo '# that read the node after the error, such as an error trap, read freed memory. By then that memory could hold other'
echo '# data, or no longer be mapped, in which case the read ended the process with a SIG-11.'
echo '#'
echo '# Each stage runs, with $ZSTRPLLIM at its minimum, a ZYENCODE that gets STPCRIT as it copies the first chunk of a JSON'
echo '# of 1,058,893 bytes, and checks in the error trap that x is undefined.'
echo

echo '# Create a database, and set ^s(1) to ^s(5000) to 200 spaces'
$gtm_tst/com/dbcreate.csh mumps 1 >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
$ydb_dist/yottadb -run init^ydb1495
echo

echo '# Stage 1 : ZYENCODE x=^s, from a global variable'
echo '# Before the fix : a FAIL line, as x(1) was defined and pointed to freed memory'
echo '# With the fix   : expect STPCRIT, and a PASS line'
echo '# Command : $ydb_dist/yottadb -run gbl^ydb1495'
$ydb_dist/yottadb -run gbl^ydb1495
echo

echo '# Stage 2 : ZYENCODE x=s, from a local variable copy of ^s'
echo '# Before the fix : a FAIL line, as x(1) was defined and pointed to freed memory'
echo '# With the fix   : expect STPCRIT, and a PASS line'
echo '# Command : $ydb_dist/yottadb -run lcl^ydb1495'
$ydb_dist/yottadb -run lcl^ydb1495
echo

echo '# Check the database'
$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "FAIL: dbcheck.csh found errors. See dbcheck.out"
else
	echo "PASS: dbcheck.csh found no errors"
endif
