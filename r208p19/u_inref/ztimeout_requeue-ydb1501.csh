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
echo '# [YDB#1501] Test a $ZTIMEOUT taken off the queue just before a job interrupt arrives still takes effect              #'
echo '# The routine sends itself SIGUSR1. The $ZINTERRUPT sets a 1 second $ZTIMEOUT and hangs for 2 seconds, so the         #'
echo '# $ZTIMEOUT expires while the $ZINTERRUPT runs and is queued. White-box case 429 adds a job interrupt right after the #'
echo '# $ZTIMEOUT is taken off the queue at the end of the $ZINTERRUPT, so the $ZINTERRUPT runs a second time.             #'
echo '# Before the fix : the $ZTIMEOUT is discarded, and the vector does not run within 30 seconds                         #'
echo '# With the fix   : the $ZTIMEOUT is put back on the queue, and the vector runs after the second $ZINTERRUPT ends     #'
echo "#---------------------------------------------------------------------------------------------------------------------#"
echo
echo '# Enable white-box case 429 (WBTEST_POPPED_EVENT_JOBINTERRUPT)'
setenv gtm_white_box_test_case_enable 1
setenv gtm_white_box_test_case_number 429
echo '# Command : $gtm_dist/mumps -run requeue^ydb1501'
$gtm_dist/mumps -run requeue^ydb1501
unsetenv gtm_white_box_test_case_enable
unsetenv gtm_white_box_test_case_number
