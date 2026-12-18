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

echo "#-------------------------------------------------------------------------------------------------------------#"
echo '# [YDB#1424] A LABELNOTFND error from a GOTO to a label that does not exist reports the line of the GOTO #'
echo "#-------------------------------------------------------------------------------------------------------------#"
echo
echo '# The compiler turns a GOTO to a label that does not exist into a jump to code that issues LABELNOTFND. That'
echo '# code was at the end of the routine, so $ZSTATUS, $ZPOSITION and ZSHOW "S" in an error trap reported the last'
echo '# line of the routine instead of the line of the GOTO. When the GOTO was the last code of the routine, $ZPOSITION'
echo '# in an error trap was the empty string on some platforms, ZSHOW "S" left out the frame of the routine, and a'
echo '# Debug build failed an assert.'
echo '#'
echo '# gen^ydb1424 writes one routine for each case of the "routines" table in ydb1424.m. The last line of each'
echo '# routine has the label "last", which is where the errors used to be reported. run^ydb1424 calls each routine'
echo '# with an error trap that records $ZSTATUS, $ZPOSITION and ZSHOW "S", and checks the M position of the error.'
echo '# The routines dolab and extfn (a DO and an extrinsic function of a label that does not exist) check that'
echo '# $ZSTATUS stays right for these.'
echo

cp $gtm_tst/$tst/inref/ydb1424.m .
echo '# Command : $gtm_dist/mumps -run gen^ydb1424'
$gtm_dist/mumps -run gen^ydb1424
set routines = `$gtm_dist/mumps -run list^ydb1424`
set stagenum = 0
foreach qual ("-line_entry" "-noline_entry")
	@ stagenum = $stagenum + 1
	echo "# Stage $stagenum : compile the routines with "'"'"mumps $qual"'"'", then run^ydb1424"
	foreach rtn ($routines)
		rm -f $rtn:r.o
	end
	echo "# Command : "'$gtm_dist/mumps '"$qual"' <routines> >& compile'"$stagenum"'.out'
	$gtm_dist/mumps $qual $routines >& compile$stagenum.out
	# Each routine references a label that does not exist, so each compile reports LABELMISSING
	$gtm_tst/com/check_error_exist.csh compile$stagenum.out LABELMISSING >& check_error_compile$stagenum.logx
	if ($status) then
		echo "FAIL : check_error_exist.csh failed. Output follows."
		cat check_error_compile$stagenum.logx
	endif
	echo '# Before the fix : most of the GOTO routines reported the last line of the routine (last^...) instead of the'
	echo '#                  line of the GOTO. Depending on the platform and the build, some had an empty $ZPOSITION and no'
	echo '#                  frame in ZSHOW "S", or a Debug build failed an assert in get_symb_line.c and the process ended.'
	echo '#                  dolab and extfn were right.'
	echo '# With the fix   : expect each position to be the line of the GOTO, DO or extrinsic function'
	echo '# Command : $gtm_dist/mumps -run run^ydb1424'
	$gtm_dist/mumps -run run^ydb1424
	echo
end
echo "# Done"
