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

echo "#-----------------------------------------------------------------------------------------------#"
echo "# [#1459] Many processes that update and read globals while the global buffers keep being       #"
echo "#         reused do not damage the database or read wrong data                                  #"
echo "#-----------------------------------------------------------------------------------------------#"
echo
echo "# A search outside crit can read the block number of a child as 0 from an index block whose global"
echo "# buffer another process is reusing. Before the fix, if the global buffer of block 0 was then also"
echo "# reused before the level check of the search, the search returned a history that ended at that 0,"
echo "# and an update or a read went through it unchecked. This subtest does that without a white box"
echo "# test case : for 60 seconds, 2 setter processes SET new nodes after the end of ^x and read each one"
echo "# back, 2 tree processes build a new global of 21 nodes over about 10 leaf blocks, check it and KILL"
echo "# it, over and over, and 7 churn processes read random ^y nodes, so that the 64 global buffers of a"
echo "# database with 1024-byte blocks keep being reused for ^y data blocks full of NUL bytes. The damage"
echo "# needs two buffers reused at the right moments, which is rare when each process has a CPU of its"
echo "# own. All the processes run on 2 CPUs chosen at random, so that they keep preempting one another,"
echo "# which makes those moments far more likely."
echo

# The subtest needs global buffers, which MM does not have
setenv acc_meth BG

$gtm_tst/com/dbcreate.csh mumps 1 -block_size=1024 -record_size=1000 -global_buffer_count=64

echo
echo "# Stage 1 : create ^y(1) to ^y(300), 900 NUL bytes each, one node per data block"
echo '# Command : $gtm_dist/mumps -run setup^ydb1459stress'
$gtm_dist/mumps -run setup^ydb1459stress

echo
# Pin the processes to 2 CPUs chosen at random. The processes that the M program JOBs inherit the CPU affinity.
set ncpu = `nproc`
set cpus = 0
if (1 < $ncpu) then
	@ maxcpu = $ncpu - 1
	set cpus = `shuf -i 0-$maxcpu -n 2 | paste -sd,`
endif
set pin = "taskset -c $cpus"
taskset -c $cpus true >& /dev/null
if ($status) set pin = ""
echo "# Stage 2 : run the setter, tree and churn processes for 60 seconds on 2 CPUs, then check what they found"
echo '# Command : taskset -c <2 CPUs> $gtm_dist/mumps -run %XCMD '"'"'do stress^ydb1459stress(60)'"'"
echo "# Before the fix : FAIL in more than 1 of 3 runs, with wrong values read back, globals missing nodes, or"
echo "#                  GVGETFAIL errors in the churn processes"
$pin $gtm_dist/mumps -run %XCMD 'do stress^ydb1459stress(60)'

echo
echo "# Stage 3 : MUPIP INTEG of the database"
echo '# Command : $gtm_tst/com/dbcheck.csh'
echo "# Before the fix : in most failed runs, INTEG also reported DBINCLVL, or DBLVLINC and DBMBSIZMX for block 0,"
echo "#                  the local bitmap that an update overwrote"
$gtm_tst/com/dbcheck.csh
