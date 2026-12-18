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
# Check how often a message appears in a replication server log, and print PASS or FAIL.
#
# $1 - the log file
# $2 - the message to count (a grep pattern)
# $3 - "none" if the message must not appear, or "some" if it must appear at least once
# $4 - what the check confirms, for the PASS or FAIL line

set log = "$1"
set msg = "$2"
set expect = "$3"
set what = "$4"

if (! -e "$log") then
	echo "FAIL : $what (log file not found)"
	exit 1
endif
set cnt = `$grep -c -- "$msg" "$log"`
if ((("none" == "$expect") && (0 == $cnt)) || (("some" == "$expect") && (0 < $cnt))) then
	echo "PASS : $what"
else
	echo "FAIL : $what (found $cnt occurrence(s) of [$msg] in $log:t)"
endif
