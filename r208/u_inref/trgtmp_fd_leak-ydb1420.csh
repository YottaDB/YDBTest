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
echo '#--------------------------------------------------------------------------------------#'
echo '# [YDB#1420] No file descriptor leak when writing the source file of a trigger fails  #'
echo '#--------------------------------------------------------------------------------------#'
echo
echo '# YottaDB compiles a trigger by writing its code to a temporary file $ydb_tmp/trgtmpXXXXXX. If writing that'
echo '# file failed (for example with ENOSPC because the file system is full), the file was removed but its file'
echo '# descriptor was not closed, so every trigger compile leaked one file descriptor.'
echo '#'
echo '# This subtest LD_PRELOADs libydb1420_enospc, whose write() fails with ENOSPC for the trgtmp source files.'
echo

$gtm_tst/com/dbcreate.csh mumps 1 >&! dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
echo '# Use a $ydb_tmp of this subtest, to check that no trgtmp files are left in it'
mkdir ydbtmp
setenv ydb_tmp $PWD/ydbtmp
setenv gtm_tmp $ydb_tmp

echo '# Command : compile and link ydb1420_enospc.c into libydb1420_enospc'
$gt_cc_compiler $gtt_cc_shl_options $gtm_tst/$tst/inref/ydb1420_enospc.c -o ydb1420_enospc.o >&! enospc_cc.out
$gt_ld_shl_linker ${gt_ld_option_output}libydb1420_enospc${gt_ld_shl_suffix} $gt_ld_shl_options ydb1420_enospc.o $gt_ld_sysrtns -ldl >&! enospc_ld.out
if (-e libydb1420_enospc${gt_ld_shl_suffix}) then
	echo "PASS : libydb1420_enospc was built"
else
	echo "FAIL : libydb1420_enospc was not built - see enospc_cc.out and enospc_ld.out"
	cat enospc_cc.out enospc_ld.out
endif
echo

echo '# Command : $MUPIP trigger -triggerfile=c.trg, where c.trg has'
echo '+^c -commands=S -xecute="set ^d=$ztvalue+1"' >&! c.trg
sed 's/^/#   /' c.trg
$MUPIP trigger -triggerfile=c.trg -noprompt >&! trigger_load.out
$grep -q "Added SET trigger on ^c" trigger_load.out
if (0 == $status) then
	echo "PASS : the trigger was loaded"
else
	echo "FAIL : the trigger was not loaded. Output follows."
	cat trigger_load.out
endif
echo

set num = 0
foreach stage (fire load)
	@ num = $num + 1
	if ("fire" == $stage) then
		echo "# Stage $num : 50 SETs of ^c, each of which compiles the trigger on ^c"
	else
		echo "# Stage $num : 20 "'$ZTRIGGER() loads of a trigger on ^e, each of which compiles the trigger'
	endif
	echo '# Before the fix : one open file descriptor to a deleted trgtmp file for each compile (Debug and Release)'
	echo '# With the fix   : no open file descriptors to trgtmp files'
	echo '# Command : env LD_PRELOAD=$PWD/libydb1420_enospc'${gt_ld_shl_suffix}' $ydb_dist/yottadb -run '"$stage^ydb1420trg"
	env LD_PRELOAD=$PWD/libydb1420_enospc${gt_ld_shl_suffix} $ydb_dist/yottadb -run $stage^ydb1420trg >&! $stage.out < /dev/null
	set stat = $status
	if ("fire" == $stage) then
		set max = 50
	else
		set max = 20
	endif
	# Each failed compile also shows the SYSCALL error for write() with ENO28, so count those lines instead of showing them
	set nsys = `$grep -c "YDB-E-SYSCALL, Error received from system call write()" $stage.out`
	set neno = `$grep -c "SYSTEM-E-ENO28" $stage.out`
	# Each failed compile of a $ZTRIGGER() load also shows a line about the failed parse of the XECUTE string
	set nparse = `$grep -c "^Error : Parsing XECUTE string" $stage.out`
	$grep -v -e "YDB-E-SYSCALL, Error received from system call write()" -e "SYSTEM-E-ENO28" -e "^Error : Parsing XECUTE string" $stage.out
	if ("load" == $stage) then
		if ($max == $nparse) then
			echo "PASS : $max lines about the failed parse of the XECUTE string were shown"
		else
			echo "FAIL : expected $max lines about the failed parse of the XECUTE string, got $nparse - see $stage.outx"
		endif
	endif
	if (($max == $nsys) && ($max == $neno)) then
		echo "PASS : $max SYSCALL errors for write() with ENO28 were shown"
	else
		echo "FAIL : expected $max SYSCALL errors for write() with ENO28, got $nsys and $neno - see $stage.outx"
	endif
	# Move $stage.out to $stage.outx so the test framework does not report the expected errors
	$gtm_tst/com/check_error_exist.csh $stage.out "YDB-E-SYSCALL" "SYSTEM-E-ENO28" >&! $stage.check.logx
	if (0 == $stat) then
		echo "PASS : yottadb exited with status 0"
	else
		echo "FAIL : yottadb exited with status $stat"
	endif
	set nfiles = `ls ydbtmp | $grep -c trgtmp`
	if (0 == $nfiles) then
		echo 'PASS : no trgtmp files are left in $ydb_tmp'
	else
		echo 'FAIL : '"$nfiles"' trgtmp files are left in $ydb_tmp'
		ls -l ydbtmp
	endif
	echo
end

$gtm_tst/com/dbcheck.csh >&! dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
