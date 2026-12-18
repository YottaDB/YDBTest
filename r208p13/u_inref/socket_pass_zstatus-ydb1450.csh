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

echo "#-------------------------------------------------------------------------------------------------------------#"
echo '# [YDB#1450] Test $ZSTATUS has the message text and nothing goes to stderr when WRITE /ACCEPT or WRITE /PASS #'
echo '# on a LOCAL socket fails                                                                                     #'
echo "#-------------------------------------------------------------------------------------------------------------#"
echo
echo '# When WRITE /ACCEPT or WRITE /PASS on a LOCAL socket device opened with IOERROR="TRAP" failed, the error'
echo '# handler got SOCKACCEPT or SOCKPASS with no message text in $ZSTATUS, and the text of the error and of the'
echo '# system error went to stderr instead.'
echo

foreach stage (1 2)
	if (1 == $stage) then
		set entry = "accept"
		echo "# Stage 1 : WRITE /ACCEPT when the peer connects and closes the connection without passing a socket"
		echo '# Command : $gtm_dist/mumps -run accept^ydb1450'
	else
		set entry = "pass"
		echo "# Stage 2 : WRITE /PASS when the peer has closed the connection"
		echo '# Command : $gtm_dist/mumps -run pass^ydb1450'
	endif
	echo '# Before the fix : $ZSTATUS had no message text, and the text went to stderr'
	echo '# With the fix   : expect the text of the error and of the system error in $ZSTATUS, and nothing on stderr'
	($gtm_dist/mumps -run $entry^ydb1450 > $entry.out) >& $entry.err
	cat $entry.out
	if (-z $entry.err) then
		echo "PASS : nothing was written to stderr"
	else
		echo "FAIL : stderr has the following, see $entry.err"
		cat $entry.err
	endif
	echo
end
