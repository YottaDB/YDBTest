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
echo '# [YDB#1504] Test events that arrive while the code of a $ZINTERRUPT or a $ZTIMEOUT vector runs                       #'
echo '# No event may be lost, or run its code more often than expected, when the code that the event interrupted ends.      #'
echo "#---------------------------------------------------------------------------------------------------------------------#"
echo
echo '# Stage 1 : a $ZTIMEOUT vector sets $ZTIMEOUT to 0 as its last action'
echo '# Before the fix : a Debug build fails an assert in ztimeout_routines.c (a Release build passes)'
echo '# With the fix   : the vector runs 5 times'
echo '# Command : $gtm_dist/mumps -run rearm^ydb1504'
$gtm_dist/mumps -run rearm^ydb1504
echo
echo '# Stage 2 : a $ZTIMEOUT expires during $ZINTERRUPT code'
echo '# Before the fix : same output, in this stage and in the stages below, unless a stage says otherwise'
echo '# Command : $gtm_dist/mumps -run ztinzi^ydb1504'
$gtm_dist/mumps -run ztinzi^ydb1504
echo
echo '# Stage 3 : a SIGUSR1 arrives as the last action of a $ZTIMEOUT vector'
echo '# Command : $gtm_dist/mumps -run ziinzt^ydb1504'
$gtm_dist/mumps -run ziinzt^ydb1504
echo
echo '# Stage 4 : a TP timeout expires in a transaction that a $ZTIMEOUT vector started'
echo '# Command : $gtm_dist/mumps -run tpinzt^ydb1504'
$gtm_dist/mumps -run tpinzt^ydb1504
echo
echo '# Stage 5 : a $ZTIMEOUT that its vector sets again expires while the vector still runs'
echo '# Command : $gtm_dist/mumps -run ztinzt^ydb1504'
$gtm_dist/mumps -run ztinzt^ydb1504
echo
echo '# Stage 6 : a TP timeout expires during $ZINTERRUPT code that ends with an error'
echo '# Before the fix of YDB#1501 : the transaction commits after 30 seconds'
echo '# Command : $gtm_dist/mumps -run tperr^ydb1504'
$gtm_dist/mumps -run tperr^ydb1504
echo
echo '# Stage 7 : a $ZTIMEOUT expires during $ZINTERRUPT code that ends with an error'
echo '# Command : $gtm_dist/mumps -run zterr^ydb1504'
$gtm_dist/mumps -run zterr^ydb1504
