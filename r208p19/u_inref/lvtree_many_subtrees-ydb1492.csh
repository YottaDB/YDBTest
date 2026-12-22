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
echo '# [YDB#1492] Test the time to create subtrees, alias containers and nodes does not grow with their number             #'
echo '# The routine creates 4 million nodes a(i,1), each of which needs a subtree, then 2 million alias containers, and     #'
echo '# then 4 million nodes a(i) without subtrees, in groups of 100,000, and compares the time of the last groups with     #'
echo '# that of the first groups.                                                                                           #'
echo '# Before the fix : the last groups of subtrees and of alias containers take more than 2.5 times as long as the first  #'
echo '#                  groups, and those of nodes less                                                                    #'
echo '# With the fix   : the last groups of each take less than 2.5 times as long as the first groups                       #'
echo "#---------------------------------------------------------------------------------------------------------------------#"
echo
# Turn off the storage checks of gtmdbglvl, whose cost grows with the number of allocations, if the test framework
# chose them at random
unsetenv gtmdbglvl ydb_dbglvl
echo '# Command : $gtm_dist/mumps -run ydb1492'
$gtm_dist/mumps -run ydb1492
