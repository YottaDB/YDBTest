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
# tls_plaintext_fallback-ydb1299	[nars]	Test the plaintext-fallback TLS configuration option and the -[NO]PLAINTEXTFALLBACK qualifier of the replication servers
#----------------------------------------------------------------------------------------------------------------------------------

echo "r208p16 test starts..."

# List the subtests seperated by spaces under the appropriate environment variable name
setenv subtest_list_common	""
setenv subtest_list_non_replic	""
setenv subtest_list_replic	""
setenv subtest_list_replic	"$subtest_list_replic tls_plaintext_fallback-ydb1299"

if ($?test_replic == 1) then
	setenv subtest_list "$subtest_list_common $subtest_list_replic"
else
	setenv subtest_list "$subtest_list_common $subtest_list_non_replic"
endif

setenv subtest_exclude_list ""

# Submit the list of subtests
$gtm_tst/com/submit_subtest.csh

echo "r208p16 test DONE."
