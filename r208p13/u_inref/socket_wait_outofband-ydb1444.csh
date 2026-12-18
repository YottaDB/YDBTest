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

echo "#-------------------------------------------------------------------------------------------------------------#"
echo '# [YDB#1444] Test a socket WRITE /WAIT with no timeout handles a MUPIP INTRPT or $ZTIMEOUT that arrives just  #'
echo '# before it waits at once                                                                                     #'
echo "#-------------------------------------------------------------------------------------------------------------#"
echo
echo '# A socket WRITE /WAIT with no timeout waited with no timeout, and checked for out-of-band events (a MUPIP'
echo '# INTRPT, a $ZTIMEOUT) only when the signal of an event interrupted the wait. The signal of an event that arrived'
echo '# before the wait started did not interrupt the wait, so the event was not handled until a socket became ready.'
echo '#'
echo '# White-box case 416 makes the process sleep just before each wait, until an out-of-band event happens or a'
echo '# socket is ready, so the event always arrives in that window. Without the fix, every stage prints FAIL.'
echo

$gtm_tst/com/dbcreate.csh mumps >& dbcreate.out
if ($status) then
	echo "TEST-E-FAIL : dbcreate.csh failed. See dbcreate.out"
	cat dbcreate.out
endif

# White-box case 416 sleeps up to 30 seconds before each wait, ending early once an event happens or a socket is
# ready. 30 seconds is more than any stage needs to cause the event.
setenv gtm_white_box_test_case_enable 1
setenv gtm_white_box_test_case_number 416
setenv gtm_white_box_test_case_count 30

foreach stage (1 2)
	if (1 == $stage) then
		set event = "MUPIP INTRPT"
		echo "# Stage 1 : WRITE /WAIT with no timeout on a listening socket, and a MUPIP INTRPT while the WRITE /WAIT is"
		echo "#           about to wait"
		echo '# Command : $gtm_dist/mumps -run waiter^ydb1444 1, $gtm_dist/mupip intrpt <pid>, then connect to the socket'
		echo '# Before the fix : $ZINTERRUPT did not run until the connection'
		echo '# With the fix   : expect $ZINTERRUPT to run in less than 20 seconds, and the WRITE /WAIT to return with'
		echo '#                  $KEY CONNECT after the connection'
	else
		set event = '$ZTIMEOUT'
		echo '# Stage 2 : WRITE /WAIT with no timeout on a listening socket, and a $ZTIMEOUT that expires while the WRITE'
		echo "#           /WAIT is about to wait"
		echo '# Command : $gtm_dist/mumps -run waiter^ydb1444 2, which sets $ZTIMEOUT to 2 seconds before the WRITE /WAIT'
		echo '# Before the fix : the $ZTIMEOUT code did not run until a connection'
		echo '# With the fix   : expect the $ZTIMEOUT code to run in less than 20 seconds'
	endif
	$gtm_dist/mumps -run %XCMD 'kill ^handled,^waitkey'
	rm -f waiter.port
	($gtm_dist/mumps -run waiter^ydb1444 $stage >& waiter$stage.out &) >& /dev/null
	set pid = `$gtm_dist/mumps -run waitport^ydb1444`
	if ("$pid" !~ [0-9]*) then
		echo "$pid"
		continue
	endif
	if (1 == $stage) then
		# Give the WRITE /WAIT time to reach the white-box sleep before the wait
		sleep 1
		$gtm_dist/mupip intrpt $pid >& intrpt$stage.out
	endif
	$gtm_dist/mumps -run check^ydb1444 "$event"
	$gtm_tst/com/wait_for_proc_to_die.csh $pid 120
	cat waiter$stage.out
	echo
end
unsetenv gtm_white_box_test_case_enable gtm_white_box_test_case_number gtm_white_box_test_case_count

$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "TEST-E-FAIL : dbcheck.csh failed. See dbcheck.out"
	cat dbcheck.out
endif
