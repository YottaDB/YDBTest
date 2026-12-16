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
# iottresetterm_skipnopricio-ydb1227	[jon]	Test skip issuing NOPRINCIO error in iott_resetterm.c if exiting (fixes SIG-11)
# etc_mtab_eofline-ydb1228		[jon]	Test $ZEOF works correctly for files which are soft links to files in the /proc file system
# reorg_trunc_concurrent-ydb1245	[nars]	Test MUPIP REORG -TRUNCATE frees up space even in the presence of concurrent updates
# reorg_trunc_hidden_gbl-ydb1240	[nars]	Test MUPIP REORG -TRUNCATE processes globals in .dat files that are hidden by the .gld
# reorg_trunc_killed_gbls-ydb1415	[nars]	Test MUPIP REORG -TRUNCATE does not restart once for each killed global whose root it moves
# zwrite_alias_orphan-ydb1101		[sam]	Test ZWRITE of an orphaned alias container does not overflow its subscript work array
# pipe_parse_cmdlen-ydb1101		[sam]	Test PIPE OPEN with PARSE bounds the copy of an over-long unresolvable command word
# pipe_parse_longpath-ydb1101		[sam]	Test PIPE OPEN with PARSE does not read past the end of its $PATH buffer
# sigwinch_devparam-ydb1247		[nars]	Test the SIGWINCH deviceparameter refreshes WIDTH/LENGTH and XECUTEs its handler on a terminal window resize
# gde_sigwinch-ydb1247			[nars]	Test GDE uses the SIGWINCH deviceparameter to keep up with terminal window resizes
# sigwinch_readline-ydb1247		[nars]	Test the SIGWINCH deviceparameter at a readline direct mode prompt
# trigger_open_range-ydb1249		[nars]	Test a trigger subscript specification with an open ended range is read back from ^#t correctly
# statsdb_zpeek_nostats-ydbmr1891	[nars]	Test ZPEEK at the STATSDB region of a database whose base regions carry NOSTATS
# search_index-ydb1143			[nars]	Test MUPIP SET -SEARCH_INDEX_SIZE and that searches using the index find the same records
# search_index_mm-ydb1143		[nars]	Test the MM search index, where a block number picks one of a fixed number of slots
# search_index_upgrade-ydb1143		[nars]	Test that a database created by an older release picks up search index characteristics on upgrade
# search_index_slots-ydb1143		[nars]	Test MUPIP SET -SEARCH_INDEX_SIZE=bytes keeps the slot count the database already has
# search_index_gde-ydb1143		[nars]	Test the SEARCH_INDEX_SIZE and SEARCH_INDEX_SLOTS global directory characteristics, the format label change and that segment templates survive a reopen
# search_index_misc-ydb1143		[nars]	Test MUPIP SET standalone access, MUPIP REORG with the feature on, and that a statsDB gets no search index
# ydbenv_mkdir_stderr-ydb1267		[nars]	Test %YDBENV reports the stderr of a failed "mkdir -p" in its CREATEFAIL error
# intrpt_readline-ydb1269		[nars]	Test MUPIP INTRPT at a readline direct mode prompt drives $ZINTERRUPT and restores the typed line
# pipe_stderr_writeonly-ydb1268		[nars]	Test the stderr= device of a PIPE is readable when the OPEN also specifies writeonly
# spsize_2gib-ydb1280			[nars]	Test $VIEW("SPSIZE") and $VIEW("SPSIZESORT") report sizes of 2GiB or more correctly
# stp_gcol_repeat-ydb1281		[nars]	Test VIEW "STP_GCOL" does not expand the stringpool when it reclaims no space
# revquery_ancestor-ydb1285		[nars]	Test reverse $QUERY() and ydb_node_previous_s() on a local variable return an ancestor that has a value but no descendants
# fork_deferred_timer-ydb1291		[nars]	Test a SimpleAPI process forked while a flush timer was deferred can make YottaDB calls in the child
# char_code_overflow-ydb1288		[nars]	Test $C()/$ZCH() arguments in a ZWRITE format string and trigger -pieces= values too large for an int are rejected, not wrapped around
# zwr2str_invalid-ydb1286		[nars]	Test $ZWRITE(str,1), ydb_zwr2str_s(), MUPIP LOAD and trigger -delim= reject a str that is not a complete ZWRITE format string without reading past its end
# mupip_load_ze-ydb1289			[nars]	Test MUPIP LOAD of a ZWR file with over 2.3 million $ze(...) records stays within its line buffer
# load_zwr_cut_key-ydb1287		[nars]	Test MUPIP LOAD does not read past the end of a ZWR record whose key is cut short, and a source or receiver server does not SIG-11 on a filter's $ze(...) key
# stp_gcol_free-ydb1284			[nars]	Test VIEW "STP_GCOL_FREE" returns the unused part of the stringpool to the operating system
# enospc_mupip_stop-ydb1300		[nars]	Test a MUPIP STOP of a process waiting for disk space does not make it exit holding the journal pool lock
# readline_lazy_load-ydb1294		[nars]	Test a process loads the readline history file only when it reads from a terminal through readline
# readline_truncate_fallback-ydb1295	[nars]	Test the readline history file is kept to 1000 entries even if history_truncate_file() fails
# pthread_exit_nomem-ydb1292		[nars]	Test a MUPIP JOURNAL worker thread that exits when no more memory can be mapped does not abort the process
# pipe_read_timer_pop-ydb1296		[nars]	Test a timed READ of a PIPE device returns when its timeout expires even if the timer pops between two read() calls
# fork_core_in_malloc-ydb1293		[nars]	Test a process sent a fatal signal while inside malloc() dies with a core instead of hanging
# lock_err_cleanup-ydb1302		[nars]	Test an error inside a LOCK does not make a later LOCK + report success without acquiring the lock, or the next simpleAPI lock call issue BADLOCKNEST
# zydecode_numeric_values-ydb1304	[david]	Test ZYDECODE of a local variable accepts a computed number, which has no string form, in its root or a chunk
# zbfsize_abbrev-ydb1248		[nars]	Test every abbreviation of the ZBFSIZE deviceparameter is accepted
# rollback_endseqno_zero-ydb1276	[nars]	Test a failed MUPIP JOURNAL -ROLLBACK leaves no journal file with start seqno > end seqno
# mupip_kip_wait-ydb1231		[nars]	Test MUPIP INTEG, FREEZE and BACKUP do not wait for an abandoned KILL, and do wait for one beyond the 8 recorded pids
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
# pattern_mupip_stop-ydb1272		[nars]	Test MUPIP STOP stops a process in a long pattern match
# literal_bool_int_numoflow-ydb1391	[nars]	Test a string literal that is a too large number issues NUMOFLOW as a condition or an integer argument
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
# tls_io_after_peer_gone-ydb1409	[nars]	Test READ and WRITE on a TLS socket whose peer is gone return an error and do not terminate the process
# tptend_null_jnlpool-ydb1411		[nars]	Test a TP transaction whose first update of a replicated region happens during an online rollback commits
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
# integ_snapshot_crypterr-ydb1432	[nars]	Test an online MUPIP INTEG that gets an error while starting the snapshot leaves no snapshot behind
# jnl_extract_memfd-ydb1433		[nars]	Test a MUPIP JOURNAL -EXTRACT -PARALLEL killed after its worker processes finish does not leave shared memory segments
# backup_exdev_fdclose-ydb1434		[nars]	Test a MUPIP BACKUP to another file system closes the files of the failed copy attempt before removing its temporary directory
# reorg_keyorder_loop-ydb1436		[nars]	Test MUPIP REORG reports MUREORGFAIL instead of looping on a database whose index keys are out of order
# frozen_dead_crit_holder-ydb1437	[nars]	Test a process waiting for a critical section salvages it if its holder was killed while the instance was frozen
# extcall_tpacidsafe-ydb1439		[nars]	Test an external call declared TPACIDSAFE keeps crit in the final retry and does not raise TPNOTACID
# incr_no_lost_update-ydb1441		[nars]	Test processes that use $INCREMENT() on the same global variable node outside TP lose no increment
# rundown_killed_frozen-ydb1438		[nars]	Test processes, MUPIP JOURNAL ROLLBACK and MUPIP RUNDOWN work on a database after a process that ran down the database was killed while waiting for an instance freeze
# reorg_trunc_scan_gbuffs-ydb1245	[nars]	Test MUPIP REORG -TRUNCATE finishes on a database with few global buffers whose last local bitmap maps only busy blocks
# xoffack_heartbeat-ydb1442		[nars]	Test the Source Server completes the replication handshake after an Update Process restart when a heartbeat is due right after the REPL_XOFF_ACK
# tt_read_outofband_wait-ydb1443	[nars]	Test a terminal READ handles a Ctrl-C, MUPIP INTRPT or $ZTIMEOUT that arrives just before it waits for input at once
# socket_wait_outofband-ydb1444		[nars]	Test a socket WRITE /WAIT with no timeout handles a MUPIP INTRPT or $ZTIMEOUT that arrives just before it waits at once
# srcshut_pid_reused-ydb1212		[nars]	Test source server commands do not treat a process that reused the pid of a source server as the source server
# zyencode_record_size-ydb1440		[nars]	Test ZYENCODE to a global variable issues REC2BIG, and stores nothing, when a record is too small for a chunk or for the number of chunks
# zroutines_parse_error_free-ydb1445	[nars]	Test an error while parsing $ZROUTINES in $TEXT(), $ZJOBEXAM(), ydb_set_s() or ydb_ci() frees the copy of the string being parsed
# final_retry_bufownerstuck-ydb1446	[nars]	Test a TP final retry keeps crit while it waits long enough for another process's disk read to report BUFOWNERSTUCK
# tls_reject_alert-ydb1449		[nars]	Test a Source Server whose certificate the Receiver Server rejects under TLS 1.3 reads the alert and falls back to plaintext
# socket_pass_zstatus-ydb1450		[nars]	Test $ZSTATUS has the message text and nothing goes to stderr when WRITE /ACCEPT or WRITE /PASS on a LOCAL socket fails
# zroutines_after_shlib-ydb1451		[nars]	Test auto-relink and MUPIP RUNDOWN -RELINKCTL work for object directories after a shared library in $ZROUTINES
# json_decimal_comma-ydb1283		[david]	Test ZYDECODE, ZYENCODE, and the SimpleAPI keep numbers intact in a decimal comma locale
# tls_plaintext_fallback-ydb1299	[nars]	Test the plaintext-fallback TLS configuration option and the -[NO]PLAINTEXTFALLBACK qualifier of the replication servers
# zyencode_gtm_null_coll-ydb1452	[nars]	Test ZYENCODE keeps the "" key of a node whose subscripts are 0 to n - 1 and "" with GT.M null collation, and returns
# gld_inode_reuse-ydb1271		[nars]	Test SET $ZGBLDIR loads a new global directory that has the inode of a deleted or renamed one
# statshare_nostatsdir-ydb1094		[nars]	Test VIEW "STATSHARE" after a reference to ^%YGS works when the statistics database cannot be created
# ctrap_during_ctrap_reset-ydb1454	[nars]	Test a CTRAP that arrives while a CTRAP error is being reset gives a CTRAP error and no GTMASSERT2
# ctrap_pops_queued_intrpt-ydb1455	[nars]	Test a CTRAP that pops a queued MUPIP INTRPT does not lose the MUPIP INTRPT or leave events stuck
# compile_error_limit-ydb1225		[nars]	Test the compiler produces an object file for a routine with more than 128 lines that have a syntax error
# renegotiate_zero-ydb1456		[nars]	Test MUPIP REPLICATE -SOURCE -START accepts -RENEGOTIATE_INTERVAL=0, and the Source Server then never renegotiates TLS
# reorg_upgrade_split-ydb1059		[nars]	Test MUPIP REORG -UPGRADE works when the MUPIP REORG it invokes splits an index block whose right half would not fit in a block at the fill factor
# renegotiate_max-ydb1458		[nars]	Test MUPIP REPLICATE -SOURCE -START accepts -RENEGOTIATE_INTERVAL=35791394, and rejects larger values instead of overflowing
# backup_tcp_reset-ydb1460		[nars]	Test MUPIP BACKUP to a TCP destination completes when MUPIP RESTORE exits right after the end of the backup
# search_child_zero-ydb1459		[nars]	Test a search that reads a child block number of 0 restarts, for a SET, a $ORDER and a $ORDER(,-1)
# search_child_stress-ydb1459		[nars]	Test many processes that update and read globals while the global buffers keep being reused do not damage the database
# fork_core_child_rundown-ydb1463	[nars]	Test a process sent a fatal signal inside gtm_free() while the process opens an encrypted database does not leave the database needing MUPIP RUNDOWN
# orlbk_rcvpool_sem-ydb1462		[nars]	Test ONLINE ROLLBACK removes the Receive Pool semaphore set it created when a process that defines custom errors starts during the rollback
# orlbk_srcstart_deadlock-ydb1464	[nars]	Test ONLINE ROLLBACK and a MUPIP REPLICATE -SOURCE -START that runs during the rollback both complete
# orlbk_stale_recvsem-ydb1467		[nars]	Test a receiver server starts on a supplementary instance after an ONLINE ROLLBACK and an activate command that enables updates
# orlbk_upgrdreq_srcstart-ydb1464	[nars]	Test ONLINE ROLLBACK that stops with ORLBKDBUPGRDREQ, and a MUPIP REPLICATE -SOURCE -START that runs during the rollback, both complete
# orlbk_backup_deadlock-ydb1465		[nars]	Test MUPIP BACKUP -REPLINSTANCE and a concurrent ONLINE ROLLBACK both finish
# indr_frame_glvn_target-ydb1306	[nars]	Test SET @, FOR @ and $ORDER(@) use the variable that the indirect reference names if a subscript in it uses $GET(@)
# jnl_latch_live_holder-ydb1212		[nars]	Test a process that waits for a journal write does not take the phase2_commit_latch from a live process
# for_mupip_stop-ydb1468		[nars]	Test a FOR does all its iterations if a MUPIP STOP in a final retry or a SIGWINCH is pending
# json_simpleapi_nest-ydb1448		[david]	Test SimpleAPI calls, ZYDECODE, and ZYENCODE in triggers that they fire, and ZYDECODE and ZYENCODE in SimpleThreadAPI processes
# json_trigger_state-ydb1448		[david]	Test ZYDECODE and ZYENCODE keep their state when a trigger that they fire handles an error, gets a MUPIP INTRPT, or restarts
#----------------------------------------------------------------------------------------------------------------------------------

