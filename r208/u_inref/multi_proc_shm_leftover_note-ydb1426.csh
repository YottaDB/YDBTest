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

# Helper script of stage 2 of the r208/multi_proc_shm_leftover-ydb1426 subtest, run by gdb while gdb holds MUPIP
# stopped. Note the shared memory segments that MUPIP (whose pid is in mupip.pid) created or attached to last, and how
# many of them the worker processes created (MUPIP attached to those after the workers exited).
set mupip = `cat mupip.pid`
# /proc/sysvipc/shm has the id of each segment in column 2, the pid of the creator in column 5 and the pid of the last
# process that attached or detached in column 6
$tst_awk -v p=$mupip '($5 == p) || ($6 == p) {print $2}' /proc/sysvipc/shm > mupip_segments2.txt
@ attached = `$tst_awk -v p=$mupip '($6 == p) && ($5 != p)' /proc/sysvipc/shm | wc -l`
echo "# MUPIP is attached to $attached segments that the workers created" > attached.out
