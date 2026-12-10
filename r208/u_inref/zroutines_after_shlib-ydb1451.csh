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
echo "#--------------------------------------------------------------------------------------------------------#"
echo '# [YDB#1451] Auto-relink and MUPIP RUNDOWN -RELINKCTL work for object directories after a shared library #'
echo "#--------------------------------------------------------------------------------------------------------#"
echo
echo '# $ZROUTINES has an object directory d1, then a shared library, then an auto-relink-enabled object directory'
echo '# d2. Without the fix, the code that looks up the auto-relink history of a routine, and the code of MUPIP'
echo '# RUNDOWN -RELINKCTL without an argument, stop at the shared library and never see d2.'
echo '# Both gtmroutines and ydb_routines are set, as the test framework sets ydb_routines, which takes precedence,'
echo '# and GT.M uses only gtmroutines. The relinkctl files go to the subtest directory.'
echo
mkdir d1 d2
set zro = "$PWD/d1 $gtm_exe/libgtmutil.so $PWD/d2*"
setenv gtmroutines "$zro"
setenv ydb_routines "$zro"
setenv gtm_linktmpdir $PWD
setenv ydb_linktmpdir $PWD
cat > d2/x.m << 'CAT_EOF'
x()	quit 1
'CAT_EOF'
cat > d1/stage1.m << 'CAT_EOF'
stage1	; Call $$^x, compile a new version of x.m into d2 and ZRUPDATE it, then call $$^x again
	new first,second
	set first=$$^x
	zsystem "cd d2 && printf 'x()\tquit 2\n' > x.m && $gtm_dist/mumps x.m"
	zrupdate "d2/x.o"
	set second=$$^x
	write $select((1=first)&(2=second):"PASS",1:"FAIL")," : the second call of $$^x returned "_second_" after the ZRUPDATE (first call returned "_first_", expected 1 then 2)",!
	quit
'CAT_EOF'
cat > d1/stage2.m << 'CAT_EOF'
stage2	; Link x from d2, then kill this process so that the relinkctl file of d2 is not run down
	if $$^x
	if $zsigproc($job,9)
	quit
'CAT_EOF'
cd d2 ; $gtm_exe/mumps x.m ; cd ..

echo '# Stage 1 : a process calls $$^x, which comes from d2 and returns 1. Then a new version of x.m, which returns 2,'
echo '# is compiled into d2 and ZRUPDATEd. The next call of $$^x by the process must return 2.'
echo '$gtm_exe/mumps -run stage1'
$gtm_exe/mumps -run stage1

echo
echo '# Stage 2 : a process links x from d2 and is then killed, which leaves the relinkctl file of d2 in place.'
echo '# MUPIP RUNDOWN -RELINKCTL without an argument must then run down the relinkctl file of d2.'
$gtm_exe/mupip rundown -relinkctl >&! rundown_before.out
echo '$gtm_exe/mumps -run stage2'
($gtm_exe/mumps -run stage2 >&! stage2.out) >&! stage2_kill.outx
set nfiles = `ls -1 | $grep -c 'relinkctl-'`
if (1 == $nfiles) then
	echo "PASS : the killed process left 1 relinkctl file"
else
	echo "FAIL : expected the killed process to leave 1 relinkctl file, found $nfiles"
endif
echo '$gtm_exe/mupip rundown -relinkctl'
$gtm_exe/mupip rundown -relinkctl >&! rundown.out
cat rundown.out
set nfiles = `ls -1 | $grep -c 'relinkctl-'`
if (0 == $nfiles) then
	echo "PASS : MUPIP RUNDOWN -RELINKCTL removed the relinkctl file of d2"
else
	echo "FAIL : expected MUPIP RUNDOWN -RELINKCTL to remove the relinkctl file of d2, found $nfiles relinkctl file(s)"
endif
