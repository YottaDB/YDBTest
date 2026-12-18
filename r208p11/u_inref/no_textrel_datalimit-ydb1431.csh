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

echo "#-----------------------------------------------------------------------------------------------------------#"
echo "# [YDB#1431] libyottadb.so has no text relocations, so YottaDB starts with a small data segment size limit #"
echo "#-----------------------------------------------------------------------------------------------------------#"
echo

# A shared library with text relocations (TEXTREL) makes the dynamic loader map the whole executable segment of the
# library writable to apply them, and a private writable mapping counts against the data segment size limit
# (RLIMIT_DATA, "ulimit -d" or tcsh "limit datasize"). So a limit smaller than the code of the library makes the load
# fail with DLLNOOPEN ("cannot make segment writable for relocation"). libyottadb.so on aarch64 used to have text
# relocations, from the "ldr xN, =symbol" instructions of the sr_aarch64 assembly files.

echo '# Stage 1 : no .so file in $ydb_dist has text relocations (TEXTREL)'
echo '# Command : readelf -d $ydb_dist/*.so   (look for TEXTREL in the dynamic section of each file)'
set nfiles = 0
set nbad = 0
foreach so ($gtm_dist/*.so)
	@ nfiles = $nfiles + 1
	readelf -d $so >& readelf_d_$so:t.out
	if (0 != `$grep -c TEXTREL readelf_d_$so:t.out`) then
		echo "FAIL : $so:t has text relocations (TEXTREL) - see readelf_d_$so:t.out"
		@ nbad = $nbad + 1
	endif
end
if ((0 == $nbad) && (0 < $nfiles) && (-e $gtm_dist/libyottadb.so)) then
	echo 'PASS : no .so file in $ydb_dist has text relocations (TEXTREL)'
endif
echo

# A build with ASAN or with code coverage needs much more memory for data than this limit leaves, so it cannot start
# under the limit, with or without text relocations. Skip stage 2 for such builds.
if ((0 == $gtm_test_libyottadb_asan_enabled) && (0 == $gtm_test_coverage_enabled)) then
	echo '# Stage 2 : run yottadb with a data segment size limit of the size of the executable segment of libyottadb.so'
	echo '#           plus 1 MiB. With text relocations, the load needs that whole segment and the data of the process,'
	echo '#           so it fails. Without them, the process needs only its own data, which is less than that limit.'
	echo '# Before the fix (aarch64) : %YDB-E-DLLNOOPEN and "cannot make segment writable for relocation"'
	echo '# With the fix             : the process writes ok'
	readelf -lW $gtm_dist/libyottadb.so >& readelf_l.out
	# The executable segment is the LOAD line with the E flag, and its 6th field is the size in memory (MemSiz)
	set rxkb = `$tst_awk '($1 == "LOAD") && ($0 ~ / R E /) {print int(strtonum($6) / 1024); exit}' readelf_l.out`
	if ("" == "$rxkb") then
		echo "FAIL : no executable LOAD segment found in readelf -l output - see readelf_l.out"
	else
		@ limitkb = $rxkb + 1024
		echo "limit datasize ${limitkb}k (executable segment ${rxkb} KiB)" >& limit.txt
		# Run ok^ydb1431 once without the limit, so that the run under the limit does not also compile the routine
		$gtm_dist/yottadb -run ok^ydb1431 >& stage2_nolimit.out
		echo '# Command : (limit datasize <limit>k; $ydb_dist/yottadb -run ok^ydb1431)'
		(limit datasize ${limitkb}k; $gtm_dist/yottadb -run ok^ydb1431) >& stage2.out
		if ("ok" == "`cat stage2.out`") then
			echo "PASS : yottadb started under the data segment size limit and wrote ok"
		else
			echo "FAIL : yottadb did not write ok under the data segment size limit - see stage2.out and limit.txt"
			cat stage2.out
		endif
	endif
	echo
endif
