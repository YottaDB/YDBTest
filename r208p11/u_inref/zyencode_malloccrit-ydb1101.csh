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
echo '#---------------------------------------------------------------------------#'
echo '# [YDB#1101] ZYENCODE or ZYDECODE whose target subscript crosses $ZMALLOCLIM #'
echo '#---------------------------------------------------------------------------#'
echo
echo '# ZYENCODE and ZYDECODE allocate memory for the subscripts of the target. If this allocation crosses $ZMALLOCLIM,'
echo '# the MALLOCCRIT warning is still pending when ydb_encode_s() or ydb_decode_s() handles it, and a Debug build'
echo '# failed an assert in outofband_action.c.'
echo

# The MALLOCCRIT warning comes from the YottaDB memory manager. With an ASAN build, the test system sets gtmdbglvl at
# random so that YottaDB uses the system malloc/free, which does not track $ZMALLOCLIM. Use the YottaDB memory manager.
source $gtm_tst/com/set_gtmdbglvl_to_use_yottadb_malloc_free.csh

set num = 0
foreach stage (enc dec)
	@ num = $num + 1
	if ("enc" == $stage) then
		set cmd = ZYENCODE
	else
		set cmd = ZYDECODE
	endif
	echo "# Stage $num : $cmd whose target subscript crosses "'$ZMALLOCLIM'
	echo '# Before the fix : a Debug build fails an assert in outofband_action.c, and'
	echo "#                  a Release build has MALLOCCRIT, but not ${cmd}INCOMPL, in "'$ZSTATUS'
	echo "# With the fix   : ${cmd}INCOMPL and MALLOCCRIT with the size and the address of the failed allocation"
	echo '# Command : $ydb_dist/yottadb -run '"$stage^ydb1101zy, where"
	sed -n "/^${stage}\t/,/^\tquit/p" $gtm_tst/$tst/inref/ydb1101zy.m | sed 's/^/#   /'
	echo '#   and fill^ydb1101zy is'
	sed -n '/^fill\t/,/^\tquit/p' $gtm_tst/$tst/inref/ydb1101zy.m | sed 's/^/#   /'
	$ydb_dist/yottadb -run $stage^ydb1101zy >&! $stage.out < /dev/null
	set stat = $status
	cat $stage.out
	if (0 == $stat) then
		echo "PASS : yottadb exited with status 0"
	else
		echo "FAIL : yottadb exited with status $stat"
	endif
	# Move $stage.out to $stage.outx so the test framework does not report the expected MALLOCCRIT warning
	$gtm_tst/com/check_error_exist.csh $stage.out MALLOCCRIT >&! $stage.check.logx
	echo
end
