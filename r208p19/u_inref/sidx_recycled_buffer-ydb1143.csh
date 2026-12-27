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
echo '# [YDB#1143] Test the search index slot of a block is not built from a cache record that holds another block or a     #'
echo '# block that is still being read                                                                                      #'
echo '# Two processes run under gdb on an encrypted database where ^x and ^y have root blocks of the same layout. The       #'
echo '# holder reads ^y(5), and gdb holds the holder where its search of the root of ^y builds the search index slot of     #'
echo '# that block from the cache record that holds the block. gdb makes the reader read the root of ^x and then the root   #'
echo '# of ^y into that same cache record, and stops the reader when its read of the root of ^y has copied the block header #'
echo '# into the buffer and is about to decrypt the block body. So the buffer has the header of the root of ^y and the      #'
echo '# body of the root of ^x. Then the holder builds the slot.                                                            #'
echo '# Before the fix : the holder builds the slot of the root of ^y from the body of the root of ^x and stamps the slot   #'
echo '#                  with the header of the root of ^y, and searches with the slot then fail the check of a Debug build #'
echo '#                  that compares the search index with a plain walk of the block (an assert in gvcst_blk_sidx.c)      #'
echo '# With the fix   : the holder does not build the slot from that cache record, and both processes read the right       #'
echo '#                  values                                                                                             #'
echo "#---------------------------------------------------------------------------------------------------------------------#"
echo

# One region with 1024-byte blocks, so that 40 nodes of 100 bytes make a root block (level 1) above a few data blocks, in
# BG (encryption), with blocks of the current format. Encryption, because only the read of an encrypted block copies the
# block header into the buffer before the block body. No random settings that change the block layout or the region, and
# no pool limit and no asynchronous IO, because both change which cache record db_csh_getn() picks.
setenv gtm_test_spanreg 0
setenv gtm_test_spannode 0
setenv gtm_test_use_V6_DBs 0
setenv ydb_test_4g_db_blks 0
setenv acc_meth BG
setenv gtm_test_jnl NON_SETJNL
unsetenv gtm_statshare ydb_statshare
setenv gtm_test_fake_enospc 0
unsetenv gtm_poollimit
setenv gtm_test_asyncio 0
echo "setenv gtm_test_spanreg 0"		>> settings.csh
echo "setenv gtm_test_spannode 0"		>> settings.csh
echo "setenv gtm_test_use_V6_DBs 0"		>> settings.csh
echo "setenv ydb_test_4g_db_blks 0"		>> settings.csh
echo "setenv acc_meth BG"			>> settings.csh
echo "setenv gtm_test_jnl NON_SETJNL"		>> settings.csh
echo "unsetenv gtm_statshare ydb_statshare"	>> settings.csh
echo "setenv gtm_test_fake_enospc 0"		>> settings.csh
echo "unsetenv gtm_poollimit"			>> settings.csh
echo "setenv gtm_test_asyncio 0"		>> settings.csh
setenv test_encryption ENCRYPT
source $gtm_tst/com/set_encrypt_env.csh $tst_general_dir $tst_ver $tst_image $tst_src >>! $tst_general_dir/set_encrypt_env.log
$gtm_tst/com/dbcreate.csh mumps 1 -block_size=1024 -record_size=256 -global_buffer_count=64 >&! dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
echo '# Command : $gtm_dist/mumps -run %XCMD '"'"'for i=1:1:40 set ^x(i)=$justify(i,100)'"'"
$gtm_dist/mumps -run %XCMD 'for i=1:1:40 set ^x(i)=$justify(i,100)'
echo '# Command : $gtm_dist/mumps -run %XCMD '"'"'for i=1:1:40 set ^y(i)=$justify(i,100)'"'"
$gtm_dist/mumps -run %XCMD 'for i=1:1:40 set ^y(i)=$justify(i,100)'

# The root blocks of ^x and ^y, from the global tree path of DSE FIND
foreach gvn (x y)
	echo "find -key=^${gvn}(5)" | $DSE >&! dse_find_$gvn.outx
	set root = `$tst_awk '/Global tree path/ {g = 1; next} g && ($1 ~ /^[0-9A-Fa-f]+:/) {split($1, a, ":"); print a[1]; exit}' dse_find_$gvn.outx`
	if ("" == "$root") then
		echo "FAIL : DSE FIND found no root block of ^$gvn - see dse_find_$gvn.outx"
	else
		setenv ydb1143_root_$gvn `$gtm_dist/mumps -run %XCMD 'write $$FUNC^%HD("'$root'"),!'`
	endif
end
setenv ydb1143_R $ydb1143_root_y
setenv ydb1143_Y $ydb1143_root_x

echo '# Run the holder and the reader under gdb (the output of gdb goes to holder.outx and reader.outx)'
cp $gtm_tst/$tst/inref/ydb1143holder.py $gtm_tst/$tst/inref/ydb1143reader.py .
rm -f holder.at go.holder holder.done reader.done
((timeout 300 gdb -nx -batch -x ydb1143holder.py --args $gtm_dist/mumps -run %XCMD 'write $select($get(^y(5))=$justify(5,100):"PASS",1:"FAIL")," : the holder read ^y(5)",!' < /dev/null >&! holder.outx ; echo done > holder.done) &) >&! holder_bg.outx
((timeout 300 gdb -nx -batch -x ydb1143reader.py --args $gtm_dist/mumps -run %XCMD 'set (a,b)=0 set:$get(^x(5))=$justify(5,100) a=1 set:$get(^y(5))=$justify(5,100) b=1 write $select(a&b:"PASS",1:"FAIL")," : the reader read ^x(5) and ^y(5)",! set bad=0 for i=1:1:40 set:$get(^x(i))'"'"'=$justify(i,100) bad=bad+1 set:$get(^y(i))'"'"'=$justify(i,100) bad=bad+1 write:i=40 $select(bad:"FAIL",1:"PASS")," : the reader read every node of ^x and ^y (",bad," wrong)",!' < /dev/null >&! reader.outx ; echo done > reader.done) &) >&! reader_bg.outx
# Wait for both gdb processes to end (timeout ends each after 300 seconds)
while (!(-e holder.done) || !(-e reader.done))
	sleep 1
end
$grep "^PASS\|^FAIL" holder.outx
$grep "^PASS\|^FAIL" reader.outx
$grep -q "^reader: decrypting block $ydb1143_R into the cache record of the holder" reader.outx
if (0 == $status) then
	echo "PASS : gdb stopped the reader in the decryption of the root of ^y into the cache record of the holder"
else
	echo "FAIL : gdb did not stop the reader in the decryption of the root of ^y - see reader.outx"
endif
$grep -q "^reader: slot of block $ydb1143_R after the build of the holder: tn 0x0"'$' reader.outx
if (0 == $status) then
	echo "PASS : the holder did not build the slot of the root of ^y from that cache record"
else
	echo "FAIL : the slot of the root of ^y has a stamp after the build of the holder - see reader.outx"
endif
$gtm_tst/com/dbcheck.csh >&! dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