echo "r208 test starts..."

# List the subtests seperated by spaces under the appropriate environment variable name
setenv subtest_list_common	""
setenv subtest_list_non_replic	""
setenv subtest_list_non_replic	"$subtest_list_non_replic iottresetterm_skipnopricio-ydb1227"
setenv subtest_list_non_replic	"$subtest_list_non_replic etc_mtab_eofline-ydb1228"
setenv subtest_list_non_replic	"$subtest_list_non_replic reorg_trunc_concurrent-ydb1245"
setenv subtest_list_non_replic	"$subtest_list_non_replic reorg_trunc_hidden_gbl-ydb1240"
setenv subtest_list_non_replic	"$subtest_list_non_replic zwrite_alias_orphan-ydb1101"
setenv subtest_list_non_replic	"$subtest_list_non_replic pipe_parse_cmdlen-ydb1101"
setenv subtest_list_non_replic	"$subtest_list_non_replic pipe_parse_longpath-ydb1101"
setenv subtest_list_non_replic	"$subtest_list_non_replic sigwinch_devparam-ydb1247"
setenv subtest_list_non_replic	"$subtest_list_non_replic gde_sigwinch-ydb1247"
setenv subtest_list_non_replic	"$subtest_list_non_replic sigwinch_readline-ydb1247"
setenv subtest_list_non_replic	"$subtest_list_non_replic trigger_open_range-ydb1249"
setenv subtest_list_non_replic	"$subtest_list_non_replic statsdb_zpeek_nostats-ydbmr1891"
setenv subtest_list_non_replic	"$subtest_list_non_replic search_index-ydb1143"
setenv subtest_list_non_replic	"$subtest_list_non_replic search_index_mm-ydb1143"
setenv subtest_list_non_replic	"$subtest_list_non_replic search_index_upgrade-ydb1143"
setenv subtest_list_non_replic	"$subtest_list_non_replic search_index_slots-ydb1143"
setenv subtest_list_non_replic	"$subtest_list_non_replic search_index_gde-ydb1143"
setenv subtest_list_non_replic	"$subtest_list_non_replic search_index_misc-ydb1143"
setenv subtest_list_non_replic	"$subtest_list_non_replic zsigproc_pid0-ydb1256"
setenv subtest_list_non_replic	"$subtest_list_non_replic jnl_horolog_time-ydb1258"
setenv subtest_list_non_replic	"$subtest_list_non_replic ydbenv_mkdir_stderr-ydb1267"
setenv subtest_list_non_replic	"$subtest_list_non_replic intrpt_readline-ydb1269"
setenv subtest_list_non_replic	"$subtest_list_non_replic pipe_stderr_writeonly-ydb1268"
setenv subtest_list_non_replic	"$subtest_list_non_replic spsize_2gib-ydb1280"
setenv subtest_list_non_replic	"$subtest_list_non_replic stp_gcol_repeat-ydb1281"
setenv subtest_list_non_replic	"$subtest_list_non_replic revquery_ancestor-ydb1285"
setenv subtest_list_non_replic	"$subtest_list_non_replic fork_deferred_timer-ydb1291"
setenv subtest_list_non_replic	"$subtest_list_non_replic char_code_overflow-ydb1288"
setenv subtest_list_non_replic	"$subtest_list_non_replic zwr2str_invalid-ydb1286"
setenv subtest_list_non_replic	"$subtest_list_non_replic mupip_load_ze-ydb1289"
setenv subtest_list_non_replic	"$subtest_list_non_replic load_zwr_cut_key-ydb1287"
setenv subtest_list_non_replic	"$subtest_list_non_replic stp_gcol_free-ydb1284"
setenv subtest_list_non_replic	"$subtest_list_non_replic readline_lazy_load-ydb1294"
setenv subtest_list_non_replic	"$subtest_list_non_replic readline_truncate_fallback-ydb1295"
setenv subtest_list_non_replic	"$subtest_list_non_replic pthread_exit_nomem-ydb1292"
setenv subtest_list_non_replic	"$subtest_list_non_replic pipe_read_timer_pop-ydb1296"
setenv subtest_list_non_replic	"$subtest_list_non_replic fork_core_in_malloc-ydb1293"
setenv subtest_list_non_replic	"$subtest_list_non_replic lock_err_cleanup-ydb1302"
setenv subtest_list_non_replic	"$subtest_list_non_replic zydecode_numeric_values-ydb1304"
setenv subtest_list_non_replic	"$subtest_list_non_replic zbfsize_abbrev-ydb1248"
setenv subtest_list_non_replic	"$subtest_list_non_replic rollback_endseqno_zero-ydb1276"
setenv subtest_list_non_replic	"$subtest_list_non_replic mupip_kip_wait-ydb1231"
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
setenv subtest_list_non_replic	"$subtest_list_non_replic pattern_mupip_stop-ydb1272"
setenv subtest_list_non_replic	"$subtest_list_non_replic literal_bool_int_numoflow-ydb1391"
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
setenv subtest_list_non_replic	"$subtest_list_non_replic integ_snapshot_crypterr-ydb1432"
setenv subtest_list_non_replic	"$subtest_list_non_replic jnl_extract_memfd-ydb1433"
setenv subtest_list_non_replic	"$subtest_list_non_replic backup_exdev_fdclose-ydb1434"
setenv subtest_list_non_replic	"$subtest_list_non_replic reorg_keyorder_loop-ydb1436"
setenv subtest_list_non_replic	"$subtest_list_non_replic frozen_dead_crit_holder-ydb1437"
setenv subtest_list_non_replic	"$subtest_list_non_replic extcall_tpacidsafe-ydb1439"
setenv subtest_list_non_replic	"$subtest_list_non_replic incr_no_lost_update-ydb1441"
setenv subtest_list_non_replic	"$subtest_list_non_replic rundown_killed_frozen-ydb1438"
setenv subtest_list_non_replic	"$subtest_list_non_replic reorg_trunc_scan_gbuffs-ydb1245"
setenv subtest_list_non_replic	"$subtest_list_non_replic tt_read_outofband_wait-ydb1443"
setenv subtest_list_non_replic	"$subtest_list_non_replic socket_wait_outofband-ydb1444"
setenv subtest_list_non_replic	"$subtest_list_non_replic srcshut_pid_reused-ydb1212"
setenv subtest_list_non_replic	"$subtest_list_non_replic zyencode_record_size-ydb1440"
setenv subtest_list_non_replic	"$subtest_list_non_replic zroutines_parse_error_free-ydb1445"
setenv subtest_list_non_replic	"$subtest_list_non_replic final_retry_bufownerstuck-ydb1446"
setenv subtest_list_non_replic	"$subtest_list_non_replic socket_pass_zstatus-ydb1450"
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
setenv subtest_list_non_replic	"$subtest_list_non_replic orlbk_rcvpool_sem-ydb1462"
setenv subtest_list_non_replic	"$subtest_list_non_replic orlbk_srcstart_deadlock-ydb1464"
setenv subtest_list_non_replic	"$subtest_list_non_replic orlbk_stale_recvsem-ydb1467"
setenv subtest_list_non_replic	"$subtest_list_non_replic orlbk_upgrdreq_srcstart-ydb1464"
setenv subtest_list_non_replic	"$subtest_list_non_replic orlbk_backup_deadlock-ydb1465"
setenv subtest_list_non_replic	"$subtest_list_non_replic indr_frame_glvn_target-ydb1306"
setenv subtest_list_non_replic	"$subtest_list_non_replic jnl_latch_live_holder-ydb1212"
setenv subtest_list_non_replic	"$subtest_list_non_replic for_mupip_stop-ydb1468"
setenv subtest_list_non_replic	"$subtest_list_non_replic json_simpleapi_nest-ydb1448"
setenv subtest_list_non_replic	"$subtest_list_non_replic json_trigger_state-ydb1448"
setenv subtest_list_replic	""
setenv subtest_list_replic	"$subtest_list_replic enospc_mupip_stop-ydb1300"
setenv subtest_list_replic	"$subtest_list_replic tptend_null_jnlpool-ydb1411"
setenv subtest_list_replic	"$subtest_list_replic xoffack_heartbeat-ydb1442"
setenv subtest_list_replic	"$subtest_list_replic tls_reject_alert-ydb1449"
setenv subtest_list_replic	"$subtest_list_replic tls_plaintext_fallback-ydb1299"
setenv subtest_list_replic	"$subtest_list_replic renegotiate_zero-ydb1456"
setenv subtest_list_replic	"$subtest_list_replic renegotiate_max-ydb1458"

