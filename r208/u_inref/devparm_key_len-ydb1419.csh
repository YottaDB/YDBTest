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
echo "#-------------------------------------------------------------------------------------------------------------#"
echo "# [YDB#1419] OPEN with a KEY, IKEY or OKEY value of 128 to 255 bytes encrypts or decrypts the sequential file #"
echo "#-------------------------------------------------------------------------------------------------------------#"
echo
echo "# The length of a device parameter value is stored in one byte, and a length of 128 to 255 was read as"
echo "# a negative number. A KEY, IKEY or OKEY value of that length was then treated as an empty key, and the"
echo "# file was written, or read, in plain text with no error. Each stage writes a line with a key name of a"
echo "# length, checks that the file does not hold the line in plain text, and reads the line back with a key."
echo

setenv test_encryption ENCRYPT
source $gtm_tst/com/set_encrypt_env.csh $tst_general_dir $tst_ver $tst_image $tst_src >>! $tst_general_dir/set_encrypt_env.log
setenv gtm_encrypt_notty "--no-permission-warning"
$gtm_tst_ver_gtmcrypt_dir/gen_sym_key.sh 0 ydb1419.key >&! gen_sym_key.out
unsetenv gtm_encrypt_notty
# The configuration file maps a key name of each length to the key
setenv gtmcrypt_config `pwd`/ydb1419.cfg
echo "files : {" >&! $gtmcrypt_config
foreach len (100 130 255)
	set name = `$ydb_dist/yottadb -run %XCMD 'write $translate($justify("",'$len')," ","k")'`
	echo "	$name : "'"'"`pwd`/ydb1419.key"'";' >>&! $gtmcrypt_config
end
echo "};" >>&! $gtmcrypt_config

set stage = 0
# In each case, the first parameter and length are for the write, and the second ones for the read. An IKEY applies
# only to a read, so the IKEY case writes with a KEY of 100 bytes (all key names map to the same key).
foreach case ("key 100 key 100" "key 130 key 130" "key 255 key 255" "okey 130 key 130" "key 100 ikey 130")
	@ stage++
	set c = ($case)
	set wparam = $c[1]
	set wlen = $c[2]
	set rparam = $c[3]
	set rlen = $c[4]
	if ("ikey" == $rparam) then
		set file = ydb1419_${rparam}_$rlen.txt
	else
		set file = ydb1419_${wparam}_$wlen.txt
	endif
	if ("ikey" == $rparam) then
		echo "# Stage $stage : IKEY with a key name of $rlen bytes, for a file written with a KEY of $wlen bytes"
		echo '# Before the fix : the IKEY was ignored, so the read returned the encrypted bytes (the read check'
		echo '#                  failed, or the read got BADCHAR in UTF-8 mode)'
		echo '# With the fix   : expect both checks to pass'
	else if (100 == $wlen) then
		echo "# Stage $stage : "`echo $wparam | tr a-z A-Z`" with a key name of $wlen bytes (a control)"
		echo '# Before the fix : the same result'
		echo '# With the fix   : expect both checks to pass'
	else
		set uparam = `echo $wparam | tr a-z A-Z`
		echo "# Stage $stage : $uparam with a key name of $wlen bytes"
		echo "# Before the fix : the $uparam was ignored, so the file held the line in plain text (the first check"
		echo '#                  failed). The read check passed, as the KEY of the read was ignored too.'
		echo '# With the fix   : expect both checks to pass'
	endif
	echo '# Command : $ydb_dist/yottadb -run write^ydb1419key '"$file $wparam $wlen"
	$ydb_dist/yottadb -run write^ydb1419key $file $wparam $wlen
	$grep -q 'YDB1419-PLAIN-TEXT' $file
	if (0 != $status) then
		echo "PASS : the file does not hold the line in plain text"
	else
		echo "FAIL : the file holds the line in plain text"
	endif
	echo '# Command : $ydb_dist/yottadb -run read^ydb1419key '"$file $rparam $rlen"
	$ydb_dist/yottadb -run read^ydb1419key $file $rparam $rlen
	echo
end
