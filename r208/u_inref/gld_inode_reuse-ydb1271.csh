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
echo "#-----------------------------------------------------------------------------------------------------#"
echo '# [YDB#1271] SET $ZGBLDIR loads a new global directory that has the inode of a global directory that  #'
echo '# the process loaded before, once the path of that global directory no longer names that file         #'
echo "#-----------------------------------------------------------------------------------------------------#"
echo
echo '# A process keeps every global directory that the process loads, and before loading a global directory'
echo '# file, looks for one that the process loaded from a file with the same device and inode. Without the'
echo '# fix, a match on the device and inode alone was enough, so when the file that the process loaded a'
echo '# global directory from was deleted or renamed, a new global directory file that had the same inode'
echo '# got the global directory that the process loaded before. With the fix, the process also checks that'
echo '# the path that the process loaded the global directory from still names a file with that inode.'
echo '# a.gld names the database a.dat and b.gld the database b.dat. Each stage runs in a new process.'
echo

cp $gtm_tst/$tst/inref/ydb1271.m .
# The databases are created with MUPIP CREATE (not dbcreate.csh), so without -qdbrundown. A random
# gtm_db_counter_sem_incr then makes the second process that opens a database overflow the semaphore counter.
unsetenv gtm_db_counter_sem_incr
# Both gtmgbldir and ydb_gbldir are set, as the test framework sets ydb_gbldir, which takes precedence, and GT.M uses
# only gtmgbldir
foreach name (a b)
	echo "change -segment DEFAULT -file=$PWD/$name.dat" > $name.gde
	(setenv gtmgbldir $PWD/$name.gld; setenv ydb_gbldir $PWD/$name.gld; $gtm_exe/mumps -run GDE < $name.gde >& $name.gde.out; \
		$gtm_exe/mupip create >& $name.create.out)
	if ($status) then
		echo "# Creating $name.gld or $name.dat failed. Output follows."
		cat $name.gde.out $name.create.out
	endif
end
cp a.gld s1.gld
foreach name (c2 c3 c4)
	cp a.gld $name.gld
end
ln c2.gld c2link.gld
ln -s c3.gld c3link.gld
foreach name (c5 c6 c7 c8)
	cp a.gld $name.gld
end
ln c5.gld c5link.gld
ln c6.gld c6link.gld
ln -s c7.gld c7link.gld
ln -s c8.gld c8link.gld

echo '# Stage 1 : SET $ZGBLDIR to s1.gld, a copy of a.gld. Then copy b.gld over s1.gld, which keeps the inode of'
echo '#           s1.gld, and rename s1.gld to s1new.gld, so the path s1.gld no longer exists. Then SET $ZGBLDIR'
echo '#           to s1new.gld and SET ^x=1. Expect the process to load s1new.gld and so use b.dat.'
echo '# Before the fix : the process used the global directory that the process loaded from s1.gld, so'
echo '#                  $VIEW("GVFILE","DEFAULT") was a.dat after SET $ZGBLDIR to s1new.gld, ^x went to a.dat,'
echo '#                  and the new process saw $DATA(^x) 0. Those two lines below were FAIL lines.'
echo '$gtm_exe/mumps -run stage1^ydb1271'
$gtm_exe/mumps -run stage1^ydb1271
echo

foreach stage (2 3 4)
	switch ($stage)
	case 2:
		set name = c2
		set path2 = c2link.gld
		echo '# Stage 2 : SET $ZGBLDIR to c2.gld, a copy of a.gld. Then copy b.gld over c2.gld, which keeps the inode'
		echo '#           of c2.gld, and SET $ZGBLDIR to c2link.gld, a hard link to c2.gld made before the stage.'
		breaksw
	case 3:
		set name = c3
		set path2 = c3link.gld
		echo '# Stage 3 : SET $ZGBLDIR to c3.gld, a copy of a.gld. Then copy b.gld over c3.gld, which keeps the inode'
		echo '#           of c3.gld, and SET $ZGBLDIR to c3link.gld, a symbolic link to c3.gld.'
		breaksw
	case 4:
		set name = c4
		set path2 = ./c4.gld
		echo '# Stage 4 : SET $ZGBLDIR to <dir>/c4.gld, a copy of a.gld. Then copy b.gld over c4.gld, which keeps the'
		echo '#           inode of c4.gld, and SET $ZGBLDIR to <dir>/./c4.gld, another spelling of the same path.'
		breaksw
	endsw
	echo "#           As $name.gld still exists with the same inode, expect the process to keep using the global"
	echo '#           directory that the process loaded from that file, and so a.dat.'
	echo '# Before the fix : this stage passed, with the output below.'
	echo '$gtm_exe/mumps -run stage2^ydb1271 '"$name $path2"
	$gtm_exe/mumps -run stage2^ydb1271 $name $path2
	echo