if ($?test_replic == 1) then
	setenv subtest_list "$subtest_list_common $subtest_list_replic"
else
	setenv subtest_list "$subtest_list_common $subtest_list_non_replic"
endif

setenv subtest_exclude_list ""

# spsize_2gib-ydb1280 fills the stringpool with 2100MiB of live strings and the process peaks at about 8GiB, and
# stp_expand_4gib-ydb1101 with 4.4GB and peaks at about 10GiB, so exclude them on systems with less than 16GiB of
# memory, where they would risk the out-of-memory killer.
set ramsize = `grep MemTotal /proc/meminfo | $tst_awk '{print int($2/1000000);}'`
if ($ramsize < 16) then
	setenv subtest_exclude_list "$subtest_exclude_list spsize_2gib-ydb1280"
	setenv subtest_exclude_list "$subtest_exclude_list stp_expand_4gib-ydb1101"
endif

# stp_gcol_free-ydb1284 measures how much memory the C library returns to the operating system. With ASAN, YottaDB
# uses the ASAN allocator, which keeps freed memory in quarantine and is not affected by malloc_trim(), so exclude it.
source $gtm_tst/com/is_libyottadb_asan_enabled.csh	# detect asan build into $gtm_test_libyottadb_asan_enabled
if ($gtm_test_libyottadb_asan_enabled) then
	setenv subtest_exclude_list "$subtest_exclude_list stp_gcol_free-ydb1284"
	# pthread_exit_nomem-ydb1292 limits the address space of a MUPIP process to what it is using, which leaves the
	# ASAN allocator no room to map memory, so exclude it.
	setenv subtest_exclude_list "$subtest_exclude_list pthread_exit_nomem-ydb1292"
	# stp_expand_4gib-ydb1101 peaks at about 10GiB of memory, which the ASAN allocator would about double.
	setenv subtest_exclude_list "$subtest_exclude_list stp_expand_4gib-ydb1101"
