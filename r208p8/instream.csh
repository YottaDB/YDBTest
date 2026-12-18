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
# tp_restart_new-ydb1327		[nars]	Test a TP restart after an argumentless or exclusive NEW that follows TSTART in an XECUTE or in Direct Mode
# stp_expand_4gib-ydb1101		[nars]	Test a string pool expansion that copies over 2GiB at once works in a Debug build
# trestart_dm_uncounted-ydb1338		[nars]	Test TRESTART in Direct Mode after a TPQUIT or BREAK gets TRESTNEW or TRESTNOT
# expr_too_deep-ydb1339			[nars]	Test compiling an expression nested too deeply issues EXPRTOODEEP instead of a SIG-11
# invdlrcval_value-ydb1343		[nars]	Test INVDLRCVAL for a literal $CHAR() argument reports the invalid value at run time in UTF-8 mode
# new_ztrap_stackcrit-ydb1325		[nars]	Test a NEW $ZTRAP that fails with STACKCRIT does not leave garbage in $ZTRAP
# trap_after_exception-ydb1329		[nars]	Test an error in $ETRAP or $ZTRAP code after a device EXCEPTION ran in that code is reported as ERRWETRAP or ERRWZTRAP
# trap_tstart_hang-ydb1332		[nars]	Test $ETRAP or $ZTRAP code that does a TSTART and ends without TCOMMIT or TROLLBACK does not hang
# zgoto_dmod-ydb1328			[nars]	Test ZGOTO 0 from direct mode to an entryref with no label and no routine name issues RTNNAME
# ztexit_tp_exit-ydb1333		[nars]	Test a process exits cleanly when $ZTEXIT is true and a transaction is active
# system_gcol-ydb1335			[nars]	Test $SYSTEM does not hold garbage after SET $SYSTEM once the string pool has been expanded
# jobparam_s-ydb1336			[nars]	Test JOB parameter names starting with S are looked up without reading past the end of the name table
# zpeek_len-ydb1337			[nars]	Test $ZPEEK() issues BADZPEEKARG for a first argument longer than 63 bytes instead of overwriting the stack
# trig_lvn_limit-ydb1340		[nars]	Test $ZTRIGGER() and MUPIP TRIGGER issue "Too many subscripts" for more than 31 local variable names in trigger subscripts, and accept chained names
# trig_empty_pattern-ydb1341		[nars]	Test $ZTRIGGER() and MUPIP TRIGGER reject a trigger subscript pattern that is empty or not valid
# ztexit_implicit_tp-ydb1342		[nars]	Test an update that uses an implicit transaction (ZTRIGGER, $ZTRIGGER("ITEM"), SET or KILL with a trigger) runs once, then $ZINTERRUPT once, when $ZTEXIT is true
# tstart_many_names-ydb1346		[nars]	Test a TSTART that names 6 or more local variables restores all of them on a restart
# ztrap_new_noline-ydb1347		[nars]	Test an argumentless or exclusive NEW in $ZTRAP or device EXCEPTION code works correctly in a routine compiled with -noline_entry
# zcompile_object_badchar-ydb1345	[nars]	Test an -object value with a byte that is not valid UTF-8 issues NOTMNAME for that value in UTF-8 mode
# socket_block_mnemonic-ydb1348		[nars]	Test WRITE /mnemonic to a SOCKET device accepts BLOCK only as the whole mnemonic and does not read past the BLOCK literal
# qsubscript_env_zero-ydb1349		[nars]	Test $QSUBSCRIPT() and related functions parse a global name whose second environment part is 0 or a $CHAR()
# zshowvtolcl_key-ydb1354		[nars]	Test ^%ZSHOWVTOLCL restores a node with a string subscript and a string value, or a subscript that contains "="
# ydbenv_gde_err-ydb1355		[bhaskar]	Test ydb_env_set reports GDE command errors instead of silently skipping the bad command
# dse_cache_hole_bml-ydb1358		[nars]	Test DSE CACHE -VERIFY with a local bitmap from the db hole of ydb_test_4g_db_blks
# undef_rtn_name-ydb1359		[nars]	Test an undefined local variable as an indirect routine name issues LVUNDEF
# noisolation_comma-ydb1360		[nars]	Test VIEW "NOISOLATION" and $VIEW("NOISOLATION") with a trailing comma issue VIEWGVN
# fuzz_asserts3-ydb1101			[nars]	Test more code paths found by fuzz testing that failed asserts in a Debug build
# invcmd_syntax_err-ydb1361		[nars]	Test a syntax error in an invalid command with a negated invalid special variable name in its postconditional issues CMD
# utf8_read_cr_badchar-ydb1364		[nars]	Test READ in UTF-8 mode returns the record that a CR at the end of the READ buffer terminates
# zlink_undef_quals-ydb1365		[nars]	Test ZLINK with an undefined local variable as the qualifiers issues LVUNDEF
# zstatus_fao-ydb1366			[nars]	Test SET $ZSTATUS in the error trap of a SET $ECODE displays a ! in the value as is
# fuzz_asserts4-ydb1101			[nars]	Test an @# indirect name or a postconditional that overflows does not fail an assert in a Debug build
# fuzz_asserts5-ydb1101			[nars]	Test a socket OPEN with an empty ATTACH handle does not fail an assert in a Debug build
# ztrigger_noplusminus-ydb1367		[nars]	Test a $ZTRIGGER("ITEM") error for a line without + or - does not affect a later global SET
# next_naked-ydb1368			[nars]	Test a naked global reference after $NEXT() returns -1 uses the right node
# trans2big_kill-ydb1369		[nars]	Test a TCOMMIT after a KILL that fails with TRANS2BIG does not damage the database
# dse_find_key_loop-ydb1371		[nars]	Test DSE FIND -KEY reports an error for an index block that points to itself
# trigger_unterminated_string-ydb1372	[nars]	Test $ZTRIGGER("ITEM") of an item that ends inside a subscript does not read past the item
# fuzz_asserts6-ydb1101			[nars]	Test a ZTSTART trigger lookup or an INTEG of a doubly allocated block does not assert in a Debug build
# for_new_undef_node-ydb1373		[nars]	Test a FOR with a subscripted control variable leaves no node without a value
# trigger_subs_two_values-ydb1374	[nars]	Test $ZTRIGGER("ITEM") rejects a trigger subscript with two values next to each other
# fuzz_asserts7-ydb1101			[nars]	Test $VIEW() with a long invalid global or local name does not fail an assert in a Debug build
# trigger_number_past_end-ydb1372	[nars]	Test $ZTRIGGER("ITEM") of an item that ends in a number subscript does not read past the item
# trigger_stackcrit_symval-ydb1375	[nars]	Test a STACKCRIT error inside nested triggers leaves the symbol table of the caller unchanged
#----------------------------------------------------------------------------------------------------------------------------------

