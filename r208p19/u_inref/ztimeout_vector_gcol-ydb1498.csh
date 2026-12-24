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
echo '# [YDB#1498] Test $ZTIMEOUT with a vector works when a SET or an expiry garbage collects the string pool              #'
echo '# The routine does SETs of $ZTIMEOUT to a timeout and a vector while the live strings in the string pool grow, first  #'
echo '# with the same long vector in each SET and then with a new vector in each SET, and checks the timeout after each.    #'
echo '# Then the expiry label, with an indirection cache of one entry, lets a $ZTIMEOUT with a new vector expire in each    #'
echo '# iteration, so that each expiry compiles the vector again, and checks that the vector ran.                           #'
echo '# Before the fix : the process is killed by a SIG-11 (a Debug build can fail an assert in cache_put.c instead)        #'
echo '# With the fix   : $ZTIMEOUT has the timeout that was set after each SET, and the vector runs after each expiry       #'
echo "#---------------------------------------------------------------------------------------------------------------------#"
echo
# Turn off the storage checks of gtmdbglvl, whose cost grows with the number of allocations, if the test framework
# chose them at random
unsetenv gtmdbglvl ydb_dbglvl
echo '# Command : $gtm_dist/mumps -run ydb1498'
$gtm_dist/mumps -run ydb1498
echo
echo '# Command : $gtm_dist/mumps -run expiry^ydb1498 with gtm_max_indrcache_count=1'
unsetenv ydb_max_indrcache_count
setenv gtm_max_indrcache_count 1
$gtm_dist/mumps -run expiry^ydb1498
