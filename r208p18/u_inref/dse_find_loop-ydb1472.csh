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

echo "#---------------------------------------------------------------------------------------------------------------------#"
echo '# [YDB#1472] Test DSE FIND -BLOCK and RANGE -LOST work if an index block points to itself                             #'
echo '# Stages 1 to 5: DSE changes the level of the root block of ^a (block 4) from 1 to 2, and the block number in the     #'
echo '# only record of the block from 3 to 4, so block 4 points to itself. Each stage then runs a DSE command that searches #'
echo '# the tree of ^a.                                                                                                     #'
echo '# Stages 6 and 7: DSE repairs block 4, and changes the block number in the only record of the root block of the       #'
echo '# directory tree (block 1, of level 1) from 2 to 1, so block 1 points to itself. Each stage then runs a DSE command   #'
echo '# that searches the directory tree.                                                                                   #'
echo '# Stage 8: DSE repairs block 1, changes the level of the root block of ^c, which has 10 records, from 1 to 2, and the #'
echo '# block number in each record to the number of the root block, so all 10 records point to the block itself. The stage #'
echo '# then runs a DSE command that searches all records of all blocks.                                                    #'
echo "#---------------------------------------------------------------------------------------------------------------------#"
echo
# The stages need 8-byte block numbers, and ^a in one region
setenv gtm_test_use_V6_DBs 0
setenv gtm_test_spanreg 0
echo "# Create a database with 1024-byte blocks, set ^a(1), ^b(1) and ^c(1) to ^c(10), and make the root block of ^a"
echo "# point to itself. A node of ^c has a value of 900 bytes, so each node is in a data block of its own."
$gtm_tst/com/dbcreate.csh mumps 1 -block_size=1024 -record_size=1000
$gtm_dist/mumps -run %XCMD 'set ^a(1)=1,^b(1)=1 for i=1:1:10 set ^c(i)=$justify(i,900)'
cat > damage.dse << DSE_EOF
change -block=4 -level=2
overwrite -block=4 -offset=14 -data="\04"
dump -block=4
DSE_EOF
$gtm_dist/dse < damage.dse >& damage.out
if (! `$grep -a -c "Rec:1  Blk 4 .* Ptr 4 " damage.out`) then
	echo "TEST-E-FAIL, block 4 does not point to itself. See damage.out"
endif

# The number of the root block of ^b
$gtm_dist/mumps -run %XCMD 'set ^b(1)=2'
echo "find -key=^b(1)" > findb.dse
$gtm_dist/dse < findb.dse >& findb.out
set rootb = `$grep -a -A2 "Global tree path" findb.out | tail -1 | sed 's/^[ \t]*//;s/:.*//'`
# The numbers of the root block of ^c and of the data block of ^c(1), and the records of the root block. DSE DUMP of the
# root block looks up ^c in the directory tree, so it needs to run before stage 6 makes the directory tree loop.
echo "find -key=^c(1)" > findc.dse
$gtm_dist/dse < findc.dse >& findc.out
set rootc = `$grep -a -A2 "Global tree path" findc.out | tail -1 | sed 's/^[ \t]*//;s/:.*//'`
set datac = `$grep -a -A2 "Global tree path" findc.out | tail -1 | sed 's/^[ \t]*//;s/^[^,]*,[ \t]*//;s/:.*//'`
echo "dump -block=$rootc" > dumpc.dse
$gtm_dist/dse < dumpc.dse >& dumpc.out

foreach stage (1 2 3 4 5 6 7 8)
	if (6 == $stage) then
		echo
		echo "# Repair block 4, and make the root block of the directory tree (block 1) point to itself"
		cat > damage2.dse << DSE_EOF
change -block=4 -level=1
overwrite -block=4 -offset=14 -data="\03"
dump -block=4
overwrite -block=1 -offset=14 -data="\01"
dump -block=1
DSE_EOF
		$gtm_dist/dse < damage2.dse >& damage2.out
		if (! `$grep -a -c "Rec:1  Blk 4 .* Ptr 3 " damage2.out`) then
			echo "TEST-E-FAIL, block 4 does not point to block 3. See damage2.out"
		endif
		if (! `$grep -a -c "Rec:1  Blk 1 .* Ptr 1 " damage2.out`) then
			echo "TEST-E-FAIL, block 1 does not point to itself. See damage2.out"
		endif
	endif
	if (8 == $stage) then
		echo
		echo "# Repair block 1, and make the root block of ^c a level 2 block whose 10 records point to the block itself"
		cat > damage3.dse << DSE_EOF
