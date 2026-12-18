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

# Helper script of stage 1 of the r208p12/jnl_extract_memfd-ydb1433 subtest, run by gdb while gdb holds MUPIP (whose pid
# is in mupip.pid) stopped.
#   $1 = "workers" : at the start of gtm_multi_proc_finish(), note the worker processes (the children of MUPIP)
#   $1 = "exited"  : at the start of mur_merge_sort_extfmt(), check that the worker processes have exited
set mupip = `cat mupip.pid`
if ("workers" == "$1") then
	pgrep -P $mupip > workers.txt
	echo "# MUPIP has `cat workers.txt | wc -l` worker processes" > workers.out
else
	@ alive = 0
	foreach pid (`cat workers.txt`)
		ps -p $pid >& /dev/null
		if (0 == $status) @ alive++
	end
	if (0 == $alive) then
		echo "The worker processes have exited when MUPIP starts the merge sort : PASS" > exited.out
	else
		echo "The worker processes have exited when MUPIP starts the merge sort : FAIL [$alive alive]" > exited.out
	endif
endif
