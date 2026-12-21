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

echo "#---------------------------------------------------------------------#"
echo '# [YDB#1282] ZYENCODE of JSON around the sizes where its buffer grows #'
echo "#---------------------------------------------------------------------#"
echo
echo '# ZYENCODE and ydb_encode_s() write the JSON into one buffer that at least doubles when it is full. ZYDECODE and'
echo '# ydb_decode_s() set each node with its subscripts where they are, in place of copies in a pool of 31 buffers as long as'
echo '# the longest key.'
echo '#'
echo '# Stage 1 runs stage1^ydb1282buf, which encodes local variables whose JSON is around the sizes where the buffer has to'
echo '# grow, and checks that decoding the JSON gives back the variable. Stage 2 runs ydb1282dec, a C program that calls'
echo '# ydb_decode_s() with long subscripts.'
echo

# A key size of 1,019 bytes, the largest, lets a global variable have long subscripts, and a block size of 4,096 bytes
# holds keys that long.
$gtm_tst/com/dbcreate.csh mumps 1 -key_size=1019 -block_size=4096 >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
$gt_cc_compiler $gtt_cc_shl_options -I$ydb_dist $gtm_tst/$tst/inref/ydb1282dec.c
$gt_ld_linker $gt_ld_option_output ydb1282dec $gt_ld_options_common ydb1282dec.o $gt_ld_sysrtns $ci_ldpath$ydb_dist -L$ydb_dist $tst_ld_yottadb $gt_ld_syslibs >& ydb1282dec.map

echo '# Stage 1 : ZYENCODE of local variables whose JSON is 4,095, 4,096, 4,097, and 1,000,000 bytes long. ZYENCODE writes the'
echo '#           JSON, with a NUL after it, into a buffer that starts with 4,096 bytes, so the JSON of 4,095 bytes fits, that'
echo '#           of 4,096 or 4,097 bytes makes the buffer double, and that of 1,000,000 bytes, with a value more than twice'
echo '#           as long as the buffer, makes it grow to the length it needs and 4,096 bytes more, for the rest of the JSON'
echo '# Before the fix : the same results as with the fix. This stage tests the new code, not a bug that the fix removes.'
echo '# With the fix   : expect ZYDECODE of each JSON to give back the variable'
echo '# Command : $ydb_dist/yottadb -run stage1^ydb1282buf'
$ydb_dist/yottadb -run stage1^ydb1282buf
echo

echo '# Stage 2 : ydb_decode_s() into ^d with subscripts that the caller passes, of {} with 31 subscripts, as the key "k" of'
echo '#           {"k":1} would be a 32nd, and of {"k":1} with the others:'
echo '#           - 31 subscripts, the last of 1,100 bytes, longer than the key size allows'
echo '#           - 2 subscripts, the last of 1,100 bytes, longer than the key size allows'
echo '#           - 1 subscript of 40,000 bytes, longer than the key size allows'
echo '#           - 1 subscript of 1,048,577 bytes, longer than the longest string'
echo '#           - 30 subscripts, the last of 10 bytes (a control)'
echo '# Before the fix : with 31 subscripts and with 1 of 40,000 bytes, the copy of the last subscript ran past the end of the'
echo '#                  pool of subscript buffers, and glibc aborted the process. With 2 subscripts, PARAMINVALID, and with 1'
echo '#                  of 1,048,577 bytes, the process died with a SIG-11.'
echo '# With the fix   : expect GVSUBOFLOW for each subscript too long for the key size, INVSTRLEN for the one longer than the'
echo '#                  longest string, and the control to set its node'
foreach args ("31 1100 {}" "2 1100" "1 40000" "1 1048577" "30 10")
	echo "# Command : ./ydb1282dec $args"
	./ydb1282dec $args
end
echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'zwrite ^d'"'"
$ydb_dist/yottadb -run %XCMD 'zwrite ^d'

$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