overwrite -block=1 -offset=14 -data="\02"
change -block=$rootc -level=2
DSE_EOF
		$tst_awk -v blk=$rootc -f $gtm_tst/$tst/inref/ydb1472ptr.awk dumpc.out >> damage3.dse
		echo "dump -block=$rootc" >> damage3.dse
		$gtm_dist/dse < damage3.dse >& damage3.out
		set nrec = `$grep -a -c "^Rec:.* Blk $rootc .* Ptr $rootc " damage3.out`
		if (10 != $nrec) then
			echo "TEST-E-FAIL, $nrec records of block $rootc point to the block itself, not 10. See damage3.out"
		endif
	endif
	echo
	switch ($stage)
	case 1:
		echo '# Stage 1 : FIND -BLOCK of the data block of ^a, which no block points to. Expect the search to fail'
		echo "# Before the fix : FAIL in Debug builds (assert failure)"
		echo "# Before the fix : FAIL in Release builds on x86_64 (SIG-11)"
		set cmd = "find -block=3"
		set expect = "Error: ordered search fail."
		breaksw
	case 2:
		echo '# Stage 2 : the same as stage 1 with -SIBLINGS'
		echo "# Before the fix : FAIL in Debug builds (assert failure)"
		echo "# Before the fix : FAIL in Release builds on x86_64 (SIG-11)"
		set cmd = "find -block=3 -siblings"
		set expect = "Error: ordered search fail."
		breaksw
	case 3:
		echo '# Stage 3 : the same as stage 1 with -EXHAUSTIVE. Expect the search to find nothing'
		echo "# Before the fix : FAIL in Debug builds (assert failure)"
		echo "# Before the fix : FAIL in Release builds on aarch64 (DSEBLKRDFAIL error)"
		set cmd = "find -block=3 -exhaustive"
		set expect = "Error: exhaustive search fail."
		breaksw
	case 4:
		echo '# Stage 4 : FIND -BLOCK -EXHAUSTIVE of the root block of ^b, which the search finds after the tree of ^a'
		echo "# Before the fix : FAIL in Debug builds (assert failure)"
		echo "# Before the fix : FAIL in Release builds on x86_64 (block not found)"
		echo "# Before the fix : FAIL in Release builds on aarch64 (DSEBLKRDFAIL error)"
		set cmd = "find -block=$rootb -exhaustive"
		set expect = "Directory path"
		breaksw
	case 5:
		echo '# Stage 5 : RANGE -LOST of the data block of ^a. Expect RANGE to list the block as lost'
		echo "# Before the fix : FAIL in Release builds on x86_64 (SIG-11)"
		set cmd = "range -from=3 -to=3 -lower=^a -upper=^b -lost"
		set expect = "0x0000000000000003 Level"
		breaksw
	case 6:
		echo '# Stage 6 : FIND -BLOCK of the data block of ^a, with block 1 pointing to itself. Expect the search to fail'
		echo "# Before the fix : FAIL in Debug builds (assert failure)"
		echo "# Before the fix : FAIL in Release builds on x86_64 (SIG-11)"
		set cmd = "find -block=3"
		set expect = "Error: ordered search fail."
		breaksw
	case 7:
		echo '# Stage 7 : the same as stage 6 with -EXHAUSTIVE. Expect the search to find nothing'
		echo "# Before the fix : PASS, as the exhaustive search does not search below a level 1 block of the directory tree"
		set cmd = "find -block=3 -exhaustive"
		set expect = "Error: exhaustive search fail."
		breaksw
	case 8:
		echo '# Stage 8 : FIND -BLOCK -EXHAUSTIVE of the data block of ^c(1). Expect the search to find nothing'
		echo "# Before the fix : FAIL in Debug builds (assert failure)"
		echo "# Before the fix : FAIL in Release builds on x86_64 (DSE does not finish)"
		echo "# With the fix, but without the check for a block that is already in the path : FAIL (DSE does not finish, as"
		echo "# the search goes through the loop about 10^11 times)"
		set cmd = "find -block=$datac -exhaustive"
		set expect = "Error: exhaustive search fail."
		breaksw
	endsw
	echo "$cmd" > cmd$stage.dse
	echo "dump -block=2 -header" >> cmd$stage.dse
	$gtm_dist/dse < cmd$stage.dse >& cmd$stage.outx
	set stat = $status
	if ($stat) then
		echo "FAIL: DSE terminated with status $stat. See cmd$stage.outx"
	else if (`$grep -a -c -E "[A-Z]-[EF]-" cmd$stage.outx`) then
		echo "FAIL: the command got an error. See cmd$stage.outx"
	else if (! `$grep -a -c "$expect" cmd$stage.outx`) then
		echo "FAIL: [$expect] is missing in the output. See cmd$stage.outx"
	else if (! `$grep -a -c "Block 2 " cmd$stage.outx`) then
		echo "FAIL: DSE did not run the next command. See cmd$stage.outx"
	else
		echo "PASS: the output is as expected, and DSE ran the next command"
	endif
end
