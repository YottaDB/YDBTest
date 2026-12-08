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
echo '# [YDB#1443] Test a terminal READ handles a Ctrl-C, MUPIP INTRPT or $ZTIMEOUT that arrives just before it     #'
echo '# waits for input at once                                                                                     #'
echo "#-------------------------------------------------------------------------------------------------------------#"
echo
echo '# A terminal READ, and direct mode without readline, check for out-of-band events (a Ctrl-C of a CTRAP, a'
echo '# MUPIP INTRPT, a $ZTIMEOUT) and then wait for input, relying on the signal of a later event to interrupt the'
echo '# wait. The signal of an event that arrived after the check and before the wait started did not interrupt the'
echo '# wait, so the event was handled only after the wait timed out, about 100 seconds later.'
echo '#'
echo '# White-box case 416 makes the process sleep just before each wait for input, until an out-of-band event happens'
echo '# or input is available, so the event always arrives in that window. Without the fix, every stage prints FAIL.'
echo

# White-box case 416 sleeps up to 30 seconds before each wait for input, ending early once an event happens or
# input is available. 30 seconds is more than any stage needs to cause its event.
setenv gtm_white_box_test_case_enable 1
setenv gtm_white_box_test_case_number 416
setenv gtm_white_box_test_case_count 30

echo '# Run [expect tt_read_outofband_wait-ydb1443.exp]'
(expect -d $gtm_tst/$tst/u_inref/tt_read_outofband_wait-ydb1443.exp > tt1443.exp.out) >& tt1443.exp.dbg
cat tt1443.exp.out
unsetenv gtm_white_box_test_case_enable gtm_white_box_test_case_number gtm_white_box_test_case_count
