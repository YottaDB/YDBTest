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
cat << CAT_EOF | sed 's/^/# /;'
********************************************************************************************
GTM-10586 - Test the following release note
********************************************************************************************

Release note (from http://tinco.pair.com/bhaskar/gtm/doc/articles/GTM_V7.1-004_Release_Notes.html#GTM-DE1959410586)

Eliminate a rare issue with asynchronous events; previously such an event at in a window that widened in V7.1-003, could cause a process termination with a SIG6. (GTM-10586)

CAT_EOF
echo

echo '# When the error handling of a CTRAP (or of a <CTRL-C>) was done with the event, that handling reset the variable that names'
echo '# the event that is waiting to be recognized. If another asynchronous event (for example a MUPIP INTRPT) had arrived by'
echo '# then, that reset took the other event out of that variable while the rest of the state of the other event stayed.'
echo '# V7.1-004 removed that reset.'
echo '# This subtest starts a process on a terminal that has <CTRL-C> as a CTRAP character, a $ETRAP that counts each CTRAP'
echo '# error and goes on, and a $ZINTERRUPT that counts each interrupt. The process runs a FOR loop for 10 seconds while'
echo '# an expect script types <CTRL-C> at the terminal about every millisecond and a second process sends SIGUSR1 (what'
echo '# MUPIP INTRPT sends) to the process in a loop. The subtest checks that the process runs for the 10 seconds, that'
echo '# more than one CTRAP and more than one interrupt were handled, and that no fatal error file or core file is left.'
echo

echo '# Run [expect ctrap_intrpt_flood-gtm10586.exp]'
# Use .outx (not .out) file names below so the test framework error scan does not pick over raw expect output
(expect -d $gtm_tst/$tst/u_inref/ctrap_intrpt_flood-gtm10586.exp > ctrap.exp.outx) >& ctrap.exp.dbg
echo '# Expect no TEST-E-FAIL and no fatal error in the expect output'
$grep -aE 'TEST-E-FAIL|-F-' ctrap.exp.outx | sort -u
echo '# Show result.txt, which the process writes at the end'
cat result.txt
echo '# Check that there is no fatal error file and no core file'
set nonomatch
set files = (YDB_FATAL_ERROR* GTM_FATAL_ERROR* core*)
unset nonomatch
if ("$files" == "YDB_FATAL_ERROR* GTM_FATAL_ERROR* core*") then
	echo "PASS"
else
	echo "FAIL : found $files"
endif
