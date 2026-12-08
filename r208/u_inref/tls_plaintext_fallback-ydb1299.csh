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

cat << CAT_EOF | sed 's/^/# /;'
-----------------------------------------------------------------------------------------------------------
Test the "plaintext-fallback" option of the TLS configuration file and the -[NO]PLAINTEXTFALLBACK qualifier
of the replication servers (YDB#1299):
1. -NOPLAINTEXTFALLBACK overrides a configuration file that allows a plaintext fallback, at the top level or in a TLSID's section
2. The configuration file option applies to TLSCONVSOCK
3. The configuration file option applies to REPLNOTLS on a server's first connection, for both servers
4. A TLSID's "plaintext-fallback" setting overrides the top level one, 0 over 1 and 1 over 0, also where no TLS socket exists
5. -PLAINTEXTFALLBACK overrides a TLSID's section that does not allow a plaintext fallback
6. "plaintext-fallback: 0;" at the top level does not allow a plaintext fallback
7. Every combination of the top level setting, the TLSID's setting and the qualifier that stages 1 to 10 do not cover
-----------------------------------------------------------------------------------------------------------
CAT_EOF
echo

setenv gtm_test_tls TRUE
source $gtm_tst/com/set_tls_env.csh
# Skip the sync before each shutdown, which waits for a receiver backlog of 0. With test_replic_suppl_type 1 (a
# supplementary instance that accepts updates), the Update Process waits for the Receiver Server to write
# read_jnl_seqno, and the Receiver Server does so only after the REPLNOTLS check of a connection. Stage 5 expects that
# check to close every connection, so the backlog would stay at 1. The subtest makes no updates.
setenv gtm_test_norfsync

$MULTISITE_REPLIC_PREPARE 2
$MULTISITE_REPLIC_ENV

echo "# Create a database"
$gtm_tst/com/dbcreate.csh mumps 1 >& dbcreate.out
echo

# Keep the initial configuration files of both sides, so each stage starts from them
cp gtmcrypt.cfg gtmcrypt-bak.cfg
cp $SEC_SIDE/gtmcrypt.cfg $SEC_SIDE/gtmcrypt-bak.cfg

set chk = "$gtm_tst/$tst/u_inref/tls_plaintext_fallback_check-ydb1299.csh"

#########################################################################################################################
echo "# Stage 1 : -NOPLAINTEXTFALLBACK overrides 'plaintext-fallback: 1;' in the configuration file"
echo "# Config  : 'plaintext-fallback: 1;' at the top level of the tls section, on both sides. The Source Server's"
echo "#           TLSID has no certificate, so the Receiver Server rejects the TLS handshake"
echo "# Command : Source Server started with -tlsid=INSTANCE1 -plaintextfallback, so it falls back to plaintext"
echo "#           Receiver Server started with -tlsid=INSTANCE2 -noplaintextfallback"
echo "# Before the fix : the Receiver Server issued TLSHANDSHAKE as a warning and fell back to plaintext, because the"
echo "#                  qualifier and the configuration file were OR'd together"
echo "# With the fix   : expect TLSHANDSHAKE as an error and no fallback. When the Source Server reconnects in"
echo "#                  plaintext, expect REPLNOTLS as an error, and again no fallback"
cp gtmcrypt-bak.cfg gtmcrypt.cfg
cp $SEC_SIDE/gtmcrypt-bak.cfg $SEC_SIDE/gtmcrypt.cfg
sed -i '/^tls: {/a\	plaintext-fallback: 1;' gtmcrypt.cfg
sed -i '/^tls: {/a\	plaintext-fallback: 1;' $SEC_SIDE/gtmcrypt.cfg
sed -i '/cert.*INSTANCE1.*/d' gtmcrypt.cfg
setenv gtm_test_plaintext_fallback
$MSR STARTSRC INST1 INST2 RP
get_msrtime
set srclog = "SRC_${time_msr}.log"
unsetenv gtm_test_plaintext_fallback
setenv gtm_test_noplaintext_fallback
$MSR STARTRCV INST1 INST2
get_msrtime
set rcvlog = "$SEC_SIDE/RCVR_${time_msr}.log"
unsetenv gtm_test_noplaintext_fallback
$gtm_tst/com/wait_for_log.csh -log $rcvlog -message "REPLNOTLS" -count 1 -duration 120
$MSR STOP INST1 INST2
$chk $rcvlog "-E-TLSHANDSHAKE" some "Receiver Server issued TLSHANDSHAKE as an error"
$chk $rcvlog "-W-TLSHANDSHAKE" none "Receiver Server did not issue TLSHANDSHAKE as a warning"
$chk $rcvlog "-E-REPLNOTLS" some "Receiver Server issued REPLNOTLS as an error"
$chk $rcvlog "-W-REPLNOTLS" none "Receiver Server did not issue REPLNOTLS as a warning"
$chk $rcvlog "Plaintext fallback enabled" none "Receiver Server did not fall back to plaintext"
# The logs hold the errors and warnings this stage expects. Rename them so the error scan skips them.
mv $rcvlog ${rcvlog}x
mv $srclog ${srclog}x
echo

#########################################################################################################################
echo "# Stage 2 : 'plaintext-fallback: 1;' in the configuration file applies to TLSCONVSOCK"
echo "# Config  : 'plaintext-fallback: 1;' at the top level of the tls section, on both sides. The Receiver Server's"
echo "#           TLSID has verify-mode SSL_VERIFY_FAIL_IF_NO_PEER_CERT without SSL_VERIFY_PEER, so the Receiver"
echo "#           Server cannot create a TLS socket"
echo "# Command : Source Server started with -tlsid=INSTANCE1, Receiver Server started with -tlsid=INSTANCE2"
echo "# Before the fix : the Receiver Server issued TLSCONVSOCK as an error and terminated"
echo "# With the fix   : expect TLSCONVSOCK as a warning and a fallback to plaintext. Expect the Source Server, whose"
echo "#                  configuration also allows a fallback, to issue REPLNOTLS as a warning"
cp gtmcrypt-bak.cfg gtmcrypt.cfg
cp $SEC_SIDE/gtmcrypt-bak.cfg $SEC_SIDE/gtmcrypt.cfg
sed -i '/^tls: {/a\	plaintext-fallback: 1;' gtmcrypt.cfg
sed -i '/^tls: {/a\	plaintext-fallback: 1;' $SEC_SIDE/gtmcrypt.cfg
sed -i '/^.*INSTANCE2: {/a\		verify-mode: "SSL_VERIFY_FAIL_IF_NO_PEER_CERT";' $SEC_SIDE/gtmcrypt.cfg
$MSR STARTSRC INST1 INST2 RP
get_msrtime
set srclog = "SRC_${time_msr}.log"
$MSR STARTRCV INST1 INST2
get_msrtime
set rcvlog = "$SEC_SIDE/RCVR_${time_msr}.log"
$gtm_tst/com/wait_for_log.csh -log $srclog -message "REPLNOTLS" -count 1 -duration 120
$MSR STOP INST1 INST2
$chk $rcvlog "-W-TLSCONVSOCK" some "Receiver Server issued TLSCONVSOCK as a warning"
$chk $rcvlog "-E-TLSCONVSOCK" none "Receiver Server did not issue TLSCONVSOCK as an error"
$chk $rcvlog "Plaintext fallback enabled" some "Receiver Server fell back to plaintext"
$chk $srclog "-W-REPLNOTLS" some "Source Server issued REPLNOTLS as a warning"
$chk $srclog "-E-REPLNOTLS" none "Source Server did not issue REPLNOTLS as an error"
mv $rcvlog ${rcvlog}x
mv $srclog ${srclog}x
echo

#########################################################################################################################
echo "# Stage 3 : 'plaintext-fallback: 1;' in the configuration file applies to REPLNOTLS on the Receiver Server's first"
echo "#           connection"
echo "# Config  : 'plaintext-fallback: 1;' at the top level of the tls section, on the Receiver Server's side"
echo "# Command : Source Server started without -tlsid, Receiver Server started with -tlsid=INSTANCE2"
echo "# Before the fix : the Receiver Server issued REPLNOTLS as an error and closed every connection"
echo "# With the fix   : expect REPLNOTLS as a warning and a fallback to plaintext"
cp gtmcrypt-bak.cfg gtmcrypt.cfg
cp $SEC_SIDE/gtmcrypt-bak.cfg $SEC_SIDE/gtmcrypt.cfg
sed -i '/^tls: {/a\	plaintext-fallback: 1;' $SEC_SIDE/gtmcrypt.cfg
setenv gtm_test_tls FALSE
$MSR STARTSRC INST1 INST2 RP
get_msrtime
set srclog = "SRC_${time_msr}.log"
setenv gtm_test_tls TRUE
$MSR STARTRCV INST1 INST2
get_msrtime
set rcvlog = "$SEC_SIDE/RCVR_${time_msr}.log"
$gtm_tst/com/wait_for_log.csh -log $rcvlog -message "Plaintext fallback enabled" -count 1 -duration 120
$MSR STOP INST1 INST2
$chk $rcvlog "-W-REPLNOTLS" some "Receiver Server issued REPLNOTLS as a warning"
$chk $rcvlog "-E-REPLNOTLS" none "Receiver Server did not issue REPLNOTLS as an error"
$chk $rcvlog "Plaintext fallback enabled" some "Receiver Server fell back to plaintext"
mv $rcvlog ${rcvlog}x
echo

#########################################################################################################################
echo "# Stage 4 : 'plaintext-fallback: 1;' in the configuration file applies to REPLNOTLS on the Source Server's first"
echo "#           connection"
echo "# Config  : 'plaintext-fallback: 1;' at the top level of the tls section, on the Source Server's side"
echo "# Command : Source Server started with -tlsid=INSTANCE1, Receiver Server started without -tlsid"
echo "# Before the fix : the Source Server issued REPLNOTLS as an error and terminated"
echo "# With the fix   : expect REPLNOTLS as a warning, and the Source Server to stay alive"
cp gtmcrypt-bak.cfg gtmcrypt.cfg
cp $SEC_SIDE/gtmcrypt-bak.cfg $SEC_SIDE/gtmcrypt.cfg
sed -i '/^tls: {/a\	plaintext-fallback: 1;' gtmcrypt.cfg
$MSR STARTSRC INST1 INST2 RP
get_msrtime
set srclog = "SRC_${time_msr}.log"
setenv gtm_test_tls FALSE
$MSR STARTRCV INST1 INST2
get_msrtime
set rcvlog = "$SEC_SIDE/RCVR_${time_msr}.log"
setenv gtm_test_tls TRUE
$gtm_tst/com/wait_for_log.csh -log $srclog -message "REPLNOTLS" -count 1 -duration 120
$gtm_exe/mupip replicate -source -checkhealth -instsecondary=$gtm_test_cur_sec_name >& checkhealth_stage4.out
$chk checkhealth_stage4.out "Source server is alive" some "Source Server is alive"
$MSR STOP INST1 INST2
$chk $srclog "-W-REPLNOTLS" some "Source Server issued REPLNOTLS as a warning"
$chk $srclog "-E-REPLNOTLS" none "Source Server did not issue REPLNOTLS as an error"
mv $srclog ${srclog}x
echo

#########################################################################################################################
echo "# Stage 5 : 'plaintext-fallback: 0;' in a TLSID's section overrides 'plaintext-fallback: 1;' at the top level"
echo "# Config  : 'plaintext-fallback: 1;' at the top level of the tls section, and 'plaintext-fallback: 0;' in the"
echo "#           INSTANCE2 section, on the Receiver Server's side"
echo "# Command : Source Server started without -tlsid, Receiver Server started with -tlsid=INSTANCE2"
echo "# Before the fix : the same result"
echo "# With the fix   : expect REPLNOTLS as an error and no fallback"
cp gtmcrypt-bak.cfg gtmcrypt.cfg
cp $SEC_SIDE/gtmcrypt-bak.cfg $SEC_SIDE/gtmcrypt.cfg
sed -i '/^tls: {/a\	plaintext-fallback: 1;' $SEC_SIDE/gtmcrypt.cfg
sed -i '/^.*INSTANCE2: {/a\		plaintext-fallback: 0;' $SEC_SIDE/gtmcrypt.cfg
setenv gtm_test_tls FALSE
$MSR STARTSRC INST1 INST2 RP
get_msrtime
set srclog = "SRC_${time_msr}.log"
setenv gtm_test_tls TRUE
$MSR STARTRCV INST1 INST2
get_msrtime
set rcvlog = "$SEC_SIDE/RCVR_${time_msr}.log"
$gtm_tst/com/wait_for_log.csh -log $rcvlog -message "REPLNOTLS" -count 2 -duration 120
$MSR STOP INST1 INST2
$chk $rcvlog "-E-REPLNOTLS" some "Receiver Server issued REPLNOTLS as an error"
$chk $rcvlog "-W-REPLNOTLS" none "Receiver Server did not issue REPLNOTLS as a warning"
$chk $rcvlog "Plaintext fallback enabled" none "Receiver Server did not fall back to plaintext"
mv $rcvlog ${rcvlog}x
echo

#########################################################################################################################
echo "# Stage 6 : 'plaintext-fallback: 1;' in a TLSID's section applies without a top level setting"
echo "# Config  : 'plaintext-fallback: 1;' in the INSTANCE2 section only, on the Receiver Server's side"
echo "# Command : Source Server started without -tlsid, Receiver Server started with -tlsid=INSTANCE2"
echo "# Before the fix : the Receiver Server issued REPLNOTLS as an error and closed every connection"
echo "# With the fix   : expect REPLNOTLS as a warning and a fallback to plaintext"
cp gtmcrypt-bak.cfg gtmcrypt.cfg
cp $SEC_SIDE/gtmcrypt-bak.cfg $SEC_SIDE/gtmcrypt.cfg
sed -i '/^.*INSTANCE2: {/a\		plaintext-fallback: 1;' $SEC_SIDE/gtmcrypt.cfg
setenv gtm_test_tls FALSE
$MSR STARTSRC INST1 INST2 RP
get_msrtime
set srclog = "SRC_${time_msr}.log"
setenv gtm_test_tls TRUE
$MSR STARTRCV INST1 INST2
get_msrtime
set rcvlog = "$SEC_SIDE/RCVR_${time_msr}.log"
$gtm_tst/com/wait_for_log.csh -log $rcvlog -message "Plaintext fallback enabled" -count 1 -duration 120
$MSR STOP INST1 INST2
$chk $rcvlog "-W-REPLNOTLS" some "Receiver Server issued REPLNOTLS as a warning"
$chk $rcvlog "-E-REPLNOTLS" none "Receiver Server did not issue REPLNOTLS as an error"
$chk $rcvlog "Plaintext fallback enabled" some "Receiver Server fell back to plaintext"
mv $rcvlog ${rcvlog}x
echo

#########################################################################################################################
echo "# Stage 7 : -PLAINTEXTFALLBACK overrides 'plaintext-fallback: 0;' in a TLSID's section"
echo "# Config  : 'plaintext-fallback: 0;' in the INSTANCE2 section, on the Receiver Server's side"
echo "# Command : Source Server started without -tlsid, Receiver Server started with -tlsid=INSTANCE2 -plaintextfallback"
echo "# Before the fix : the same result"
echo "# With the fix   : expect REPLNOTLS as a warning and a fallback to plaintext"
cp gtmcrypt-bak.cfg gtmcrypt.cfg
cp $SEC_SIDE/gtmcrypt-bak.cfg $SEC_SIDE/gtmcrypt.cfg
sed -i '/^.*INSTANCE2: {/a\		plaintext-fallback: 0;' $SEC_SIDE/gtmcrypt.cfg
setenv gtm_test_tls FALSE
$MSR STARTSRC INST1 INST2 RP
get_msrtime
set srclog = "SRC_${time_msr}.log"
setenv gtm_test_tls TRUE
setenv gtm_test_plaintext_fallback
$MSR STARTRCV INST1 INST2
get_msrtime
set rcvlog = "$SEC_SIDE/RCVR_${time_msr}.log"
unsetenv gtm_test_plaintext_fallback
$gtm_tst/com/wait_for_log.csh -log $rcvlog -message "Plaintext fallback enabled" -count 1 -duration 120
$MSR STOP INST1 INST2
$chk $rcvlog "-W-REPLNOTLS" some "Receiver Server issued REPLNOTLS as a warning"
$chk $rcvlog "-E-REPLNOTLS" none "Receiver Server did not issue REPLNOTLS as an error"
$chk $rcvlog "Plaintext fallback enabled" some "Receiver Server fell back to plaintext"
mv $rcvlog ${rcvlog}x
echo

#########################################################################################################################
echo "# Stage 8 : 'plaintext-fallback: 1;' in a TLSID's section overrides 'plaintext-fallback: 0;' at the top level"
echo "# Config  : 'plaintext-fallback: 0;' at the top level of the tls section, and 'plaintext-fallback: 1;' in the"
echo "#           INSTANCE2 section, on the Receiver Server's side"
echo "# Command : Source Server started without -tlsid, Receiver Server started with -tlsid=INSTANCE2"
echo "# Before the fix : the Receiver Server issued REPLNOTLS as an error and closed every connection"
echo "# With the fix   : expect REPLNOTLS as a warning and a fallback to plaintext"
cp gtmcrypt-bak.cfg gtmcrypt.cfg
cp $SEC_SIDE/gtmcrypt-bak.cfg $SEC_SIDE/gtmcrypt.cfg
sed -i '/^tls: {/a\	plaintext-fallback: 0;' $SEC_SIDE/gtmcrypt.cfg
sed -i '/^.*INSTANCE2: {/a\		plaintext-fallback: 1;' $SEC_SIDE/gtmcrypt.cfg
setenv gtm_test_tls FALSE
$MSR STARTSRC INST1 INST2 RP
get_msrtime
set srclog = "SRC_${time_msr}.log"
setenv gtm_test_tls TRUE
$MSR STARTRCV INST1 INST2
get_msrtime
set rcvlog = "$SEC_SIDE/RCVR_${time_msr}.log"
$gtm_tst/com/wait_for_log.csh -log $rcvlog -message "Plaintext fallback enabled" -count 1 -duration 120
$MSR STOP INST1 INST2
$chk $rcvlog "-W-REPLNOTLS" some "Receiver Server issued REPLNOTLS as a warning"
$chk $rcvlog "-E-REPLNOTLS" none "Receiver Server did not issue REPLNOTLS as an error"
$chk $rcvlog "Plaintext fallback enabled" some "Receiver Server fell back to plaintext"
mv $rcvlog ${rcvlog}x
echo

#########################################################################################################################
echo "# Stage 9 : 'plaintext-fallback: 0;' at the top level does not allow a fallback"
echo "# Config  : 'plaintext-fallback: 0;' at the top level of the tls section, and no setting in the INSTANCE2 section,"
echo "#           on the Receiver Server's side"
echo "# Command : Source Server started without -tlsid, Receiver Server started with -tlsid=INSTANCE2"
echo "# Before the fix : the same result"
echo "# With the fix   : expect REPLNOTLS as an error and no fallback"
cp gtmcrypt-bak.cfg gtmcrypt.cfg
cp $SEC_SIDE/gtmcrypt-bak.cfg $SEC_SIDE/gtmcrypt.cfg
sed -i '/^tls: {/a\	plaintext-fallback: 0;' $SEC_SIDE/gtmcrypt.cfg
setenv gtm_test_tls FALSE
$MSR STARTSRC INST1 INST2 RP
get_msrtime
set srclog = "SRC_${time_msr}.log"
setenv gtm_test_tls TRUE
$MSR STARTRCV INST1 INST2
get_msrtime
set rcvlog = "$SEC_SIDE/RCVR_${time_msr}.log"
$gtm_tst/com/wait_for_log.csh -log $rcvlog -message "REPLNOTLS" -count 2 -duration 120
$MSR STOP INST1 INST2
$chk $rcvlog "-E-REPLNOTLS" some "Receiver Server issued REPLNOTLS as an error"
$chk $rcvlog "-W-REPLNOTLS" none "Receiver Server did not issue REPLNOTLS as a warning"
$chk $rcvlog "Plaintext fallback enabled" none "Receiver Server did not fall back to plaintext"
mv $rcvlog ${rcvlog}x
echo

#########################################################################################################################
echo "# Stage 10 : -NOPLAINTEXTFALLBACK overrides 'plaintext-fallback: 1;' in a TLSID's section"
echo "# Config   : 'plaintext-fallback: 1;' at the top level of the tls section on the Source Server's side, and in the"
echo "#            INSTANCE2 section only on the Receiver Server's side. The Source Server's TLSID has no certificate, so"
echo "#            the Receiver Server rejects the TLS handshake"
echo "# Command  : Source Server started with -tlsid=INSTANCE1 -plaintextfallback, so it falls back to plaintext"
echo "#            Receiver Server started with -tlsid=INSTANCE2 -noplaintextfallback"
echo "# Before the fix : the Receiver Server issued TLSHANDSHAKE as a warning and fell back to plaintext, because the"
echo "#                  qualifier and the configuration file were OR'd together"
echo "# With the fix   : expect TLSHANDSHAKE as an error and no fallback. When the Source Server reconnects in"
echo "#                  plaintext, expect REPLNOTLS as an error, and again no fallback"
cp gtmcrypt-bak.cfg gtmcrypt.cfg
cp $SEC_SIDE/gtmcrypt-bak.cfg $SEC_SIDE/gtmcrypt.cfg
sed -i '/^tls: {/a\	plaintext-fallback: 1;' gtmcrypt.cfg
sed -i '/^.*INSTANCE2: {/a\		plaintext-fallback: 1;' $SEC_SIDE/gtmcrypt.cfg
sed -i '/cert.*INSTANCE1.*/d' gtmcrypt.cfg
setenv gtm_test_plaintext_fallback
$MSR STARTSRC INST1 INST2 RP
get_msrtime
set srclog = "SRC_${time_msr}.log"
unsetenv gtm_test_plaintext_fallback
setenv gtm_test_noplaintext_fallback
$MSR STARTRCV INST1 INST2
get_msrtime
set rcvlog = "$SEC_SIDE/RCVR_${time_msr}.log"
unsetenv gtm_test_noplaintext_fallback
$gtm_tst/com/wait_for_log.csh -log $rcvlog -message "REPLNOTLS" -count 1 -duration 120
$MSR STOP INST1 INST2
$chk $rcvlog "-E-TLSHANDSHAKE" some "Receiver Server issued TLSHANDSHAKE as an error"
$chk $rcvlog "-W-TLSHANDSHAKE" none "Receiver Server did not issue TLSHANDSHAKE as a warning"
$chk $rcvlog "-E-REPLNOTLS" some "Receiver Server issued REPLNOTLS as an error"
$chk $rcvlog "-W-REPLNOTLS" none "Receiver Server did not issue REPLNOTLS as a warning"
$chk $rcvlog "Plaintext fallback enabled" none "Receiver Server did not fall back to plaintext"
mv $rcvlog ${rcvlog}x
mv $srclog ${srclog}x
echo

#########################################################################################################################
echo "# Stage 11 : the combinations of the top level setting, the TLSID's setting and the qualifier that stages 1 to 10"
echo "#            do not cover"
echo "# Config   : each combination below, on the Receiver Server's side. The qualifier, when given, is the one the"
echo "#            Receiver Server is started with. The setting that applies is the qualifier when given, else the"
echo "#            setting in the INSTANCE2 section, else the top level setting, else no fallback"
echo "# Command  : Source Server started without -tlsid, Receiver Server started with -tlsid=INSTANCE2"
echo "# Before the fix : the combinations where the qualifier and the configuration file setting disagree, and those"
echo "#                  where only the INSTANCE2 section allows a fallback, gave a different result"
echo "# With the fix   : expect REPLNOTLS as a warning and a fallback where the setting that applies is 1 or"
echo "#                  -PLAINTEXTFALLBACK, else REPLNOTLS as an error and no fallback"
# Each entry : top level setting, INSTANCE2 setting, qualifier, expected outcome ("-" means not set)
foreach combo ("- 0 - nofallback" "0 0 - nofallback" "1 1 - fallback"						\
		"- 1 PLAINTEXTFALLBACK fallback" "0 - PLAINTEXTFALLBACK fallback"				\
		"0 0 PLAINTEXTFALLBACK fallback" "0 1 PLAINTEXTFALLBACK fallback"				\
		"1 0 PLAINTEXTFALLBACK fallback" "1 1 PLAINTEXTFALLBACK fallback"				\
		"- - NOPLAINTEXTFALLBACK nofallback" "- 0 NOPLAINTEXTFALLBACK nofallback"			\
		"0 - NOPLAINTEXTFALLBACK nofallback" "0 0 NOPLAINTEXTFALLBACK nofallback"			\
		"0 1 NOPLAINTEXTFALLBACK nofallback" "1 0 NOPLAINTEXTFALLBACK nofallback"			\
		"1 1 NOPLAINTEXTFALLBACK nofallback")
	set c = ($combo)
	echo "# Top level : $c[1], INSTANCE2 section : $c[2], qualifier : $c[3]. Expect : $c[4]"
	cp gtmcrypt-bak.cfg gtmcrypt.cfg
	cp $SEC_SIDE/gtmcrypt-bak.cfg $SEC_SIDE/gtmcrypt.cfg
	if ("-" != "$c[1]") sed -i "/^tls: {/a\	plaintext-fallback: $c[1];" $SEC_SIDE/gtmcrypt.cfg
	if ("-" != "$c[2]") sed -i "/^.*INSTANCE2: {/a\		plaintext-fallback: $c[2];" $SEC_SIDE/gtmcrypt.cfg
	setenv gtm_test_tls FALSE
	$MSR STARTSRC INST1 INST2 RP >& startsrc_stage11.out
	get_msrtime
	set srclog = "SRC_${time_msr}.log"
	setenv gtm_test_tls TRUE
	if ("PLAINTEXTFALLBACK" == "$c[3]") setenv gtm_test_plaintext_fallback
	if ("NOPLAINTEXTFALLBACK" == "$c[3]") setenv gtm_test_noplaintext_fallback
	$MSR STARTRCV INST1 INST2 >& startrcv_stage11.out
	get_msrtime
	set rcvlog = "$SEC_SIDE/RCVR_${time_msr}.log"
	unsetenv gtm_test_plaintext_fallback gtm_test_noplaintext_fallback
	if ("fallback" == "$c[4]") then
		$gtm_tst/com/wait_for_log.csh -log $rcvlog -message "Plaintext fallback enabled" -count 1 -duration 120
	else
		$gtm_tst/com/wait_for_log.csh -log $rcvlog -message "REPLNOTLS" -count 2 -duration 120
	endif
	$MSR STOP INST1 INST2 >& stop_stage11.out
	if ("fallback" == "$c[4]") then
		$chk $rcvlog "-W-REPLNOTLS" some "Receiver Server issued REPLNOTLS as a warning"
		$chk $rcvlog "-E-REPLNOTLS" none "Receiver Server did not issue REPLNOTLS as an error"
		$chk $rcvlog "Plaintext fallback enabled" some "Receiver Server fell back to plaintext"
	else
		$chk $rcvlog "-E-REPLNOTLS" some "Receiver Server issued REPLNOTLS as an error"
		$chk $rcvlog "-W-REPLNOTLS" none "Receiver Server did not issue REPLNOTLS as a warning"
		$chk $rcvlog "Plaintext fallback enabled" none "Receiver Server did not fall back to plaintext"
	endif
	mv $rcvlog ${rcvlog}x
end
echo

cp gtmcrypt-bak.cfg gtmcrypt.cfg
cp $SEC_SIDE/gtmcrypt-bak.cfg $SEC_SIDE/gtmcrypt.cfg
$gtm_tst/com/dbcheck.csh >& dbcheck.out
