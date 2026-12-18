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
echo '# [YDB#1421] A long ATTACH handle of a SOCKET device is truncated in $KEY instead of overflowing $KEY  #'
echo "#----------------------------------------------------------------------------------------------------#"
echo
echo '# $KEY holds at most 79 bytes, but an ATTACH handle can be up to 256 bytes long. A SOCKET device OPEN with'
echo '# LISTEN or CONNECT, or a WRITE /WAIT, copied the whole handle into $KEY, which overflowed $KEY for a handle'
echo '# longer than about 70 bytes, and a Release build terminated with "buffer overflow detected".'
echo '#'
echo '# Each check prints PASS or FAIL. Stage 1 fails without the fix (the first handle longer than about 70'
echo '# bytes overflows $KEY). Stage 2 checks that a shorter $KEY that follows a 79-byte $KEY on the'
echo '# same device does not show the end of the longer one; it fails without the fix (the first long handle'
echo '# overflows $KEY) and also fails if $KEY is not null-terminated after the truncating copy. Stage 3 checks the'
echo '# $KEY of a CONNECT and of a WRITE /WAIT for READ on the client socket, with a 100-byte handle.'
echo '#'
echo '# Each stage runs in its own process.'
echo

cp $gtm_tst/$tst/inref/ydb1421.m .

echo '# Stage 1 : OPEN LISTEN (LOCAL and TCP) with ATTACH handles of 1, 60, 64, 100, 200 and 250 bytes'
echo '# Command : $gtm_dist/mumps -run long^ydb1421'
echo '# Before the fix : a LISTEN with a handle of 100 bytes or more overflowed $KEY. Depending on the platform and'
echo '#                  the build, the process terminated at the 100-byte handle (SIG-11, or "buffer overflow'
echo '#                  detected"), or the 100-byte checks failed and the process got SIG-11 at the 200-byte handle'
echo '#                  (r2.06 on x86_64).'
echo '# With the fix   : expect each $KEY to be "LISTENING|<handle>|<socket file or port>" truncated to 79 bytes'
$gtm_dist/mumps -run long^ydb1421
echo

echo '# Stage 2 : a CONNECT and a WRITE /WAIT for READ, each after a LISTEN with a long handle gave a 79-byte $KEY'
echo '# Command : $gtm_dist/mumps -run stale^ydb1421'
echo '# Before the fix : the first LISTEN with a long handle overflowed $KEY. The process terminated there (SIG-11,'
echo '#                  or "buffer overflow detected"), or the two "79-byte $KEY" checks failed (r2.06 on x86_64).'
echo '#                  With the bounded copies but without the terminating null, $KEY kept the end of the 79-byte'
echo '#                  $KEY after the CONNECT and after the WRITE /WAIT, so those two checks failed.'
echo '# With the fix   : expect $KEY to be exactly "ESTABLISHED|c|x.sock" after the CONNECT and'
echo '#                  "READ|<accepted handle>|x.sock" after the WRITE /WAIT'
$gtm_dist/mumps -run stale^ydb1421
echo

echo '# Stage 3 : a CONNECT with a 100-byte handle and a WRITE /WAIT for READ on that client socket, LOCAL and TCP,'
echo '#           and the same over TCP with a 1-byte handle, to show the address part of $KEY'
echo '# Command : $gtm_dist/mumps -run client^ydb1421'
echo '# Before the fix : the CONNECT with the 100-byte handle overflowed $KEY. On aarch64 (r2.06) the process got'
echo '#                  SIG-11 there, so all lines are missing. On x86_64 (r2.06) the overflow went unnoticed and'
echo '#                  the checks passed, as the strncpy() of glibc on x86_64 does not zero-fill a size that large.'
echo '# With the fix   : expect "ESTABLISHED|<handle>|<socket file or 127.0.0.1>" after the CONNECT and'
echo '#                  "READ|<handle>|<socket file or 127.0.0.1>" after the WRITE /WAIT, truncated to 79 bytes'
$gtm_dist/mumps -run client^ydb1421
echo

echo "# Done"
