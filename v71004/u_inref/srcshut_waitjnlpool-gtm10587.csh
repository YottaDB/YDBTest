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
cat << CAT_EOF | sed 's/^/# /;'
********************************************************************************************
GTM-10587 - Test the following release note
********************************************************************************************

Release note (from http://tinco.pair.com/bhaskar/gtm/doc/articles/GTM_V7.1-004_Release_Notes.html#GTM-DE1959410587)

On replication shutdown GT.M allows sufficient time for all processes to terminate before attempting to clean up shared IPC resources. Previously running peer processes could prevent the resources from being released. This was seen only in internal testing and was not reported in production. Also for replication retries GT.M takes care to check the retry interval. Previously, if an operating system sleep operation returned slightly before expected, GT.M might delay connection retries. This was only seen in internal testing and not reported by any customer. (GTM-10587)

CAT_EOF
echo

echo '# This subtest tests the first part of the release note. A Source Server shutdown removes the journal pool only if'
echo '# no other process is attached to the journal pool. With V7.1-004, if another process is attached, the shutdown'
echo '# command logs a "Waiting for sole jnlpool access" message and waits for up to 2 seconds for that process to go'
echo '# away. Before V7.1-004, the shutdown command did not wait, issued a "Not deleting jnlpool ipcs" message and left'
echo '# the journal pool behind.'
echo '# So this subtest starts a process that attaches to the journal pool and that terminates only when the process'
echo '# sees the "Waiting for sole jnlpool access" message in the output of the shutdown command, and checks that the'
echo '# shutdown command then removes the journal pool.'
echo '# The second part of the release note (connection retries) is not tested as that part needs a sleep system call'
echo '# that returns early.'
echo

# The replication instance file is created below without -qdbrundown, and with a large counter semaphore increment the
# counter of the ftok semaphore of that file would overflow. So do not let the test framework pick such an increment.
unsetenv gtm_db_counter_sem_incr
setenv gtm_repl_instance mumps.repl

echo '# Create database'
$gtm_tst/com/dbcreate.csh mumps >& dbcreate.out
if ($status) then
	echo "TEST-E-DBCREATE, dbcreate.csh failed. Output of dbcreate.out follows"
	cat dbcreate.out
endif
echo '# Create a replication instance file, turn replication on and start a passive Source Server.'
echo '# -updok is needed for the instance to allow updates.'
$MUPIP replicate -instance_create -name=INSTA >& instcreate.out
if ($status) then
	echo "TEST-E-INSTCREATE, MUPIP REPLICATE -INSTANCE_CREATE failed. Output of instcreate.out follows"
	cat instcreate.out
endif
$MUPIP set -replication=on -reg "*" >& replon.out
if ($status) then
	echo "TEST-E-REPLON, MUPIP SET -REPLICATION=ON failed. Output of replon.out follows"
	cat replon.out
endif
$MUPIP replicate -source -start -passive -updok -instsecondary=INSTB -log=src.log >& srcstart.out
if ($status) then
	echo "TEST-E-SRCSTART, MUPIP REPLICATE -SOURCE -START failed. Output of srcstart.out follows"
	cat srcstart.out
endif
echo

echo '# Run [mumps -run gtm10587] in the background. The process does an update (which attaches the process to the'
echo '# journal pool) and then waits for the "Waiting for sole jnlpool access" message in srcshut.out.'
($gtm_dist/mumps -run gtm10587 >& attached.out &)
$gtm_tst/com/wait_for_log.csh -log attached.out -message "Attached to the journal pool" -duration 300
echo '# Run [mupip replicate -source -shutdown -timeout=0]. Expect an exit status of 0.'
$MUPIP replicate -source -shutdown -timeout=0 >& srcshut.out
echo "Exit status of the shutdown command : $status"
echo '# Wait for the background process to terminate and show the output of that process'
$gtm_tst/com/wait_for_proc_to_die.csh `cat attached.pid` 300
cat attached.out
echo '# Show what the shutdown command said about the journal pool. Expect a "Waiting for sole jnlpool access" message'
echo '# with 1 other process attached and then the removal of the shared memory and of the semaphore of the journal pool.'
echo '# Do not expect a "Not deleting jnlpool ipcs" message.'
$grep -E "jnlpool|Journal pool" srcshut.out | sed 's/^.* 20[0-9][0-9] : //'
echo '# Run [mupip ftok -jnlpool mumps.repl] and check that the journal pool has no semaphore and no shared memory'
$MUPIP ftok -jnlpool mumps.repl >& ftok.out
$tst_awk '$1 == "jnlpool" { ok = (($3 == -1) && ($6 == -1)); print "Journal pool has no semaphore and no shared memory : " (ok ? "PASS" : "FAIL (see ftok.out)") }' ftok.out
echo

# In case of a failure above, the journal pool is still there. Run the journal pool down so that the subtest leaves no ipcs behind.
$MUPIP rundown -reg "*" >& rundown.outx
echo '# Check database integrity'
$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "TEST-E-DBCHECK, dbcheck.csh failed. Output of dbcheck.out follows"
	cat dbcheck.out
endif
