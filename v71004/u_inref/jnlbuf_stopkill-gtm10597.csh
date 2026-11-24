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
cat << CAT_EOF | sed 's/^/# /;'
********************************************************************************************
GTM-10597 - Test the following release note
********************************************************************************************

Release note (from http://tinco.pair.com/bhaskar/gtm/doc/articles/GTM_V7.1-004_Release_Notes.html#GTM-DE1959410597)

GT.M protects itself against a rare case where a MUPIP STOP or other process kills could occur in a vulnerable window of a handful of instructions and create an inconsistent state in the journal buffer which could cause GT.M processes to loop indefinitely while trying commit an update. This issue did not compromise database integrity. (GTM-10597)

CAT_EOF
echo

echo '# The vulnerable window is in the code that advances the two fields of the journal buffer that record where the next'
echo '# journal record goes (the SET_JBP_FREEADDR macro), while the process holds the phase2 commit latch of the journal'
echo '# buffer. White-box test case 187 (WBTEST_JNL_CLEANUP), which V7.1-004 added, terminates the process inside that'
echo '# window, after the first field is updated and before the second field is updated. A white-box count of 300 makes'
echo '# the process send itself a MUPIP STOP (SIGTERM) five times and a count of 1 makes the process send itself a kill -9.'
echo '# For each of the two, this subtest checks that'
echo '#   1. a process that updates the database with the white-box test case enabled, and waits for the journal file'
echo '#      to be written (VIEW "JNLWAIT", without holding crit) after each update, is terminated before the process'
echo '#      finishes its updates (that is, the process was terminated inside the window),'
echo '#   2. a second process (with no white-box test case) that first waits for the journal file to be written (VIEW'
echo '#      "JNLFLUSH") then finishes 1000 updates instead of looping indefinitely,'
echo '#   3. MUPIP JOURNAL -VERIFY finds the journal file to be good, and'
echo '# at the end that MUPIP INTEG finds no errors in the database (done by dbcheck.csh).'
echo

echo '# Create database'
$gtm_tst/com/dbcreate.csh mumps >& dbcreate.out
if ($status) then
	echo "TEST-E-DBCREATE, dbcreate.csh failed. Output of dbcreate.out follows"
	cat dbcreate.out
endif
echo '# Turn journaling on (NOBEFORE so that the subtest also works with the MM access method)'
$MUPIP set -journal=enable,on,nobefore -reg "*" >& jnl_on.out
if ($status) then
	echo "TEST-E-JNLON, MUPIP SET -JOURNAL failed. Output of jnl_on.out follows"
	cat jnl_on.out
endif
echo

foreach stage (stop kill)
	if ("stop" == $stage) then
		echo '# Stage 1 : MUPIP STOP inside the window (white-box count of 300)'
		@ count = 300
	else
		echo '# Stage 2 : kill -9 inside the window (white-box count of 1)'
		@ count = 1
	endif
	echo "# Run [mumps -run start^gtm10597 $stage first] with the white-box test case enabled"
	setenv gtm_white_box_test_case_enable 1
	setenv gtm_white_box_test_case_number 187	# WBTEST_JNL_CLEANUP
	setenv gtm_white_box_test_case_count $count
	$gtm_dist/mumps -run start^gtm10597 $stage first
	# A white-box test case is enabled by the mere presence of these env vars, so remove all three
	unsetenv gtm_white_box_test_case_enable
	unsetenv gtm_white_box_test_case_number
	unsetenv gtm_white_box_test_case_count
	if ("stop" == $stage) then
		echo '# Expect the first process to have terminated with a FORCEDHALT error'
		$grep FORCEDHALT first_$stage.errx
	endif
	echo "# Run [mumps -run start^gtm10597 $stage second] with no white-box test case"
	$gtm_dist/mumps -run start^gtm10597 $stage second
	echo "# Run [mumps -run check^gtm10597 $stage]"
	$gtm_dist/mumps -run check^gtm10597 $stage
	echo '# Run [mupip rundown] and [mupip rundown -relinkctl] as the terminated process could not run down the database'
	echo '# or (if the test framework chose auto-relink) the relinkctl shared memory'
	$MUPIP rundown -reg "*" >& rundown_$stage.out
	$MUPIP rundown -relinkctl >& rundown_relinkctl_$stage.outx
	echo '# Run [mupip journal -verify -forward]. Expect a JNLSUCCESS message'
	$MUPIP journal -verify -forward mumps.mjl >& jnlverify_$stage.out
	$grep -E -- '-[SEWF]-' jnlverify_$stage.out
	echo
end

echo '# Check database integrity'
$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "TEST-E-DBCHECK, dbcheck.csh failed. Output of dbcheck.out follows"
	cat dbcheck.out
endif
