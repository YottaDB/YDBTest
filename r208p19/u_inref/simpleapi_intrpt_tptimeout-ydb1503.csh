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
echo '# [YDB#1503] Test a process that uses the SimpleAPI gets TP timeouts after a SIGUSR1 (MUPIP INTRPT)                   #'
echo '# A C program sets $ZMAXTPTIME to 1 and runs two transactions with ydb_tp_s(), each of which calls ydb_set_s() until  #'
echo '# ydb_set_s() returns an error, for at most 30 seconds.                                                               #'
echo "#---------------------------------------------------------------------------------------------------------------------#"
echo
$gtm_tst/com/dbcreate.csh mumps >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
set file = ydb1503_sapi
$gt_cc_compiler $gtt_cc_shl_options -I$gtm_dist $gtm_tst/$tst/inref/$file.c >& $file.cc.out
$gt_ld_linker $gt_ld_option_output $file $gt_ld_options_common $file.o $gt_ld_sysrtns $ci_ldpath$gtm_dist -L$gtm_dist $tst_ld_yottadb $gt_ld_syslibs >& $file.map
if (! -x $file) then
	echo "FAIL : could not build $file - see $file.cc.out and $file.map"
endif
# Start a process that holds the lock on ^x for stage 2
($gtm_dist/mumps -run holder^ydb1503 >& holder.out & ; echo $! >&! holder.pid) >& holder_bg.out
$gtm_tst/com/wait_for_log.csh -log holder.ready -waitcreation -duration 60 >& wait_holder.out
echo '# Stage 1 : no SIGUSR1 (control)'
echo '# Command : ./ydb1503_sapi none'
./ydb1503_sapi none
echo
echo '# Stage 2 : a SIGUSR1 arrives while ydb_lock_incr_s() waits for ^x, which another process holds'
echo '# Before the fix : both transactions commit after 30 seconds, and $ZININTERRUPT is 1'
echo '# With the fix   : both transactions return YDB_ERR_TPTIMEOUT, and $ZININTERRUPT is 0'
echo '# Command : ./ydb1503_sapi lock'
./ydb1503_sapi lock
echo
echo '# Stage 3 : a SIGUSR1 arrives in transaction 1, and the TP timeout expires before the next SimpleAPI call'
echo '# Before the fix : transaction 1 commits after 30 seconds (r2.06 does not have this failure)'
echo '# With the fix   : both transactions return YDB_ERR_TPTIMEOUT'
echo '# Command : ./ydb1503_sapi tp'
./ydb1503_sapi tp
echo
touch holder.stop
$gtm_tst/com/wait_for_proc_to_die.csh `cat holder.pid` 120 >& wait_holder_die.out
$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
