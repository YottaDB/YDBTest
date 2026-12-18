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

echo "#----------------------------------------------------------------------------------------------------#"
echo "# [YDB#1446] A process in the final retry of a transaction keeps crit while it waits for another     #"
echo "# process to finish reading a database block                                                         #"
echo "#----------------------------------------------------------------------------------------------------#"
echo
echo "# A process in the final retry of a transaction holds crit. When it had waited long enough for another"
echo "# process to finish reading a block from disk to report BUFOWNERSTUCK, it released crit, and then went"
echo "# on with the transaction without crit. A Debug build failed an assert in t_qread.c, and a Release"
echo "# build could fail with GVPUTFAIL."
echo "#"
echo "# White-box case 418 makes a reader process sleep 90 seconds while it holds the read lock on the"
echo "# buffer of the leaf block of ^a(1), before it reads the block from disk. A waiter process in the final"
echo "# retry of a TP transaction then reads ^a(1). Without the fix, the waiter fails the assert and exits"
echo "# with a core."
echo

# t_qread() locks a buffer to read a block only with the BG access method
source $gtm_tst/com/gtm_test_setbgaccess.csh
# The white-box count, which holds the block number, is an int, so keep block numbers below 4G
setenv ydb_test_4g_db_blks 0
# A statsdb region is not needed, and its blocks would only add disk reads
source $gtm_tst/com/unset_ydb_env_var.csh ydb_statshare gtm_statshare
unsetenv gtm_white_box_test_case_enable gtm_white_box_test_case_number gtm_white_box_test_case_count
unsetenv ydb_white_box_test_case_enable ydb_white_box_test_case_number ydb_white_box_test_case_count

echo "# Create the database"
$gtm_tst/com/dbcreate.csh mumps >&! dbcreate.out
if ($status) then
	echo "FAIL : dbcreate.csh failed - see dbcreate.out"
	exit 1
endif
echo

echo "# Stage 1 : fill ^a, and find the leaf block of ^a(1)"
echo '# Command : $gtm_dist/mumps -run fill^ydb1446'
$gtm_dist/mumps -run fill^ydb1446
echo '# Command : $DSE find -key="^a(1)"'
$DSE find -key="^a(1)" >&! dse_find.out
# The last line lists the path from the root block to the leaf block as block:offset pairs, the leaf block last
set keypath = (`$tail -n 1 dse_find.out | tr -d ','`)
set leaf = `echo $keypath[$#keypath] | cut -d: -f1`
if ((2 == $#keypath) && ("" != "$leaf")) then
	echo "PASS : DSE shows a root block and a leaf block for ^a(1)"
else
	echo "FAIL : expected a root block and a leaf block for ^a(1) - see dse_find.out"
	exit 1
endif
set leafblk = `printf "%d" 0x$leaf`
echo

echo "# Stage 2 : the reader holds the read lock on the leaf block while the waiter, in the final retry of"
echo "# a TP transaction, reads ^a(1)"
# Start of the syslog window searched below (local time, as com/getoper.csh expects)
set syslog_start = `date +"%b %e %H:%M:%S"`
echo '# Command : env ydb_white_box_test_case_enable=1 ydb_white_box_test_case_number=418 \'
echo '#           ydb_white_box_test_case_count=<leaf block> $gtm_dist/mumps -run reader^ydb1446   (in the background)'
# Start the reader from sh, so that tcsh prints no job notices
sh -c 'env ydb_white_box_test_case_enable=1 ydb_white_box_test_case_number=418 ydb_white_box_test_case_count='$leafblk' '$gtm_dist'/mumps -run reader^ydb1446 > reader.out 2>&1 & echo $! > reader_bg.pid'
echo '# Command : $gtm_dist/mumps -run waiter^ydb1446'
# Bound the waiter with "timeout" so that a hang fails the subtest instead of hanging it
timeout 300 $gtm_dist/mumps -run waiter^ydb1446 >&! waiter.out
set stat = $status
cat waiter.out
if (0 != $stat) then
	echo "FAIL : the waiter exited with status $stat, expected 0 (124 means it was still running after 300 seconds)"
endif
$gtm_tst/com/wait_for_proc_to_die.csh `cat reader_bg.pid` 300
# Each BUFOWNERSTUCK runs $ydb_procstuckexec, whose backgrounded DSE would otherwise still have mumps.dat open after this
# subtest ends (TEST-E-LSOF)
$gtm_tst/com/wait_for_ydbprocstuckexec_jobbed_pids.csh
echo "# Output of the reader :"
cat reader.out

set readerpid = `cat reader_pid.txt`
set waiterpid = `cat waiter_pid.txt`
echo '# Command : $gtm_tst/com/getoper.csh "$syslog_start" "" syslog.txt "" "BUFOWNERSTUCK, Pid <waiter> waiting for Pid <reader>"'
$gtm_tst/com/getoper.csh "$syslog_start" "" syslog.txt "" "BUFOWNERSTUCK, Pid $waiterpid waiting for Pid $readerpid" >&! getoper.logx
$grep "BUFOWNERSTUCK, Pid $waiterpid waiting for Pid $readerpid to finish disk-read of block $leafblk " syslog.txt >&! bufownerstuck.logx
if (! -z bufownerstuck.logx) then
	echo "PASS : the operator log shows the waiter waited for the reader long enough to report BUFOWNERSTUCK"
else
	echo "FAIL : no BUFOWNERSTUCK from the waiter for the leaf block in the operator log - see syslog.txt"
endif
echo

echo "# Check the database"
$gtm_tst/com/dbcheck.csh >&! dbcheck.out
if ($status) then
	echo "FAIL : dbcheck.csh failed - see dbcheck.out"
else
	echo "PASS : dbcheck.csh found no integrity errors"
endif
