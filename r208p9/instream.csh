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
# trigger_select_name_wildcard-ydb1376	[nars]	Test $ZTRIGGER("SELECT") of a 31-character global name followed by * lists the triggers of the global
# trigger_invcmd_postcond-ydb1377	[nars]	Test $ZTRIGGER("ITEM") rejects trigger code with an invalid command with a postconditional
# zyencode_chunk_key_size-ydb1378	[nars]	Test ZYENCODE to a global variable issues GVSUBOFLOW when a chunk node key would be too long
# fuzz_asserts8-ydb1101			[nars]	Test SET * of an undefined alias container with VIEW "NOUNDEF" does not fail in a Debug build
# zwrite_naked_tp-ydb1379		[nars]	Test ZWRITE of a naked reference does not SIG-11 in a transaction or issue a wrong GVUNDEF or NULSUBSC
# xecute_lit_numoflow-ydb1362		[nars]	Test a routine that XECUTEs a string literal with a complement of a number that is too large compiles
# trigger_subs_too_long-ydb1356		[nars]	Test $ZTRIGGER() and MUPIP TRIGGER reject a trigger whose subscript is too long to fit in a key
# zycompile_param-ydb1363		[nars]	Test $ZYCOMPILE() returns the text of a compile error with the values of its parameters
# zcontinue_tpquit-ydb1357		[nars]	Test a ZCONTINUE that would QUIT the frame of a transaction started in Direct Mode leaves the transaction active
# zstep_queued_ztimeout-ydb1380		[nars]	Test a $ZTIMEOUT, MUPIP INTRPT or TP timeout pending at a ZSTEP runs after the ZSTEP action
# updhelper_statsdb-ydb1384		[nars]	Test update helper processes do not exit when the statistics database of a region cannot be created or opened
# literal_cmp_numoflow-ydb1362		[nars]	Test a comparison with < or > of a number and a string literal that is a too large number issues NUMOFLOW
# fuzz_asserts11-ydb1101		[nars]	Test JOB or an OPEN of a PIPE device with no file descriptor free does not fail an assert in a Debug build
# fnname_extref-ydb1386			[nars]	Test $NAME() of an indirect extended reference with no environment issues EXPR, not INDRCOMPFAIL
# fuzz_asserts9-ydb1101			[nars]	Test a socket OPEN with an empty LISTEN or CONNECT address does not fail an assert in a Debug build
# fuzz_asserts10-ydb1101		[nars]	Test a ZMESSAGE with more parameters than the text of the message has directives does not fail an assert
# tp_restart_lock-ydb1383		[nars]	Test a TP restart that interrupts a LOCK does not make the next LOCK +, LOCK -, ZALLOCATE or ZDEALLOCATE issue BADLOCKNEST
# goto_postcond_unterm-ydb1387		[nars]	Test GOTO or ZGOTO with a TRUE literal postconditional followed by a string with no closing quote issues SPOREOL
# job_zro_hang-ydb1388			[nars]	Test JOB issues JOBFAIL when the routine is in ydb_routines but not in the $ZROUTINES of the parent
# naked_suboflow-ydb1389		[nars]	Test a naked reference whose subscripts are too long issues GVSUBOFLOW with the correct GVIS message
# socket_use_listen_empty-ydb1392	[nars]	Test USE of a SOCKET device with an empty LISTEN address issues INVPORTSPEC, not ADDRTOOLONG
#----------------------------------------------------------------------------------------------------------------------------------

echo "r208p9 test starts..."

# List the subtests seperated by spaces under the appropriate environment variable name
setenv subtest_list_common	""
setenv subtest_list_non_replic	""
setenv subtest_list_non_replic	"$subtest_list_non_replic trigger_select_name_wildcard-ydb1376"
setenv subtest_list_non_replic	"$subtest_list_non_replic trigger_invcmd_postcond-ydb1377"
setenv subtest_list_non_replic	"$subtest_list_non_replic zyencode_chunk_key_size-ydb1378"
setenv subtest_list_non_replic	"$subtest_list_non_replic fuzz_asserts8-ydb1101"
setenv subtest_list_non_replic	"$subtest_list_non_replic zwrite_naked_tp-ydb1379"
setenv subtest_list_non_replic	"$subtest_list_non_replic xecute_lit_numoflow-ydb1362"
setenv subtest_list_non_replic	"$subtest_list_non_replic trigger_subs_too_long-ydb1356"
setenv subtest_list_non_replic	"$subtest_list_non_replic zycompile_param-ydb1363"
setenv subtest_list_non_replic	"$subtest_list_non_replic zcontinue_tpquit-ydb1357"
setenv subtest_list_non_replic	"$subtest_list_non_replic zstep_queued_ztimeout-ydb1380"
setenv subtest_list_non_replic	"$subtest_list_non_replic updhelper_statsdb-ydb1384"
setenv subtest_list_non_replic	"$subtest_list_non_replic literal_cmp_numoflow-ydb1362"
setenv subtest_list_non_replic	"$subtest_list_non_replic fuzz_asserts11-ydb1101"
setenv subtest_list_non_replic	"$subtest_list_non_replic fnname_extref-ydb1386"
setenv subtest_list_non_replic	"$subtest_list_non_replic fuzz_asserts9-ydb1101"
setenv subtest_list_non_replic	"$subtest_list_non_replic fuzz_asserts10-ydb1101"
setenv subtest_list_non_replic	"$subtest_list_non_replic tp_restart_lock-ydb1383"
setenv subtest_list_non_replic	"$subtest_list_non_replic goto_postcond_unterm-ydb1387"
setenv subtest_list_non_replic	"$subtest_list_non_replic job_zro_hang-ydb1388"
setenv subtest_list_non_replic	"$subtest_list_non_replic naked_suboflow-ydb1389"
setenv subtest_list_non_replic	"$subtest_list_non_replic socket_use_listen_empty-ydb1392"
setenv subtest_list_replic	""

if ($?test_replic == 1) then
	setenv subtest_list "$subtest_list_common $subtest_list_replic"
else
	setenv subtest_list "$subtest_list_common $subtest_list_non_replic"
endif

setenv subtest_exclude_list ""

# zycompile_param-ydb1363 tests UTF-8 mode in its last stage, so exclude it where UTF-8 mode is not supported
if ("TRUE" != "$gtm_test_unicode_support") then
	setenv subtest_exclude_list "$subtest_exclude_list zycompile_param-ydb1363"
endif

# Submit the list of subtests
$gtm_tst/com/submit_subtest.csh

echo "r208p9 test DONE."
