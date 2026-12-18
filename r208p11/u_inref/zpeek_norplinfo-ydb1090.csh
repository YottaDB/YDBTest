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
echo '# [YDB#1090] A $ZPEEK() of a journal pool structure before any global reference does not assert      #'
echo "#----------------------------------------------------------------------------------------------------#"
echo
echo '# Each stage runs, in a new process with no global reference and no replication instance file, a'
echo '# $ZPEEK() of one journal pool mnemonic, checks that the output has no fatal error, and checks the'
echo '# lines that the stage writes. ydb1090zpeek.m writes "error=<mnemonic>" for an error, and each stage'
echo '# writes "end" at the end.'
echo
echo '# The process must have no replication instance file, so unset the variables that name one'
echo '# Command : unsetenv ydb_repl_instance gtm_repl_instance'
unsetenv ydb_repl_instance gtm_repl_instance
echo

cp $gtm_tst/$tst/inref/ydb1090zpeek.m .
echo '# Command for each stage : $gtm_dist/mumps -run %XCMD '"'"'do stage^ydb1090zpeek("<mnemonic>")'"'"', where'
sed -n '/^stage(mnemonic)/,/^\tquit/p' ydb1090zpeek.m | sed 's/^/#   /'
sed -n '/^peek(mnemonic)/,/^\tquit/p' ydb1090zpeek.m | sed 's/^/#   /'
echo
set stage = 0
foreach mnemonic (JPCREPL NLREPL RIHREPL GSLREPL:0 GLFREPL:0)
	@ stage++
	echo "# Stage $stage : "'$ZPEEK("'"$mnemonic"'",0,4,"U")'
	set expect = ('error=ZPEEKNORPLINFO' 'end')
	echo '# Before the fix : a Release build wrote the lines expected. A Debug build failed an assert in'
	echo '#                  op_fnzpeek.c'
	echo "# With the fix   : expect each of these lines once : $expect"
	$gtm_dist/mumps -run %XCMD 'do stage^ydb1090zpeek("'"$mnemonic"'")' >& stage$stage.out
	if (`$grep -c -- "-F-" stage$stage.out`) then
		echo "FAIL : stage$stage.out has a fatal error"
	else
		echo "PASS : no fatal error in stage$stage.out"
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
	echo
end
echo "# Done"
