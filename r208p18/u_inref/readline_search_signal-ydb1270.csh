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

echo "#---------------------------------------------------------------------------------------------------------------------#"
echo '# [YDB#1270] Test signals are acted on while readline waits for the next key of a Ctrl-R search or after the ESC key  #'
echo '# Direct mode reads through the readline library when ydb_readline is set. Each stage below starts mumps -direct,     #'
echo '# types Ctrl-R and "wr" (which searches the history for "wr"), or types the ESC key, and types nothing more. Readline #'
echo '# then waits for the next key. The stage then causes an event, and checks that the process acts on the event within   #'
echo '# 30 seconds without another key.                                                                                     #'
echo "#---------------------------------------------------------------------------------------------------------------------#"
echo

# The test framework randomizes ydb_readline, so set it here: this subtest is only about the readline path
setenv ydb_readline 1
# Make sure YottaDB can find the readline library. It only uses readline if it can dlopen it, so without
# this check the subtest would silently degrade into a test of the plain dm_read path.
set readline_found = `/sbin/ldconfig -p |& grep -c "libreadline.so"`
if (0 == $readline_found) then
	echo "TEST-E-NOREADLINE, libreadline not found by ldconfig, so this subtest cannot test the readline path"
endif
# $ZINTERRUPT creates zint.done, which the expect script waits for to know the process has acted on the MUPIP INTRPT
setenv gtm_zinterrupt 'open "zint.done":newversion close "zint.done"'

echo '# Run [expect readline_search_signal-ydb1270.exp]'
(expect -d $gtm_tst/$tst/u_inref/readline_search_signal-ydb1270.exp > search1270.exp.out) >& search1270.exp.dbg
cat search1270.exp.out
