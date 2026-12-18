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
#
#----------------------------------------------------------------------------------------------------------------------------------
# List of subtests of the form "subtestname [author] description"
#----------------------------------------------------------------------------------------------------------------------------------
# integ_snapshot_crypterr-ydb1432	[nars]	Test an online MUPIP INTEG that gets an error while starting the snapshot leaves no snapshot behind
# jnl_extract_memfd-ydb1433		[nars]	Test a MUPIP JOURNAL -EXTRACT -PARALLEL killed after its worker processes finish does not leave shared memory segments
# backup_exdev_fdclose-ydb1434		[nars]	Test a MUPIP BACKUP to another file system closes the files of the failed copy attempt before removing its temporary directory
# reorg_keyorder_loop-ydb1436		[nars]	Test MUPIP REORG reports MUREORGFAIL instead of looping on a database whose index keys are out of order
# frozen_dead_crit_holder-ydb1437	[nars]	Test a process waiting for a critical section salvages it if its holder was killed while the instance was frozen
# extcall_tpacidsafe-ydb1439		[nars]	Test an external call declared TPACIDSAFE keeps crit in the final retry and does not raise TPNOTACID
# incr_no_lost_update-ydb1441		[nars]	Test processes that use $INCREMENT() on the same global variable node outside TP lose no increment
#----------------------------------------------------------------------------------------------------------------------------------

echo "r208p12 test starts..."

# List the subtests seperated by spaces under the appropriate environment variable name
setenv subtest_list_common	""
setenv subtest_list_non_replic	""
setenv subtest_list_non_replic	"$subtest_list_non_replic integ_snapshot_crypterr-ydb1432"
setenv subtest_list_non_replic	"$subtest_list_non_replic jnl_extract_memfd-ydb1433"
setenv subtest_list_non_replic	"$subtest_list_non_replic backup_exdev_fdclose-ydb1434"
setenv subtest_list_non_replic	"$subtest_list_non_replic reorg_keyorder_loop-ydb1436"
setenv subtest_list_non_replic	"$subtest_list_non_replic frozen_dead_crit_holder-ydb1437"
setenv subtest_list_non_replic	"$subtest_list_non_replic extcall_tpacidsafe-ydb1439"
setenv subtest_list_non_replic	"$subtest_list_non_replic incr_no_lost_update-ydb1441"
setenv subtest_list_replic	""

if ($?test_replic == 1) then
	setenv subtest_list "$subtest_list_common $subtest_list_replic"
else
	setenv subtest_list "$subtest_list_common $subtest_list_non_replic"
endif

setenv subtest_exclude_list ""

# On RHEL 8, copy_file_range() copies across file systems, so the first copy attempt of MUPIP BACKUP to /dev/shm does not
# fail with EXDEV, and MUPIP does not retry the copy
if (("rhel" == "$gtm_test_linux_distrib") && (8 == $gtm_test_linux_version:r)) then
	setenv subtest_exclude_list "$subtest_exclude_list backup_exdev_fdclose-ydb1434"
endif

# Submit the list of subtests
$gtm_tst/com/submit_subtest.csh

echo "r208p12 test DONE."
