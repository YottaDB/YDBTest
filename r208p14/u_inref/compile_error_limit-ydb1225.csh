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
echo '# [YDB#1225] The compiler compiles a routine with more than 128 lines that have a syntax error, and  #'
echo '# produces an object file for the routine                                                            #'
echo "#----------------------------------------------------------------------------------------------------#"
echo
echo '# Without the fix, the compiler stopped reading a routine after the 129th line with a syntax error,'
echo '# and did not produce an object file even with -IGNORE (the default), so the routine could not run.'
echo '# A routine with lines that have syntax errors, but that never runs those lines, is valid M code.'
echo '# With the fix, the compiler reads the whole routine, reports every error, and produces an object'
echo '# file with -IGNORE, as it does for a routine with fewer errors.'
echo '# Each routine eNNN.m below has NNN lines with a syntax error (" set x="), followed by the label ok,'
echo '# which writes "ok reached". Each stage prints PASS or FAIL for each check.'
echo

foreach stage (1 2 3 4 5)
	set quals = ""
	set experrs = "EXPR"
	set expobj = 1
	set exprun = 1
	set explist = 0
	switch ($stage)
	case 1:
		set n = 128
		echo '# Stage 1 : A routine with 128 lines that have a syntax error (the most that compiled without the'
		echo '#           fix). Expect 128 errors, an object file, and the label ok to run.'
		echo '# Before the fix : this stage passed, with the output below.'
		breaksw
	case 2:
		set n = 129
		echo '# Stage 2 : A routine with 129 lines that have a syntax error. Expect 129 errors, an object file,'
		echo '#           and the label ok to run.'
		echo '# Before the fix : no object file was produced (ZLNOOBJECT), so the object file check was a FAIL'
		echo '#                  line, and the check of the label ok was a FAIL line followed by ZLNOOBJECT, as'
		echo '#                  the compile on the ZLINK of e129 failed the same way.'
		breaksw
	case 3:
		set n = 1000
		echo '# Stage 3 : A routine with 1000 lines that have a syntax error. Expect 1000 errors, an object file,'
		echo '#           and the label ok, which follows all the errors, to run.'
		echo '# Before the fix : the compiler reported only 129 errors and produced no object file, so the checks of'
		echo '#                  the number of errors, the object file and the label ok were FAIL lines.'
		breaksw
	case 4:
		set n = 1000
		set quals = "-noignore"
		set experrs = "EXPR ZLINKFILE ZLNOOBJECT"
		set expobj = 0
		set exprun = 0
		echo '# Stage 4 : The routine of stage 3 compiled with -NOIGNORE. Expect 1000 errors, ZLINKFILE and'
		echo '#           ZLNOOBJECT, and no object file, as -NOIGNORE produces no object file for a routine'
		echo '#           with errors.'
		echo '# Before the fix : the compiler reported only 129 errors, so the first check was a FAIL line.'
		breaksw
	case 5:
		set n = 1000
		set quals = "-list=e1000.lis"
		set exprun = 0
		set explist = 1
		echo '# Stage 5 : The routine of stage 3 compiled with -LIST. Expect 1000 errors, an object file, and a'
		echo '#           listing that ends with "1000 errors" and has no "COMPILATION TERMINATED DUE TO EXCESS'
		echo '#           ERRORS" line.'
		echo '# Before the fix : the compiler reported only 129 errors and produced no object file, and the'
		echo '#                  listing ended with "129 errors" and "COMPILATION TERMINATED DUE TO EXCESS'
		echo '#                  ERRORS", so all the checks but the one for the errors that were reported were'
		echo '#                  FAIL lines.'
		breaksw
	endsw
	set rtn = e$n
	if (! -e $rtn.m) then
		# Create eNNN.m with NNN lines that have a syntax error, followed by the label ok
		awk -v n=$n 'BEGIN {print "e" n " ; " n " lines with a syntax error, then label ok"; for (i = 1; i <= n; i++) print " set x="}' >&! $rtn.m
		echo 'ok	write "ok reached",! quit' >> $rtn.m
	endif
	rm -f $rtn.o
	set out = ${rtn}_stage$stage.out
	if ("" == "$quals") then
		echo '# Command : $gtm_exe/mumps '"$rtn.m"
	else
		echo '# Command : $gtm_exe/mumps '"$quals $rtn.m"
	endif
	$gtm_exe/mumps $quals $rtn.m >&! $out
	set nerr = `$grep -c "%YDB-E-EXPR," $out`
	if ($n == $nerr) then
		echo "PASS : $nerr EXPR errors reported (expected $n)"
	else
		echo "FAIL : $nerr EXPR errors reported (expected $n)"
	endif
	# Check that the expected errors are there, and filter them out of $out for the framework error scan. The output
	# of check_error_exist.csh quotes every matching line, so it goes to a .logx file, which the error scan skips.
	$gtm_tst/com/check_error_exist.csh $out $experrs >&! ${out}_check.logx
	if (! $status) then
		echo "PASS : $out has the errors $experrs"
	else
		echo "FAIL : $out does not have all the errors $experrs. See ${out}_check.logx"
	endif
	if (-e $rtn.o) then
		set isobj = 1
	else
		set isobj = 0
	endif
	if ($expobj == $isobj) then
		echo "PASS : object file $rtn.o exists is $isobj (expected $expobj)"
	else
		echo "FAIL : object file $rtn.o exists is $isobj (expected $expobj)"
	endif
	if ($exprun) then
		echo "# Command : "'$gtm_exe/mumps'" -run ok^$rtn"
		$gtm_exe/mumps -run ok^$rtn >&! run_stage$stage.out
		if ("ok reached" == "`cat run_stage$stage.out`") then
			echo "PASS : ok^$rtn wrote ok reached"
		else
			echo "FAIL : ok^$rtn did not write ok reached. The last line of the output follows."
			tail -1 run_stage$stage.out
		endif
	endif
	if ($explist) then
		$grep -q "^ *$n errors" $rtn.lis
		if (! $status) then
			echo "PASS : listing has the line $n errors"
		else
			echo "FAIL : listing does not have the line $n errors. The end of the listing follows."
			tail -3 $rtn.lis
		endif
		$grep -q "COMPILATION TERMINATED" $rtn.lis
		if ($status) then
			echo "PASS : listing has no COMPILATION TERMINATED line"
		else
			echo "FAIL : listing has a COMPILATION TERMINATED line"
		endif
	endif
	echo
end
