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
#
#----------------------------------------------------------------------------------------------------------------------------------
# List of subtests of the form "subtestname [author] description"
#----------------------------------------------------------------------------------------------------------------------------------
# lvtree_many_subtrees-ydb1492		[nars]	Test creating local variable subtrees does not get slower as the number of subtrees grows
# zyencode_stpcrit-ydb1495		[david]	Test ZYENCODE into a local variable leaves no node pointing to freed memory after an error
# zyencode_event_after_error-ydb1496	[david]	Test ZYENCODE or ZYDECODE that fails with an event pending issues its error, then acts on the event
# ztimeout_vector_gcol-ydb1498		[nars]	Test $ZTIMEOUT with a vector works when a SET or an expiry garbage collects the string pool
#----------------------------------------------------------------------------------------------------------------------------------

echo "r208p19 test starts..."

# List the subtests seperated by spaces under the appropriate environment variable name
setenv subtest_list_common	""
setenv subtest_list_non_replic	""
setenv subtest_list_non_replic	"$subtest_list_non_replic lvtree_many_subtrees-ydb1492"
setenv subtest_list_non_replic	"$subtest_list_non_replic zyencode_stpcrit-ydb1495"
setenv subtest_list_non_replic	"$subtest_list_non_replic zyencode_event_after_error-ydb1496"
setenv subtest_list_non_replic	"$subtest_list_non_replic ztimeout_vector_gcol-ydb1498"
setenv subtest_list_replic	""

if ($?test_replic == 1) then
	setenv subtest_list "$subtest_list_common $subtest_list_replic"
else
	setenv subtest_list "$subtest_list_common $subtest_list_non_replic"
endif

setenv subtest_exclude_list ""

# Submit the list of subtests
$gtm_tst/com/submit_subtest.csh

echo "r208p19 test DONE."
