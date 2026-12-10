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

echo "# [YDB#1449] Test a Source Server whose certificate the Receiver Server rejects under TLS 1.3 reads the alert of"
echo "# the Receiver Server, and so falls back to plaintext with -PLAINTEXTFALLBACK, even when the Receiver Server"
echo "# closes the connection before the Source Server sends its next message."
echo "# With TLS 1.3, the Source Server completes its side of the TLS handshake before the Receiver Server checks its"
echo "# certificate. Before the fix, the Receiver Server closed the connection right after the failed handshake, with"
echo "# data from the Source Server still unread, so the connection was reset. The Source Server then got a connection"
echo "# reset error instead of the alert, reconnected with TLS, and did so forever, without a TLS error or a fallback."
echo "# White box test case 419 (WBTEST_TLS_SRC_SLEEP_AFTER_HANDSHAKE) makes the Source Server sleep 500 milliseconds"
echo "# after its side of the TLS handshake, so the Receiver Server always closes the connection first."
echo

setenv gtm_test_tls TRUE
source $gtm_tst/com/set_tls_env.csh
# The Receiver Server rejects every connection, so no update reaches INST2 and the sync before the shutdown would wait
# for a receiver backlog that never drains.
setenv gtm_test_norfsync

$MULTISITE_REPLIC_PREPARE 2
$MULTISITE_REPLIC_ENV
$gtm_tst/com/dbcreate.csh mumps 1 >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif

echo "# Remove the certificate of the TLSID INSTANCE1 from the TLS configuration file of INST1, so the Receiver Server"
echo "# of INST2 rejects the TLS handshake of the Source Server of INST1"
sed -i '/cert.*INSTANCE1.*/d' gtmcrypt.cfg

echo "# Start the Source Server of INST1 with -PLAINTEXTFALLBACK and white box test case 419"
setenv gtm_white_box_test_case_enable 1
setenv gtm_white_box_test_case_number 419	# WBTEST_TLS_SRC_SLEEP_AFTER_HANDSHAKE
setenv gtm_white_box_test_case_count 1
setenv gtm_test_plaintext_fallback
$MSR STARTSRC INST1 INST2 RP
get_msrtime	# store timestamp in time_msr
set srclog = "SRC_${time_msr}.log"
# White box testing is enabled by the mere PRESENCE of the enable variable, so all three must be unsetenv'd
unsetenv gtm_white_box_test_case_enable
unsetenv gtm_white_box_test_case_number
unsetenv gtm_white_box_test_case_count
unsetenv gtm_test_plaintext_fallback

echo "# Start the Receiver Server of INST2 (no plaintext fallback)"
$MSR STARTRCV INST1 INST2
get_msrtime
set rcvlog = "$SEC_SIDE/RCVR_${time_msr}.log"

echo "# Wait for the Source Server of INST1 to fall back to plaintext, and for the Receiver Server of INST2 to reject"
echo "# the plaintext connection with REPLNOTLS"
$gtm_tst/com/wait_for_log.csh -log $srclog -message "Plaintext fallback enabled. Closing and reconnecting without TLS/SSL." -duration 120
$gtm_tst/com/wait_for_log.csh -log $rcvlog -message "REPLNOTLS" -duration 120
$MSR STOP INST1 INST2

echo "# Check the logs"
$grep -q "WBTEST_TLS_SRC_SLEEP_AFTER_HANDSHAKE : sleeping" $srclog
if ($status) then
	echo "FAIL : the Source Server did not sleep after its side of the TLS handshake (white box test case 419)"
else
	echo "PASS : the Source Server slept after its side of the TLS handshake (white box test case 419)"
endif
$grep -q "%YDB-E-TLSHANDSHAKE" $rcvlog
if ($status) then
	echo "FAIL : the Receiver Server did not issue TLSHANDSHAKE as an error"
else
	echo "PASS : the Receiver Server issued TLSHANDSHAKE as an error"
endif
$grep -q "tlsv13 alert certificate required" $srclog
if ($status) then
	echo "FAIL : the Source Server did not read the alert of the Receiver Server (tlsv13 alert certificate required)"
else
	echo "PASS : the Source Server read the alert of the Receiver Server (tlsv13 alert certificate required)"
endif
$grep -q "Plaintext fallback enabled. Closing and reconnecting without TLS/SSL." $srclog
if ($status) then
	echo "FAIL : the Source Server did not fall back to plaintext"
else
	echo "PASS : the Source Server fell back to plaintext"
endif
$grep -q "%YDB-E-REPLNOTLS" $rcvlog
if ($status) then
	echo "FAIL : the Receiver Server did not issue REPLNOTLS as an error"
else
	echo "PASS : the Receiver Server issued REPLNOTLS as an error"
endif
# The logs hold the errors and warnings this subtest expects. Rename them so the error scan skips them.
mv $srclog ${srclog}x
mv $rcvlog ${rcvlog}x
echo

$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
