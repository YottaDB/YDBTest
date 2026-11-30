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
echo '# [YDB#1427] Test a line typed at a readline direct mode prompt is echoed as usual after a MUPIP INTRPT               #'
echo '# Direct mode reads through the readline library when ydb_readline is set. After a MUPIP INTRPT that arrived while a   #'
echo '# line was being typed, the rest of the line used to be echoed by the terminal instead of by readline, or not at all. #'
echo '# Each stage below starts mumps -direct, sends a MUPIP INTRPT while a line is being typed, and checks the exact bytes   #'
echo '# that the process writes to the terminal for the rest of the line.                                                   #'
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
# $ZINTERRUPT creates zint.done, which the expect script waits for to know the process has handled the MUPIP INTRPT
setenv gtm_zinterrupt 'open "zint.done":newversion close "zint.done"'

echo '# Run [expect readline_echo_intrpt-ydb1427.exp]'
(expect -d $gtm_tst/$tst/u_inref/readline_echo_intrpt-ydb1427.exp > echo1427.exp.out) >& echo1427.exp.dbg
cat echo1427.exp.out
