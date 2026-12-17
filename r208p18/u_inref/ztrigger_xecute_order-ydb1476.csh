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
echo '# [YDB#1476] $ZTRIGGER("ITEM") of a multi-line trigger definition with -xecute=<< after the >> line  #'
echo "#----------------------------------------------------------------------------------------------------#"
echo
echo '# Each stage creates a database in its own directory, runs the lines shown in a new process, and'
echo '# checks that the output has no fatal error and has the lines expected, and the triggers that'
echo '# $ZTRIGGER("SELECT") lists at the end. nl is $CHAR(10), the newline that separates the lines of'
echo '# a multi-line trigger definition.'
echo

# The input lines of each stage (written with echo, as a tcsh here document with a quoted delimiter does not end)
set nl = 'set nl=$char(10)'
set after1 = 'write $ztrigger("item","+^a -commands=S"_nl_">>"_nl_"X -xecute=<<"_nl_" write 1"_nl),!'
set after2 = 'write $ztrigger("item","+^b -commands=S"_nl_">>"_nl_"-name=bb -xecute=<<"_nl_" write 2"_nl_">>"_nl),!'
set valid = 'write $ztrigger("item","+^c -commands=S -xecute=<<"_nl_" write 3"_nl_">>"_nl_"-name=cc"),!'
set loop = 'for i=1:1:40 set b=$justify("",i*7) write $ztrigger("item","+^a -commands=S"_nl_">>"_nl_"X"_b_" -xecute=<<"_nl_" write 1"_b_nl)'
set upper = 'write $ztrigger("item","+^d -commands=S -XECUTE=<<"_nl_" write 5"_nl_">>"_nl_"-name=dd"),!'
set empty = 'write $ztrigger("item","+^e -commands=S -xecute=<<"_nl_">>"_nl_"-name=ee"),!'
set emptyline = 'write $ztrigger("item","+^f -commands=S -xecute=<<"_nl_nl_">>"_nl_"-name=ff"),!'
set select = 'write $ztrigger("select"),!'
echo "$nl" > stage1.inp
echo "$after1" >> stage1.inp
echo "$select" >> stage1.inp
echo "$nl" > stage2.inp
echo "$after2" >> stage2.inp
echo "$select" >> stage2.inp
echo "$nl" > stage3.inp
echo "$loop" >> stage3.inp
echo "$valid" >> stage3.inp
echo "$select" >> stage3.inp
echo "$nl" > stage4.inp
echo "$valid" >> stage4.inp
echo "$select" >> stage4.inp
echo "$nl" > stage5.inp
echo "$upper" >> stage5.inp
echo "$select" >> stage5.inp
echo "$nl" > stage6.inp
echo "$empty" >> stage6.inp
echo "$select" >> stage6.inp
echo "$nl" > stage7.inp
echo "$emptyline" >> stage7.inp
echo "$select" >> stage7.inp
foreach stage (1 2 3 4 5 6 7)
	set nmissing = 0
	switch ($stage)
	case 1:
		echo '# Stage 1 : -xecute=<< after the >> line, with no qualifier after -xecute=<<'
		set before = ('Error : missing +/- at start of line: "X X -xecute=<<" with a Release build,' \
			'and an assert in gtm_memcpy_validate_and_execute.c with a Debug build')
		set expect = ('XECUTE value missing')
		set trig = 0
		breaksw
	case 2:
		echo '# Stage 2 : -xecute=<< after the >> line, with a qualifier before -xecute=<<'
		set before = ('Error : Newline not allowed in trigger name for delete operation with a Release build,' \
			'and an assert in gtm_memcpy_validate_and_execute.c with a Debug build')
		set expect = ('XECUTE value missing')
		set trig = 0
		breaksw
	case 3:
		echo '# Stage 3 : 40 definitions like the one of stage 1, with longer lines each time, then a valid'
		echo '# definition, in the same process'
		set before = ('the process terminated with SIG-11 (KILLBYSIGSINFO1) inside the FOR loop with a' \
			'Release build, and the first definition failed an assert with a Debug build')
		set expect = ('Added SET trigger on ^c named cc')
		set trig = 1
		set nmissing = 40
		breaksw
	case 4:
		echo '# Stage 4 : the valid definition of stage 3 alone, with a qualifier after the >> line'
		set before = ('Added SET trigger on ^c named cc (this stage is a control)')
		set expect = ('Added SET trigger on ^c named cc')
		set trig = 1
		breaksw
	case 5:
		echo '# Stage 5 : a valid definition with -XECUTE=<< in upper case and a qualifier after the >> line'
		set before = ('Added SET trigger on ^d named dd (this stage is a control)')
		set expect = ('Added SET trigger on ^d named dd')
		set trig = 1
		breaksw
	case 6:
		echo '# Stage 6 : an empty XECUTE string, so that -xecute=<< and the >> line share the newline between'
		echo '# them, the boundary at which the qualifier after the >> line still moves ahead of -xecute=<<'
		set before = ('Empty XECUTE string is invalid (this stage is a control)')
		set expect = ('Empty XECUTE string is invalid')
		set trig = 0
		breaksw
	case 7:
		echo '# Stage 7 : an XECUTE string of one empty line, one character inside the boundary of stage 6'
		set before = ('Added SET trigger on ^f named ff (this stage is a control)')
		set expect = ('Added SET trigger on ^f named ff')
		set trig = 1
		breaksw
	endsw
	echo '# Command : $gtm_dist/mumps -direct < '"stage$stage.inp, where stage$stage.inp has these lines"
	sed 's/^/#   /' stage$stage.inp
	set label = "# Before the fix :"
	foreach line ($before:q)
		echo "$label $line"
		set label = "#                 "
	end
	echo "# With the fix   : expect $expect,"
	if (0 != $nmissing) echo "#                  $nmissing times XECUTE value missing,"
	echo "#                  and $trig trigger(s) listed by "'$ZTRIGGER("SELECT")'" at the end"
	mkdir stage$stage
	cd stage$stage
	$gtm_tst/com/dbcreate.csh mumps 1 >& dbcreate.out
	if ($status) then
		echo "FAIL : dbcreate.csh failed - see stage$stage/dbcreate.out"
	endif
	$gtm_dist/mumps -direct < ../stage$stage.inp >& stage$stage.out
	if (`$grep -c -- "-F-" stage$stage.out`) then
		echo "FAIL : stage$stage.out has a fatal error"
	else
		echo "PASS : no fatal error in stage$stage.out"
	endif
	if (`$grep -c -F -- "$expect" stage$stage.out`) then
		echo "PASS : stage$stage.out has $expect"
	else
		echo "FAIL : stage$stage.out does not have $expect"
	endif
	if (0 != $nmissing) then
		set n = `$grep -o -F "XECUTE value missing" stage$stage.out | wc -l`
		if ("$nmissing" == "$n") then
			echo "PASS : stage$stage.out has XECUTE value missing $n times"
		else
			echo "FAIL : stage$stage.out has XECUTE value missing $n times, but $nmissing were expected"
		endif
	endif
	set n = `$grep -c '^;trigger name:' stage$stage.out`
	if ("$trig" == "$n") then
		echo 'PASS : $ZTRIGGER("SELECT") lists '"$n trigger(s)"
	else
		echo 'FAIL : $ZTRIGGER("SELECT") lists '"$n trigger(s), but $trig was expected - see stage$stage/stage$stage.out"
	endif
	$gtm_tst/com/dbcheck.csh >& dbcheck.out
	if ($status) then
		echo "FAIL : dbcheck.csh failed - see stage$stage/dbcheck.out"
	endif
	cd ..
	echo
end
echo "# Done"
