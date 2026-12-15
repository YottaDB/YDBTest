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
[YDB#1458] Test MUPIP REPLICATE -SOURCE -START with -RENEGOTIATE_INTERVAL values around 35791394 minutes, the
largest value whose value in seconds (2147483640) fits in a signed 32-bit integer. MUPIP should accept 35791394,
and reject a larger value with an error that names the limit. Before the fix, the conversion of a larger value to
seconds overflowed. From 35791395 through 71582788 minutes, MUPIP reported
RENEGOTIATE_INTERVAL [<n>] (in minutes) cannot be less than HEARTBEAT_PERIOD [<n>],
and at 71582789 minutes, MUPIP started the Source Server with a renegotiation interval of 44 seconds.
-----------------------------------------------------------------------------------------------------------------
CAT_EOF
echo

setenv gtm_test_tls TRUE
source $gtm_tst/com/set_tls_env.csh
# com/set_var_tlsparm.csh turns this into -renegotiate_interval=35791394 on the Source Server start command
setenv gtm_test_tls_renegotiate 35791394
# The fifth value is the HEARTBEAT_PERIOD in seconds. 2147483640 is a multiple of 15, so the actual renegotiate
# interval, a whole number of heartbeat periods, equals the input renegotiate interval.
setenv gtm_test_src_connectparams "-connectparams=5,500,5,0,15"
# A plaintext fallback would leave no TLS connection, and the stages below expect TLS
unsetenv gtm_test_plaintext_fallback

$MULTISITE_REPLIC_PREPARE 2
$gtm_tst/com/dbcreate.csh mumps 1 >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif

echo "# Step 1 : start replication from INST1 to INST2. The Source Server of INST1 is started with"
echo "#          mupip replicate -source -start -connectparams=5,500,5,0,15 -tlsid=INSTANCE1 -renegotiate_interval=35791394 ..."
echo "#          expect the Source Server to start"
echo "#          Before the fix, this step passed, with the output below."
$MSR START INST1 INST2 >& start.out
set start_status = $status
get_msrtime	# store timestamp in time_msr
set srclog = SRC_$time_msr.log
# START_<time>.out holds the Source Server start command and its output
set startout = START_$time_msr.out
# Add a space at the end, so the patterns below also match the last qualifier of the command
set srccmd = "`$grep 'replic -source -start' $startout` "
if (("$srccmd" =~ "* -connectparams=5,500,5,0,15 *") && ("$srccmd" =~ "* -tlsid=INSTANCE1 *") \
		&& ("$srccmd" =~ "* -renegotiate_interval=35791394 *")) then
	echo "PASS : the Source Server start command has -connectparams=5,500,5,0,15 -tlsid=INSTANCE1 -renegotiate_interval=35791394"
else
	echo "FAIL : the Source Server start command is [$srccmd]"
endif
if (0 == $start_status) then
	echo "PASS : replication started"
else
	echo "FAIL : replication did not start. See start.out. The subtest does not continue."
	exit 1
endif
echo

echo "# Step 2 : mupip replicate -source -jnlpool -show"
echo "#          expect HEARTBEAT_PERIOD 15, and both the input and the actual renegotiate interval 2147483640 seconds"
echo "#          (0x7FFFFFF8)"
echo "#          Before the fix, this step passed, with the output below."
$MUPIP replicate -source -jnlpool -show >& jnlpool_show1.out
set heartbeat = `$grep "Connect Parms Heartbeat Period" jnlpool_show1.out | $tst_awk '{print $(NF-1)}'`
# A 10-digit value leaves no space between "Actual Renegotiate Interval in seconds" and the value, so check the
# hexadecimal value, the last field, of both intervals
set input_interval = `$grep "Input Renegotiate Interval" jnlpool_show1.out | $tst_awk '{print $NF}'`
set actual_interval = `$grep "Actual Renegotiate Interval" jnlpool_show1.out | $tst_awk '{print $NF}'`
if ("15" == "$heartbeat") then
	echo "PASS : Connect Parms Heartbeat Period is 15"
else
	echo "FAIL : Connect Parms Heartbeat Period is [$heartbeat], not 15. See jnlpool_show1.out."
endif
if ("[0x7FFFFFF8]" == "$input_interval") then
	echo "PASS : Input Renegotiate Interval is 2147483640 [0x7FFFFFF8]"
else
	echo "FAIL : Input Renegotiate Interval is [$input_interval], not [0x7FFFFFF8]. See jnlpool_show1.out."
endif
if ("[0x7FFFFFF8]" == "$actual_interval") then
	echo "PASS : Actual Renegotiate Interval is 2147483640 [0x7FFFFFF8]"
else
	echo "FAIL : Actual Renegotiate Interval is [$actual_interval], not [0x7FFFFFF8]. See jnlpool_show1.out."
endif
echo

echo "# Step 3 : wait for the Source Server to connect to the Receiver Server, then update INST1 with"
echo "#          mumps -run %XCMD 'for i=1:1:1000 set ^x(i)=i', and wait for INST2 to catch up"
echo "#          expect the connection to use TLS, and the Source Server to replicate the updates"
echo "#          Before the fix, this step passed, with the output below."
$gtm_tst/com/wait_for_log.csh -log $srclog -message "Secure communication enabled using TLS/SSL protocol" -duration 300
if ($status) then
	echo "FAIL : the Source Server did not enable TLS in 300 seconds. See $srclog."
else
	echo "PASS : the Source Server enabled TLS"
endif
$gtm_dist/mumps -run %XCMD 'for i=1:1:1000 set ^x(i)=i'
$MSR SYNC INST1 INST2 >& sync.out
if ($status) then
	echo "FAIL : INST2 did not catch up with INST1. See sync.out."
else
	echo "PASS : INST2 caught up with INST1"
endif
echo

# The -secondary qualifier of the Source Server start command in step 1, which names the host and port of INST2
set secondary = `echo "$srccmd" | $tst_awk '{for (i = 1; i <= NF; i++) if ($i ~ /^-secondary=/) print $i}'`
echo "# Step 4 : shut down the Source Server of INST1"
$MSR STOPSRC INST1 INST2 >& stopsrc.out
if ($status) then
	echo "FAIL : the Source Server did not shut down. See stopsrc.out. The subtest does not continue."
	exit 1
else
	echo "PASS : the Source Server shut down"
endif
echo

set stepno = 5
foreach interval (35791395 71582789)
	if (35791395 == $interval) then
		set before1 = "Before the fix, MUPIP reported RENEGOTIATE_INTERVAL [35791395] (in minutes) cannot be less than"
		set before2 = "HEARTBEAT_PERIOD [15], and did not start the Source Server."
	else
		set before1 = "Before the fix, MUPIP started the Source Server, with an input renegotiate interval of 44 seconds"
		set before2 = "and an actual renegotiate interval of 30 seconds."
	endif
	echo "# Step $stepno : mupip replicate -source -start -instsecondary=INSTANCE2 -secondary=... -buffsize=1048576"
	echo "#          -log=src_$interval.log -tlsid=INSTANCE1 -renegotiate_interval=$interval"
	echo "#          expect MUPIP to report that RENEGOTIATE_INTERVAL [$interval] (in minutes) cannot be greater than"
	echo "#          [35791394], and not to start the Source Server"
	echo "#          $before1"
	echo "#          $before2"
	set nonomatch	# The -secondary value can hold [ and ], for example [::1]:port
	$MUPIP replicate -source -start -instsecondary=INSTANCE2 $secondary -buffsize=1048576 -log=src_$interval.log \
		-tlsid=INSTANCE1 -renegotiate_interval=$interval >& start_$interval.out
	unset nonomatch
	$grep -q "^RENEGOTIATE_INTERVAL \[$interval\] (in minutes) cannot be greater than \[35791394\]"'$' start_$interval.out
	if ($status) then
		echo "FAIL : MUPIP did not report that RENEGOTIATE_INTERVAL [$interval] (in minutes) cannot be greater than [35791394]."
		echo "       Output follows."
		cat start_$interval.out
	else
		echo "PASS : MUPIP reported that RENEGOTIATE_INTERVAL [$interval] (in minutes) cannot be greater than [35791394]"
		$gtm_tst/com/check_error_exist.csh start_$interval.out MUPCLIERR
	endif
	$MUPIP replicate -source -checkhealth -instsecondary=INSTANCE2 >& checkhealth_$interval.outx
	if ($status) then
		echo "PASS : no Source Server is running"
	else
		echo "FAIL : a Source Server is running. Shutting it down. See checkhealth_$interval.outx."
		$MUPIP replicate -source -jnlpool -show >& jnlpool_show_$interval.out
		$grep "Renegotiate Interval" jnlpool_show_$interval.out
		$MUPIP replicate -source -shutdown -timeout=0 -instsecondary=INSTANCE2 >& shutdown_$interval.out
	endif
	echo
	@ stepno++
end

echo "# Step $stepno : start the Source Server of INST1 again, with -renegotiate_interval=35791394, and check the data"
echo "#          expect INST2 to have the same data as INST1"
$MSR STARTSRC INST1 INST2 >& startsrc.out
if ($status) then
	echo "FAIL : the Source Server did not start. See startsrc.out."
endif
$gtm_tst/com/dbcheck.csh -extract INST1 INST2 >& dbcheck.out
if ($status) then
	echo "FAIL : dbcheck.csh -extract failed. Output follows."
	cat dbcheck.out
else
	echo "PASS : INST2 has the same data as INST1"
endif
