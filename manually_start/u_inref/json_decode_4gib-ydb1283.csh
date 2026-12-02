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
echo '# [YDB#1283] ydb_decode_s() issues PARAMINVALID for a JSON string or object key of 4 GiB or more     #'
echo "#----------------------------------------------------------------------------------------------------#"
echo
echo '# ydb_decode_s() kept the length of a JSON string in an unsigned int, and the length of an object key'
echo '# in an int, before checking it against the largest value or subscript. So the length of a string or'
echo '# key of 4 GiB or more was truncated to 32 bits, and when the truncated length was within the limit,'
echo '# the string or key passed the check, and only its first bytes were stored, with no error. ZYDECODE'
echo '# uses the same code.'
echo '#'
echo '# The C program decodes a JSON array with one string, and then a JSON object with one key, each'
echo '# 4 GiB + 5 bytes long, so 5 bytes when truncated. It runs once for a local variable and once for a'
echo '# global, which has a smaller subscript buffer. Each run needs about 20 GiB of memory.'
echo

$gtm_tst/com/dbcreate.csh mumps >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif

set file = ydb1283_4gib
$gt_cc_compiler $gtt_cc_shl_options -I$ydb_dist $gtm_tst/$tst/inref/$file.c
$gt_ld_linker $gt_ld_option_output $file $gt_ld_options_common $file.o $gt_ld_sysrtns $ci_ldpath$ydb_dist -L$ydb_dist $tst_ld_yottadb $gt_ld_syslibs >& $file.map

echo '# Stage 1 : decode a JSON string, and then a JSON object key, of 4 GiB + 5 bytes into the local variable n'
echo '# Command : ./ydb1283_4gib n'
echo '# Before the fix : ydb_decode_s() returns YDB_OK, and n has n("0") with a value of length 5, and then the node'
echo '#                  n("aaaaa")'
echo '# With the fix   : expect PARAMINVALID, and PASS for n having no nodes, after each'
./$file n
echo

echo '# Stage 2 : decode a JSON string, and then a JSON object key, of 4 GiB + 5 bytes into the global variable ^n'
echo '# Command : ./ydb1283_4gib ^n'
echo '# Before the fix : ydb_decode_s() returns YDB_OK, and ^n has ^n("0") with a value of length 5, and then the'
echo '#                  node ^n("aaaaa")'
echo '# With the fix   : expect PARAMINVALID, and PASS for ^n having no nodes, after each'
./$file '^n'
echo

$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif

echo "# Done"
