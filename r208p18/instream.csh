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
# readline_search_signal-ydb1270	[nars]	Test signals are acted on during a readline Ctrl-R search and after the ESC key
# indir_name_paren-ydb1470		[nars]	Test subscript indirection with a name of ";" does not change an unrelated string
# adaptive_mutex_switch-ydb1396		[nars]	Test -MUTEX_TYPE=ADAPTIVE switches between the YDB and pthread mutex
# zydecode_trig_query-ydb1448		[nars]	Test $QUERY of a "" last subscript in a trigger that ZYDECODE fires, with GT.M null collation
# freeze_kill_stall-ydb1471		[nars]	Test KILL does not wait after a MUPIP FREEZE -ONLINE that fails because of a journal file error
# dse_find_loop-ydb1472			[nars]	Test DSE FIND -BLOCK and RANGE -LOST work if an index block points to itself
# ztrigger_xecute_order-ydb1476		[nars]	Test $ZTRIGGER("ITEM") of a multi-line trigger definition with -xecute=<< after the >> line issues an error and does not damage the process
# rcvshut_pid_reused-ydb1473		[nars]	Test RECEIVER -SHUTDOWN does not wait for an unrelated process that reused the pid of a process that was killed
# naked_wrong_node-ydb1475		[nars]	Test a global reference compiled to reuse the key of an earlier reference uses the right node
# updproc_trigfail_priorver-ydb1477	[nars]	Test the update process stops with UPDTRIGFAIL and applies nothing for trigger definitions from r2.06 or older that this release rejects
# updproc_trigfail_suppl-ydb1477	[nars]	Test the update process of a supplementary instance stops with UPDTRIGFAIL and applies nothing for a trigger whose name it already uses
# zyencode_ztimeout-ydb1483		[nars]	Test a $ZTIMEOUT or MUPIP INTRPT during ZYENCODE or ZYDECODE acts after the command, which runs once
# json_buffers-ydb1282			[david]	Test ZYENCODE and ZYDECODE of JSON, subscripts, and values around the sizes where their buffers grow, and ydb_decode_s() with long subscripts
# json_error_free-ydb1282		[david]	Test ZYENCODE, ydb_encode_s(), and ZYDECODE free what they allocate after an error
# jansson_dlerror-ydb1282		[david]	Test the text of JANSSONDLERROR is the dlerror() message, or its first 1,023 characters if it is longer
# zyencode_spanreg-ydb1469		[nars]	Test ZYENCODE and ZYDECODE use the correct region for each chunk of the JSON string in a global that spans regions
# zyencode_leak-ydb1482			[nars]	Test ZYENCODE does not leak memory when an error stops it
# zyencode_error_args-ydb1488		[nars]	Test ZYENCODE and ZYDECODE issue DBFILERR, GVSUBOFLOW, REC2BIG, NULSUBSC and DBPRIVERR with the arguments of a SET
# zydecode_region_limits-ydb1489	[nars]	Test ZYDECODE into a global variable stores a node that the region of the node allows
#----------------------------------------------------------------------------------------------------------------------------------

echo "r208p18 test starts..."

# List the subtests seperated by spaces under the appropriate environment variable name
setenv subtest_list_common	""
setenv subtest_list_non_replic	""
setenv subtest_list_non_replic	"$subtest_list_non_replic readline_search_signal-ydb1270"
setenv subtest_list_non_replic	"$subtest_list_non_replic indir_name_paren-ydb1470"
setenv subtest_list_non_replic	"$subtest_list_non_replic adaptive_mutex_switch-ydb1396"
setenv subtest_list_non_replic	"$subtest_list_non_replic zydecode_trig_query-ydb1448"
setenv subtest_list_non_replic	"$subtest_list_non_replic freeze_kill_stall-ydb1471"
setenv subtest_list_non_replic	"$subtest_list_non_replic dse_find_loop-ydb1472"
setenv subtest_list_non_replic	"$subtest_list_non_replic ztrigger_xecute_order-ydb1476"
setenv subtest_list_non_replic	"$subtest_list_non_replic rcvshut_pid_reused-ydb1473"
setenv subtest_list_non_replic	"$subtest_list_non_replic naked_wrong_node-ydb1475"
setenv subtest_list_non_replic	"$subtest_list_non_replic updproc_trigfail_priorver-ydb1477"
setenv subtest_list_non_replic	"$subtest_list_non_replic updproc_trigfail_suppl-ydb1477"
setenv subtest_list_non_replic	"$subtest_list_non_replic zyencode_ztimeout-ydb1483"
setenv subtest_list_non_replic	"$subtest_list_non_replic json_buffers-ydb1282"
setenv subtest_list_non_replic	"$subtest_list_non_replic json_error_free-ydb1282"
setenv subtest_list_non_replic	"$subtest_list_non_replic jansson_dlerror-ydb1282"
setenv subtest_list_non_replic	"$subtest_list_non_replic zyencode_spanreg-ydb1469"
setenv subtest_list_non_replic	"$subtest_list_non_replic zyencode_leak-ydb1482"
setenv subtest_list_non_replic	"$subtest_list_non_replic zyencode_error_args-ydb1488"
setenv subtest_list_non_replic	"$subtest_list_non_replic zydecode_region_limits-ydb1489"
setenv subtest_list_replic	""

if ($?test_replic == 1) then
	setenv subtest_list "$subtest_list_common $subtest_list_replic"
else
	setenv subtest_list "$subtest_list_common $subtest_list_non_replic"
endif

setenv subtest_exclude_list ""

# The updproc_trigfail_priorver-ydb1477 subtest needs a YottaDB release from r2.00 to r2.06
if ($?gtm_test_nopriorgtmver) then
	setenv subtest_exclude_list "$subtest_exclude_list updproc_trigfail_priorver-ydb1477"
endif

# Submit the list of subtests
$gtm_tst/com/submit_subtest.csh

echo "r208p18 test DONE."
