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
echo '# [YDB#1416] No DBNONUMSUBS integrity error from a process that accessed a global before another     #'
echo '# process changed its collation with $$set^%GBLDEF()                                                 #'
echo "#----------------------------------------------------------------------------------------------------#"
echo
echo '# A process keeps the collation of a global that the process read when the process first found the root block'
echo '# of the global. $$set^%GBLDEF() changes the collation but not the root block, so another process that had'
echo '# accessed the global went on using the old collation. After $$set^%GBLDEF("^X",1,0) (numeric subscripts'
echo '# collate as strings), that process stored ^X("%G",1) with the subscript 1 in numeric form, and MUPIP INTEG'
echo '# reported DBNONUMSUBS. Now the other process reads the collation again before the process next commits, and an'
echo '# operation whose key the process built with the old collation gets a COLLCHANGED error and can be repeated.'
echo '# In each stage below, a second process sets and kills ^X (so the process has the collation of ^X), the first'
echo '# process runs $$set^%GBLDEF("^X",1,0), and then the second process uses ^X, either directly or after accessing'
echo '# another global. The second process waits for the first process through files, not globals, so that the use'
echo '# of ^X is the first database access of the second process after the change.'
echo '# Stage act runs $$set^%GBLDEF("^X",0,1) instead (see that stage).'
echo

# %GBLDEF does not work with a global that spans regions
setenv gtm_test_spanreg 0
echo "setenv gtm_test_spanreg 0"	>> settings.csh

$gtm_tst/com/dbcreate.csh mumps >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif

foreach stage (set get tp other)
	echo "# Stage $stage : Run [mumps -run stage^ydb1416 $stage]"
	switch ($stage)
	case "set":
	case "get":
		echo '# Before the fix : Try 1 : no error, and the second process stored the subscripts of ^X in numeric form,'
		echo '#                  so both ^X checks below failed, and MUPIP INTEG reported DBNONUMSUBS'
		echo '# With the fix   : expect COLLCHANGED on the first try and no error on the second try'
		breaksw
	case "tp":
		echo '# Before the fix : Try 1 : no error, but the second process stored the subscripts of ^X in numeric form,'
		echo '#                  so both ^X checks below failed, and MUPIP INTEG reported DBNONUMSUBS'
		echo '# With the fix   : expect no error, as the TP transaction restarts and builds the key with the new collation'
		breaksw
	case "other":
		echo '# Before the fix : Try 1 : no error, but the second process stored the subscripts of ^X in numeric form,'
		echo '#                  so both ^X checks below failed, and MUPIP INTEG reported DBNONUMSUBS'
		echo '# With the fix   : expect no error, as the restart of the SET of ^Y makes the process read the collation of'
		echo '#                  ^X again before building the key'
		breaksw
	endsw
	$gtm_dist/mumps -run stage^ydb1416 $stage
	echo "# Stage $stage : Run [mupip integ -region DEFAULT]. Expect no integrity errors."
	$MUPIP integ -region DEFAULT >& integ_${stage}.out
	$grep -E -- 'No errors|-[EWF]-' integ_${stage}.out
	echo
end

# Stage act needs an alternative collation sequence. Collation sequence 1 is a reverse collation ("b" before "a").
echo '# Stage act : The same as stage set, but $$set^%GBLDEF("^X",0,1) gives ^X the alternative collation sequence 1'
echo '# (a reverse collation, where "b" collates before "a"), which changes act and not nct.'
source $gtm_tst/com/cre_coll_sl_reverse.csh 1 >& cre_coll_sl_reverse.out
echo "# Stage act : Run [mumps -run stage^ydb1416 act]"
echo '# Before the fix : Try 1 : no error, and the second process stored ^X("%G","a") and ^X("%G","b") with the'
echo '#                  default collation, so both ^X checks below failed. MUPIP INTEG still reported no errors.'
echo '# With the fix   : expect COLLCHANGED on the first try and no error on the second try'
$gtm_dist/mumps -run stage^ydb1416 act
echo "# Stage act : Run [mupip integ -region DEFAULT]. Expect no integrity errors."
$MUPIP integ -region DEFAULT >& integ_act.out
$grep -E -- 'No errors|-[EWF]-' integ_act.out
echo

# Stage newgvt needs gdb to make the root search fail, and gdb needs a Debug build to find the variables used below.
# gdb makes gvcst_search() fail with a "return" command, which leaves the stack frame of gvcst_search() poisoned for
# ASAN, so a later write to that part of the stack is reported as a stack-buffer-underflow. So skip the stage with ASAN.
if (("dbg" == "$tst_image") && ! $gtm_test_libyottadb_asan_enabled) then
	echo '# Stage newgvt : The second process has the database open but has not accessed ^X before the change. gdb makes'
	echo '# the search of the directory tree fail 3 times in the first root search of ^X in that process, so that the'
	echo '# process redoes the root search (gvcst_redo_root_search) in the final retry for a gv_target that has no'
	echo '# collation yet. The process built no key with an old collation, so expect no COLLCHANGED error.'
	cat > gdb_newgvt.cmd << CAT_EOF
set breakpoint pending on
set confirm off
set pagination off
set \$n = 0
break gvcst_search if ('X' == gv_altkey->base[0]) && (0 == gv_altkey->base[1]) && (gv_target == cs_addrs->dir_tree) && (\$n < 3)
commands
set \$n = \$n + 1
printf "GDB-I-FORCED : failure %d of gvcst_search\n", \$n
return (enum cdb_sc)cdb_sc_blkmod
continue
end
break gvcst_redo_root_search
commands
printf "GDB-I-REDO : gvcst_redo_root_search invoked\n"
continue
end
run -run secondgdb^ydb1416
CAT_EOF
	cat > gdb_newgvt.csh << CAT_EOF
#!/usr/local/bin/tcsh -f
(gdb -nx -batch -x gdb_newgvt.cmd \$gtm_dist/mumps >& gdb_newgvt.outx < /dev/null &)
CAT_EOF
	chmod +x gdb_newgvt.csh
	echo "# Stage newgvt : Run [mumps -run stage^ydb1416 newgvt]"
	echo '# Before the fix : Try 1 : no error, but gvcst_redo_root_search was not invoked (0 instead of 1 below), as'
	echo '#                  $$set^%GBLDEF() did not change the root_search_cycle'
	echo '# With the fix   : expect no error, as the key has no subscripts when the root search is redone'
	$gtm_dist/mumps -run stage^ydb1416 newgvt
	echo "# Stage newgvt : Expect gdb to have made gvcst_search fail 3 times and gvcst_redo_root_search to have run once"
	$grep -ac 'GDB-I-FORCED' gdb_newgvt.outx
	$grep -ac 'GDB-I-REDO' gdb_newgvt.outx
	echo "# Stage newgvt : Run [mupip integ -region DEFAULT]. Expect no integrity errors."
	$MUPIP integ -region DEFAULT >& integ_newgvt.out
	$grep -E -- 'No errors|-[EWF]-' integ_newgvt.out
	echo
endif

$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
