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
echo "#----------------------------------------------------------------------------------------------------#"
echo '# [YDB#1475] A global reference compiled to reuse an earlier key uses the right node                 #'
echo "#----------------------------------------------------------------------------------------------------#"
echo
echo '# The naked reference optimization compiles a global reference whose name and leading subscripts match'
echo '# those of the previous reference in the routine so that it reuses the key of that reference. Each'
echo '# stage creates a database in its own directory and runs the cases of a group of ydb1475.m, each in a'
echo '# new process. A case prints a PASS or FAIL line for its $REFERENCE at the end, for a node that must'
echo '# exist and for a node that must not exist (the line under the group label in ydb1475.m gives the'
echo '# expected values). Each stage also runs MUPIP INTEG.'
echo

foreach stage (1 2 3 4 5 6 7)
	switch ($stage)
	case 1:
		set grp = tp
		echo '# Stage 1 : transaction restarts (group tp)'
		echo '#   tprst    : a local subscript changed inside a transaction that TRESTART restarts. "tstart ():serial"'
		echo '#              does not restore "a", so the reference after the restart must use the new value of "a"'
		echo '#   tprsta   : same as tprst with "tstart (a):serial", which restores "a"'
		echo '#   tprstlit : same as tprst with literal subscripts'
		echo '#   tcommit  : a reference after TCOMMIT'
		echo '#   tpnorst  : references to ^x inside and after a transaction that does not restart'
		echo '#   tprstcnf : same as tprst, with a restart because another process updates a node that the'
		echo '#              transaction read, instead of TRESTART'
		echo '#   tprstfrm : same as tprst, with the change of "a" and the TRESTART in a called label, which also'
		echo '#              sets ^z(1) before the TRESTART, as the DO turns the optimization off until the next global'
		echo '#              reference'
		echo '# Before the fix : tprst, tprstcnf and tprstfrm failed. A Debug build issued GVDBGNAKEDMISMATCH, and a'
		echo '#                  Release build stored ^x(1,2) instead of ^x(2,2). The other cases passed.'
		breaksw
	case 2:
		set grp = zy
		echo '# Stage 2 : ZYDECODE, ZYENCODE, ZSHOW and MERGE (group zy)'
		echo '#   zydec    : ZYDECODE into a local used as a subscript, between two references'
		echo '#   zyenc    : ZYENCODE into a local used as a subscript, between two references (the root of the'
		echo '#              destination holds the number of chunks, 1)'
		echo '#   zshowloc : ZSHOW into a local used as a subscript (ZSHOW does not change the value of the local)'
		echo '#   zyencgl, zydecgl, zyencgg, mergegg, mergelg : ZYENCODE, ZYDECODE and MERGE with a global that has'
		echo '#              descendants, followed by references to the same globals'
		echo '# Before the fix : zydec and zyenc failed. A Debug build issued GVDBGNAKEDMISMATCH, and a Release'
		echo '#                  build stored ^x(1,2) instead of ^x(5,2) (zydec) and ^x(7,2) instead of ^x(1,2)'
		echo '#                  (zyenc). The other cases passed.'
		breaksw
	case 3:
		set grp = view
		echo '# Stage 3 : $VIEW() and VIEW with a global name between two references to ^y (group view)'
		echo '#   ydirtree : $VIEW("YDIRTREE","x"), which sets $REFERENCE to ^x'
		echo '#   ydirtcmd : VIEW "YDIRTREE":"w", which sets $REFERENCE to ^w (the case writes back the directory'
		echo '#              tree record of ^w, which has no data, that $VIEW("YDIRTREE") read)'
		echo '#   region, ygvn2gds, noisocmd, noisofn : $VIEW("REGION"), $VIEW("YGVN2GDS"), VIEW "NOISOLATION" and'
		echo '#              $VIEW("NOISOLATION")'
		echo '# Before the fix : ydirtree and ydirtcmd failed. A Debug build issued GVDBGNAKEDUNSET and a Release build'
		echo '#                  issued GVNAKED, although the cases have no naked reference. The other cases passed.'
		breaksw
	case 4:
		set grp = intr
		echo '# Stage 4 : references after a $ZTIMEOUT handler and after an error handled by $ETRAP, where the'
		echo '#           handler references ^z (group intr)'
		echo '# Before the fix : the same result. The reuse of keys stayed off for the rest of the process after the'
		echo '#                  handler, which does not change the output.'
		breaksw
	case 5:
		set grp = expr
		echo '# Stage 5 : a command that references another global or calls an extrinsic between two references to'
		echo '#           ^x, such as $INCREMENT(), $ORDER() and $QUERY() with a global or an extrinsic in the second'
		echo '#           argument, SET $PIECE() of a global, postconditionals and Boolean expressions with extrinsics'
		echo '#           (group expr, 31 cases).'
		echo '#           ydb1475.m is compiled and the cases run with each of the 9 combinations of'
		echo '#           gtm_side_effects and gtm_boolean (0, 1 and 2). The compiler issues BOOLSIDEFFECT when'
		echo '#           gtm_boolean is 2 and SIDEEFFECTEVAL when gtm_side_effects is 2.'
		echo '# Before the fix : the same result'
		breaksw
	case 6:
		set grp = flow
		echo '# Stage 6 : control flow (group flow)'
		echo '#   go1 to go8 : a reference at a line entered by GOTO lab+1, GOTO lab+2, GOTO lab^routine, XECUTE'
		echo '#              "GOTO lab", GOTO lab:cond, GOTO @x, ZGOTO and GOTO lab+1^routine, after a skipped line'
		echo '#              that references the same global'
		echo '#   for1 to for5 : FOR loops whose control variable is a subscript'
		echo '# Before the fix : the same result'
		breaksw
	case 7:
		set grp = misc
		echo '# Stage 7 : numeric and string literal subscripts with the same text, and a SET that fires a trigger'
		echo '#           that references another global (group misc)'
		echo '# Before the fix : the same result'
		breaksw
	endsw
	mkdir stage$stage
	cd stage$stage
	$gtm_tst/com/dbcreate.csh mumps 1 >& dbcreate.out
	if ($status) then
		echo "FAIL : dbcreate.csh failed - see stage$stage/dbcreate.out"
	endif
	cp $gtm_tst/$tst/inref/ydb1475.m .
	if (5 != $stage) then
		echo "# Command : "'$gtm_dist/mumps -run run^ydb1475 '"$grp <case>, for each case of $grp"
		echo "# With the fix   : expect only PASS lines"
		$gtm_tst/$tst/inref/ydb1475_run.csh $grp stage$stage.out
	else
		foreach se (0 1 2)
			foreach bo (0 1 2)
				echo "# Command : gtm_side_effects=$se gtm_boolean=$bo "'$gtm_dist/mumps -nowarning ydb1475.m, then'
				echo "#           gtm_side_effects=$se gtm_boolean=$bo "'$gtm_dist/mumps -run run^ydb1475 '"$grp <case>, for each case"
				echo "# With the fix   : expect the compilation to succeed, and no FAIL line from the cases"
				set compout = compile_${se}_${bo}.out
				rm -f ydb1475.o
				env -u ydb_side_effects -u ydb_boolean gtm_side_effects=$se gtm_boolean=$bo $gtm_dist/mumps -nowarning ydb1475.m >& $compout
				if (-e ydb1475.o) then
					echo "PASS : ydb1475.o was created"
				else
					echo "FAIL : ydb1475.o was not created - see stage$stage/$compout"
				endif
				set warnings = ()
				if (2 == $bo) set warnings = ($warnings BOOLSIDEFFECT)
				if (2 == $se) set warnings = ($warnings SIDEEFFECTEVAL)
				if ($#warnings) then
					# The compiler issues each warning once for each of the 3 lines it applies to
					foreach warning ($warnings)
						set nwarn = `$grep -c "YDB-W-$warning" $compout`
						if (3 == $nwarn) then
							echo "PASS : the compilation issued $warning 3 times"
						else
							echo "FAIL : the compilation issued $warning $nwarn times instead of 3 - see stage$stage/$compout"
						endif
					end
					$gtm_tst/com/check_error_exist.csh $compout $warnings >& check_error_${se}_${bo}.logx
				endif
				env -u ydb_side_effects -u ydb_boolean gtm_side_effects=$se gtm_boolean=$bo \
					$gtm_tst/$tst/inref/ydb1475_run.csh $grp stage5_${se}_${bo}.out summary
			end
		end
	endif
	$gtm_dist/mupip integ -region "*" >& integ.out
	if (`$grep -c "No errors detected by integ" integ.out`) then
		echo "PASS : MUPIP INTEG reports no error"
	else
		echo "FAIL : MUPIP INTEG reports errors - see stage$stage/integ.out"
		mv integ.out integ.outx
	endif
	cd ..
	echo
end

echo '# Stage 8 : the naked reference optimization stays on where the key of the earlier reference is still right'
echo '#   The cases of stage 1 (group tp) and stage 3 (group view) run again. For each case, the stage checks that the'
echo '#   last global reference of the case (in tpnorst, the references to ^x inside and after the transaction)'
echo '#   compiles to OC_GVNAMENAKED in the "mumps -machine" listing of ydb1475.m. It then runs the case in gdb, which'
echo '#   writes the value of gv_namenaked_state at each call of op_gvnamenaked(). op_gvnamenaked() reuses the key of'
echo '#   the earlier reference only if the value is 0 (NAMENAKED_LEGAL), and builds the whole key if the value is 2'
echo '#   (NAMENAKED_UNKNOWNREFERENCE). Expected values, in the order of the calls :'
echo '#   tprst, tprsta, tprstlit, tprstcnf, tprstfrm : 0 in the first try of the transaction and 2 after the restart'
echo '#   tcommit, tpnorst : 0 (no restart, so the reference reuses the key)'
echo '#   ydirtree, ydirtcmd : 2 ($VIEW("YDIRTREE") and VIEW "YDIRTREE" change the key)'
echo '#   region, ygvn2gds, noisocmd, noisofn : 0 (the other $VIEW() and VIEW keywords keep the key)'
echo '# Before the fix : the same listing, and 0 at each call, so the transaction restart cases, ydirtree and'
echo '#                  ydirtcmd failed'
echo '# The stage compiles and runs with gtm_side_effects=0 and gtm_boolean=0, as the compiler does not do the'
echo '# optimization for other values of gtm_side_effects, which the test system picks at random. It also compiles'
echo '# without the qualifiers in gtmcompile, as -dynamic_literals lists all source lines before the code.'
# The leak check of an ASAN build does not work for a process that runs under gdb
if ($?ASAN_OPTIONS) then
	setenv ASAN_OPTIONS "${ASAN_OPTIONS}:detect_leaks=0"
else
	setenv ASAN_OPTIONS "detect_leaks=0"
endif
mkdir stage8
cd stage8
$gtm_tst/com/dbcreate.csh mumps 1 >& dbcreate.out
if ($status) then
	echo "FAIL : dbcreate.csh failed - see stage8/dbcreate.out"
endif
cp $gtm_tst/$tst/inref/ydb1475.m .
unsetenv ydb_side_effects ydb_boolean ydb_compile gtmcompile
setenv gtm_side_effects 0
setenv gtm_boolean 0
echo '# Command : $gtm_dist/mumps -machine -list=ydb1475.lis ydb1475.m'
$gtm_dist/mumps -machine -list=ydb1475.lis ydb1475.m >& compile.out
if (-e ydb1475.o) then
	echo "PASS : ydb1475.o was created"
else
	echo "FAIL : ydb1475.o was not created - see stage8/compile.out"
endif
echo '# Command : gdb -x ydb1475_state.gdb --args $gtm_dist/mumps -run run^ydb1475 <group> <case>, for each case'
echo "# With the fix   : expect only PASS lines"
# Each entry : group, case, number of OC_GVNAMENAKED opcodes in the case and the expected values of gv_namenaked_state
foreach entry (tp:tprst:1:0,2 tp:tprsta:1:0,2 tp:tprstlit:1:0,2 tp:tprstcnf:1:0,2 tp:tprstfrm:1:0,2 tp:tcommit:1:0	\
		tp:tpnorst:2:0,0 view:ydirtree:1:2 view:ydirtcmd:1:2 view:region:1:0 view:ygvn2gds:1:0 view:noisocmd:1:0	\
		view:noisofn:1:0)
	set fields = ($entry:as/:/ /)
	set grp = $fields[1]
	set case = $fields[2]
	set expnaked = $fields[3]
	set expstates = $fields[4]
	set naked = `awk -v c=$case -f $gtm_tst/$tst/inref/ydb1475lis.awk ydb1475.lis`
	if ("$expnaked" == "$naked") then
		echo "PASS : $case : $naked reference(s) compiled to OC_GVNAMENAKED"
	else
		echo "FAIL : $case : $naked reference(s) compiled to OC_GVNAMENAKED instead of $expnaked - see stage8/ydb1475.lis"
	endif
	gdb -nx -batch -x $gtm_tst/$tst/inref/ydb1475_state.gdb --args $gtm_dist/mumps -run run^ydb1475 $grp $case	\
		< /dev/null >&! gdb_$case.outx
	set states = `$grep '^NAMENAKED_STATE ' gdb_$case.outx | awk '{printf "%s%s", sep, $2; sep = ","}'`
	if ("$expstates" == "$states") then
		echo "PASS : $case : gv_namenaked_state values are $states"
	else
		echo "FAIL : $case : gv_namenaked_state values are [$states] instead of $expstates - see stage8/gdb_$case.outx"
	endif
end
$gtm_dist/mupip integ -region "*" >& integ.out
if (`$grep -c "No errors detected by integ" integ.out`) then
	echo "PASS : MUPIP INTEG reports no error"
else
	echo "FAIL : MUPIP INTEG reports errors - see stage8/integ.out"
	mv integ.out integ.outx
endif
cd ..
echo
echo "# Done"
