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
echo '# [YDB#1396] Test a region with -MUTEX_TYPE=ADAPTIVE switches between the YDB and pthread mutex when it should        #'
echo '# A process checks once every 1024 times the region gets crit whether to switch, and switches after 16 checks in a    #'
echo '# row that ask for the switch. The subtest runs ydb1396.m under gdb. The M program stops in gdb by sending itself     #'
echo '# SIGUSR2 (which gdb does not pass on), gdb sets up the condition for a switch, and the M program then does enough    #'
echo '# SETs for the switch and checks mutex_struct.curr_mutex_type (0 is adaptive and YDB, 1 is adaptive and pthread).     #'
echo "#---------------------------------------------------------------------------------------------------------------------#"
echo

# The leak check of an ASAN build does not work for a process that runs under gdb
if ($?ASAN_OPTIONS) then
	setenv ASAN_OPTIONS "${ASAN_OPTIONS}:detect_leaks=0"
else
	setenv ASAN_OPTIONS "detect_leaks=0"
endif

echo "# Create a database"
$gtm_tst/com/dbcreate.csh mumps
echo
# dbcreate.csh can have set a random mutex type
echo '# Run [mupip set -mutex_type=ADAPTIVE -region DEFAULT]'
$gtm_dist/mupip set -mutex_type=ADAPTIVE -region DEFAULT >& mutex_type.out
if ($status) then
	echo "TEST-E-FAIL, mupip set failed. See mutex_type.out"
endif

# First stop : as if 2000 processes wait in the mutex queue, so that every check asks for a switch to the pthread mutex.
# Second stop : use the pthread mutex, as if 15 checks have asked for a switch to the YDB mutex and 2000 attempts to get
# crit have failed since the last check, so that the next check does the switch.
cat > mutex.cmd << CAT_EOF
set pagination off
set confirm off
set breakpoint pending on
handle SIGALRM SIGCHLD nostop noprint pass
handle SIGUSR2 stop nopass
run -run ydb1396
set var cs_addrs->critical->n_msem_waiters = 2000
continue
set var cs_addrs->critical->n_msem_waiters = 0
set var cs_addrs->critical->curr_mutex_type = 1
set var cs_addrs->nl->switch_streak = 15
set var cs_addrs->nl->prev_n_crit_failed = cs_addrs->nl->gvstats_rec.n_crit_failed - 2000
continue
CAT_EOF
echo '# Run [gdb -nx -batch -x mutex.cmd mumps]'
gdb -nx -batch -x mutex.cmd $gtm_dist/mumps >& gdb_mutex.out
cat ydb1396.out
echo
$gtm_tst/com/dbcheck.csh
