#!/usr/local/bin/tcsh -f
#################################################################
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
#
# Tests copies of a database file made while a MUPIP FREEZE -ONLINE -ON is in effect can
# be used on the same system by performing a MUPIP RUNDOWN -OVERRIDE and a MUPIP FREEZE -OFF on the copy
#
source $gtm_tst/com/gtm_test_setbgaccess.csh
setenv gtm_test_jnl SETJNL
$gtm_tst/com/dbcreate.csh mumps 1>&create.out
if ($status) then
	echo "dbcreate failed"
endif
echo "# Setting Freeze ON,ONLINE"
$MUPIP FREEZE -ON -ONLINE DEFAULT
echo ""
echo "# Creating temp folder, making copies of all relevant files for temp folder, switching to temp folder"
mkdir temp
cp mumps* temp/
cd temp
if ("ENCRYPT" == "$test_encryption" ) then
	cp ../$gtmcrypt_config .
	sed -i 's,'$test_subtest_name','$test_subtest_name'/'${PWD:t}',;' $gtmcrypt_config
endif
rm mumps.mjl
echo ""
echo "# Performing Rundown on mumps.dat in temp folder"
$MUPIP RUNDOWN -OVERRIDE -FILE mumps.dat

echo ""
echo "# Turning off Freeze for DEFAULT (will act on database file in temp)"
$MUPIP FREEZE -OFF DEFAULT

echo "# Updating Database"
# Reassigning jnl file for the database to be in the temp folder (Randomly set to before/nobefore by the tests framework)
$MUPIP SET -REGION DEFAULT -JOURNAL=disable -REPLICATION=OFF>>&jnloff.out
if($status) then
	echo "Error Turning off Journaling and Replicationn"
endif
$MUPIP SET -REGION DEFAULT $tst_jnl_str >>&jnlon.out
if ($status) then
	echo "Error Turning on Journaling and Replication"
endif

echo '# set ^X=1  zwrite ^X'
$ydb_dist/mumps -run ^%XCMD "set ^X=1  zwrite ^X"
cd ..
# Need to unfreeze initial region so dbcheck can work
$MUPIP FREEZE -OFF "*" >>& Freeze.out
$gtm_tst/com/dbcheck.csh>&check.out
if ($status) then
	echo "dbcheck failed"
endif

# temp/mumps.repl is a copy of the live instance file, so the header of the copy names the journal pool of the original.
# When instance freeze is on (gtm_custom_errors is defined), the MUPIP FREEZE -OFF in the temp folder opens the copy and
# creates the ftok semaphore of the copy, and leaves the semaphore behind (a process does not remove that semaphore
# while the instance file header names a journal pool, as live processes might still be using the semaphore). Remove
# the semaphore here. rem_ftok_sem.csh only removes a semaphore whose counter is 0, and logs to the KILL_LOG file. That
# file is a .logx, as rem_ftok_sem.csh writes the output of MUPIP SEMAPHORE there, which is an error if another process
# removes the semaphore first, and the error scan at the end of the test would report such an error in a .log file.
if (-e temp/mumps.repl) then
	setenv ftok_key `$MUPIP ftok -id=44 temp/mumps.repl -only |& $tst_awk '{print $5}'`
	setenv KILL_LOG rem_ftok_sem_temp.logx
	$gtm_tst/com/rem_ftok_sem.csh
endif
