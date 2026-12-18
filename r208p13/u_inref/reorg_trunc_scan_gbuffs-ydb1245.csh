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
echo "# [YDB#1245] MUPIP REORG -TRUNCATE finishes on a database with few global buffers whose last local   #"
echo "#            bitmap maps only busy blocks                                                            #"
echo "#----------------------------------------------------------------------------------------------------#"
echo
echo "# The tail sweep of MUPIP REORG -TRUNCATE reads every busy block that a local bitmap maps in one"
echo "# transaction. With 64 global buffers and a last local bitmap that maps only busy blocks, the sweep"
echo "# used to keep each block that the sweep read in the cache until the end of the transaction, ran out"
echo "# of global buffers, and then failed an assert (Debug) or retried the transaction forever (Release)."
echo

# MUPIP REORG -TRUNCATE is not supported with the MM access method so force BG
source $gtm_tst/com/gtm_test_setbgaccess.csh
# Disable V6 DB mode and the > 4g db block testing scheme as both change MUPIP REORG -TRUNCATE behavior
setenv gtm_test_use_V6_DBs 0
setenv ydb_test_4g_db_blks 0
# The globals must all be in region DEFAULT, so disable spanning region randomization
setenv gtm_test_spanreg 0
# Do not let the test system run its own concurrent reorg processes, as they would change the blocks the REORG sees
setenv test_reorg NON_REORG

echo '# Command : $gtm_tst/com/dbcreate.csh mumps 1 -block_size=1024 -record_size=1000 -global_buffer_count=64'
$gtm_tst/com/dbcreate.csh mumps 1 -block_size=1024 -record_size=1000 -global_buffer_count=64 >&! dbcreate.out
if ($status) then
	echo "FAIL : dbcreate.csh failed, see dbcreate.out"
	exit 1
endif

echo "# Fill about 6000 blocks with ^a and ^b, then kill ^a, so the blocks of ^b, at the end of the file, stay busy"
echo '# Command : $gtm_dist/mumps -run %XCMD '"'"'for i=1:1:3000 set ^a(i)=$justify(i,600)'"'"
$gtm_dist/mumps -run %XCMD 'for i=1:1:3000 set ^a(i)=$justify(i,600)'
echo '# Command : $gtm_dist/mumps -run %XCMD '"'"'for i=1:1:3000 set ^b(i)=$justify(i,600)'"'"
$gtm_dist/mumps -run %XCMD 'for i=1:1:3000 set ^b(i)=$justify(i,600)'
echo '# Command : $gtm_dist/mumps -run %XCMD '"'"'kill ^a  set ^c=1'"'"
$gtm_dist/mumps -run %XCMD 'kill ^a  set ^c=1'

# Without the fix, a Release build retries forever and writes a cache recovery to the system log on every retry,
# so give up after 30 seconds (timeout sends SIGTERM, then SIGKILL 10 seconds later, and exits with status 124 or
# 137). With the fix, the REORG takes about a second.
echo '# Command : $MUPIP reorg -select="c" -truncate'
timeout -k 10 30 $MUPIP reorg -select="c" -truncate >&! reorg_truncate.out
set reorg_status = $status
echo "# Before the fix : a Debug build failed an assert in db_csh_getn.c, and a Release build was still retrying"
echo "#                  after 30 seconds (and timeout killed the REORG)"
echo "# With the fix   : expect the REORG to exit with status 0 within 30 seconds and truncate the database"
if (0 == $reorg_status) then
	echo "PASS : MUPIP REORG -TRUNCATE exited with status 0"
else if ((124 == $reorg_status) || (137 == $reorg_status)) then
	echo "FAIL : MUPIP REORG -TRUNCATE was still running after 30 seconds and was killed, see reorg_truncate.out"
else
	echo "FAIL : MUPIP REORG -TRUNCATE exited with status $reorg_status, see reorg_truncate.out"
endif
$grep -q "^Truncated region: DEFAULT. Reduced total blocks from" reorg_truncate.out
if (0 == $status) then
	echo "PASS : MUPIP REORG -TRUNCATE reported that the region was truncated"
else
	echo "FAIL : MUPIP REORG -TRUNCATE did not report that the region was truncated, see reorg_truncate.out"
endif

$gtm_tst/com/dbcheck.csh
