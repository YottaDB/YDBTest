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
echo '# [YDB#1413] A stringpool garbage collection after a second NEW $ZTRAP does not fail                 #'
echo "#----------------------------------------------------------------------------------------------------#"
echo
echo '# Each stage runs, in a new process, a SET $ZTRAP, then 1 to 3 NEW $ZTRAP and a stringpool garbage'
echo '# collection (VIEW "STP_GCOL") in a frame, with the sorting (VIEW "STP_GCOL_NOSORT":0) or the'
echo '# non-sorting (VIEW "STP_GCOL_NOSORT":1) garbage collection. Each stage checks that the output has no'
echo '# fatal error, and checks the lines that the stage writes. The second NEW $ZTRAP saves the explicitly'
echo '# null $ZTRAP that the first NEW $ZTRAP left, and each stage writes "end" at the end.'
echo

cp $gtm_tst/$tst/inref/ydb1413ztrapnew.m .
echo '# Command for each stage : $gtm_dist/mumps -run %XCMD '"'"'do stage^ydb1413ztrapnew(<n>,<nosort>)'"'"', where'
sed -n '/^stage(n,nosort)/,/^\tquit/p' ydb1413ztrapnew.m | sed 's/^/#   /'
sed -n '/^new(n)/,/^\tquit/p' ydb1413ztrapnew.m | sed 's/^/#   /'
echo
set stage = 0
foreach nosort (0 1)
	foreach n (1 2 3)
		@ stage++
		echo "# Stage $stage : $n NEW "'$ZTRAP, VIEW "STP_GCOL_NOSORT":'"$nosort"
		set expect = ('in frame: length=0' 'after quit: ztrap=write 1' 'end')
		if (1 == $n) then
			echo '# Before the fix : Debug and Release builds wrote the lines expected'
		else if (0 == $nosort) then
			echo '# Before the fix : a Release build wrote the lines expected. A Debug build failed an assert in'
			echo '#                  stp_gcol_src.h'
		else
			echo '# Before the fix : a Release build was killed by a signal. A Debug build failed an assert in'
			echo '#                  stp_gcol_src.h'
		endif
		echo "# With the fix   : expect each of these lines once : $expect"
		$gtm_dist/mumps -run %XCMD "do stage^ydb1413ztrapnew($n,$nosort)" >& stage$stage.out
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
end
echo "# Done"
