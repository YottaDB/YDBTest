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

echo "#-----------------------------------------------------------------------------------------------------------------#"
echo '# [YDB#1483] Test a $ZTIMEOUT or MUPIP INTRPT during ZYENCODE or ZYDECODE acts after the command, which runs once #'
echo "#-----------------------------------------------------------------------------------------------------------------#"
echo
echo '# Stages 1 to 6 set a $ZTIMEOUT of 10 milliseconds and, on the same line, run a ZYENCODE or ZYDECODE of 50000'
echo '# nodes, which takes longer than that, so the time expires while the command runs. Stage 7 runs a ZYDECODE of'
echo '# enough nodes to take about half a second, during which a JOB process sends MUPIP INTRPT. Each stage checks that'
echo '# the command gets no error, that the vector or $ZINTERRUPT runs exactly once, after the command finishes, that'
echo '# the command does not run again after the vector or $ZINTERRUPT, which changes a node that a second run of the'
echo '# command would change too, and that the result is the same as the source tree (for a ZYENCODE, after a ZYDECODE'
echo '# of the result).'
echo

echo '# Create a database, set ^b(1) to ^b(50000), and store the JSON of ^b in ^e'
$gtm_tst/com/dbcreate.csh mumps 1 -record_size=2000 -block_size=4096 >&! dbcreate.out
$gtm_dist/mumps -run init^ydb1483ztim
echo

set stage = 0
foreach entry (encll encgl enclg decll decgl declg)
	@ stage++
	switch ($entry)
	case encll:
		set cmd = 'ZYENCODE x=b, with b a copy of ^b'
		breaksw
	case encgl:
		set cmd = 'ZYENCODE ^x=b, with b a copy of ^b'
		breaksw
	case enclg:
		set cmd = 'ZYENCODE x=^b'
		breaksw
	case decll:
		set cmd = 'ZYDECODE x=e, with e the JSON of ^b'
		breaksw
	case decgl:
		set cmd = 'ZYDECODE ^x=e, with e the JSON of ^b'
		breaksw
	case declg:
		set cmd = 'ZYDECODE x=^e'
		breaksw
	endsw
	echo "# Stage $stage : $cmd"
	echo '# Command : $gtm_dist/mumps -run '"$entry"'^ydb1483ztim'
	echo '# Before the fix : the first line was a FAIL line, as the command got a ZYENCODEINCOMPL or ZYDECODEINCOMPL error'
	echo '#                  with ZTIMEOUT, and the vector did not run'
	$gtm_dist/mumps -run ${entry}^ydb1483ztim
	echo
end

echo '# Stage 7 : ZYDECODE ^x=e of 100000 to 4000000 nodes, in up to 3 attempts, during which a JOB process sends MUPIP INTRPT'
echo '# Command : $gtm_dist/mumps -run intr^ydb1483ztim'
echo '# Before the fix : $ZINTERRUPT ran before the command finished, and the command ran again after $ZINTERRUPT, so the'
echo '#                  third and fourth lines were FAIL lines'
$gtm_dist/mumps -run intr^ydb1483ztim
echo

echo '# Check the database'
$gtm_tst/com/dbcheck.csh >&! dbcheck.out
if ($status) then
	echo "FAIL: dbcheck.csh found errors. See dbcheck.out"
else
	echo "PASS: dbcheck.csh found no errors"
endif