echo "r208p8 test starts..."

# List the subtests seperated by spaces under the appropriate environment variable name
setenv subtest_list_common	""
setenv subtest_list_non_replic	""
setenv subtest_list_non_replic	"$subtest_list_non_replic tp_restart_new-ydb1327"
setenv subtest_list_non_replic	"$subtest_list_non_replic stp_expand_4gib-ydb1101"
setenv subtest_list_non_replic	"$subtest_list_non_replic trestart_dm_uncounted-ydb1338"
setenv subtest_list_non_replic	"$subtest_list_non_replic expr_too_deep-ydb1339"
setenv subtest_list_non_replic	"$subtest_list_non_replic invdlrcval_value-ydb1343"
setenv subtest_list_non_replic	"$subtest_list_non_replic new_ztrap_stackcrit-ydb1325"
setenv subtest_list_non_replic	"$subtest_list_non_replic trap_after_exception-ydb1329"
setenv subtest_list_non_replic	"$subtest_list_non_replic trap_tstart_hang-ydb1332"
setenv subtest_list_non_replic	"$subtest_list_non_replic zgoto_dmod-ydb1328"
setenv subtest_list_non_replic	"$subtest_list_non_replic ztexit_tp_exit-ydb1333"
setenv subtest_list_non_replic	"$subtest_list_non_replic system_gcol-ydb1335"
setenv subtest_list_non_replic	"$subtest_list_non_replic jobparam_s-ydb1336"
setenv subtest_list_non_replic	"$subtest_list_non_replic zpeek_len-ydb1337"
setenv subtest_list_non_replic	"$subtest_list_non_replic trig_lvn_limit-ydb1340"
setenv subtest_list_non_replic	"$subtest_list_non_replic trig_empty_pattern-ydb1341"
setenv subtest_list_non_replic	"$subtest_list_non_replic ztexit_implicit_tp-ydb1342"
setenv subtest_list_non_replic	"$subtest_list_non_replic tstart_many_names-ydb1346"
setenv subtest_list_non_replic	"$subtest_list_non_replic ztrap_new_noline-ydb1347"
setenv subtest_list_non_replic	"$subtest_list_non_replic zcompile_object_badchar-ydb1345"
setenv subtest_list_non_replic	"$subtest_list_non_replic socket_block_mnemonic-ydb1348"
setenv subtest_list_non_replic	"$subtest_list_non_replic qsubscript_env_zero-ydb1349"
setenv subtest_list_non_replic	"$subtest_list_non_replic zshowvtolcl_key-ydb1354"
setenv subtest_list_non_replic	"$subtest_list_non_replic ydbenv_gde_err-ydb1355"
setenv subtest_list_non_replic	"$subtest_list_non_replic dse_cache_hole_bml-ydb1358"
setenv subtest_list_non_replic	"$subtest_list_non_replic undef_rtn_name-ydb1359"
setenv subtest_list_non_replic	"$subtest_list_non_replic noisolation_comma-ydb1360"
setenv subtest_list_non_replic	"$subtest_list_non_replic fuzz_asserts3-ydb1101"
setenv subtest_list_non_replic	"$subtest_list_non_replic invcmd_syntax_err-ydb1361"
setenv subtest_list_non_replic	"$subtest_list_non_replic utf8_read_cr_badchar-ydb1364"
setenv subtest_list_non_replic	"$subtest_list_non_replic zlink_undef_quals-ydb1365"
setenv subtest_list_non_replic	"$subtest_list_non_replic zstatus_fao-ydb1366"
setenv subtest_list_non_replic	"$subtest_list_non_replic fuzz_asserts4-ydb1101"
setenv subtest_list_non_replic	"$subtest_list_non_replic fuzz_asserts5-ydb1101"
setenv subtest_list_non_replic	"$subtest_list_non_replic ztrigger_noplusminus-ydb1367"
setenv subtest_list_non_replic	"$subtest_list_non_replic next_naked-ydb1368"
setenv subtest_list_non_replic	"$subtest_list_non_replic trans2big_kill-ydb1369"
setenv subtest_list_non_replic	"$subtest_list_non_replic dse_find_key_loop-ydb1371"
setenv subtest_list_non_replic	"$subtest_list_non_replic trigger_unterminated_string-ydb1372"
setenv subtest_list_non_replic	"$subtest_list_non_replic fuzz_asserts6-ydb1101"
setenv subtest_list_non_replic	"$subtest_list_non_replic for_new_undef_node-ydb1373"
setenv subtest_list_non_replic	"$subtest_list_non_replic trigger_subs_two_values-ydb1374"
setenv subtest_list_non_replic	"$subtest_list_non_replic fuzz_asserts7-ydb1101"
setenv subtest_list_non_replic	"$subtest_list_non_replic trigger_number_past_end-ydb1372"
setenv subtest_list_non_replic	"$subtest_list_non_replic trigger_stackcrit_symval-ydb1375"
setenv subtest_list_replic	""

