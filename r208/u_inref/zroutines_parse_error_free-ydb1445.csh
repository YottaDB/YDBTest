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
echo "#-------------------------------------------------------------------------------------------------#"
echo '# [YDB#1445] An error while parsing $ZROUTINES frees the copy of the string that was being parsed #'
echo "#-------------------------------------------------------------------------------------------------#"
echo
echo '# Each stage runs in a new process whose ydb_routines (or the value set for $ZROUTINES) names a'
echo '# directory that does not exist, so that each load of $ZROUTINES fails with ZROSYNTAX. The error goes'
echo '# to a condition handler other than mdb_condition_handler(). Each stage checks that the next load of'
echo '# $ZROUTINES works (a Debug build failed an assert in zro_load.c there), and that $ZUSEDSTOR grows by'
echo '# less than 1 byte per call over 10000 more failed calls (a Release build leaked memory at each call).'
echo '# ydb_routines and ydb_ci are used, not gtmroutines and GTMCI, as the test framework sets ydb_routines,'
echo '# which takes precedence, and stages 3 and 4 use the SimpleAPI and call-ins of YottaDB.'
echo
# $ZUSEDSTOR counts only the memory of the YottaDB memory manager, so gtmdbglvl must not select the system malloc()
source $gtm_tst/com/set_gtmdbglvl_to_use_yottadb_malloc_free.csh
cat > stage1.in << 'CAT_EOF'
set x1=$text(+1^foo),x2=$text(+1^foo)
write $select((""=x1)&(""=x2):"PASS",1:"FAIL")," : $TEXT(+1^foo) returned an empty string twice",!
set before=$zusedstor for i=1:1:10000 set x=$text(+1^foo)
set growth=$zusedstor-before,msg=$select(10000>growth:"PASS : $ZUSEDSTOR grew by less than 10000",1:"FAIL : $ZUSEDSTOR grew by "_growth)
write msg," bytes over 10000 more calls of $TEXT(+1^foo)",!
'CAT_EOF'
cat > stage2.in << 'CAT_EOF'
set x1=$zjobexam(),x2=$zjobexam()
write $select((""'=x1)&(""'=x2)&(x1'=x2):"PASS",1:"FAIL")," : $ZJOBEXAM() returned the names of two dump files",!
'CAT_EOF'
set file = ydb1445_sapi
$gt_cc_compiler $gtt_cc_shl_options -I$ydb_dist $gtm_tst/$tst/inref/$file.c >& $file.cc.out
$gt_ld_linker $gt_ld_option_output $file $gt_ld_options_common $file.o $gt_ld_sysrtns $ci_ldpath$ydb_dist -L$ydb_dist $tst_ld_yottadb $gt_ld_syslibs >& $file.map
set file = ydb1445_ci
$gt_cc_compiler $gtt_cc_shl_options -I$ydb_dist $gtm_tst/$tst/inref/$file.c >& $file.cc.out
$gt_ld_linker $gt_ld_option_output $file $gt_ld_options_common $file.o $gt_ld_sysrtns $ci_ldpath$ydb_dist -L$ydb_dist $tst_ld_yottadb $gt_ld_syslibs >& $file.map
# The call-in table names a routine that ydb_ci() never reaches, as loading $ZROUTINES fails first
echo "ydb1445ci: void ci^ydb1445()" > ydb1445.tab
foreach stage (1 2 3 4)
	switch ($stage)
	case 1:
		echo '# Stage 1 : $TEXT() of a routine that is not linked, which loads $ZROUTINES from ydb_routines, and'
		echo '# fntext_ch() takes the error, so $TEXT() returns an empty string'
		echo '# Command : env ydb_routines=/nonexistent $gtm_dist/mumps -direct < stage1.in, which has:'
		set cmd = (env ydb_routines=/nonexistent $gtm_dist/mumps -direct)
		set before = ('a Debug build failed an assert in zro_load.c at the second $TEXT(); a Release build' \
			'returned an empty string twice, and leaked the copy of the string at each call')
		set expect = 'an empty string twice, and $ZUSEDSTOR to grow by less than 10000 bytes'
		breaksw
	case 2:
		echo '# Stage 2 : $ZJOBEXAM(), which loads $ZROUTINES from ydb_routines to show it, and jobexam_dump_ch()'
		echo '# takes the error, so $ZJOBEXAM() logs JOBEXAMFAIL in the system log and writes what it can'
		echo '# Command : env ydb_routines=/nonexistent $gtm_dist/mumps -direct < stage2.in, which has:'
		set cmd = (env ydb_routines=/nonexistent $gtm_dist/mumps -direct)
		set before = ('a Debug build failed an assert in zro_load.c at the second $ZJOBEXAM(), which logged' \
			'it and created core files; a Release build returned the names of two dump files')
		set expect = 'the names of two dump files, and no core file'
		breaksw
	case 3:
		echo '# Stage 3 : ydb_set_s() of $ZROUTINES to /nonexistent twice, then to ".", and ydb_simpleapi_ch() takes'
		echo '# the error'
		echo '# Command : ./ydb1445_sapi'
		set cmd = (./ydb1445_sapi)
		set before = ('a Debug build failed an assert in zro_load.c at the second ydb_set_s(); a Release' \
			'build returned the expected codes, and leaked the copy of the string at each call')
		set expect = 'ZROSYNTAX twice, then YDB_OK, and $ZUSEDSTOR to grow by less than 10000 bytes'
		breaksw
	case 4:
		echo '# Stage 4 : ydb_ci(), which loads $ZROUTINES from ydb_routines to find the routine, and gtmci_ch()'
		echo '# takes the error'
		echo '# Command : env ydb_ci=ydb1445.tab ydb_routines=/nonexistent ./ydb1445_ci'
		set cmd = (env ydb_ci=ydb1445.tab ydb_routines=/nonexistent ./ydb1445_ci)
		set before = ('a Debug build failed an assert in zro_load.c at the second ydb_ci(); a Release build' \
			'returned ZROSYNTAX each time, and leaked the copy of the string at each call')
		set expect = 'ZROSYNTAX twice, and $ZUSEDSTOR to grow by less than 10000 bytes'
		breaksw
	endsw
	if (-e stage$stage.in) then
		sed 's/^/#   /' stage$stage.in
	endif
	set label = "# Before the fix :"
	foreach line ($before:q)
		echo "$label $line"
		set label = "#                 "
	end
	echo "# With the fix   : expect $expect"
	mkdir stage$stage
	cd stage$stage
	if (-e ../stage$stage.in) then
		$cmd < ../stage$stage.in >& stage$stage.out
	else
		ln -s ../ydb1445_sapi ../ydb1445_ci ../ydb1445.tab .
		$cmd >& stage$stage.out
	endif
	if (`$grep -c -- "-F-" stage$stage.out`) then
		echo "FAIL : stage$stage.out has a fatal error"
	endif
	$grep -E "^(PASS|FAIL) " stage$stage.out
	set cores = `ls | $grep "^core"`
	if ("" == "$cores") then
		echo "PASS : no core file"
	else
		echo "FAIL : core files $cores"
	endif
	cd ..
	echo
end
