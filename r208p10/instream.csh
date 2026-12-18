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
# pattern_mupip_stop-ydb1272		[nars]	Test MUPIP STOP stops a process in a long pattern match
# literal_bool_int_numoflow-ydb1391	[nars]	Test a string literal that is a too large number issues NUMOFLOW as a condition or an integer argument
#----------------------------------------------------------------------------------------------------------------------------------

echo "r208p10 test starts..."

# List the subtests seperated by spaces under the appropriate environment variable name
setenv subtest_list_common	""
setenv subtest_list_non_replic	""
setenv subtest_list_non_replic	"$subtest_list_non_replic pattern_mupip_stop-ydb1272"
setenv subtest_list_non_replic	"$subtest_list_non_replic literal_bool_int_numoflow-ydb1391"
setenv subtest_list_replic	""

if ($?test_replic == 1) then
	setenv subtest_list "$subtest_list_common $subtest_list_replic"
else
	setenv subtest_list "$subtest_list_common $subtest_list_non_replic"
endif

setenv subtest_exclude_list ""

# Submit the list of subtests
$gtm_tst/com/submit_subtest.csh

echo "r208p10 test DONE."