if ($?test_replic == 1) then
	setenv subtest_list "$subtest_list_common $subtest_list_replic"
else
	setenv subtest_list "$subtest_list_common $subtest_list_non_replic"
endif

setenv subtest_exclude_list ""

# stp_expand_4gib-ydb1101 fills the stringpool with 4.4GB of live strings and the process peaks at about 10GiB, so
# exclude it on systems with less than 16GiB of memory, where it would risk the out-of-memory killer.
set ramsize = `grep MemTotal /proc/meminfo | $tst_awk '{print int($2/1000000);}'`
if ($ramsize < 16) then
	setenv subtest_exclude_list "$subtest_exclude_list stp_expand_4gib-ydb1101"
endif

source $gtm_tst/com/is_libyottadb_asan_enabled.csh	# detect asan build into $gtm_test_libyottadb_asan_enabled
if ($gtm_test_libyottadb_asan_enabled) then
	# stp_expand_4gib-ydb1101 peaks at about 10GiB of memory, which the ASAN allocator would about double.
	setenv subtest_exclude_list "$subtest_exclude_list stp_expand_4gib-ydb1101"
endif

# invdlrcval_value-ydb1343 and utf8_read_cr_badchar-ydb1364 test UTF-8 mode, so exclude them where UTF-8 mode is not
# supported
if ("TRUE" != "$gtm_test_unicode_support") then
	setenv subtest_exclude_list "$subtest_exclude_list invdlrcval_value-ydb1343"
	setenv subtest_exclude_list "$subtest_exclude_list utf8_read_cr_badchar-ydb1364"
endif

# zcompile_object_badchar-ydb1345 tests UTF-8 mode, so exclude it where UTF-8 mode is not supported
if ("TRUE" != "$gtm_test_unicode_support") then
	setenv subtest_exclude_list "$subtest_exclude_list zcompile_object_badchar-ydb1345"
endif

# Use $subtest_exclude_list to remove subtests that are to be disabled on a particular host or OS
if ("pro" == "$tst_image") then
	# dse_cache_hole_bml-ydb1358 needs the ydb_test_4g_db_blks env var, which only a Debug build honors
	setenv subtest_exclude_list "$subtest_exclude_list dse_cache_hole_bml-ydb1358"
endif

# Submit the list of subtests
$gtm_tst/com/submit_subtest.csh

echo "r208p8 test DONE."
