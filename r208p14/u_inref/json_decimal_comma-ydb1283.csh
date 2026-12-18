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
echo '# [YDB#1283] ZYDECODE, ZYENCODE, and the SimpleAPI keep numbers intact in a decimal comma locale     #'
echo "#----------------------------------------------------------------------------------------------------#"
echo
echo '# ydb_decode_s() and ydb_encode_s(), which ZYDECODE and ZYENCODE call, convert numbers between JSON'
echo '# and M. They converted them with functions that follow LC_NUMERIC, so in a program that set a locale'
echo '# with a decimal comma, such as de_DE.UTF-8, ydb_decode_s() stored the JSON number 1.5 as the string'
echo '# "1,5", which ydb_encode_s() then wrote as the JSON string "1,5", and ydb_encode_s() wrote the M'
echo '# number 1.5 as the JSON string "1.5". JSON and M numbers always use a decimal point.'
echo '#'
echo '# The subtest compiles the de_DE.UTF-8 locale into its own directory with localedef, so it needs no'
echo '# installed locale. The C program finds it through LOCPATH and sets LC_NUMERIC to it. It decodes JSON'
echo '# numbers into one variable and encodes it, and encodes another that holds M numbers. Then it calls in'
echo '# to M, which does the same with ZYDECODE and ZYENCODE. It runs once with local variables, n and m,'
echo '# and once with global variables, ^n and ^m.'
echo

$gtm_tst/com/dbcreate.csh mumps >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif

# localedef exits with 1 when it issued warnings and still wrote the locale, and with 4 when it wrote nothing
localedef -i de_DE -f UTF-8 $cwd/ydbcomma >& localedef.out
if (1 < $status) then
	echo "# localedef failed. Output follows."
	cat localedef.out
endif
set file = ydb1283_locale
$gt_cc_compiler $gtt_cc_shl_options -I$ydb_dist $gtm_tst/$tst/inref/$file.c
$gt_ld_linker $gt_ld_option_output $file $gt_ld_options_common $file.o $gt_ld_sysrtns $ci_ldpath$ydb_dist -L$ydb_dist $tst_ld_yottadb $gt_ld_syslibs >& $file.map
cp $gtm_tst/$tst/inref/ydb1283.m .
echo 'ydb1283decode: ydb_string_t* decode^ydb1283(I:ydb_char_t*, I:ydb_char_t*)' > ydb1283.tab
echo 'ydb1283numbers: ydb_string_t* numbers^ydb1283(I:ydb_char_t*)' >> ydb1283.tab
setenv ydb_ci $PWD/ydb1283.tab

echo '# Stage 1 : with LC_NUMERIC set to the de_DE locale, decode and encode JSON numbers, and encode M numbers, in'
echo '#           local variables, first with ydb_decode_s() and ydb_encode_s(), then with ZYDECODE and ZYENCODE'
echo '# Command : ./ydb1283_locale $cwd ydbcomma n m'
echo '# Before the fix : ydb_encode_s() and ZYENCODE write n as ["1,5", "0,1", "42,6898036640992", "1,5e+50", 0, 1000],'
echo '#                  and m as ["1.5", ".1", "42.689803664099244", "100000000000000000000"]'
echo '# With the fix   : expect both as JSON numbers, n with the values it was decoded from'
./$file $cwd ydbcomma n m
echo

echo '# Stage 2 : the same, in global variables'
echo '# Command : ./ydb1283_locale $cwd ydbcomma ^n ^m'
echo '# Before the fix : ydb_encode_s() and ZYENCODE write ^n as ["1,5", "0,1", "42,6898036640992", "1,5e+50", 0, 1000],'
echo '#                  and ^m as ["1.5", ".1", "42.689803664099244", "100000000000000000000"]'
echo '# With the fix   : expect both as JSON numbers, ^n with the values it was decoded from'
./$file $cwd ydbcomma '^n' '^m'
echo

echo '# Stage 3 : ZWRITE ^n in a process that does not set a locale, to show the M values ZYDECODE stored in stage 2'
echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'zwrite ^n'"'"
echo '# Before the fix : ^n(0)="1,5", ^n(1)="0,1", ^n(2)="42,6898036640992", ^n(3)="1,5e+50", and ^n(4)="-0"'
echo '# With the fix   : expect the M numbers 1.5, .1, and 42.689803664099244, and the NUL-prefixed forms of 1.5e50'
echo '#                  and -0.0, which M numbers cannot hold'
$ydb_dist/yottadb -run %XCMD 'zwrite ^n'
echo

$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif

echo "# Done"
