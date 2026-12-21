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

echo "#------------------------------------------------------------------------------------------------------------#"
echo '# [YDB#1282] ZYENCODE and ZYDECODE of JSON, subscripts, and values around the sizes where their buffers grow #'
echo "#------------------------------------------------------------------------------------------------------------#"
echo
echo '# ZYENCODE and ydb_encode_s() write the JSON into one buffer that at least doubles when it is full, and read subscripts'
echo '# and values into buffers that grow only when one is too short and stay for the next encode, in place of buffers as long'
echo '# as the longest key and the longest value for every object and array. ZYDECODE and ydb_decode_s() set each node with'
echo '# its subscripts where they are, in place of copies in a pool of 31 buffers as long as the longest key, and for the last'
echo '# chunk of the JSON, ZYDECODE makes the buffer that it joins the chunks in only as long as the JSON, in place of twice'
echo '# as long as the JSON.'
echo '#'
echo '# Stages 1, 3 to 7, and 10 run stage<N>^ydb1282buf, which encodes or decodes variables whose JSON, subscripts, or values'
echo '# are around the sizes where a buffer has to grow, and checks that decoding the JSON gives back the variable, or that'
echo '# the JSON or the error is the one expected. Stage 2 runs ydb1282dec, a C program that calls ydb_decode_s() with long'
echo '# subscripts, stage 8 encodes global variables whose parts map to regions with different key sizes and record sizes, and'
echo '# stage 9, in Debug builds, makes system_realloc() fail with white-box case 427.'
echo

# The subtest runs in M mode, where $char(255) is a byte that is not valid UTF-8, as stage 6 needs. ZYENCODE and
# ZYDECODE run the same code in either mode. A key size of 1,019 bytes, the largest, lets a global variable have long
# subscripts, and a block size of 4,096 bytes holds keys that long. A record size of 1 MiB, the largest, lets it have
# the longest values. Stage 5 needs "" subscripts, with GT.M null collation.
$switch_chset M >& switch_chset.out
$gtm_tst/com/dbcreate.csh mumps 1 -key_size=1019 -record_size=1048576 -block_size=4096 -null_subscripts=TRUE -nostdnull >& dbcreate.out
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
echo

echo '# Stage 3 : ZYENCODE, in one process, of:'
echo '#             - l(1), with subscripts of 3,000 and 7,000 bytes under it, longer than the 2,046 bytes that ZYENCODE keeps'
echo '#               for the next encode'
echo '#             - local variables, and global variables as deep as the key size allows, whose subscripts are 63 to 1,000'
echo '#               bytes long, at depths of 1, 2, and 31, around the 64 bytes that the buffer of each subscript starts with'
echo '#           and then, in a process of its own, of:'
echo '#             - variables with subscripts of 100, 500, and 1,000 bytes at one level, for each of which the buffer grows'
echo '#             - twice, a local variable with subscripts of 600, 700, and 1,300 bytes under l(1), for which doubling the'
echo '#               buffer would pass 2,046 bytes, so that it gets 2,046 bytes and stays for the next encode'
echo '# Before the fix : the same results as with the fix. This stage tests the new code, not a bug that the fix removes.'
echo '# With the fix   : expect ZYDECODE of each JSON to give back the node or variable, and $ZSTATUS to stay empty'
foreach part (1 2)
	echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do stage3^ydb1282buf('$part')'"'"
	$ydb_dist/yottadb -run %XCMD 'do stage3^ydb1282buf('$part')'
end
echo

echo '# Stage 4 : ZYENCODE of a local variable, and then in a process of its own of a global variable, with values of 1,023'
echo '#           bytes to 1 MiB, around the 1,024 bytes that the buffer for values starts with, and each value comes after'
echo '#           one half as long'
echo '# Before the fix : the same results as with the fix. This stage tests the new code, not a bug that the fix removes.'
echo '# With the fix   : expect ZYDECODE of each JSON to give back the variable, and $ZSTATUS to stay empty'
foreach g (0 1)
	echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do stage4^ydb1282buf('$g')'"'"
	$ydb_dist/yottadb -run %XCMD 'do stage4^ydb1282buf('$g')'
end
echo

echo '# Stage 5 : ZYENCODE, with GT.M null collation, of local and global variables whose subscripts at one level are 0, 1,'
echo '#           and a string of 10 to 1,000 bytes, without and then with a "" subscript, each in a process of its own.'
echo '#           ZYENCODE reads the long subscript with ydb_subscript_next_s() when there is no "" subscript, and with'
echo '#           ydb_subscript_previous_s() when there is one'
echo '# Before the fix : the same results as with the fix. This stage tests the new code, not a bug that the fix removes.'
echo '# With the fix   : expect the JSON that holds each subscript, in collation order, and $ZSTATUS to stay empty'
foreach e (0 1)
	echo '# Command : env ydb_lct_stdnull=0 $ydb_dist/yottadb -run %XCMD '"'"'do stage5^ydb1282buf('$e')'"'"
	env ydb_lct_stdnull=0 $ydb_dist/yottadb -run %XCMD 'do stage5^ydb1282buf('$e')'
end
echo

echo '# Stage 6 : ZYENCODE of a local variable with a value that is not valid UTF-8 under 10 levels of 200-byte subscripts,'
echo '#           and then of the same variable without that value'
echo '# Before the fix : the same results as with the fix. This stage tests the new code, not a bug that the fix removes.'
echo '# With the fix   : expect JANSSONENCODEERROR, and then ZYDECODE of the JSON to give back the variable'
echo '# Command : $ydb_dist/yottadb -run stage6^ydb1282buf'
$ydb_dist/yottadb -run stage6^ydb1282buf
echo

