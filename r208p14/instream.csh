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
# zroutines_after_shlib-ydb1451		[nars]	Test auto-relink and MUPIP RUNDOWN -RELINKCTL work for object directories after a shared library in $ZROUTINES
# json_decimal_comma-ydb1283		[david]	Test ZYDECODE, ZYENCODE, and the SimpleAPI keep numbers intact in a decimal comma locale
# zyencode_gtm_null_coll-ydb1452	[nars]	Test ZYENCODE keeps the "" key of a node whose subscripts are 0 to n - 1 and "" with GT.M null collation, and returns
# gld_inode_reuse-ydb1271		[nars]	Test SET $ZGBLDIR loads a new global directory that has the inode of a deleted or renamed one
# statshare_nostatsdir-ydb1094		[nars]	Test VIEW "STATSHARE" after a reference to ^%YGS works when the statistics database cannot be created
# ctrap_during_ctrap_reset-ydb1454	[nars]	Test a CTRAP that arrives while a CTRAP error is being reset gives a CTRAP error and no GTMASSERT2
# ctrap_pops_queued_intrpt-ydb1455	[nars]	Test a CTRAP that pops a queued MUPIP INTRPT does not lose the MUPIP INTRPT or leave events stuck
# compile_error_limit-ydb1225		[nars]	Test the compiler produces an object file for a routine with more than 128 lines that have a syntax error
# reorg_upgrade_split-ydb1059		[nars]	Test MUPIP REORG -UPGRADE works when the MUPIP REORG it invokes splits an index block whose right half would not fit in a block at the fill factor
# backup_tcp_reset-ydb1460		[nars]	Test MUPIP BACKUP to a TCP destination completes when MUPIP RESTORE exits right after the end of the backup
# search_child_zero-ydb1459		[nars]	Test a search that reads a child block number of 0 restarts, for a SET, a $ORDER and a $ORDER(,-1)
# search_child_stress-ydb1459		[nars]	Test many processes that update and read globals while the global buffers keep being reused do not damage the database
# fork_core_child_rundown-ydb1463	[nars]	Test a process sent a fatal signal inside gtm_free() while the process opens an encrypted database does not leave the database needing MUPIP RUNDOWN
#----------------------------------------------------------------------------------------------------------------------------------

echo "r208p14 test starts..."

# List the subtests seperated by spaces under the appropriate environment variable name
setenv subtest_list_common	""
setenv subtest_list_non_replic	""
setenv subtest_list_non_replic	"$subtest_list_non_replic zroutines_after_shlib-ydb1451"
setenv subtest_list_non_replic	"$subtest_list_non_replic json_decimal_comma-ydb1283"
setenv subtest_list_non_replic	"$subtest_list_non_replic zyencode_gtm_null_coll-ydb1452"
setenv subtest_list_non_replic	"$subtest_list_non_replic gld_inode_reuse-ydb1271"
setenv subtest_list_non_replic	"$subtest_list_non_replic statshare_nostatsdir-ydb1094"
setenv subtest_list_non_replic	"$subtest_list_non_replic ctrap_during_ctrap_reset-ydb1454"
setenv subtest_list_non_replic	"$subtest_list_non_replic ctrap_pops_queued_intrpt-ydb1455"
setenv subtest_list_non_replic	"$subtest_list_non_replic compile_error_limit-ydb1225"
setenv subtest_list_non_replic	"$subtest_list_non_replic reorg_upgrade_split-ydb1059"
setenv subtest_list_non_replic	"$subtest_list_non_replic backup_tcp_reset-ydb1460"
setenv subtest_list_non_replic	"$subtest_list_non_replic search_child_zero-ydb1459"
setenv subtest_list_non_replic	"$subtest_list_non_replic search_child_stress-ydb1459"
setenv subtest_list_non_replic	"$subtest_list_non_replic fork_core_child_rundown-ydb1463"
setenv subtest_list_replic	""

if ($?test_replic == 1) then
	setenv subtest_list "$subtest_list_common $subtest_list_replic"
else
	setenv subtest_list "$subtest_list_common $subtest_list_non_replic"
endif

setenv subtest_exclude_list ""

# Use $subtest_exclude_list to remove subtests that are to be disabled on a particular host or OS
if ("pro" == "$tst_image") then
	# ctrap_during_ctrap_reset-ydb1454 needs white-box case 420, which only Debug builds have
	setenv subtest_exclude_list "$subtest_exclude_list ctrap_during_ctrap_reset-ydb1454"
	# search_child_zero-ydb1459 needs white-box cases 422 to 424, which only Debug builds have
	setenv subtest_exclude_list "$subtest_exclude_list search_child_zero-ydb1459"
	# fork_core_child_rundown-ydb1463 needs white-box case 425, which only Debug builds have
	setenv subtest_exclude_list "$subtest_exclude_list fork_core_child_rundown-ydb1463"
endif

# fork_core_child_rundown-ydb1463 needs an encrypted database, so run it only when the test runs with encryption
if ("ENCRYPT" != $test_encryption) then
	setenv subtest_exclude_list "$subtest_exclude_list fork_core_child_rundown-ydb1463"
endif

# json_decimal_comma-ydb1283 compiles the de_DE.UTF-8 locale, which uses a decimal comma, with localedef, so exclude it
# where localedef or the source of that locale is missing
set localedef_missing = `which localedef >& /dev/null; echo $status`
if ($localedef_missing || (! -e /usr/share/i18n/locales/de_DE)) then
	setenv subtest_exclude_list "$subtest_exclude_list json_decimal_comma-ydb1283"
endif

# Submit the list of subtests
$gtm_tst/com/submit_subtest.csh

echo "r208p14 test DONE."
