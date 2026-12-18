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
echo "#----------------------------------------------------------------------------------------------#"
echo "# [YDB#1101] TROLLBACK or process exit after a LOCK in a transaction that got a TRESTNOT error #"
echo "#----------------------------------------------------------------------------------------------#"
echo
echo '# A TRESTNOT error leaves a transaction that is not restartable in the final retry with $TRESTART at 0,'
echo "# so a LOCK in the transaction does not leave the final retry. Rolling the transaction back released crit"
echo "# while still in the final retry, and a Debug build failed an assert in insert_region.c."
echo

$gtm_tst/com/dbcreate.csh mumps 1

foreach stage (trb exit)
	if ("trb" == $stage) then
		echo '# Stage 1 : TROLLBACK of a LOCK after the TRESTNOT error'
		echo '# Command : $ydb_dist/yottadb -run trb^ydb1101trb, where'
		sed -n '/^trb\t/,/^\t;$/p' $gtm_tst/$tst/inref/ydb1101trb.m | sed 's/^/#   /'
	else
		echo '# Stage 2 : process exit after a LOCK after the TRESTNOT error'
		echo '# Command : $ydb_dist/yottadb -run exit^ydb1101trb, where'
		sed -n '/^exit\t/,/^\thalt/p' $gtm_tst/$tst/inref/ydb1101trb.m | sed 's/^/#   /'
	endif
	echo '#   and trestnot^ydb1101trb is'
	sed -n '/^trestnot\t/,/^\tquit/p' $gtm_tst/$tst/inref/ydb1101trb.m | sed 's/^/#   /'
	if ("trb" == $stage) then
		echo '# Before the fix : since the V7.1-004 merge, a Debug build failed an assert in insert_region.c at the'
		echo '#                  TROLLBACK, so the $TLEVEL line is missing and yottadb exited with a non-zero status. A'
		echo '#                  Release build, and builds from before that merge (e.g. r2.06), gave the result below.'
	else
		echo '# Before the fix : since the V7.1-004 merge, a Debug build failed the same assert at the process exit, so'
		echo '#                  yottadb exited with a non-zero status. A Release build, and builds from before that merge'
		echo '#                  (e.g. r2.06), gave the result below.'
	endif
	echo '# With the fix   : expect the result below'
	$ydb_dist/yottadb -run $stage^ydb1101trb >&! $stage.out
	set stat = $status
	cat $stage.out
	if (0 == $stat) then
		echo "PASS : yottadb exited with status 0"
	else
		echo "FAIL : yottadb exited with status $stat"
	endif
	echo '# Command : $ydb_dist/yottadb -run other^ydb1101trb'
	$ydb_dist/yottadb -run other^ydb1101trb
	echo '# Command : $MUPIP trigger -select '"$stage"'.trg'
	$MUPIP trigger -select $stage.trg >&! $stage.trgsel.out
	$grep -qs 'a4' $stage.trg
	if (0 != $status) then
		echo "PASS : no trigger named a4 was committed"
	else
		echo "FAIL : a trigger named a4 was committed, see $stage.trg"
	endif
	echo
end

$gtm_tst/com/dbcheck.csh
