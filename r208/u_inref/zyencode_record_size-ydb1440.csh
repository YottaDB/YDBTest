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
echo "#---------------------------------------------------------------------------------------------------#"
echo '# [YDB#1440] ZYENCODE to a global variable whose region has a maximum record size that is too small #'
echo "#---------------------------------------------------------------------------------------------------#"
echo
echo '# ZYENCODE to a global variable stores the JSON string in chunk nodes, one per maximum record size of'
echo '# the region, with the chunk number as an added subscript, and the number of chunks in the destination'
echo '# node. Each stage runs stage<N>^ydb1440 in a new process on a separate database, created with the'
echo '# maximum record size of the stage, which checks the error that ZYENCODE issues (if any) and what'
echo '# ZYENCODE stored, and then checks the database with MUPIP INTEG (dbcheck.csh).'
echo
foreach stage (1 2 3 4 5 6)
	switch ($stage)
	case 1:
		echo '# Stage 1 : ZYENCODE ^gvn=lvn, with a maximum record size of 0, which has room for no chunk'
		set recsize = 0
		set before = ('the process was killed by SIGINTDIV (an integer division by zero)')
		set expect = 'REC2BIG for a record of 1 byte (maximum 0) at ^y, nothing stored, no INTEG error'
		breaksw
	case 2:
		echo '# Stage 2 : ZYENCODE ^gvn=^gvn, with a maximum record size of 0'
		set recsize = 0
		set before = ('the process was killed by SIGINTDIV (an integer division by zero)')
		set expect = 'REC2BIG for a record of 1 byte (maximum 0) at ^y, nothing stored, no INTEG error'
		breaksw
	case 3:
		echo '# Stage 3 : ZYENCODE ^gvn=lvn, with a maximum record size of 1 and a JSON string of 16 bytes, so 16'
		echo '# chunks, as the number 16 needs 2 bytes'
		set recsize = 1
		set before = ('ZYENCODE stored the 16 chunks and then issued REC2BIG for the number of chunks,' \
			'leaving the chunks in ^y(1) to ^y(16) without the number of chunks in ^y')
		set expect = 'REC2BIG for a record of 2 bytes (maximum 1) at ^y, nothing stored, no INTEG error'
		breaksw
	case 4:
		echo '# Stage 4 : ZYENCODE ^gvn=^gvn, with a maximum record size of 1 and a JSON string of 16 bytes'
		set recsize = 1
		set before = ('ZYENCODE stored the 16 chunks and then issued REC2BIG for the number of chunks,' \
			'leaving the chunks in ^y(1) to ^y(16) without the number of chunks in ^y')
		set expect = 'REC2BIG for a record of 2 bytes (maximum 1) at ^y, nothing stored, no INTEG error'
		breaksw
	case 5:
		echo '# Stage 5 : ZYENCODE ^gvn=lvn, with a maximum record size of 2 and a JSON string of 198 bytes, so'
		echo '# 99 chunks, as the number 99 fits in 2 bytes'
		set recsize = 2
		set before = ('the same result (this stage is a control)')
		set expect = 'no error, ^y is 99, ZYDECODE of ^y gives back the source, no INTEG error'
		breaksw
	case 6:
		echo '# Stage 6 : ZYENCODE ^gvn=lvn, with a maximum record size of 2 and a JSON string of 199 bytes, so'
		echo '# 100 chunks, as the number 100 needs 3 bytes'
		set recsize = 2
		set before = ('ZYENCODE stored the 100 chunks and then issued REC2BIG for the number of chunks,' \
			'leaving the chunks in ^y(1) to ^y(100) without the number of chunks in ^y')
		set expect = 'REC2BIG for a record of 3 bytes (maximum 2) at ^y, nothing stored, no INTEG error'
		breaksw
	endsw
	echo '# Command : $gtm_tst/com/dbcreate.csh mumps 1 -record_size='"$recsize"
	echo '# Command : $gtm_dist/mumps -run '"stage$stage^ydb1440"
	set label = "# Before the fix :"
	foreach line ($before:q)
		echo "$label $line"
		set label = "#                 "
	end
	echo "# With the fix   : expect $expect"
	mkdir stage$stage
	cd stage$stage
	$gtm_tst/com/dbcreate.csh mumps 1 -record_size=$recsize >& dbcreate.out
	if ($status) then
		echo "FAIL : dbcreate.csh failed - see stage$stage/dbcreate.out"
	endif
	$gtm_dist/mumps -run stage$stage^ydb1440 >& stage$stage.out
	if (`$grep -c -- "-F-" stage$stage.out`) then
		echo "FAIL : stage$stage.out has a fatal error"
	endif
	$grep -E "^(PASS|FAIL) " stage$stage.out
	$gtm_tst/com/dbcheck.csh >& dbcheck.out
	if ($status) then
		echo "FAIL : dbcheck.csh failed (database integrity errors) - see stage$stage/dbcheck.out"
	else
		echo "PASS : dbcheck.csh found no database integrity errors"
	endif
	cd ..
	echo
end
