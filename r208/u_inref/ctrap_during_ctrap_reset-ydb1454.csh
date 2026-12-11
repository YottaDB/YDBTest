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

echo "#---------------------------------------------------------------------------------------------------------------------#"
echo '# [YDB#1454] Test a CTRAP that arrives while a CTRAP error is being reset gives a CTRAP error and no GTMASSERT2       #'
echo '# A process sets <CTRL-C> as a CTRAP character on its principal device and a $ETRAP that clears $ECODE and goes to a  #'
echo '# label, and an expect script types <CTRL-C>. White box case 420 (WBTEST_CTRAP_DURING_CTRAP_RESET) makes two more     #'
echo '# <CTRL-C> CTRAPs arrive, both of which a high rate of <CTRL-C> can also make arrive:                                 #'
echo '#   1. while the error handling of the first CTRAP resets its event, after the transfer table reset and before the    #'
echo '#      event state reset                                                                                              #'
echo '#   2. right after the $ETRAP code leaves the error frame (in op_unwind(), after the last event check before the next #'
echo '#      M line)                                                                                                        #'
echo '# Before the fix, the CTRAP of item 1 is left in the transfer table with its event state "not in play", the CTRAP of  #'
echo '# item 2 then sets the event to "no event" with the transfer table unchanged, and the next M line fails with          #'
echo '# GTMASSERT2 in async_action(). With the fix, the CTRAP of item 1 is a second CTRAP error and item 2 adds nothing.    #'
echo "#---------------------------------------------------------------------------------------------------------------------#"
echo

cp $gtm_tst/$tst/inref/ydb1454.m .
echo '# Run [expect ctrap_during_ctrap_reset-ydb1454.exp] with white box case 420 enabled'
setenv gtm_white_box_test_case_enable 1
setenv gtm_white_box_test_case_number 420
# Use .outx (not .out) file names below so the test framework error scan does not pick up raw expect output
(expect -d $gtm_tst/$tst/u_inref/ctrap_during_ctrap_reset-ydb1454.exp > ctrap.exp.outx) >& ctrap.exp.dbg
unsetenv gtm_white_box_test_case_enable gtm_white_box_test_case_number
echo '# Expect no TEST-E-FAIL and no fatal error in the expect output'
$grep -aE 'TEST-E-FAIL|-F-' ctrap.exp.outx | sort -u
echo '# Show result.txt, which the process writes at the end'
cat result.txt
echo '# Check that there is no fatal error file and no core file'
set nonomatch
set files = (YDB_FATAL_ERROR* GTM_FATAL_ERROR* core*)
unset nonomatch
if ("$files" == "YDB_FATAL_ERROR* GTM_FATAL_ERROR* core*") then
	echo "PASS"
else
	echo "FAIL : found $files"
endif
