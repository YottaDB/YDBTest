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

echo "#--------------------------------------------------------------------------------------------------------#"
echo '# [YDB#1423] A process that gets STACKOFLOW with VIEW "TRACE" on exits with status 116 and without a core #'
echo "#--------------------------------------------------------------------------------------------------------#"
echo
echo '# When a process exits because of a STACKOFLOW error with VIEW "TRACE" on, the exit handler writes the trace data'
echo '# to the trace global. In a database that has had triggers, that update starts an implicit transaction to read the'
echo '# triggers, which needs an M stack entry. If the M stack had no room left, the update got a second STACKOFLOW,'
echo '# and the exit handler dumped a core (exit status 131) instead of exiting with the STACKOFLOW status (116).'
echo '# How much room is left depends on the run mode and the platform, so the test runs the same program with'
echo '# "mumps -run" and from direct mode.'
echo

# The test framework sets gtm_trace_gbl_name at random, which turns M profiling on when a process starts. The
# VIEW "TRACE" of so^ydb1423 would then issue a TRACINGON message (tracing already on), which is not one of the
# messages that check^ydb1423 expects. This subtest turns tracing on itself, so unset the variable.
unsetenv gtm_trace_gbl_name
cp $gtm_tst/$tst/inref/ydb1423.m .
$gtm_tst/com/dbcreate.csh mumps >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
echo '# Give the database a trigger history: add a trigger and delete the trigger'
echo '# Command : $gtm_dist/mumps -run trig^ydb1423'
$gtm_dist/mumps -run trig^ydb1423
echo

# ydb_mstack_size would override gtm_mstack_size in YottaDB
unsetenv ydb_mstack_size
set stagenum = 0
foreach mode (run dir)
	@ stagenum = $stagenum + 1
	echo "# Stage $stagenum : so^ydb1423 (VIEW "'"TRACE"'", then recursion until STACKOFLOW) with gtm_mstack_size=25, $mode mode"
	echo '# Command : $gtm_dist/mumps -run clean^ydb1423'
	$gtm_dist/mumps -run clean^ydb1423
	if ("run" == $mode) then
		echo '# Command : env gtm_mstack_size=25 $gtm_dist/mumps -run so^ydb1423 >& so_run.out'
		env gtm_mstack_size=25 $gtm_dist/mumps -run so^ydb1423 >& so_run.out
		set stat = $status
	else
		echo "# Command : echo ' do so^ydb1423' | env gtm_mstack_size=25 "'$gtm_dist/mumps -dir >& so_dir.out'
		echo ' do so^ydb1423' | env gtm_mstack_size=25 $gtm_dist/mumps -dir >& so_dir.out
		set stat = $status
	endif
	if ("run" == $mode) then
		echo '# Before the fix : the trace data update got a second STACKOFLOW, and the exit handler dumped a core (the'
		echo '#                  shell reported "Quit (core dumped)"), so the process exited with status 131. The first'
		echo '#                  and the third check failed (two STACKOFLOW errors and no MPROFRUNDOWN).'
	else
		echo '# Before the fix : the same result, as in direct mode the M stack still had room for the trace data update'
	endif
	echo '# With the fix   : expect exit status 116 and no core, with one STACKOFLOW and the trace data written, or with'
	echo '#                  a second STACKOFLOW in the trace data update and MPROFRUNDOWN'
	echo '# Command : $gtm_dist/mumps -run check^ydb1423 so_'"$mode"'.out <exit status>'
	$gtm_dist/mumps -run check^ydb1423 so_$mode.out $stat
	# The STACKOFLOW errors, and MPROFRUNDOWN in some run modes and platforms, are expected (check^ydb1423 checked them).
	# How many there are varies, so keep the output of check_error_exist.csh out of the reference file.
	$gtm_tst/com/check_error_exist.csh so_$mode.out "STACKOFLOW|MPROFRUNDOWN" >& check_error_$mode.logx
	if ($status) then
		echo "FAIL : check_error_exist.csh failed. Output follows."
		cat check_error_$mode.logx
	endif
	# Keep the fatal error ZSHOW files of the STACKOFLOW out of the check for unexpected ones
	foreach prefix (YDB GTM)
		ls -1 ${prefix}_FATAL_ERROR* >& /dev/null
		if (0 == $status) then
			foreach fatalname (${prefix}_FATAL_ERROR*)
				mv $fatalname hidden_expected_${mode}_$fatalname
			end
		endif
	end
	echo
end

$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
echo "# Done"
