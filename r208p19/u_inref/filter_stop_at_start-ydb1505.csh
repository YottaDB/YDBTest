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
echo "#----------------------------------------------------------------------------------------------------------------#"
echo "# [YDB#1505] Test a replication server does not exit if its filter is stopped while the server starts the filter #"
echo "#----------------------------------------------------------------------------------------------------------------#"
echo
echo '# MUPIP REPLICATE -STOPRECEIVERFILTER and -STOPSOURCEFILTER clear the filter command in shared memory. A server that was'
echo '# starting the filter at that time could read the command as empty after it had already decided to start the filter.'
echo '#'
echo '# White-box case 430 (WBTEST_FILTER_STOP_AT_START) makes a server that is about to start the filter wait until the filter'
echo '# command in shared memory is cleared. Each stage starts a server with a filter and that white-box case, stops the filter,'
echo '# and checks that the server stops the filter and stays alive.'
echo '#'
echo '# Before the fix : the server issues a REPLFILTER error (Null filter command specified) and exits'
echo '# With the fix   : the server starts the filter, stops the filter, and continues without a filter'
echo

# One region, and no random fake ENOSPC, which would freeze the instance
setenv gtm_test_spanreg 0
setenv gtm_test_jnl NON_SETJNL
setenv gtm_test_fake_enospc 0
unsetenv gtm_db_counter_sem_incr	# the instance file is created without -qdbrundown
setenv gtm_repl_instance mumps.repl
echo "setenv gtm_test_spanreg 0"		>> settings.csh
echo "setenv gtm_test_jnl NON_SETJNL"		>> settings.csh
echo "setenv gtm_test_fake_enospc 0"		>> settings.csh
echo "unsetenv gtm_db_counter_sem_incr"		>> settings.csh
echo "setenv gtm_repl_instance mumps.repl"	>> settings.csh
$gtm_tst/com/dbcreate.csh mumps >&! dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
# The receiver server listens on the first port. The source server connects to the second port, where nothing listens.
source $gtm_tst/com/portno_acquire.csh >>& portno.out
set rcvport = $portno
source $gtm_tst/com/portno_acquire.csh >>& portno.out
set srcport = $portno
set filter = '"'"$gtm_dist/mumps -run ^extfilter"'"'

echo '# Set up replication'
echo '# Command : $MUPIP replicate -instance_create -name=INSTA'
$MUPIP replicate -instance_create -name=INSTA >&! instcreate.out
set stat1 = $status
echo '# Command : $MUPIP set -replication=on -region DEFAULT'
$MUPIP set -replication=on -region DEFAULT >&! setrepl.out
set stat2 = $status
if ((0 == $stat1) && (0 == $stat2)) then
	echo "PASS : the instance file was created and replication is on"
else
	echo "FAIL : the replication setup failed - see instcreate.out and setrepl.out"
	cat instcreate.out setrepl.out
endif
echo

foreach server (receiver source)
	if ("receiver" == $server) then
		echo '# Stage 1 : stop the filter of a receiver server while the receiver server starts the filter'
		echo '# Command : $MUPIP replicate -source -start -passive -instsecondary=INSTB -log=passive.log'
		$MUPIP replicate -source -start -passive -instsecondary=INSTB -log=passive.log >&! passive.out
		if (0 != $status) then
			echo "FAIL : the passive source server did not start. Output follows."
			cat passive.out
		endif
		set qual = "-receiver"
		set stopqual = "-stopreceiverfilter"
		set startqual = "-listenport=$rcvport"
		set showqual = "-listenport=<port>"
		set alive = "Receiver server is alive"
	else
		echo '# Stage 2 : stop the filter of a source server while the source server starts the filter'
		set qual = "-source"
		set stopqual = "-instsecondary=INSTC -stopsourcefilter"
		set startqual = "-secondary=${tst_org_host}:$srcport -instsecondary=INSTC"
		set showqual = "-secondary=<host>:<port> -instsecondary=INSTC"
		set alive = "Source server is alive"
	endif
	set log = $server.log
	echo '# Command : $MUPIP replicate '"$qual -start $showqual -log=$log"' -filter="$gtm_dist/mumps -run ^extfilter"'
	setenv filterlog extout_$server.log	# used by extfilter.m
	setenv gtm_white_box_test_case_enable 1
	setenv gtm_white_box_test_case_number 430
	$MUPIP replicate $qual -start $startqual -log=$log -filter="$filter" >&! ${server}_start.out
	set stat = $status
	unsetenv gtm_white_box_test_case_enable
	unsetenv gtm_white_box_test_case_number
	unsetenv filterlog
	if (0 == $stat) then
		echo "PASS : the $server server started"
	else
		echo "FAIL : the $server server did not start. Output follows."
		cat ${server}_start.out
	endif
	echo '# Command : $MUPIP replicate '"$qual $stopqual"
	$MUPIP replicate $qual $stopqual >&! ${server}_stopfilter.out
	set stat = $status
	$grep -q "Stop filter initiated" ${server}_stopfilter.out
	if ((0 == $stat) && (0 == $status)) then
		echo "PASS : the command reported Stop filter initiated"
	else
		echo "FAIL : the command did not report Stop filter initiated. Output follows."
		cat ${server}_stopfilter.out
	endif
	# The server logs one of these messages, the first if it stopped the filter and the second if it could not start the filter
	$gtm_tst/com/wait_for_log.csh -log $log -message "Filter Stopped|REPLFILTER" -useE -duration 120
	$grep -q "Filter Stopped" $log
	if (0 == $status) then
		echo "PASS : the $server server stopped the filter"
	else
		echo "FAIL : the $server server did not stop the filter - see $log"
	endif
	$grep -q "REPLFILTER" $log
	if (0 != $status) then
		echo "PASS : the $server server issued no REPLFILTER error"
	else
		echo "FAIL : the $server server issued a REPLFILTER error"
		# Rename the log so that the test framework error scan does not report the same error again
		mv $log ${log}x
	endif
	echo '# Command : $MUPIP replicate '"$qual"' -checkhealth'
	$MUPIP replicate $qual -checkhealth >&! ${server}_checkhealth.outx
	$grep -q "$alive" ${server}_checkhealth.outx
	set stat = $status
	if (0 == $stat) then
		echo "PASS : the $server server is alive"
	else
		echo "FAIL : the $server server is not alive - see ${server}_checkhealth.outx"
	endif
	# Run the shutdown even if the server is not alive, as a receiver server that exits leaves the update process running
	$MUPIP replicate $qual -shutdown -timeout=0 >&! ${server}_shutdown.outx
	if ((0 != $status) && (0 == $stat)) then
		echo "FAIL : the $server server did not shut down - see ${server}_shutdown.outx"
	endif
	if ("receiver" == $server) then
		$MUPIP replicate -source -shutdown -timeout=0 >&! passive_shutdown.out
		if (0 != $status) then
			echo "FAIL : the passive source server did not shut down - see passive_shutdown.out"
		endif
	endif
	echo
end
$gtm_tst/com/portno_release.csh
$gtm_tst/com/dbcheck.csh >&! dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
