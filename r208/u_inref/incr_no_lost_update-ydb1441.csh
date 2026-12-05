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

echo "#-----------------------------------------------------------------------------------------------------------#"
echo '# [YDB#1441] Processes that use $INCREMENT() on the same global variable node outside TP lose no increment #'
echo "#-----------------------------------------------------------------------------------------------------------#"
echo

# If the block of ^x changed after a process read the block, t_end does not restart the $INCREMENT(). Instead, in crit,
# gvincr_recompute_upd_array() recomputes the new value from the buffer of the block, after a check that no process is
# copying an update into that buffer (cr->in_tend). On AARCH64, without a read memory barrier after that check, the
# reads of the buffer could get the value from before the last update, so two processes got the same value.
# The recompute path exists only with the BG access method, so force BG. Before-image journaling makes the failure
# much more likely: on one AARCH64 host, 3 of 6 rounds of 5 seconds failed with it and none without journaling.
setenv acc_meth BG
setenv gtm_test_jnl SETJNL
echo "setenv acc_meth BG"		>> settings.csh
echo "setenv gtm_test_jnl SETJNL"	>> settings.csh
source $gtm_tst/com/gtm_test_setbeforeimage.csh

echo "# Create database"
$gtm_tst/com/dbcreate.csh mumps >& dbcreate.out
if ($status) then
	echo "FAIL : dbcreate.csh failed - see dbcreate.out"
	cat dbcreate.out
	exit 1
endif

# Use 4 processes per CPU, from 8 to 48 processes. On two AARCH64 hosts, 4 processes per CPU lost increments in 3 of
# 6 rounds, and 2 or 3 processes per CPU in at most 2 of 6.
@ nproc = `nproc` * 4
if (8 > $nproc) @ nproc = 8
if (48 < $nproc) @ nproc = 48
echo "$nproc processes" >& nproc.txt
echo '# Stage 1 : in each of up to 6 rounds, 4 processes per CPU (8 to 48) do $INCREMENT(^x) for 5 seconds and record'
echo '#           how many increments they did. Check that ^x equals the sum of those counts.'
echo '# Before the fix (AARCH64) : FAIL, because ^x is less than the number of increments'
echo '# With the fix             : PASS'
echo '# Command : $ydb_dist/yottadb -run run^ydb1441 <number of processes> 5 6'
$gtm_dist/yottadb -run run^ydb1441 $nproc 5 6
echo

echo "# Do dbcheck on database"
$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "FAIL : dbcheck.csh failed - see dbcheck.out"
	cat dbcheck.out
	exit 1
endif
