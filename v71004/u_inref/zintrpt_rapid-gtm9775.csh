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
GTM-9775 - Test the following release note
********************************************************************************************

Release note (from http://tinco.pair.com/bhaskar/gtm/doc/articles/GTM_V7.1-004_Release_Notes.html#GTM-DE197637775)

GT.M appropriately handles a high rate of MUPIP interrupts. Previously, under rare circumstances where a process received many MUPIP INTRPTs in rapid succession, the process could fail with an GTMASSERT error. This issue was only seen in development and not reported by any customer. (GTM-9775)

CAT_EOF
echo

echo '# The rare circumstance is a $ZINTERRUPT whose code does not compile. Each MUPIP INTRPT (a SIGUSR1) then ends in'
echo '# the code that reports an ERRWZINTR error to the system log and then resets the state of the interrupt. A SIGUSR1'
echo '# that arrived while that code reset the state left the state inconsistent, and the process then terminated with a'
echo '# GTMASSERT2 fatal error. V7.1-004 shortened the time in which that can happen. YottaDB removed that time altogether'
echo '# (both Debug and Release builds of YottaDB still failed after the V7.1-004 merge).'
echo '# This subtest starts a process whose $ZINTERRUPT does not compile and that runs M code for 10 seconds (a FOR loop'
echo '# for 5 seconds and then a FOR loop of XECUTE commands for 5 seconds), and two processes that each send a SIGUSR1'
echo '# to that process in a loop, as fast as they can, for 12 seconds or until that process is gone. The'
echo '# subtest checks that the process lasts the 10 seconds and that no fatal error file or core file is left behind.'
echo

echo '# Run [mumps -run gtm9775]'
$gtm_dist/mumps -run gtm9775
echo '# Check that there is no fatal error file and no core file'
set nonomatch
set files = (YDB_FATAL_ERROR* GTM_FATAL_ERROR* core*)
unset nonomatch
if ("$files" == "YDB_FATAL_ERROR* GTM_FATAL_ERROR* core*") then
	echo "PASS"
else
	echo "FAIL : found $files"
endif
