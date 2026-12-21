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

echo "#-----------------------------------------------------------------------------------------------#"
echo '# [YDB#1282] The text of JANSSONDLERROR is the dlerror() message, or its first 1,023 characters #'
echo "#-----------------------------------------------------------------------------------------------#"
echo
echo '# When ZYENCODE, ZYDECODE, ydb_encode_s(), or ydb_decode_s() could not load libjansson.so, or found a function of'
echo '# Jansson missing from it, it copied the dlerror() message into a 1,024-byte buffer with strncpy(), which leaves no'
echo '# NUL when the message fills the buffer, so JANSSONDLERROR read past the buffer for its text.'
echo '#'
echo '# Each stage uses a libjansson.so in a directory under $short, whose path is short, and one in a directory under $long,'
echo '# whose path is longer than 1,023 characters, and runs load^ydb1282dl with each of those directories first in'
echo '# LD_LIBRARY_PATH. dlerror() names the file in its message. load^ydb1282dl runs ZYENCODE and then ZYDECODE, and writes'
echo '# the error of each with the path of libjansson.so in its text written as <path>, or, for a text that is just the first'
echo '# 1,023 characters of the path, as <the first 1,023 characters of the path>.'
echo

# $long is longer than 1,023 characters, in 9 directories whose names are 127 bytes long, as some file systems, such as
# eCryptfs, allow names of at most 143 bytes.
set short = $PWD/short
set d = `printf '%0126d' 0 | tr 0 d`
set long = $PWD/${d}1/${d}2/${d}3/${d}4/${d}5/${d}6/${d}7/${d}8/${d}9
foreach dir ($short $long)
	mkdir -p $dir/notlib $dir/nosym
	echo "This file is not a shared library, so dlopen() cannot load it, and dlerror() says why" > $dir/notlib/libjansson.so
end
$gt_cc_compiler $gtt_cc_shl_options $gtm_tst/$tst/inref/ydb1282nosym.c
$gt_ld_shl_linker ${gt_ld_option_output}$short/nosym/libjansson.so $gt_ld_shl_options ydb1282nosym.o $gt_ld_syslibs >& nosym.map
cp $short/nosym/libjansson.so $long/nosym/libjansson.so
# Each stage puts its directory first in LD_LIBRARY_PATH, ahead of what it holds already, which the Command lines omit.
if ($?LD_LIBRARY_PATH) then
	set ldpath = ":$LD_LIBRARY_PATH"
else
	set ldpath = ""
endif

foreach lib (notlib nosym)
	if ("notlib" == $lib) then
		echo '# Stage 1 : a libjansson.so that is not a shared library, so dlopen() fails'
	else
		echo
		echo '# Stage 2 : a libjansson.so that has none of the functions of Jansson, so dlsym() fails for json_loadb()'
	endif
	echo '# Before the fix : the same results from $short as with the fix. From $long, the text ran past the buffer, so it was'
	echo '#                  longer than 1,023 characters, with whatever bytes came after the buffer.'
	echo '# With the fix   : expect the whole message from $short, and its first 1,023 characters from $long'
	echo '# Command : env LD_LIBRARY_PATH=$short/'$lib' $ydb_dist/yottadb -run load^ydb1282dl'
	env LD_LIBRARY_PATH=$short/$lib$ldpath $ydb_dist/yottadb -run load^ydb1282dl
	echo '# Command : env LD_LIBRARY_PATH=$long/'$lib' $ydb_dist/yottadb -run load^ydb1282dl'
	env LD_LIBRARY_PATH=$long/$lib$ldpath $ydb_dist/yottadb -run load^ydb1282dl
end

# The test system gzips the files of a subtest that passes, and gzip gives "file name too long" for a path longer than
# 1,020 bytes, so remove the directories under $long.
rm -r ${d}1
