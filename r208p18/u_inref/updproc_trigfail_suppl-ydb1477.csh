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
echo '# [YDB#1477] Test the update process of a supplementary instance stops with an UPDTRIGFAIL error, and applies        #'
echo '# nothing, when it receives a trigger with the same name as a trigger that the supplementary instance defined itself  #'
echo '# Before the fix, the update process left the trigger out and applied the rest of the transaction and later updates. #'
echo "#---------------------------------------------------------------------------------------------------------------------#"
echo

setenv gtm_test_jnl NON_SETJNL
setenv gtm_test_fake_enospc 0
unsetenv gtm_custom_errors
# A large increment of the semaphore counters makes the update process and receiver server startup fail with ERANGE
unsetenv gtm_db_counter_sem_incr
unsetenv gtm_statshare ydb_statshare
echo "setenv gtm_test_jnl NON_SETJNL"				>> settings.csh
echo "setenv gtm_test_fake_enospc 0"				>> settings.csh
echo "unsetenv gtm_custom_errors"				>> settings.csh
echo "unsetenv gtm_db_counter_sem_incr"			>> settings.csh
echo "unsetenv gtm_statshare ydb_statshare"			>> settings.csh

source $gtm_tst/com/portno_acquire.csh >>& portno.out
set port1 = $portno

echo '# Stage 1 : the supplementary replicating instance defines a trigger named dd on ^d, then the originating'
echo '#           instance adds a trigger named dd on ^e'
echo '# Command : $ztrigger("item","+^e -name=dd -commands=S -xecute=""set ^ee=1"""), then set ^last=1'
echo '# Before the fix : the update process applied ^last, without the trigger on ^e'
echo '# With the fix   : the update process writes "another trigger named dd already exists" and stops with an'
echo '#                  UPDTRIGFAIL error'
$gtm_tst/$tst/u_inref/updproc_trigfail_pair-ydb1477.csh stage1 $tst_ver $tst_ver 1 suppl	\
	"another trigger named dd already exists" $port1
echo

$gtm_tst/com/portno_release.csh
