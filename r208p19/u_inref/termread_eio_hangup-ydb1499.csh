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

echo "#--------------------------------------------------------------------------------------------------------------#"
echo '# [YDB#1499] Test a READ from a terminal handles a read() that fails with EIO as a hangup, not as an ENO5 error #'
echo "#--------------------------------------------------------------------------------------------------------------#"
echo
echo '# When a terminal hangs up, read() of the terminal returns 0, but while the kernel is still hanging up the terminal,'
echo '# read() can instead fail with EIO. READ *x, READ x and Direct Mode input handled a read() that returns 0 as a dropped'
echo '# connection, but issued EIO as a %SYSTEM-E-ENO5 error.'
echo '#'
echo '# White-box case 428 (WBTEST_TERM_READ_EIO) makes every read of the terminal fail with EIO. Each stage runs one form'
echo '# of READ in a terminal with that white-box case, types "a" and Return, and checks that the process ends, with no'
echo '# ENO5 error. A READ x that finds a dropped connection issues an IOEOF error, and Direct Mode input does too, so those'
echo '# stages also check for IOEOF. A READ *x that finds a dropped connection issues no error.'
echo '#'
echo '# Before the fix : ENO5, and the process loops issuing ENO5, as Direct Mode, after the error, reads the terminal again'
echo '# With the fix   : the process ends, with no ENO5'
echo

# Direct Mode reads the terminal with readline instead when ydb_readline (YottaDB only) is set, and readline already
# handles a read error as the end of input
unsetenv ydb_readline

set labels = (rdone readfl readflt direct)
set forms = ("READ *x" "READ x" "READ x:5" "Direct Mode input")
set ioeof_expect = (0 1 1 1)	# 1 if a dropped connection issues IOEOF
foreach stage (1 2 3 4)
	set label = $labels[$stage]
	set form = "$forms[$stage]"
	set ioeof_expected = $ioeof_expect[$stage]
	if ("direct" == $label) then
		echo "# Stage $stage : $form"
		echo '# Command : expect termread_eio_hangup-ydb1499.exp direct   (runs $gtm_dist/mumps -direct)'
	else
		echo "# Stage $stage : $form (label $label of ydb1499.m)"
		echo "# Command : expect termread_eio_hangup-ydb1499.exp $label   (runs "'$gtm_dist/mumps -run '"${label}^ydb1499)"
	endif
	setenv gtm_white_box_test_case_enable 1
	setenv gtm_white_box_test_case_number 428
	# Use .outx (not .out) so the test framework error scan does not pick up the expected IOEOF in the raw expect output
	(expect -f $gtm_tst/$tst/u_inref/termread_eio_hangup-ydb1499.exp $label > $label.outx) >& $label.dbg
	unsetenv gtm_white_box_test_case_enable
	unsetenv gtm_white_box_test_case_number
	$grep -q "TEST-E-FAIL" $label.outx
	if ($status) then
		echo "PASS : the process ended"
	else
		echo "FAIL : the process did not end (see $label.outx)"
	endif
	$grep -q "ENO5" $label.outx
	if ($status) then
		echo "PASS : no ENO5 error"
	else
		echo "FAIL : ENO5 error (see $label.outx)"
	endif
	$grep -q "YDB-E-IOEOF" $label.outx
	@ ioeof_found = ! $status
	if ($ioeof_found == $ioeof_expected) then
		if ($ioeof_expected) then
			echo "PASS : IOEOF error, as for a dropped connection"
		else
			echo "PASS : no IOEOF error, as for a dropped connection"
		endif
	else
		echo "FAIL : IOEOF error found = $ioeof_found, expected $ioeof_expected (see $label.outx)"
	endif
	echo
end