echo '# Stage 7 : ZYENCODE of local and global variables whose own value, $char(0)_"[]", makes them an empty array, with and'
echo '#           without nodes 0 and 1 under them, and then with nodes 0 and 1 and no value of their own'
echo '# Before the fix : the same results as with the fix. This stage tests the new code, not a bug that the fix removes.'
echo '# With the fix   : expect [] for the variables with no nodes under them, and ["a", "b"] for those with nodes 0 and 1,'
echo '#                  with that value or without it'
echo '# Command : $ydb_dist/yottadb -run stage7^ydb1282buf'
$ydb_dist/yottadb -run stage7^ydb1282buf
echo

echo '# Stage 8 : ZYENCODE of ^x and ^y, with a global directory that maps ^x(2) and ^y(2) to a region with a key size of'
echo '#           1,019 bytes and a record size of 4,080 bytes, and the rest of each to one with a key size of 64 bytes and a'
echo '#           record size of 256 bytes, with a subscript of 300 bytes under ^x(2) and a value of 1,000 bytes at ^y(2)'
echo '# Before the fix : INVSTRLEN after ZYENCODEINCOMPL for each, as the buffers of the subscripts were as long as the key'
echo '#                  size, and the buffer for values as the record size, of the region of the root'
echo '# With the fix   : expect ZYDECODE of each JSON to give back the variable'
# The global directory of stage 8 maps ^x(2) and ^y(2) to BIG, which has a larger key size and record size than DEFAULT,
# so ^x and ^y span DEFAULT and BIG, and GDE requires standard null collation in each region that a global variable
# spans.
mkdir span
cd span
env ydb_gbldir=span.gld $GDE >& gde.out << GDE_EOF
change -segment DEFAULT -file_name=span.dat
change -region DEFAULT -key_size=64 -record_size=256 -stdnullcoll
add -segment BIG -file_name=big.dat
add -region BIG -dynamic_segment=BIG -key_size=1019 -record_size=4080 -stdnullcoll
add -name x(2) -region=BIG
add -name y(2) -region=BIG
exit
GDE_EOF
env ydb_gbldir=span.gld $MUPIP create >& create.out
if ($status) then
	echo "# GDE or MUPIP CREATE failed. Output follows."
	cat gde.out create.out
endif
echo '# Command : env ydb_gbldir=span.gld $ydb_dist/yottadb -run span^ydb1282buf (in span)'
env ydb_gbldir=span.gld $ydb_dist/yottadb -run span^ydb1282buf
env ydb_gbldir=span.gld $MUPIP integ -region "*" >& integ.out
if ($status) then
	echo "# MUPIP INTEG failed. Output follows."
	cat integ.out
endif
cd ..

if ("dbg" == "$tst_image") then
	echo
	echo '# Stage 9 : with white-box case 427, system_realloc() fails:'
	echo '#           - at a count of 2, every second call, for ZYDECODE of JSON in 2 chunks from and into local and global'
	echo '#             variables, 11 times each, as it grows its buffer to just the length of the JSON for the last chunk'
	echo '#           - at a count of 1, every call, for ZYENCODE of a local variable with a 10,000-byte value and with a'
	echo '#             10,000-byte subscript, as it grows the buffer of the JSON, and with a 100-byte value, as it cuts that'
	echo '#             buffer to the length of the JSON'
	echo '# Before the fix : white-box case 427 did not exist, so each ZYDECODE stored its value, and each ZYENCODE its JSON'
	echo '# With the fix   : expect SYSCALL for realloc(), with ENO12, after ZYDECODEINCOMPL, with $ZUSEDSTOR the same after each'
	echo '#                  10 more, and after ZYENCODEINCOMPL for each case but the last, which stores its JSON'
	# $ZUSEDSTOR counts only the memory of the YottaDB memory manager, so gtmdbglvl must not select the system
	# malloc(), as the test system can in ASAN builds.
	source $gtm_tst/com/set_gtmdbglvl_to_use_yottadb_malloc_free.csh
	setenv ydb_white_box_test_case_enable 1
	setenv ydb_white_box_test_case_number 427
	echo '# Command : env ydb_white_box_test_case_count=2 $ydb_dist/yottadb -run wbdecode^ydb1282buf'
	env ydb_white_box_test_case_count=2 $ydb_dist/yottadb -run wbdecode^ydb1282buf
	echo '# Command : env ydb_white_box_test_case_count=1 $ydb_dist/yottadb -run wbencode^ydb1282buf'
	env ydb_white_box_test_case_count=1 $ydb_dist/yottadb -run wbencode^ydb1282buf
	unsetenv ydb_white_box_test_case_enable ydb_white_box_test_case_number
endif

echo
echo '# Stage 10 : ZYDECODE of JSON in 1, 2, 3, 7, and 10 chunks, from and into local and global variables with subscripts,'
echo '#            and then ZYENCODE of the last variables, whose arrays and objects are nested'
echo '# Before the fix : the same results as with the fix. This stage tests the new code, not a bug that the fix removes.'
echo '# With the fix   : expect each ZYDECODE to give the same tree as one from 1 chunk, and ZYDECODE of each JSON that'
echo '#                  ZYENCODE writes to give back the variable that it encoded'
echo '# Command : $ydb_dist/yottadb -run stage10^ydb1282buf'
$ydb_dist/yottadb -run stage10^ydb1282buf

$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
