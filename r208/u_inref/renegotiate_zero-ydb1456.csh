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
-----------------------------------------------------------------------------------------------------------------
[YDB#1456] Test MUPIP REPLICATE -SOURCE -START accepts -RENEGOTIATE_INTERVAL=0, and that the Source Server then
never attempts a TLS renegotiation and schedules none. Before the fix, MUPIP compared the HEARTBEAT_PERIOD of
-CONNECTPARAMS with the interval even when the interval was 0, so MUPIP reported
RENEGOTIATE_INTERVAL [0] (in minutes) cannot be less than HEARTBEAT_PERIOD [<n>],
and did not start the Source Server.
The subtest uses a HEARTBEAT_PERIOD of 4 seconds. If an interval of 0 were treated as the minimum interval of
1 minute, the Source Server would renegotiate 60 seconds after the TLS handshake, so the subtest waits 70 seconds.
-----------------------------------------------------------------------------------------------------------------
CAT_EOF
echo

setenv gtm_test_tls TRUE
source $gtm_tst/com/set_tls_env.csh
# com/set_var_tlsparm.csh turns this into -renegotiate_interval=0 on the Source Server start command
setenv gtm_test_tls_renegotiate 0
# The fifth value is the HEARTBEAT_PERIOD in seconds
setenv gtm_test_src_connectparams "-connectparams=5,500,5,0,4"
# A plaintext fallback would leave no TLS connection to renegotiate
unsetenv gtm_test_plaintext_fallback

$MULTISITE_REPLIC_PREPARE 2
$gtm_tst/com/dbcreate.csh mumps 1 >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif

echo "# Step 1 : start replication from INST1 to INST2. The Source Server of INST1 is started with"
echo "#          mupip replicate -source -start -connectparams=5,500,5,0,4 -tlsid=INSTANCE1 -renegotiate_interval=0 ..."
echo "#          expect the Source Server to start"
$MSR START INST1 INST2 >& start.out
set start_status = $status
get_msrtime	# store timestamp in time_msr
set srclog = SRC_$time_msr.log
# START_<time>.out holds the Source Server start command and its output
set startout = START_$time_msr.out
# Add a space at the end, so the patterns below also match the last qualifier of the command
set srccmd = "`$grep 'replic -source -start' $startout` "
if (("$srccmd" =~ "* -connectparams=5,500,5,0,4 *") && ("$srccmd" =~ "* -tlsid=INSTANCE1 *") \
		&& ("$srccmd" =~ "* -renegotiate_interval=0 *")) then
	echo "PASS : the Source Server start command has -connectparams=5,500,5,0,4 -tlsid=INSTANCE1 -renegotiate_interval=0"
else
	echo "FAIL : the Source Server start command is [$srccmd]"
endif
$grep -q "cannot be less than HEARTBEAT_PERIOD" $startout
if ($status) then
	echo "PASS : MUPIP did not report that RENEGOTIATE_INTERVAL cannot be less than HEARTBEAT_PERIOD"
else
	echo "FAIL : MUPIP reported that RENEGOTIATE_INTERVAL cannot be less than HEARTBEAT_PERIOD. Output follows."
	$grep "cannot be less than HEARTBEAT_PERIOD" $startout
endif
if (0 == $start_status) then
	echo "PASS : replication started"
else
	echo "FAIL : replication did not start. See start.out. The subtest does not continue."
	exit 1
endif
echo

echo "# Step 2 : mupip replicate -source -jnlpool -show"
echo "#          expect HEARTBEAT_PERIOD 4, and both the input and the actual renegotiate interval 0"
$MUPIP replicate -source -jnlpool -show >& jnlpool_show1.out
set heartbeat = `$grep "Connect Parms Heartbeat Period" jnlpool_show1.out | $tst_awk '{print $(NF-1)}'`
set input_interval = `$grep "Input Renegotiate Interval" jnlpool_show1.out | $tst_awk '{print $(NF-1)}'`
set actual_interval = `$grep "Actual Renegotiate Interval" jnlpool_show1.out | $tst_awk '{print $(NF-1)}'`
if ("4" == "$heartbeat") then
	echo "PASS : Connect Parms Heartbeat Period is 4"
else
	echo "FAIL : Connect Parms Heartbeat Period is [$heartbeat], not 4. See jnlpool_show1.out."
endif
if ("0" == "$input_interval") then
	echo "PASS : Input Renegotiate Interval is 0"
else
	echo "FAIL : Input Renegotiate Interval is [$input_interval], not 0. See jnlpool_show1.out."
endif
if ("0" == "$actual_interval") then
	echo "PASS : Actual Renegotiate Interval is 0"
else
	echo "FAIL : Actual Renegotiate Interval is [$actual_interval], not 0. See jnlpool_show1.out."
endif
echo

echo "# Step 3 : wait for the Source Server to connect to the Receiver Server"
echo "#          expect the connection to use TLS"
$gtm_tst/com/wait_for_log.csh -log $srclog -message "Secure communication enabled using TLS/SSL protocol" -duration 300
if ($status) then
	echo "FAIL : the Source Server did not enable TLS in 300 seconds. See $srclog."
else
	echo "PASS : the Source Server enabled TLS"
endif
echo

echo "# Step 4 : wait 70 seconds (about 17 heartbeats), then mupip replicate -source -jnlpool -show"
echo "#          expect no renegotiation in the Source Server log, the number of renegotiations to be 0, and no"
echo "#          renegotiation to be scheduled (Next Renegotiate Time 0)"
sleep 70
$grep -q "REPL_RENEG_ACK_ME" $srclog
if ($status) then
	echo "PASS : the Source Server did not ask the Receiver Server for a renegotiation (no REPL_RENEG_ACK_ME)"
else
	echo "FAIL : the Source Server asked the Receiver Server for a renegotiation. See $srclog."
endif
$MUPIP replicate -source -jnlpool -show >& jnlpool_show2.out
set num_renegotiations = `$grep "Number of TLS/SSL renegotiations" jnlpool_show2.out | $tst_awk '{print $(NF-1)}'`
if ("0" == "$num_renegotiations") then
	echo "PASS : Number of TLS/SSL renegotiations is 0"
else
	echo "FAIL : Number of TLS/SSL renegotiations is [$num_renegotiations], not 0. See jnlpool_show2.out."
endif
# The value is a date and time when a renegotiation is scheduled, and 0 otherwise
set next_renegotiate_time = `$grep "Next Renegotiate Time" jnlpool_show2.out | $tst_awk '{print $NF}'`
if ("0" == "$next_renegotiate_time") then
	echo "PASS : Next Renegotiate Time is 0"
else
	echo "FAIL : Next Renegotiate Time is [$next_renegotiate_time], not 0. See jnlpool_show2.out."
endif
echo

echo "# Step 5 : update INST1 with mumps -run %XCMD 'for i=1:1:1000 set ^x(i)=i', and wait for INST2 to catch up"
echo "#          expect INST2 to have the same data as INST1"
$gtm_dist/mumps -run %XCMD 'for i=1:1:1000 set ^x(i)=i'
$MSR SYNC INST1 INST2 >& sync.out
$gtm_tst/com/dbcheck.csh -extract INST1 INST2 >& dbcheck.out
if ($status) then
	echo "FAIL : dbcheck.csh -extract failed. Output follows."
	cat dbcheck.out
else
	echo "PASS : INST2 has the same data as INST1"
endif
