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
# Called by r208/u_inref/naked_wrong_node-ydb1475.csh.
# Usage : ydb1475_run.csh <group> <output file> [summary]
# Runs each case of <group> of ydb1475.m in a new process, with the output in <output file>, and checks that each case
# reported its $REFERENCE. Without "summary", writes every line of the output. With "summary", writes only the lines
# that are not PASS lines, and then the number of PASS lines.
set grp = $1
set outfile = $2
rm -f $outfile
set cases = (`$gtm_dist/mumps -run list^ydb1475 $grp`)
foreach case ($cases)
	$gtm_dist/mumps -run run^ydb1475 $grp $case >>& $outfile
end
if ("summary" == "$3") then
	$grep -v '^PASS : ' $outfile
	echo "PASS lines : `$grep -c '^PASS : ' $outfile`"
else
	cat $outfile
endif
set nref = `$grep -c -E '^(PASS|FAIL) : [a-z0-9]* : (\$REFERENCE is|error) ' $outfile`
if ($#cases == $nref) then
	echo "PASS : each of the $#cases cases of $grp reported its "'$REFERENCE'
else
	echo "FAIL : $nref of the $#cases cases of $grp reported its "'$REFERENCE'" - see $outfile"
endif
set nother = `$grep -c -v -E '^(PASS|FAIL) : ' $outfile`
if ($nother) then
	echo "FAIL : $outfile has $nother line(s) that are not PASS or FAIL lines"
endif
