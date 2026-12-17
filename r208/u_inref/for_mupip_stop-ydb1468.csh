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
echo '#--------------------------------------------------------------------------------------------------------#'
echo '# [YDB#1468] A FOR in the final retry of a transaction does all its iterations if the process receives a #'
echo '# MUPIP STOP during the FOR, so the transaction does not commit only part of its updates                 #'
echo '#--------------------------------------------------------------------------------------------------------#'
echo
echo '# In the final retry of a transaction, the process holds the critical section of the database, so the process can'
echo '# terminate on a MUPIP STOP only after the transaction commits. Before the fix, a FOR that was running when the'
echo '# signal arrived ended as if the loop was over. The process went on after the FOR, and TCOMMIT committed only the'
echo '# updates done so far.'
echo '#'
echo '# In each stage, the process sends itself SIGTERM, the signal that MUPIP STOP sends, from inside the FOR with'
echo '# $ZSIGPROC($JOB,15), and terminates with FORCEDHALT. A second process then checks what was committed.'
echo '#'
echo '# Stages 7 and 8 test a FOR outside a transaction in a process that keeps running. The FOR body sends SIGWINCH'
echo '# while the principal device has a SIGWINCH handler, so a SIGWINCH event is pending, and then turns the handler'
echo '# off. Before the fix, the FOR ended as if the loop was over, without an error.'
echo

cp $gtm_tst/$tst/inref/ydb1468.m .

echo "# Create a database"
$gtm_tst/com/dbcreate.csh mumps
echo

echo '# Stage 1 : FOR with a positive step, with the signal in iteration 500 of 1000'
echo '#   for i=1:1:1000 set ^x(i)=i if i=500 set rc=$zsigproc($job,15)'
echo '# Command : $gtm_dist/mumps -run incr^ydb1468'
echo '# Before the fix : the transaction committed 500 nodes of ^x, and ^last was 500'
echo '# With the fix   : expect all 1000 nodes of ^x, and ^last to be 1000'
$gtm_dist/mumps -run incr^ydb1468 >& incr.out
$gtm_tst/com/check_error_exist.csh incr.out FORCEDHALT
$gtm_dist/mumps -run check^ydb1468 1000 1000
echo

echo '# Stage 2 : FOR with a negative step, with the signal when the control variable is 500'
echo '#   for i=1000:-1:1 set ^x(i)=i if i=500 set rc=$zsigproc($job,15)'
echo '# Command : $gtm_dist/mumps -run decr^ydb1468'
echo '# Before the fix : the transaction committed 501 nodes of ^x, and ^last was 500'
echo '# With the fix   : expect all 1000 nodes of ^x, and ^last to be 1'
$gtm_dist/mumps -run decr^ydb1468 >& decr.out
$gtm_tst/com/check_error_exist.csh decr.out FORCEDHALT
$gtm_dist/mumps -run check^ydb1468 1000 1
echo

echo '# Stage 3 : FOR with a step that is not an integer, with the signal in iteration 500 of 1000'
echo '#   for i=0.5:0.5:500 set ^x(i)=i if i=250 set rc=$zsigproc($job,15)'
echo '# Command : $gtm_dist/mumps -run frac^ydb1468'
echo '# Before the fix : the transaction committed 500 nodes of ^x, and ^last was 250'
echo '# With the fix   : expect all 1000 nodes of ^x, and ^last to be 500'
$gtm_dist/mumps -run frac^ydb1468 >& frac.out
$gtm_tst/com/check_error_exist.csh frac.out FORCEDHALT
$gtm_dist/mumps -run check^ydb1468 1000 500
echo

echo '# Stage 4 : FOR inside a FOR, with the signal in the inner FOR'
echo '#   for i=1:1:10 for j=1:1:100 set ^x(i,j)=j if (i=5)&(j=50) set rc=$zsigproc($job,15)'
echo '# Command : $gtm_dist/mumps -run nest^ydb1468'
echo '# Before the fix : the inner FOR ended early once, so the transaction committed 950 nodes of ^x'
echo '# With the fix   : expect all 1000 nodes of ^x, and ^last to be 10,100'
$gtm_dist/mumps -run nest^ydb1468 >& nest.out
$gtm_tst/com/check_error_exist.csh nest.out FORCEDHALT
$gtm_dist/mumps -run check^ydb1468 1000 10,100
echo

echo '# Stage 5 : FOR with the signal in the last iteration'
echo '#   for i=1:1:1000 set ^x(i)=i if i=1000 set rc=$zsigproc($job,15)'
echo '# Command : $gtm_dist/mumps -run last^ydb1468'
echo '# Before the fix : the same result'
echo '# With the fix   : expect 1000 nodes of ^x, and no extra iteration'
$gtm_dist/mumps -run last^ydb1468 >& last.out
$gtm_tst/com/check_error_exist.csh last.out FORCEDHALT
$gtm_dist/mumps -run check^ydb1468 1000 1000
echo

echo '# Stage 6 : the same FOR as in stage 1 in the first try of the transaction, where the process can terminate in the FOR'
echo '#   for i=1:1:1000 set ^x(i)=i if i=500 set rc=$zsigproc($job,15)'
echo '# Command : $gtm_dist/mumps -run first^ydb1468'
echo '# Before the fix : the same result'
echo '# With the fix   : expect the process to terminate without a commit, so no nodes of ^x'
$gtm_dist/mumps -run first^ydb1468 >& first.out
$gtm_tst/com/check_error_exist.csh first.out FORCEDHALT
$gtm_dist/mumps -run check^ydb1468 0 undefined
echo

echo '# Stage 7 : SIGWINCH in iteration 5 of 10, and then USE $PRINCIPAL:NOSIGWINCH'
echo '#   for i=1:1:10 set n=n+1 if i=5 set rc=$zsigproc($job,28) use $principal:nosigwinch'
echo '# Command : expect for_mupip_stop-ydb1468.exp 1, which runs $gtm_dist/mumps -run winch^ydb1468 1 on a pty'
echo '# Before the fix : the FOR ran 5 iterations'
echo '# With the fix   : expect 10 iterations, and the handler not to run'
rm -f winch.txt
# Use .outx (not .out) file names so the test framework error scan does not pick up raw expect output
(expect -d $gtm_tst/$tst/u_inref/for_mupip_stop-ydb1468.exp 1 > winch_1.outx) >& winch_1.dbg
$grep -aE 'TEST-E-FAIL|-[EF]-' winch_1.outx
cat winch.txt
echo

echo '# Stage 8 : SIGWINCH in iteration 5 of 10, and then USE $PRINCIPAL:SIGWINCH with no value'
echo '#   for i=1:1:10 set n=n+1 if i=5 set rc=$zsigproc($job,28) use $principal:sigwinch'
echo '# Command : expect for_mupip_stop-ydb1468.exp 2, which runs $gtm_dist/mumps -run winch^ydb1468 2 on a pty'
echo '# Before the fix : the FOR ran 5 iterations'
echo '# With the fix   : expect 10 iterations, and the handler not to run'
rm -f winch.txt
# Use .outx (not .out) file names so the test framework error scan does not pick up raw expect output
(expect -d $gtm_tst/$tst/u_inref/for_mupip_stop-ydb1468.exp 2 > winch_2.outx) >& winch_2.dbg
$grep -aE 'TEST-E-FAIL|-[EF]-' winch_2.outx
cat winch.txt
echo

$gtm_tst/com/dbcheck.csh
echo "# Done"
