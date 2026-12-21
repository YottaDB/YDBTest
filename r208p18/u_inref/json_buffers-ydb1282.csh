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
echo '# ZYENCODE and ydb_encode_s() write the JSON into one buffer that at least doubles when it is full.'
echo '#'
echo '# Stage 1 runs stage1^ydb1282buf, which encodes local variables whose JSON is around the sizes where the buffer has to'
echo '# grow, and checks that decoding the JSON gives back the variable.'
echo

echo '# Stage 1 : ZYENCODE of local variables whose JSON is 4,095, 4,096, 4,097, and 1,000,000 bytes long. ZYENCODE writes the'
echo '#           JSON, with a NUL after it, into a buffer that starts with 4,096 bytes, so the JSON of 4,095 bytes fits, that'
echo '#           of 4,096 or 4,097 bytes makes the buffer double, and that of 1,000,000 bytes, with a value more than twice'
echo '#           as long as the buffer, makes it grow to the length it needs and 4,096 bytes more, for the rest of the JSON'
echo '# Before the fix : the same results as with the fix. This stage tests the new code, not a bug that the fix removes.'
echo '# With the fix   : expect ZYDECODE of each JSON to give back the variable'
echo '# Command : $ydb_dist/yottadb -run stage1^ydb1282buf'
$ydb_dist/yottadb -run stage1^ydb1282buf
