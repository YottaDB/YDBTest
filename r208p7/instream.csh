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
# ztrigger_gcol-ydb1316			[nars]	Test $ZTRIGGER("ITEM") gets no SIG-11 or false errors after a stringpool garbage collection, and leaves its argument unchanged
# query_prev_subs_len-ydb1317		[nars]	Test $QUERY() of a local whose last subscript is "" returns the right node after an earlier $QUERY() returned another such node
# indr_frame_glvn_slot-ydb1306		[nars]	Test glvn pool slots used inside XECUTE and other indirect frames are freed when the frame ends, and do not replace the slot of a FOR in the frame they run in
# side_effects_indr-ydb1308		[nars]	Test an indirect reference is compiled the same with gtm_side_effects=1 after an earlier indirect reference with a nested indirection
# indr_err_glvn_slot-ydb1319		[nars]	Test an error while an indirect reference is saved in the glvn pool does not crash the process when the glvn pool later needs more space for subscripts
# for_undef_lvtree-ydb1334		[nars]	Test a FOR whose subscripted control variable is new and whose initial value is undefined leaves the local variable intact
# zcompile_repeat_qual-ydb1321		[nars]	Test ZCOMPILE and ZLINK with a qualifier repeated without a value do not corrupt the heap
# zcompile_no_file-ydb1322		[nars]	Test ZCOMPILE with qualifiers but no file name prompts for one after an earlier ZCOMPILE
# view_trace_errors-ydb1323		[nars]	Test VIEW "TRACE" after an error turning tracing on or off saves the profile, without GTMASSERT2 or database damage
# view_trace_subs-ydb1324		[nars]	Test VIEW "TRACE" into a global with 26 subscripts works and with 27 issues MAXNRSUBSCRIPTS
# zpeek_int8-ydb1351			[nars]	Test $ZPEEK() with the "I" or "U" format for an 8-byte field does not write past the end of the stringpool
# integ_dbflcorrp-ydb1353		[nars]	Test MUPIP INTEG -REGION releases crit on a region it skips because of DBFLCORRP
# syntax_err_after_warn-ydb1330		[nars]	Test a syntax error after an invalid special variable or function name is reported
# fuzz_asserts-ydb1101			[nars]	Test error paths found by fuzz testing that failed asserts in a Debug build
# fuzz_asserts2-ydb1101			[nars]	Test more error paths found by fuzz testing that failed asserts in a Debug build issue the error
# emit_rterror-ydb1344			[nars]	Test compiling a line with an invalid special variable or function name followed by another syntax error issues the errors
# tstart_dm_args-ydb1326		[nars]	Test TSTART in direct mode with a transaction id or local variable names from expressions or indirection
# recsize_utf_min-ydb1331		[nars]	Test OPEN and USE reject a RECORDSIZE smaller than 4 for a device with a UTF-8 or UTF-16 CHSET
#----------------------------------------------------------------------------------------------------------------------------------

echo "r208p7 test starts..."

# List the subtests seperated by spaces under the appropriate environment variable name
setenv subtest_list_common	""
setenv subtest_list_non_replic	""
setenv subtest_list_non_replic	"$subtest_list_non_replic ztrigger_gcol-ydb1316"
setenv subtest_list_non_replic	"$subtest_list_non_replic query_prev_subs_len-ydb1317"
setenv subtest_list_non_replic	"$subtest_list_non_replic indr_frame_glvn_slot-ydb1306"
setenv subtest_list_non_replic	"$subtest_list_non_replic side_effects_indr-ydb1308"
setenv subtest_list_non_replic	"$subtest_list_non_replic indr_err_glvn_slot-ydb1319"
setenv subtest_list_non_replic	"$subtest_list_non_replic for_undef_lvtree-ydb1334"
setenv subtest_list_non_replic	"$subtest_list_non_replic zcompile_repeat_qual-ydb1321"
setenv subtest_list_non_replic	"$subtest_list_non_replic zcompile_no_file-ydb1322"
setenv subtest_list_non_replic	"$subtest_list_non_replic view_trace_errors-ydb1323"
setenv subtest_list_non_replic	"$subtest_list_non_replic view_trace_subs-ydb1324"
setenv subtest_list_non_replic	"$subtest_list_non_replic zpeek_int8-ydb1351"
setenv subtest_list_non_replic	"$subtest_list_non_replic integ_dbflcorrp-ydb1353"
setenv subtest_list_non_replic	"$subtest_list_non_replic syntax_err_after_warn-ydb1330"
setenv subtest_list_non_replic	"$subtest_list_non_replic fuzz_asserts-ydb1101"
setenv subtest_list_non_replic	"$subtest_list_non_replic fuzz_asserts2-ydb1101"
setenv subtest_list_non_replic	"$subtest_list_non_replic emit_rterror-ydb1344"
setenv subtest_list_non_replic	"$subtest_list_non_replic tstart_dm_args-ydb1326"
setenv subtest_list_non_replic	"$subtest_list_non_replic recsize_utf_min-ydb1331"
setenv subtest_list_replic	""

if ($?test_replic == 1) then
	setenv subtest_list "$subtest_list_common $subtest_list_replic"
else
	setenv subtest_list "$subtest_list_common $subtest_list_non_replic"
endif

setenv subtest_exclude_list ""

# recsize_utf_min-ydb1331 tests UTF-8 mode, so exclude it where UTF-8 mode is not supported
if ("TRUE" != "$gtm_test_unicode_support") then
	setenv subtest_exclude_list "$subtest_exclude_list recsize_utf_min-ydb1331"
endif

# Submit the list of subtests
$gtm_tst/com/submit_subtest.csh

echo "r208p7 test DONE."
