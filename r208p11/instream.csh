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
# reorg_many_gbls-ydb1240		[nars]	Test the instructions MUPIP REORG executes grow linearly with the number of globals
# zintr_dmode_error-ydb1400		[nars]	Test an error in or after $ZINTERRUPT or $ZTIMEOUT code that interrupts a direct mode READ drives $ETRAP or $ZTRAP
# ctrap_zintr-ydb1393			[nars]	Test a CTRAP character typed while a $ZINTERRUPT handler runs gives a CTRAP error in the handler
# tpnotacid_dmode-ydb1090		[david]	Test direct mode does not loop once a transaction passes the TPNOTACID retry limit
# negative_timeout-ydb1402		[david]	Test LOCK, ZALLOCATE, and READ with a negative timeout return at once with $TEST=0
# zyencode_prefix_buffer-ydb1407	[david]	Test ZYENCODE does not corrupt memory after many values that are JSON strings of canonical numbers
# utfcgr_badchar-ydb1406		[nars]	Test $FIND() and $EXTRACT() of a string with BADCHARs in UTF-8 mode after an earlier call cached the string
# jnlallocgrow_samevalue-ydb1408	[nars]	Test MUPIP CREATE does not issue JNLALLOCGROW if journal ALLOCATION equals AUTOSWITCHLIMIT
# intrpt_readline_lost_input-ydb1270	[nars]	Test MUPIP INTRPT does not lose input typed at a readline direct mode prompt
# encplugin_build_type-ydb1410		[nars]	Test the encryption and TLS plugin has asserts only with a Debug build of YottaDB
# reorg_trunc_killed_gbls-ydb1415	[nars]	Test MUPIP REORG -TRUNCATE does not restart once for each killed global whose root it moves
# tls_io_after_peer_gone-ydb1409	[nars]	Test READ and WRITE on a TLS socket whose peer is gone return an error and do not terminate the process
# zpeek_norplinfo-ydb1090		[nars]	Test a $ZPEEK() of a journal pool structure before any global reference issues ZPEEKNORPLINFO, not an assert
# ztrap_new_gcol-ydb1413		[nars]	Test a stringpool garbage collection after a second NEW $ZTRAP does not fail
# gbldef_blkidlen_err-ydb1414		[nars]	Test $$set^%GBLDEF() does not damage the database if an error occurs while it determines the block number size
# pattern_dfa_overflow-ydb1418		[nars]	Test a pattern match with more than 25 different characters of one pattern code in a string literal
# trollback_trestnot_lock-ydb1101	[nars]	Test TROLLBACK or process exit after a LOCK in a transaction that got a TRESTNOT error
# gbldef_concurrent_coll-ydb1416	[nars]	Test a process that accessed a global before another process changed its collation does not store keys in the old collation
# zyencode_malloccrit-ydb1101		[nars]	Test ZYENCODE or ZYDECODE whose target subscript crosses $ZMALLOCLIM
# trgtmp_fd_leak-ydb1420		[nars]	Test no file descriptor leak when writing the source file of a trigger fails
# devparm_chset_len-ydb1419		[nars]	Test OPEN or USE with a CHSET value of 128 to 255 bytes issues BADCHSET with the whole value
# devparm_key_len-ydb1419		[nars]	Test OPEN with a KEY, IKEY or OKEY value of 128 to 255 bytes encrypts or decrypts the file
# socket_key_overflow-ydb1421		[nars]	Test a long ATTACH handle of a SOCKET device is truncated in $KEY instead of overflowing $KEY
# zjobexam_intr_lost-ydb1422		[nars]	Test a job interrupt pending at $ZJOBEXAM() is not lost and later interrupts and TP restarts work
# trace_stackoflow_exit_core-ydb1423	[nars]	Test a STACKOFLOW with VIEW "TRACE" on exits with the STACKOFLOW status and without a core
# goto_missing_label_location-ydb1424	[nars]	Test a LABELNOTFND error from a GOTO reports the line of the GOTO, not the last line of the routine
# etrap_position_next_line-ydb1425	[nars]	Test $ZPOSITION and ZSHOW "S" in a $ETRAP name the line with the error, not the next line
# goto_label_naked-ydb1412		[nars]	Test a global reference at a label entered by a local GOTO uses the right node
# no_textrel_datalimit-ydb1431		[nars]	Test libyottadb.so has no text relocations and YottaDB starts with a small data segment size limit
# multi_proc_shm_leftover-ydb1426	[nars]	Test a MUPIP JOURNAL -PARALLEL that is killed does not leave shared memory segments that MUPIP RUNDOWN cannot remove
# readline_echo_intrpt-ydb1427		[nars]	Test a line typed at a readline direct mode prompt is echoed as usual after a MUPIP INTRPT
# reorg_upgrade_app_isolation-ydb1429	[nars]	Test MUPIP REORG -UPGRADE works when ydb_app_ensures_isolation names a global that spans regions
#----------------------------------------------------------------------------------------------------------------------------------

echo "r208p11 test starts..."

