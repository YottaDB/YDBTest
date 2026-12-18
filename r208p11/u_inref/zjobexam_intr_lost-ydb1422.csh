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

echo "#-------------------------------------------------------------------------------------------------------#"
echo '# [YDB#1422] A job interrupt pending at $ZJOBEXAM() is not lost, and later interrupts and TP restarts work #'
echo "#-------------------------------------------------------------------------------------------------------#"
echo
echo '# If a job interrupt was pending when $ZJOBEXAM() was called, the ZSHOW that $ZJOBEXAM() does recognized the'
echo '# interrupt, and the condition handler of the ZSHOW discarded the interrupt: $ZINTERRUPT did not run and $ZININTERRUPT'
echo '# stayed 1. After that, the process ignored later job interrupts, a TP restart failed GTMASSERT2, and in Debug'
echo '# builds the next check for events failed an assert or dumped a core.'
echo '#'
echo '# Each check prints PASS or FAIL. $ZINTERRUPT counts its invocations. Each stage runs in its own process, so'
echo '# the update in stages 4 to 11 is the first update of a global in that process.'
echo '#'
echo '# Stages 1 to 3 send the process a SIGUSR1 (the signal that MUPIP INTRPT sends) from a ZSYSTEM on the same line'
echo '# as the $ZJOBEXAM(). The process sends the signal only to its own $JOB, after checking that $JOB is positive.'
echo '# Stages 4 to 11 need no signal: with $ZTEXIT true, the first update of a global in a database that has had'
echo '# triggers runs an implicit transaction to read the triggers, and the end of that transaction queues a job'
echo '# interrupt. Stages 6 to 11 run in direct mode, where that interrupt is still pending at the $ZJOBEXAM() on the'
echo '# next line, and then do one thing that, without the fix, recognized the lost interrupt a second time. Stages'
echo '# 4 to 11 need YottaDB, as they use YottaDB behavior of $ZTEXIT.'
echo

cp $gtm_tst/$tst/inref/ydb1422.m .
$gtm_tst/com/dbcreate.csh mumps >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
echo '# Give the database a trigger history: add a trigger and delete the trigger'
echo '# Command : $gtm_dist/mumps -run trig^ydb1422'
$gtm_dist/mumps -run trig^ydb1422
echo

set stagenum = 0
foreach stage (sig trestart implicit)
	@ stagenum = $stagenum + 1
	echo "# Stage $stagenum : $stage^ydb1422"
	$gtm_dist/mumps -run desc^ydb1422 $stage
	echo "# Command : "'$gtm_dist/mumps -run '"$stage^ydb1422"
	$gtm_dist/mumps -run $stage^ydb1422
	echo
end

if (! -e $gtm_dist/yottadb) then
	echo "# Stages 4 to 11 need YottaDB. Skipped."
	echo "# Done"
	exit
endif
foreach stage (ztset ztkill)
	@ stagenum = $stagenum + 1
	echo "# Stage $stagenum : $stage^ydb1422"
	$gtm_dist/mumps -run desc^ydb1422 $stage
	echo '# Command : $gtm_dist/mumps -run seta^ydb1422'
	$gtm_dist/mumps -run seta^ydb1422
	echo "# Command : "'$gtm_dist/mumps -run '"$stage^ydb1422"
	$gtm_dist/mumps -run $stage^ydb1422
	echo
end
foreach stage (nextline gzwrite zjobexam2 query tpztimeout ztimeout)
	@ stagenum = $stagenum + 1
	echo "# Stage $stagenum : $stage^ydb1422 in direct mode"
	$gtm_dist/mumps -run desc^ydb1422 $stage
	echo '# Command : $gtm_dist/mumps -run seta^ydb1422'
	$gtm_dist/mumps -run seta^ydb1422
	echo "# Command : "'$gtm_dist/mumps -run dm^ydb1422 '"$stage"
	$gtm_dist/mumps -run dm^ydb1422 $stage
	echo "# Command : "'$gtm_dist/mumps -dir < '"$stage.dm"
	$gtm_dist/mumps -dir < $stage.dm |& sed -E '/^(YDB|GTM)>$/d;/^$/d'
	echo
end

$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
echo "# Done"
