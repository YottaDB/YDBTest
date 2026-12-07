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

# Helper script of the r208p11/multi_proc_shm_leftover-ydb1426 subtest, run by gdb while gdb holds MUPIP stopped.
# Note the shared memory segments that MUPIP (whose pid is in mupip.pid) created, then kill the worker processes
# (the children of MUPIP) with kill -9. kill9.csh is not used as kill9.csh waits for a process to die, and the workers stay
# as zombies while gdb holds MUPIP stopped.
set mupip = `cat mupip.pid`
# /proc/sysvipc/shm has the id of each segment in column 2 and the pid of the creator in column 5
$tst_awk -v p=$mupip '$5 == p {print $2}' /proc/sysvipc/shm > mupip_segments.txt
set workers = `pgrep -P $mupip`
echo "# MUPIP has $#workers worker processes" > workers.out
echo $workers > workers.pid
foreach pid ($workers)
	kill -9 $pid	# BYPASSOK kill
end
