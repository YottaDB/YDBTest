#!/usr/local/bin/tcsh -f
#################################################################
#								#
# Copyright (c) 2018-2026 YottaDB LLC and/or its subsidiaries.	#
# All rights reserved.						#
#								#
#	This source code contains the intellectual property	#
#	of its copyright holder(s), and is made available	#
#	under a license.  If you do not know the terms of	#
#	the license, please stop and do not read further.	#
#								#
#################################################################

echo "# Test that Device exception handlers are dispatched when Ctrl-C is entered"

setenv TERM xterm
unsetenv gtm_prompt
# Turn on expect debugging using "-d". The debug output would be in expect.dbg in case needed to analyze stray timing failures.
(expect -d $gtm_tst/$tst/u_inref/ctrlchandler.exp > expect.out) >& expect.dbg
if ($status) then
	echo "EXPECT-E-FAIL : expect returned non-zero exit status"
endif
mv expect.out expect.outx	# move .out to .outx to avoid -E- from being caught by test framework
perl $gtm_tst/com/expectsanitize.pl expect.outx > expect_sanitized.outx
# The terminal echoes a <Ctrl-C> as ^C only if the echo is still on when the terminal driver gets to the echo. The driver
# sends SIGINT for the <Ctrl-C> first, and YottaDB can write its output and turn the echo off for the next READ before
# that, so the ^C can be missing or show up at the start of a later line. Remove a ^C at the start of a line, as this
# subtest is about the Ctrl-C handlers and not about that echo.
sed 's/^\^C//' expect_sanitized.outx