endif

# reorg_many_gbls-ydb1240 counts the instructions MUPIP REORG executes with perf, so run it only where the other perf
# subtests run: with perf, in a Release build that is not an ASAN build, on x86_64, and built with GCC.
set perf_missing = `which perf >/dev/null; echo $status`
if ($perf_missing || $gtm_test_libyottadb_asan_enabled || ("pro" != "$tst_image") || ("x86_64" != `uname -m`)	\
		|| ("GCC" != $gtm_test_yottadb_compiler)) then
	setenv subtest_exclude_list "$subtest_exclude_list reorg_many_gbls-ydb1240"
endif

# qsubscript_badchar-ydb1311, recsize_utf_min-ydb1331, invdlrcval_value-ydb1343, utf8_read_cr_badchar-ydb1364 and
# devparm_chset_len-ydb1419 test UTF-8 mode, so exclude them where UTF-8 mode is not supported
if ("TRUE" != "$gtm_test_unicode_support") then
	setenv subtest_exclude_list "$subtest_exclude_list qsubscript_badchar-ydb1311"
	setenv subtest_exclude_list "$subtest_exclude_list recsize_utf_min-ydb1331"
	setenv subtest_exclude_list "$subtest_exclude_list invdlrcval_value-ydb1343"
	setenv subtest_exclude_list "$subtest_exclude_list utf8_read_cr_badchar-ydb1364"
	setenv subtest_exclude_list "$subtest_exclude_list devparm_chset_len-ydb1419"