# List the subtests seperated by spaces under the appropriate environment variable name
setenv subtest_list_common	""
setenv subtest_list_non_replic	""
setenv subtest_list_non_replic	"$subtest_list_non_replic reorg_many_gbls-ydb1240"
setenv subtest_list_non_replic	"$subtest_list_non_replic zintr_dmode_error-ydb1400"
setenv subtest_list_non_replic	"$subtest_list_non_replic ctrap_zintr-ydb1393"
setenv subtest_list_non_replic	"$subtest_list_non_replic tpnotacid_dmode-ydb1090"
setenv subtest_list_non_replic	"$subtest_list_non_replic negative_timeout-ydb1402"
setenv subtest_list_non_replic	"$subtest_list_non_replic zyencode_prefix_buffer-ydb1407"
setenv subtest_list_non_replic	"$subtest_list_non_replic utfcgr_badchar-ydb1406"
setenv subtest_list_non_replic	"$subtest_list_non_replic jnlallocgrow_samevalue-ydb1408"
setenv subtest_list_non_replic	"$subtest_list_non_replic intrpt_readline_lost_input-ydb1270"
setenv subtest_list_non_replic	"$subtest_list_non_replic encplugin_build_type-ydb1410"
setenv subtest_list_non_replic	"$subtest_list_non_replic reorg_trunc_killed_gbls-ydb1415"
setenv subtest_list_non_replic	"$subtest_list_non_replic tls_io_after_peer_gone-ydb1409"
setenv subtest_list_non_replic	"$subtest_list_non_replic zpeek_norplinfo-ydb1090"
setenv subtest_list_non_replic	"$subtest_list_non_replic ztrap_new_gcol-ydb1413"
setenv subtest_list_non_replic	"$subtest_list_non_replic gbldef_blkidlen_err-ydb1414"
setenv subtest_list_non_replic	"$subtest_list_non_replic pattern_dfa_overflow-ydb1418"
setenv subtest_list_non_replic	"$subtest_list_non_replic trollback_trestnot_lock-ydb1101"
setenv subtest_list_non_replic	"$subtest_list_non_replic gbldef_concurrent_coll-ydb1416"
setenv subtest_list_non_replic	"$subtest_list_non_replic zyencode_malloccrit-ydb1101"
setenv subtest_list_non_replic	"$subtest_list_non_replic trgtmp_fd_leak-ydb1420"
setenv subtest_list_non_replic	"$subtest_list_non_replic devparm_chset_len-ydb1419"
setenv subtest_list_non_replic	"$subtest_list_non_replic devparm_key_len-ydb1419"
setenv subtest_list_non_replic	"$subtest_list_non_replic socket_key_overflow-ydb1421"
setenv subtest_list_non_replic	"$subtest_list_non_replic zjobexam_intr_lost-ydb1422"
setenv subtest_list_non_replic	"$subtest_list_non_replic trace_stackoflow_exit_core-ydb1423"
setenv subtest_list_non_replic	"$subtest_list_non_replic goto_missing_label_location-ydb1424"
setenv subtest_list_non_replic	"$subtest_list_non_replic etrap_position_next_line-ydb1425"
setenv subtest_list_non_replic	"$subtest_list_non_replic goto_label_naked-ydb1412"
setenv subtest_list_non_replic	"$subtest_list_non_replic no_textrel_datalimit-ydb1431"
setenv subtest_list_non_replic	"$subtest_list_non_replic multi_proc_shm_leftover-ydb1426"
setenv subtest_list_non_replic	"$subtest_list_non_replic readline_echo_intrpt-ydb1427"
setenv subtest_list_non_replic	"$subtest_list_non_replic reorg_upgrade_app_isolation-ydb1429"
setenv subtest_list_replic	""

if ($?test_replic == 1) then
	setenv subtest_list "$subtest_list_common $subtest_list_replic"
else
	setenv subtest_list "$subtest_list_common $subtest_list_non_replic"
endif

setenv subtest_exclude_list ""

# reorg_many_gbls-ydb1240 counts the instructions MUPIP REORG executes with perf, so run it only where the other perf
# subtests run: with perf, in a Release build that is not an ASAN build, on x86_64, and built with GCC.
source $gtm_tst/com/is_libyottadb_asan_enabled.csh	# detect asan build into $gtm_test_libyottadb_asan_enabled
set perf_missing = `which perf >/dev/null; echo $status`
if ($perf_missing || $gtm_test_libyottadb_asan_enabled || ("pro" != "$tst_image") || ("x86_64" != `uname -m`)	\
		|| ("GCC" != $gtm_test_yottadb_compiler)) then
	setenv subtest_exclude_list "$subtest_exclude_list reorg_many_gbls-ydb1240"
endif

# devparm_chset_len-ydb1419 tests UTF-8 mode, so exclude it where UTF-8 mode is not supported
if ("TRUE" != "$gtm_test_unicode_support") then
	setenv subtest_exclude_list "$subtest_exclude_list devparm_chset_len-ydb1419"
endif

# utfcgr_badchar-ydb1406 tests UTF-8 mode, so exclude it where UTF-8 mode is not supported
if ("TRUE" != "$gtm_test_unicode_support") then
	setenv subtest_exclude_list "$subtest_exclude_list utfcgr_badchar-ydb1406"
endif

# devparm_key_len-ydb1419 needs the encryption setup of the test system, so run it only when the test runs with
# encryption
if ("ENCRYPT" != $test_encryption) then
	setenv subtest_exclude_list "$subtest_exclude_list devparm_key_len-ydb1419"
endif

# Submit the list of subtests
$gtm_tst/com/submit_subtest.csh

echo "r208p11 test DONE."
