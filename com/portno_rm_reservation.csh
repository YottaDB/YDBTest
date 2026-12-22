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
# Usage: portno_rm_reservation.csh <portno> <test output directory name> <subtest name>
#
# Removes the port reservation file /tmp/test_<portno>.txt only if the first line of the file still names the given
# test output directory (gtm_tst_out, unique per test run) and subtest. com/portno_acquire.csh writes that line as
# "<pid> <test working directory> <subtest name>". Once a subtest is done with a port, another subtest can reserve the
# port again, and this keeps the release of the first subtest from removing the reservation of the second one.
# Prints a line saying whether the file was removed.

set portno = "$1"
set testout = "$2"
set subtest = "$3"
set reservation_file = /tmp/test_${portno}.txt
if (! -e $reservation_file) then
	echo "`date` # $reservation_file does not exist"
	exit 0
endif
if ("" == "$testout") then
	# Called outside a test run, so there is no owner to check
	rm -f $reservation_file
	echo "`date` # rm -f $reservation_file"
	exit 0
endif
set owner_line = "`head -n 1 $reservation_file`"	# BYPASSOK head
set owner = ($owner_line)
# tcsh substitutes all the variables of a line before it evaluates the line, so check the number of words in an outer if,
# else $owner[2] and $owner[3] give "Subscript out of range" when the first line has fewer than 3 words (for example
# when it is empty because another subtest has just created the file and not yet written it)
set is_owner = 0
if (3 <= $#owner) then
	if ((("$owner[2]" =~ "*/$testout/*") || ("$owner[2]" =~ "*/$testout")) && ("$owner[3]" == "$subtest")) set is_owner = 1
endif
if ($is_owner) then
	rm -f $reservation_file
	echo "`date` # rm -f $reservation_file"
else
	echo "`date` # $reservation_file not removed, as it is now reserved by : $owner_line"
endif