endif

# zcompile_object_badchar-ydb1345 tests UTF-8 mode, so exclude it where UTF-8 mode is not supported
if ("TRUE" != "$gtm_test_unicode_support") then
	setenv subtest_exclude_list "$subtest_exclude_list zcompile_object_badchar-ydb1345"
endif
# zycompile_param-ydb1363 tests UTF-8 mode in its last stage, so exclude it where UTF-8 mode is not supported
if ("TRUE" != "$gtm_test_unicode_support") then
	setenv subtest_exclude_list "$subtest_exclude_list zycompile_param-ydb1363"
endif
# utfcgr_badchar-ydb1406 tests UTF-8 mode, so exclude it where UTF-8 mode is not supported
if ("TRUE" != "$gtm_test_unicode_support") then
	setenv subtest_exclude_list "$subtest_exclude_list utfcgr_badchar-ydb1406"
endif

# Use $subtest_exclude_list to remove subtests that are to be disabled on a particular host or OS
if ("pro" == "$tst_image") then
	# enospc_mupip_stop-ydb1300 uses gdb to turn on fake ENOSPC, which exists only in Debug builds
	setenv subtest_exclude_list "$subtest_exclude_list enospc_mupip_stop-ydb1300"
	# readline_truncate_fallback-ydb1295 needs a white box test case, which only a dbg build supports
	setenv subtest_exclude_list "$subtest_exclude_list readline_truncate_fallback-ydb1295"
	# pipe_read_timer_pop-ydb1296 needs white-box case 412, which only Debug builds have
	setenv subtest_exclude_list "$subtest_exclude_list pipe_read_timer_pop-ydb1296"
	# fork_core_in_malloc-ydb1293 needs a white box test case, which only a Debug build has
	setenv subtest_exclude_list "$subtest_exclude_list fork_core_in_malloc-ydb1293"
	# dbioerr_syscall-ydb1310 needs white box case 65, which only a Debug build has
	setenv subtest_exclude_list "$subtest_exclude_list dbioerr_syscall-ydb1310"
	# dse_cache_hole_bml-ydb1358 needs the ydb_test_4g_db_blks env var, which only a Debug build honors
	setenv subtest_exclude_list "$subtest_exclude_list dse_cache_hole_bml-ydb1358"
	# xoffack_heartbeat-ydb1442 needs white box case 415, which only a Debug build has
	setenv subtest_exclude_list "$subtest_exclude_list xoffack_heartbeat-ydb1442"
	# tt_read_outofband_wait-ydb1443 needs white-box case 416, which only Debug builds have
	setenv subtest_exclude_list "$subtest_exclude_list tt_read_outofband_wait-ydb1443"
	# socket_wait_outofband-ydb1444 needs white-box case 416, which only Debug builds have
	setenv subtest_exclude_list "$subtest_exclude_list socket_wait_outofband-ydb1444"
	# srcshut_pid_reused-ydb1212 needs white box case 417, which only a Debug build has
	setenv subtest_exclude_list "$subtest_exclude_list srcshut_pid_reused-ydb1212"
	# final_retry_bufownerstuck-ydb1446 needs white-box case 418, which only a Debug build has
	setenv subtest_exclude_list "$subtest_exclude_list final_retry_bufownerstuck-ydb1446"
	# tls_reject_alert-ydb1449 needs white-box case 419, which only Debug builds have
	setenv subtest_exclude_list "$subtest_exclude_list tls_reject_alert-ydb1449"
	# ctrap_during_ctrap_reset-ydb1454 needs white-box case 420, which only Debug builds have
	setenv subtest_exclude_list "$subtest_exclude_list ctrap_during_ctrap_reset-ydb1454"
	# search_child_zero-ydb1459 needs white-box cases 422 to 424, which only Debug builds have
	setenv subtest_exclude_list "$subtest_exclude_list search_child_zero-ydb1459"
	# fork_core_child_rundown-ydb1463 needs white-box case 425, which only Debug builds have
	setenv subtest_exclude_list "$subtest_exclude_list fork_core_child_rundown-ydb1463"
	# orlbk_rcvpool_sem-ydb1462 needs white-box case 426, which only Debug builds have
	setenv subtest_exclude_list "$subtest_exclude_list orlbk_rcvpool_sem-ydb1462"
	# orlbk_srcstart_deadlock-ydb1464 needs white-box case 426, which only Debug builds have
	setenv subtest_exclude_list "$subtest_exclude_list orlbk_srcstart_deadlock-ydb1464"
	# orlbk_upgrdreq_srcstart-ydb1464 needs white-box case 426, which only Debug builds have
	setenv subtest_exclude_list "$subtest_exclude_list orlbk_upgrdreq_srcstart-ydb1464"