end

foreach stage (5 6 7 8)
	switch ($stage)
	case 5:
		set args = "c5 c5link.gld hard link"
		echo '# Stage 5 : SET $ZGBLDIR to c5.gld, a copy of a.gld, and then to c5link.gld, a hard link to c5.gld. Remove'
		echo '#           c5link.gld, copy b.gld over c5.gld, which keeps the inode, and SET $ZGBLDIR to <dir>/./c5.gld.'
		echo '#           The path c5link.gld, the later of the two, no longer exists, but c5.gld still names the file, so'
		echo '#           expect the process to keep using the global directory that the process loaded, and so a.dat.'
		breaksw
	case 6:
		set args = "c6 c6link.gld hard orig"
		echo '# Stage 6 : SET $ZGBLDIR to c6.gld, a copy of a.gld, and then to c6link.gld, a hard link to c6.gld. Remove'
		echo '#           c6.gld, copy b.gld over c6link.gld, which keeps the inode, and SET $ZGBLDIR to'
		echo '#           <dir>/./c6link.gld. c6link.gld still names the file, so expect the process to keep using the'
		echo '#           global directory that the process loaded, and so a.dat.'
		breaksw
	case 7:
		set args = "c7 c7link.gld soft link"
		echo '# Stage 7 : SET $ZGBLDIR to c7.gld, a copy of a.gld, and then to c7link.gld, a symbolic link to c7.gld.'
		echo '#           Remove c7link.gld, copy b.gld over c7.gld, which keeps the inode, and SET $ZGBLDIR to'
		echo '#           <dir>/./c7.gld. The path c7link.gld, the later of the two, no longer exists, but c7.gld still'
		echo '#           names the file, so expect the process to keep using the global directory that the process'
		echo '#           loaded, and so a.dat.'
		breaksw
	case 8:
		set args = "c8 c8link.gld soft orig"
		echo '# Stage 8 : SET $ZGBLDIR to c8.gld, a copy of a.gld, and then to c8link.gld, a symbolic link to c8.gld.'
		echo '#           Copy b.gld over c8.gld, which keeps the inode, and rename c8.gld to c8new.gld, so c8.gld no'
		echo '#           longer exists and c8link.gld names no file. Then SET $ZGBLDIR to c8new.gld. No path that the'
		echo '#           process loaded the global directory from names the file, so expect the process to load'
		echo '#           c8new.gld and so use b.dat.'
		breaksw
	endsw
	if (8 == $stage) then
		echo '# Before the fix : the process used the global directory that the process loaded from c8.gld, so'
		echo '#                  $VIEW("GVFILE","DEFAULT") was a.dat after SET $ZGBLDIR to c8new.gld. The last line'
		echo '#                  below was a FAIL line.'
	else
		echo '# Before the fix : this stage passed, with the output below.'
	endif
	echo '$gtm_exe/mumps -run stage5^ydb1271 '"$args"
	$gtm_exe/mumps -run stage5^ydb1271 $args
	echo
end

echo '# Check the integrity of a.dat and b.dat'
foreach name (a b)
	(setenv gtmgbldir $PWD/$name.gld; setenv ydb_gbldir $PWD/$name.gld; $gtm_exe/mupip integ -region DEFAULT >& $name.integ.out)
	if ($status) then
		echo "FAIL : MUPIP INTEG of $name.dat failed. Output follows."
		cat $name.integ.out
	else
		echo "PASS : MUPIP INTEG of $name.dat"
	endif
end
