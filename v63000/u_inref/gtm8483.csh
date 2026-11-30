#!/usr/local/bin/tcsh -f
#################################################################
#								#
# Copyright (c) 2015-2016 Fidelity National Information		#
# Services, Inc. and/or its subsidiaries. All rights reserved.	#
#								#
# Copyright (c) 2018-2026 YottaDB LLC and/or its subsidiaries.	#
# All rights reserved.						#
#								#
#	This source code contains the intellectual property	#
#	of its copyright holder(s), and is made available	#
#	under a license.  If you do not know the terms of	#
#	the license, please stop and do not read further.	#
#								#
#################################################################

# Turn off statshare related env var as it affects test output and is not considered worth the trouble to maintain
# the reference file with SUSPEND/ALLOW macros for STATSHARE and NON_STATSHARE
source $gtm_tst/com/unset_ydb_env_var.csh ydb_statshare gtm_statshare

#
# Verify that mupip jnl extract does not change the crash field.
#

source $gtm_tst/com/gtm_test_setbeforeimage.csh
setenv gtm_test_jnl SETJNL

$gtm_tst/com/dbcreate.csh mumps >&! dbcreate.log

echo "# Get the crash field left as TRUE"
$gtm_dist/mumps -run ^%XCMD 's ^x=1  zsy "kill -9 "_$j' #BYPASSOK
$MUPIP journal -show=header -forward -noverify mumps.mjl |& $grep Crash

echo "# Run the extract"
$MUPIP journal -extract -noverify -detail -for -fences=none mumps.mjl

echo "# Make sure journal extract does not reset it to FALSE"
$MUPIP journal -show=header -forward -noverify mumps.mjl |& $grep Crash

# Set WBTEST_CRASH_SHUTDOWN_EXPECTED to avoid assert from wcs_flu(). This test does kill -9. That could
# hit the running GT.M process while it is in the middle of executing wcs_wtstart. This could potentially
# leave some dirty buffers hanging in shared memory. So, set the white box test case to avoid asserts in wcs_flu()
# when mu_rndwn_file (invoked by mupip journal -recover which is done below) calls it.
setenv gtm_white_box_test_case_enable 1
setenv gtm_white_box_test_case_number 29

echo "# Make sure a recover goes just fine"
$MUPIP journal -recover -back -noverify "*"

# The process killed with kill -9 above did not run down the statistics database files or relinkctl files that the
# process had open (if any)
$gtm_tst/com/rundown_statsdb_relinkctl.csh

$gtm_tst/com/dbcheck.csh