endif

# recload_encr_index-ydb1310 needs an encrypted database, and devparm_key_len-ydb1419 the encryption setup of the test
# system, so run them only when the test runs with encryption
if ("ENCRYPT" != $test_encryption) then
	setenv subtest_exclude_list "$subtest_exclude_list recload_encr_index-ydb1310"
	setenv subtest_exclude_list "$subtest_exclude_list devparm_key_len-ydb1419"
	# fork_core_child_rundown-ydb1463 needs an encrypted database
	setenv subtest_exclude_list "$subtest_exclude_list fork_core_child_rundown-ydb1463"
endif

if ("dbg" == "$tst_image") then
	setenv subtest_exclude_list "$subtest_exclude_list"
	# stapi_kill_in_malloc-ydb1297 needs a pro build, because a Debug build dumps the core without forking in
	# SimpleThreadAPI mode, so it neither hangs nor writes a YDB_FATAL_ERROR file
	setenv subtest_exclude_list "$subtest_exclude_list stapi_kill_in_malloc-ydb1297"
endif

# On RHEL 8, copy_file_range() copies across file systems, so the first copy attempt of MUPIP BACKUP to /dev/shm does not
# fail with EXDEV, and MUPIP does not retry the copy
if (("rhel" == "$gtm_test_linux_distrib") && (8 == $gtm_test_linux_version:r)) then
	setenv subtest_exclude_list "$subtest_exclude_list backup_exdev_fdclose-ydb1434"
endif

# json_decimal_comma-ydb1283 compiles the de_DE.UTF-8 locale, which uses a decimal comma, with localedef, so exclude it
# where localedef or the source of that locale is missing
set localedef_missing = `which localedef >& /dev/null; echo $status`
if ($localedef_missing || (! -e /usr/share/i18n/locales/de_DE)) then
	setenv subtest_exclude_list "$subtest_exclude_list json_decimal_comma-ydb1283"
endif

# Submit the list of subtests
$gtm_tst/com/submit_subtest.csh

echo "r208 test DONE."
