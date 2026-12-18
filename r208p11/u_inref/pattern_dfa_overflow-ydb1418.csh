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
echo "#---------------------------------------------------------------------------------------------------------#"
echo "# [YDB#1418] Pattern match with more than 25 different characters of one pattern code in a string literal #"
echo "#---------------------------------------------------------------------------------------------------------#"
echo
echo "# The DFA tables of a pattern have room for 25 different characters of each pattern code. A string"
echo "# literal with more characters of one code overwrote the characters of the next code in the tables."
echo "# Each stage checks the result of pattern matches whose string literal has 26 or 27 such characters."
echo

foreach stage (punct upper indir fits)
	switch ($stage)
	case "punct":
		echo '# Stage 1 : 27 different punctuation characters after the string literal "a"'
		breaksw
	case "upper":
		echo "# Stage 2 : all 26 upper-case letters"
		breaksw
	case "indir":
		echo "# Stage 3 : the patterns of stages 1 and 2, compiled at run time through indirection"
		breaksw
	case "fits":
		echo "# Stage 4 : a control, 25 different punctuation characters, which fit in the DFA tables"
		breaksw
	endsw
	# The string literals of stages 1 and 2 are in routines of their own, as compiling a routine compiles all of its
	# patterns, so that a failure in one stage does not affect the other stages
	if (("punct" == $stage) || ("upper" == $stage)) then
		set entry = "ydb1418$stage"
		set label = "ydb1418$stage"
		set routine = "ydb1418$stage"
	else
		set entry = "$stage^ydb1418pat"
		set label = "$stage"
		set routine = "ydb1418pat"
	endif
	echo '# Command : $ydb_dist/yottadb -run '"$entry"', where'
	sed -n "/^$label/,/^\tquit/p" $gtm_tst/$tst/inref/$routine.m | sed 's/^/#   /'
	switch ($stage)
	case "punct":
		echo '# Before the fix : compiling the patterns of the routine failed an assert (line 131) in'
		echo '#                  dfa_calc.c in a Debug build and got SIG-11 in a Release build, so there are no PASS lines'
		breaksw
	case "upper":
		echo '# Before the fix : compiling the patterns of the routine failed an assert (line 309) in dfa_calc.c in a'
		echo '#                  Debug build, so there are no PASS lines. A Release build gave the results below.'
		breaksw
	case "indir":
		echo '# Before the fix : compiling the first pattern through indirection failed an assert (line 131) in'
		echo '#                  dfa_calc.c in a Debug build and got SIG-11 in a Release build, so there are no PASS lines'
		breaksw
	case "fits":
		echo '# Before the fix : the same result'
		breaksw
	endsw
	echo '# With the fix   : expect the results below and yottadb exit status 0'
	$ydb_dist/yottadb -run $entry >&! $stage.out
	set stat = $status
	cat $stage.out
	if (0 == $stat) then
		echo "PASS : yottadb exited with status 0"
	else
		echo "FAIL : yottadb exited with status $stat"
	endif
	echo
end
