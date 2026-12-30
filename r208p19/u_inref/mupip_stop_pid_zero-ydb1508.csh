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
echo "#------------------------------------------------------------------------------------------------------#"
echo "# [YDB#1508] Test MUPIP STOP and MUPIP INTRPT reject a process id that is empty, 0, or too big         #"
echo "#------------------------------------------------------------------------------------------------------#"
echo
echo '# MUPIP STOP and MUPIP INTRPT converted an empty reply to the "ID: " prompt, and a number such as 4294967296, to a process'
echo '# id of 0, and then signaled every process in the process group of the caller, for example the script that ran the command.'
echo '#'
echo '# Before the fix : the script that runs the command is terminated by the signal'
echo '# With the fix   : the command issues an error, and the script continues'
echo

# A build without the fix sends a real signal to the whole process group. So each command runs in a script that setsid
# starts in its own session and process group, where the signal reaches only that script and the command. This is safe only
# for a process id of 0. Never use a negative process id here, as setsid does not contain a signal to those.
cat > cmd.sh << 'CAT_EOF'
# $1 : STOP or INTRPT ; $2 : process id, or "empty" to give an empty reply to the "ID: " prompt
if [ "empty" = "$2" ]; then
	echo | $gtm_dist/mupip $1
else
	$gtm_dist/mupip $1 $2 < /dev/null
fi
echo "exit status is $?"
echo "the script continues"
'CAT_EOF'

@ stage = 0
foreach command (stop intrpt)
	foreach id (empty 0 4294967296)
		@ stage = $stage + 1
		if ("empty" == $id) then
			echo "# Stage $stage : MUPIP $command with an empty reply to the ID prompt"
			echo "# Command : echo | "'$MUPIP'" $command"
		else
			echo "# Stage $stage : MUPIP $command $id"
			echo "# Command : "'$MUPIP'" $command $id"
		endif
		(setsid -w sh cmd.sh $command $id >&! stage$stage.outx) >&! /dev/null
		$grep -q "needs a process id from 1 to 2147483647" stage$stage.outx
		set stat1 = $status
		$grep -q "YDB-E-MUPCLIERR" stage$stage.outx
		set stat2 = $status
		$grep -q "exit status is [1-9]" stage$stage.outx
		set stat3 = $status
		if ((0 == $stat1) && (0 == $stat2) && (0 == $stat3)) then
			echo "PASS : the command issued the error"
		else
			echo "FAIL : the command did not issue the error - see stage$stage.outx"
		endif
		$grep -qx "the script continues" stage$stage.outx
		if (0 == $status) then
			echo "PASS : the script continued after the command"
		else
			echo "FAIL : the script was terminated"
		endif
		echo
	end
end

@ stage = $stage + 1
echo "# Stage $stage : MUPIP stop with the process id of a running process plus 4294967296, with abc, and then with the process id"
($gtm_dist/mumps -run %XCMD 'for i=1:1:300 hang 1' >&! proc.outx & ; echo $! >&! proc.pid) >&! /dev/null
set pid = `cat proc.pid`
set bigpid = `echo $pid | $tst_awk '{printf "%.0f", $1 + 4294967296}'`
echo '# Command : $MUPIP stop <process id + 4294967296>'
$MUPIP stop $bigpid >&! stopbig.outx < /dev/null
$grep -q "needs a process id from 1 to 2147483647" stopbig.outx
if (0 == $status) then
	echo "PASS : the command issued the error"
else
	echo "FAIL : the command did not issue the error - see stopbig.outx"
endif
echo '# Command : $MUPIP stop abc'
$MUPIP stop abc >&! stopabc.outx < /dev/null
$grep -q "Error converting abc to a number" stopabc.outx
if (0 == $status) then
	echo "PASS : the command issued the error for a process id that is not a number"
else
	echo "FAIL : the command did not issue the expected error - see stopabc.outx"
endif
echo '# Command : $MUPIP stop <process id>'
$MUPIP stop $pid >&! stop.outx < /dev/null
$grep -q "STOP issued to process $pid" stop.outx
if (0 == $status) then
	echo "PASS : MUPIP stop issued the STOP to the process"
else
	echo "FAIL : MUPIP stop did not issue the STOP - see stop.outx"
endif
$gtm_tst/com/wait_for_proc_to_die.csh $pid 120 >&! wait_proc.logx
if (0 == $status) then
	echo "PASS : the process terminated"
else
	echo "FAIL : the process is still running"
endif
echo

@ stage = $stage + 1
# Linux process ids are always lower than 4194305, so no process has any of these process ids
echo "# Stage $stage : MUPIP stop with process ids just below and above the biggest one that MUPIP accepts, and with 11 digits"
foreach id (2147483646 2147483647 2147483648 21474836470)
	echo '# Command : $MUPIP stop '"$id"
	(setsid -w sh cmd.sh stop $id >&! stage${stage}_$id.outx) >&! /dev/null
	if (("2147483646" == $id) || ("2147483647" == $id)) then
		set expect = "Error issuing STOP to process ${id}: No such process"
	else
		set expect = "STOP needs a process id from 1 to 2147483647"
	endif
	$grep -qxF "$expect" stage${stage}_$id.outx
	if (0 == $status) then
		echo "PASS : the command issued the message [$expect]"
	else
		echo "FAIL : the command did not issue the message [$expect] - see stage${stage}_$id.outx"
	endif
end
