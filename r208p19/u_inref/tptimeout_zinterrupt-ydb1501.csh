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
echo '# [YDB#1501] Test a TP timeout that expires while a $ZINTERRUPT runs takes effect once the $ZINTERRUPT ends           #'
echo '# The routine sets $ZMAXTPTIME to 1 and a $ZINTERRUPT that hangs for 2 seconds, starts a TP transaction, and sends    #'
echo '# itself SIGUSR1, so that the TP timeout expires while the $ZINTERRUPT runs. Then the routine waits up to 30 seconds  #'
echo '# in the transaction for the TP timeout. A second transaction has no $ZINTERRUPT, and in a third transaction the      #'
echo '# $ZINTERRUPT also sets $ZTIMEOUT after the TP timeout expired.                                                       #'
echo '# Before the fix : the first and third transactions commit after 30 seconds, without TPTIMEOUT (r2.06 has only the    #'
echo '#                  failure of the third transaction)                                                                  #'
echo '# With the fix   : each transaction ends with TPTIMEOUT, after the $ZINTERRUPT ends if there is one                   #'
echo "#---------------------------------------------------------------------------------------------------------------------#"
echo
echo '# Command : $gtm_dist/mumps -run ydb1501'
$gtm_dist/mumps -run ydb1501
