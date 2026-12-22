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

echo "#---------------------------------------------------------------------------------------------------------------------#"
echo '# [YDB#1493] Test references to subscripted local variables with 1 to 5 subscripts                                    #'
echo '# The compiler generates calls to functions for 1, 2 and 3 subscripts (e.g. op_getindx2()) in place of calls to the   #'
echo '# functions for any number of subscripts (e.g. op_getindx()), and the lookup of a subscript in a small array uses     #'
echo '# code that is different from the lookup in a large array.                                                            #'
echo "#---------------------------------------------------------------------------------------------------------------------#"
echo
echo '# Stage 1 : Check that the compiler generates xf_getindx1, xf_getindx2 and xf_getindx3 for references with 1, 2 and 3'
echo '# subscripts, xf_getindx for 4 subscripts, and the same for xf_putindx and xf_srchindx.'
echo '# Before YDB#1493, the compiler generated xf_getindx, xf_putindx and xf_srchindx for every reference.'
echo '# Command : $gtm_dist/mumps -run opcodes^ydb1493 ; $gtm_dist/mumps -machine -list=ydb1493a.lis ydb1493a.m'
$gtm_dist/mumps -run opcodes^ydb1493
$gtm_dist/mumps -machine -list=ydb1493a.lis ydb1493a.m
set expect = "putindx1 putindx2 putindx3 putindx getindx1 getindx2 getindx3 getindx srchindx1 srchindx2 srchindx3 srchindx"
set actual = `$grep -E 'xf_(get|put|srch)indx' ydb1493a.lis | sed 's/.*xf_//;s/(.*//'`
if ("$actual" == "$expect") then
	echo "PASS : the listing has the expected calls"
else
	echo "FAIL : the listing has the calls [$actual] but the expected calls are [$expect]"
endif
echo
echo '# Stage 2 : SET, $GET, $DATA and $INCREMENT with 1 to 5 subscripts of various types'
echo '# Command : $gtm_dist/mumps -run values^ydb1493'
$gtm_dist/mumps -run values^ydb1493
echo
echo '# Stage 3 : LVUNDEF and LVNULLSUBS errors, VIEW "NOUNDEF" and the 3 null subscript modes with 1 to 5 subscripts'
echo '# Command : $gtm_dist/mumps -run errors^ydb1493'
$gtm_dist/mumps -run errors^ydb1493
echo
echo '# Stage 4 : TRESTART, TCOMMIT and alias containers with 1 to 3 subscripts'
echo '# Command : $gtm_dist/mumps -run tpalias^ydb1493'
$gtm_dist/mumps -run tpalias^ydb1493
echo
echo '# Stage 5 : Random SET, KILL, ZKILL, $GET and $DATA with 1 to 3 subscripts, checked against a second array'
echo '# Command : $gtm_dist/mumps -run random^ydb1493'
$gtm_dist/mumps -run random^ydb1493
