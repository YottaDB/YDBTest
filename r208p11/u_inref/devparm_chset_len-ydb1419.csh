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
echo "#---------------------------------------------------------------------------------------------#"
echo "# [YDB#1419] OPEN or USE with a CHSET, ICHSET or OCHSET value of 128 to 255 bytes in UTF-8 mode #"
echo "#---------------------------------------------------------------------------------------------#"
echo
echo "# The length of a device parameter value is stored in one byte, and a length of 128 to 255 was read as"
echo "# a negative number. For a CHSET value that is not valid, the BADCHSET message then read past the end of"
echo "# the value (garbage in the message, or SIG-11). Each check expects BADCHSET with the whole value."
echo

$switch_chset "UTF-8" >&! switch_chset_utf8.out

foreach stage (seq sock)
	if ("seq" == $stage) then
		echo '# Stage 1 : a sequential file, values of 127 (a control), 128 and 255 bytes'
	else
		echo '# Stage 2 : a socket device, values of 127 (a control), 128 and 255 bytes'
	endif
	echo '# Command : $ydb_dist/yottadb -run '"$stage"'^ydb1419chset, where'
	sed -n "/^$stage\t/,/^\tquit/p" $gtm_tst/$tst/inref/ydb1419chset.m | sed 's/^/#   /'
	echo '# Before the fix : the checks of 127 bytes passed. Then the first value of 128 bytes got SIG-11 or SIGBUS'
	echo '#                  (so the lines for 128 and 255 bytes are missing), or the BADCHSET message had garbage'
	echo '#                  after the value (FAIL lines)'
	echo '# With the fix   : expect BADCHSET with the whole value for every length, and yottadb exit status 0'
	$ydb_dist/yottadb -run $stage^ydb1419chset >&! $stage.out
	set stat = $status
	cat $stage.out
	if (0 == $stat) then
		echo "PASS : yottadb exited with status 0"
	else
		echo "FAIL : yottadb exited with status $stat"
	endif
	echo
end

echo '# Stage 3 : the principal device, a terminal (through expect), values of 127 (a control), 128 and 255 bytes'
echo '# Command : $ydb_dist/yottadb -run term^ydb1419chset in a terminal, where'
sed -n "/^term\t/,/^\tquit/p" $gtm_tst/$tst/inref/ydb1419chset.m | sed 's/^/#   /'
echo '# Before the fix : the checks of 127 bytes passed. Then the first value of 128 bytes got SIG-11 or SIGBUS'
echo '#                  (so the lines for 128 and 255 bytes are missing), or the BADCHSET message had garbage'
echo '#                  after the value (FAIL lines)'
echo '# With the fix   : expect BADCHSET with the whole value for every length, and yottadb to finish'
(expect -d $gtm_tst/$tst/u_inref/devparm_chset_len-ydb1419.exp > term.exp.out) >& term.exp.dbg
cat term.txt
$grep -q "^TERM DONE" term.exp.out
if (0 == $status) then
	echo "PASS : yottadb finished in the terminal"
else
	echo "FAIL : yottadb did not finish in the terminal. See term.exp.out."
endif
echo
