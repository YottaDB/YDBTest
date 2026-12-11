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
echo "#--------------------------------------------------------------------------------------------------#"
echo '# [YDB#1452] ZYENCODE of a node whose subscripts are 0 to n - 1 and "" with GT.M null collation    #'
echo "#--------------------------------------------------------------------------------------------------#"
echo
echo '# With GT.M null collation, a "" subscript collates after the integers and before the strings. Each'
echo '# case runs case^ydb1452 in a new process, which ZYDECODEs a JSON string with a "" key next to keys'
echo '# that are integers from 0, ZYENCODEs the variable back, and checks the JSON string ZYENCODE gives.'
echo '# ZYENCODE writes the keys of an object in collation order. Each process gets 60 seconds.'
echo
echo '# Command : $gtm_tst/com/dbcreate.csh mumps 1 -null_subscripts=TRUE -nostdnull (in gtmcoll)'
echo '# Command : $gtm_tst/com/dbcreate.csh mumps 1 -null_subscripts=TRUE -stdnull (in stdcoll)'
foreach dir (gtmcoll stdcoll)
	mkdir $dir
	cd $dir
	if ("gtmcoll" == $dir) then
		$gtm_tst/com/dbcreate.csh mumps 1 -null_subscripts=TRUE -nostdnull >& dbcreate.out
	else
		$gtm_tst/com/dbcreate.csh mumps 1 -null_subscripts=TRUE -stdnull >& dbcreate.out
	endif
	if ($status) then
		echo "FAIL : dbcreate.csh failed - see $dir/dbcreate.out"
	endif
	cd ..
end
echo
foreach stage (1 2 3 4)
	switch ($stage)
	case 1:
		echo '# Stage 1 : global variable ^t, region with GT.M null collation'
		set dir = gtmcoll
		set args = "gvn gtm"
		set lct = 1
		set before = ('cases 1, 2, 8 and 9 encode the node as a JSON array and lose the "" key,' \
			'and ZYENCODE does not return in cases 3 to 6')
		breaksw
	case 2:
		echo '# Stage 2 : local variable t, with ydb_lct_stdnull 0 (GT.M null collation for local variables)'
		set dir = gtmcoll
		set args = "lvn gtm"
		set lct = 0
		set before = ('cases 1, 2, 8 and 9 encode the node as a JSON array and lose the "" key,' \
			'and ZYENCODE does not return in cases 3 to 6')
		breaksw
	case 3:
		echo '# Stage 3 : global variable ^t, region with standard null collation'
		set dir = stdcoll
		set args = "gvn std"
		set lct = 1
		set before = ('the same result (this stage is a control)')
		breaksw
	case 4:
		echo '# Stage 4 : local variable t, with ydb_lct_stdnull 1 (standard null collation for local variables)'
		set dir = stdcoll
		set args = "lvn std"
		set lct = 1
		set before = ('the same result (this stage is a control)')
		breaksw
	endsw
	echo '# Command : env ydb_lct_stdnull='"$lct"' timeout 60 $gtm_dist/mumps -run case^ydb1452 <case> '"$args"
	set label = "# Before the fix :"
	foreach line ($before:q)
		echo "$label $line"
		set label = "#                 "
	end
	echo '# With the fix   : expect PASS in every case'
	cd $dir
	foreach case (1 2 3 4 5 6 7 8 9)
		env ydb_lct_stdnull=$lct timeout 60 $gtm_dist/mumps -run case^ydb1452 $case $args >& stage${stage}_case$case.out
		set stat = $status
		if (124 == $stat) then
			echo "FAIL : case $case : ZYENCODE did not return within 60 seconds"
		else if ($stat) then
			echo "FAIL : case $case : the process exited with status $stat - see $dir/stage${stage}_case$case.out"
		endif
		$grep -E "^(PASS|FAIL) " stage${stage}_case$case.out
	end
	cd ..
	echo
end
echo '# Stage 5 : $QUERY() of a "" subscript after ZYENCODE, with GT.M null collation (a control)'
echo '# Command : env ydb_lct_stdnull=<1 for ^t, 0 for t> $gtm_dist/mumps -run query^ydb1452 <gvn|lvn>'
echo '# Before the fix : the same result'
echo '# With the fix   : expect $QUERY(^t("")) to give ^t(0) and $QUERY(t("")) to give t(0), the first node, as'
echo '#                  ZYENCODE changes how $QUERY() takes a "" subscript only while ZYENCODE runs'
cd gtmcoll
foreach var (gvn lvn)
	if ("gvn" == $var) then
		set lct = 1
	else
		set lct = 0
	endif
	env ydb_lct_stdnull=$lct timeout 60 $gtm_dist/mumps -run query^ydb1452 $var >& stage5_$var.out
	set stat = $status
	if ($stat) then
		echo "FAIL : $var : the process exited with status $stat - see gtmcoll/stage5_$var.out"
	endif
	$grep -E "^(PASS|FAIL) " stage5_$var.out
end
cd ..
echo
foreach dir (gtmcoll stdcoll)
	cd $dir
	$gtm_tst/com/dbcheck.csh >& dbcheck.out
	if ($status) then
		echo "FAIL : dbcheck.csh failed (database integrity errors) - see $dir/dbcheck.out"
	else
		echo "PASS : dbcheck.csh found no database integrity errors in $dir"
	endif
	cd ..
end
