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
echo '# [YDB#1425] $ZPOSITION and ZSHOW "S" in a $ETRAP name the line with the error, not the next line         #'
echo "#------------------------------------------------------------------------------------------------------------#"
echo
echo '# In a $ETRAP, $ZPOSITION and the first line of ZSHOW "S" named the line after the error when the error came'
echo '# from a DO or ZGOTO that failed before the called code ran (for example a DO of a routine or label that does'
echo '# not exist), and that DO or ZGOTO was the last code of the line. $ZSTATUS named the right line, and so did a'
echo '# $ZTRAP.'
echo '#'
echo '# gen^ydb1425 writes one routine for each case of the "routines" table in ydb1425.m. run^ydb1425 calls each'
echo '# routine with a $ETRAP, then with a $ZTRAP, that records $ZSTATUS, $ZPOSITION and ZSHOW "S", and checks the M'
echo '# position of the error. The routines dortn, dolab and zgrtn are the cases that used to name the next line with'
echo '# a $ETRAP. The routines dolast, domore, extfn and divzero check cases whose position was already right.'
echo

cp $gtm_tst/$tst/inref/ydb1425.m .
echo '# Command : $gtm_dist/mumps -run gen^ydb1425'
$gtm_dist/mumps -run gen^ydb1425
set routines = `$gtm_dist/mumps -run list^ydb1425`
echo '# Command : $gtm_dist/mumps <routines> >& compile.out'
$gtm_dist/mumps $routines >& compile.out
# The routine dolab references a label that does not exist, so the compile reports LABELMISSING
$gtm_tst/com/check_error_exist.csh compile.out LABELMISSING >& check_error_compile.logx
if ($status) then
	echo "FAIL : check_error_exist.csh failed. Output follows."
	cat check_error_compile.logx
endif
echo '# Command : $gtm_dist/mumps -run run^ydb1425'
$gtm_dist/mumps -run run^ydb1425
echo
echo "# Done"
