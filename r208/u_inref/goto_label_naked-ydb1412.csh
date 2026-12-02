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
echo '# [YDB#1412] A global reference at a label entered by a local GOTO uses the right node               #'
echo "#----------------------------------------------------------------------------------------------------#"
echo
echo '# Each stage creates a database in its own directory, runs a label of ydb1412.m in a new process, and'
echo '# checks the output of the label, the nodes of ^x and ^y that a new process sees (with ZWRITE), and'
echo '# MUPIP INTEG.'
echo

cp $gtm_tst/$tst/inref/ydb1412.m .
foreach stage (1 2 3 4 5 6 7)
	set label = stage$stage
	switch ($stage)
	case 1:
		echo '# Stage 1 : $DATA() at a label entered by GOTO, after a skipped line that references the same global'
		echo '#           at a different depth'
		set before = ('$DATA() returned 0 for a node that exists ($REFERENCE was ^x(77,"B","B","X"))')
		set expect = ('$data=10' '$reference=^x(77,"B","X")')
		set nodes = ('^x(77,0)="h"' '^x(77,"B","X",1)=""')
		breaksw
	case 2:
		echo '# Stage 2 : $GET() with a local subscript at a label entered by GOTO, after a reference to another'
		echo '#           global'
		set before = ('$GET() returned an empty string and $REFERENCE was ^y(0), a different global')
		set expect = ('$get=a^b^C' '$reference=^x(77,5,0)')
		set nodes = ('^x(77,5,0)="a^b^C"' '^y(1)=""')
		breaksw
	case 3:
		echo '# Stage 3 : a SET at a label entered by GOTO, after a reference to another global'
		set before = ('the SET stored the value in a different global ($REFERENCE was ^y("B","X",2)),' \
			'and a new process saw ^y("B","X",2)="W" and no ^x(77,"B","X",2)')
		set expect = ('$reference=^x(77,"B","X",2)')
		set nodes = ('^x(77,0)="h"' '^x(77,"B","X",2)="W"' '^y(1)=""')
		breaksw
	case 4:
		echo '# Stage 4 : a loop that finds the next free entry by re-entering its own label with GOTO'
		set before = ('the loop stopped at entry 3, which exists ($REFERENCE was ^x(52,2,3,0))')
		set expect = ('z=4' '$reference=^x(52,4,0)')
		set nodes = ('^x(52,0)="F^52^1^1"' '^x(52,1,0)="a"' '^x(52,2,0)="b"' '^x(52,3,0)="c"')
		breaksw
	case 5:
		echo '# Stage 5 : stage 1 with an indirect GOTO (GOTO @lab) to the label'
		set before = ('$DATA() returned 0 for a node that exists ($REFERENCE was ^x(77,"B","B","X"))')
		set expect = ('$data=10' '$reference=^x(77,"B","X")')
		set nodes = ('^x(77,0)="h"' '^x(77,"B","X",1)=""')
		breaksw
	case 6:
		echo '# Stage 6 : stage 1 with a postconditional GOTO (GOTO:t) to the label'
		set before = ('$DATA() returned 0 for a node that exists ($REFERENCE was ^x(77,"B","B","X"))')
		set expect = ('$data=10' '$reference=^x(77,"B","X")')
		set nodes = ('^x(77,0)="h"' '^x(77,"B","X",1)=""')
		breaksw
	case 7:
		echo '# Stage 7 : a SET after a BREAK, where Direct Mode references another global before ZCONTINUE'
		set before = ('a Debug build failed with GVDBGNAKEDMISMATCH at the SET, and a Release build' \
			'stored the value in a different global ($REFERENCE was ^y("B","X",2)),' \
			'and a new process saw ^y("B","X",2)="W" and no ^x(77,"B","X",2)')
		set expect = ('$reference=^x(77,"B","X",2)')
		set nodes = ('^x(77,0)="h"' '^x(77,"B","X",2)="W"' '^y(1)=""')
		breaksw
	endsw
	echo '# Command : $gtm_dist/mumps -run '"${label}^ydb1412, where the label has these lines"
	sed -n "/^$label\t/,/^\tquit/p" ydb1412.m | sed 's/^/#   /'
	if (7 == $stage) then
		echo '#           with these Direct Mode commands at the BREAK prompt (stage7.inp) :'
		echo '#   set q=$data(^y(1))'
		echo '#   zcontinue'
	endif
	set prefix = "# Before the fix :"
	foreach line ($before:q)
		echo "$prefix $line"
		set prefix = "#                 "
	end
	echo "# With the fix   : expect each of these lines once :"
	echo "#                  $expect"
	echo "#                  a new process sees only these nodes of ^x and ^y : $nodes"
	echo "#                  and MUPIP INTEG reports no error"
	mkdir stage$stage
	cd stage$stage
	$gtm_tst/com/dbcreate.csh mumps 1 >& dbcreate.out
	if ($status) then
		echo "FAIL : dbcreate.csh failed - see stage$stage/dbcreate.out"
	endif
	if (7 == $stage) then
		# The BREAK reads Direct Mode commands from stage7.inp. stage7.raw has the BREAK message and the Direct
		# Mode prompts, so keep only the lines that the label writes in stage7.out.
		echo 'set q=$data(^y(1))' > stage7.inp
		echo 'zcontinue' >> stage7.inp
		$gtm_dist/mumps -run ${label}^ydb1412 < stage7.inp >& stage7.raw
		if (1 == `$grep -c "YDB-I-BREAK" stage7.raw`) then
			echo "PASS : the BREAK ran (stage7.raw has the BREAK message once)"
		else
			echo "FAIL : stage7.raw does not have the BREAK message once"
		endif
		$grep -a -o '\$reference=.*' stage7.raw > stage7.out
		set errfile = stage7.raw
	else
		$gtm_dist/mumps -run ${label}^ydb1412 >& stage$stage.out
		set errfile = stage$stage.out
	endif
	if (`$grep -c -- "-[EF]-" $errfile`) then
		echo "FAIL : $errfile has an error"
	else
		echo "PASS : no error in $errfile"
	endif
	foreach line ($expect:q)
		if (1 == `$grep -cFx -- "$line" stage$stage.out`) then
			echo "PASS : stage$stage.out has $line"
		else
			echo "FAIL : stage$stage.out does not have $line once"
		endif
	end
	set nlines = `cat stage$stage.out | wc -l`
	if ($#expect == $nlines) then
		echo "PASS : stage$stage.out has no other line"
	else
		echo "FAIL : stage$stage.out has $nlines lines, but $#expect were expected"
	endif
	echo 'if $data(^x) zwrite ^x' > zwr.inp
	echo 'if $data(^y) zwrite ^y' >> zwr.inp
	$gtm_dist/mumps -direct < zwr.inp |& $grep -a '^\^[xy]' > zwr.out
	set nfound = 0
	foreach line ($nodes:q)
		@ nfound += `$grep -cFx -- "$line" zwr.out`
	end
	set nzwr = `cat zwr.out | wc -l`
	if (($#nodes == $nfound) && ($#nodes == $nzwr)) then
		echo "PASS : a new process sees only the $#nodes node(s) of ^x and ^y expected"
	else
		echo "FAIL : a new process sees $nzwr node(s) of ^x and ^y, $nfound of the $#nodes expected - see stage$stage/zwr.out"
	endif
	$gtm_dist/mupip integ -region "*" >& integ.out
	if (`$grep -c "No errors detected by integ" integ.out`) then
		echo "PASS : MUPIP INTEG reports no error"
	else
		echo "FAIL : MUPIP INTEG reports errors - see stage$stage/integ.out"
		mv integ.out integ.outx
	endif
	cd ..
	echo
end
echo "# Done"
