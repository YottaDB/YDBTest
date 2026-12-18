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
# renegotiate_zero-ydb1456		[nars]	Test MUPIP REPLICATE -SOURCE -START accepts -RENEGOTIATE_INTERVAL=0, and the Source Server then never renegotiates TLS
# renegotiate_max-ydb1458		[nars]	Test MUPIP REPLICATE -SOURCE -START accepts -RENEGOTIATE_INTERVAL=35791394, and rejects larger values instead of overflowing
#----------------------------------------------------------------------------------------------------------------------------------

echo "r208p17 test starts..."

# List the subtests seperated by spaces under the appropriate environment variable name
setenv subtest_list_common	""
setenv subtest_list_non_replic	""
setenv subtest_list_replic	""
setenv subtest_list_replic	"$subtest_list_replic renegotiate_zero-ydb1456"
setenv subtest_list_replic	"$subtest_list_replic renegotiate_max-ydb1458"

if ($?test_replic == 1) then
	setenv subtest_list "$subtest_list_common $subtest_list_replic"
else
	setenv subtest_list "$subtest_list_common $subtest_list_non_replic"
endif

setenv subtest_exclude_list ""

# Submit the list of subtests
$gtm_tst/com/submit_subtest.csh

echo "r208p17 test DONE."
