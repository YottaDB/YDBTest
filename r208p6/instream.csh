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
# dbioerr_syscall-ydb1310		[nars]	Test a DBIOERR that names the failing asyncio system call (io_submit) is issued in full
# v6_upgrade_msgs-ydb1310		[nars]	Test DBFILERDONLY and MUUPGRDNRDY on a partly upgraded V6 database are issued without extra messages
# repl_source_freeze_combo-ydb1310	[nars]	Test MUPIP REPLICATE -SOURCE rejects -FREEZE together with another control qualifier
# recload_encr_index-ydb1310		[nars]	Test RECLOAD for a bad encryption handle index in a binary extract keeps its TEXT detail
# updproc_fork_fail-ydb1310		[nars]	Test the receiver server logs a complete REPLERR when it cannot fork the update process
# qsubscript_badchar-ydb1311		[nars]	Test $QLENGTH() and $QSUBSCRIPT() issue BADCHAR in UTF-8 mode for a name holding an invalid UTF-8 byte sequence
# indir_fast_lvn-ydb1278		[nars]	Test the indirection fast path that locates a local variable with simple subscripts without compiling the string
# stapi_kill_in_malloc-ydb1297		[nars]	Test a SimpleThreadAPI process sent a fatal signal while a non-YottaDB thread is inside malloc() dies with a core instead of hanging
# zysqlnull_canonic_name-ydb1305	[nars]	Test $QLENGTH, $QSUBSCRIPT and 2-argument $NAME accept a name with a $ZYSQLNULL subscript
# recvpool_orphan-ydb1312		[nars]	Test MUPIP REPLICATE -SOURCE -SHUTDOWN keeps the ids of a receive pool it does not remove
# thread_create_fail_stop-ydb1309	[nars]	Test MUPIP JOURNAL -RECOVER stopped while it cannot create a worker thread terminates with FORCEDHALT, and its other worker threads get no errors
# tls_handshake_timeout-ydb1313		[nars]	Test WRITE /TLS("client",timeout) and WRITE /TLS("server",timeout) time out when the peer sends no TLS handshake messages
# stack_nogrow_fatal-ydb1314		[nars]	Test a SIGSEGV is reported when the stack cannot grow
# query_null_sub-ydb1307		[nars]	Test $QUERY() of a local whose last subscript is "" never returns that node itself with standard null collation
# revquery_null_sub-ydb794		[nars]	Test reverse $QUERY() of a global whose last subscript is "" and that has no value returns the last node at that level with standard null collation
#----------------------------------------------------------------------------------------------------------------------------------

echo "r208p6 test starts..."

# List the subtests seperated by spaces under the appropriate environment variable name
setenv subtest_list_common	""
setenv subtest_list_non_replic	""
setenv subtest_list_non_replic	"$subtest_list_non_replic dbioerr_syscall-ydb1310"
setenv subtest_list_non_replic	"$subtest_list_non_replic v6_upgrade_msgs-ydb1310"
setenv subtest_list_non_replic	"$subtest_list_non_replic repl_source_freeze_combo-ydb1310"
setenv subtest_list_non_replic	"$subtest_list_non_replic recload_encr_index-ydb1310"
setenv subtest_list_non_replic	"$subtest_list_non_replic updproc_fork_fail-ydb1310"
setenv subtest_list_non_replic	"$subtest_list_non_replic qsubscript_badchar-ydb1311"
setenv subtest_list_non_replic	"$subtest_list_non_replic indir_fast_lvn-ydb1278"
setenv subtest_list_non_replic	"$subtest_list_non_replic stapi_kill_in_malloc-ydb1297"
setenv subtest_list_non_replic	"$subtest_list_non_replic zysqlnull_canonic_name-ydb1305"
setenv subtest_list_non_replic	"$subtest_list_non_replic recvpool_orphan-ydb1312"
setenv subtest_list_non_replic	"$subtest_list_non_replic thread_create_fail_stop-ydb1309"
setenv subtest_list_non_replic	"$subtest_list_non_replic tls_handshake_timeout-ydb1313"
setenv subtest_list_non_replic	"$subtest_list_non_replic stack_nogrow_fatal-ydb1314"
setenv subtest_list_non_replic	"$subtest_list_non_replic query_null_sub-ydb1307"
setenv subtest_list_non_replic	"$subtest_list_non_replic revquery_null_sub-ydb794"
setenv subtest_list_replic	""

if ($?test_replic == 1) then
	setenv subtest_list "$subtest_list_common $subtest_list_replic"
else
	setenv subtest_list "$subtest_list_common $subtest_list_non_replic"
endif

setenv subtest_exclude_list ""

# qsubscript_badchar-ydb1311 tests UTF-8 mode, so exclude it where UTF-8 mode is not supported
if ("TRUE" != "$gtm_test_unicode_support") then
	setenv subtest_exclude_list "$subtest_exclude_list qsubscript_badchar-ydb1311"
endif

# Use $subtest_exclude_list to remove subtests that are to be disabled on a particular host or OS
if ("pro" == "$tst_image") then
	# dbioerr_syscall-ydb1310 needs white box case 65, which only a Debug build has
	setenv subtest_exclude_list "$subtest_exclude_list dbioerr_syscall-ydb1310"
endif

# recload_encr_index-ydb1310 needs an encrypted database, so run it only when the test runs with encryption
if ("ENCRYPT" != $test_encryption) then
	setenv subtest_exclude_list "$subtest_exclude_list recload_encr_index-ydb1310"
endif

if ("dbg" == "$tst_image") then
	# stapi_kill_in_malloc-ydb1297 needs a pro build, because a Debug build dumps the core without forking in
	# SimpleThreadAPI mode, so it neither hangs nor writes a YDB_FATAL_ERROR file
	setenv subtest_exclude_list "$subtest_exclude_list stapi_kill_in_malloc-ydb1297"
endif

# Submit the list of subtests
$gtm_tst/com/submit_subtest.csh

echo "r208p6 test DONE."
