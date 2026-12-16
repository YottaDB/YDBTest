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

echo "#--------------------------------------------------------------------------------------------------------------------#"
echo '# [YDB#1448] ZYDECODE and ZYENCODE keep their state when a trigger that they fire handles an error                   #'
echo "#--------------------------------------------------------------------------------------------------------------------#"
echo
echo '# The M error handler cleared the state of a running ZYDECODE or ZYENCODE on every error. But a trigger that the command'
echo '# fires can handle an error with $ETRAP, and so can the $ZINTERRUPT of a MUPIP INTRPT there, and an implicit TP restart'
echo '# there goes on in the trigger. The command then went on without its state, so ZYENCODE stored corrupt JSON in the'
echo '# global, and a ZYDECODE or ZYENCODE in a trigger that ZYDECODE fired ran nested, and the process died with a SIG-11. A'
echo '# ZGOTO out of a trigger that ZYENCODE fires, or that ZYDECODE fires for a spanning node, left the state set, so a later'
echo '# ZYDECODE or ZYENCODE got BADZYENZYDENEST, and ZYDECODE went on after a ZGOTO out of a trigger that it fires for any'
echo '# other node. When ZYDECODE in a trigger fired another trigger, a Debug build failed an assert.'
echo '#'
echo '# A SET trigger on ^t runs trig^ydb1448state, which on its first firing does what ^act says, and on every firing runs'
echo '# the command that ^nested names. A SET trigger on ^s runs decsub^ydb1448state, which ZYDECODEs into ^t.'
echo '# enc^ydb1448state ZYENCODEs a local variable into ^t, in 6 records, and compares the JSON with that of ZYENCODE to a'
echo '# local variable. dec^ydb1448state ZYDECODEs JSON in 2 nodes into ^t, which sets 3 nodes. The third argument of each, if'
echo '# 1, runs the command in a transaction.'
echo

# With BEFORE image journaling, a limit on the global buffers that a process uses, which the test system can set with
# gtm_poollimit, can make a transaction in which ZYENCODE stores its JSON restart until its final retry. That changes
# $TRESTART and how often the trigger runs, so turn the limit off.
setenv gtm_poollimit 0
$gtm_tst/com/dbcreate.csh mumps 1 -record_size=65536 >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
$ydb_dist/yottadb -run trigger^ydb1448state >& trigger.out

echo '# Stage 1 : an error that $ETRAP handles in the trigger, outside and inside a transaction'
echo '# Before the fix : ZYENCODE stored JSON that is not the same as that of ZYENCODE o=l, or failed an assert in Debug'
echo '#                  builds, and ZYDECODE set every node, as it does with the fix'
echo '# With the fix   : expect $ETRAP to run, ZYENCODE to store the same JSON as ZYENCODE o=l, and ZYDECODE to set every node'
foreach tp (0 1)
	foreach cmd (enc dec)
		echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do '$cmd'^ydb1448state("error","",'$tp')'"'"
		$ydb_dist/yottadb -run %XCMD 'do '$cmd'^ydb1448state("error","",'$tp')'
	end
end
echo

echo '# Stage 2 : ZYENCODE and ZYDECODE from a global to a local variable in the trigger, which handles the BADZYENZYDENEST'
echo '#           that they get. The command that fires the trigger is from a local to a global variable, so only the trigger'
echo '#           depth tells that the one in the trigger is nested.'
echo '# Before the fix : the first nested command got BADZYENZYDENEST, but the error cleared the state of the command that'
echo '#                  fired the trigger, so the other nested commands ran, then ZYENCODE stored JSON that is not the same'
echo '#                  as that of ZYENCODE o=l, and ZYDECODE died with a SIG-11. Debug builds failed an assert with'
echo '#                  ZYDECODE, and could with ZYENCODE.'
echo '# With the fix   : expect BADZYENZYDENEST for each nested command, and the command that fires the trigger to work'
foreach nested (zyencode zydecode)
	foreach cmd (enc dec)
		echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do '$cmd'^ydb1448state("","'$nested'",0)'"'"
		$ydb_dist/yottadb -run %XCMD 'do '$cmd'^ydb1448state("","'$nested'",0)'
	end
end
echo

echo '# Stage 3 : a TP restart in the trigger, both in the implicit transaction of the trigger and in one that TSTART begins'
echo '# Before the fix : ZYENCODE outside a transaction stored JSON that is not the same as that of ZYENCODE o=l, and ZYDECODE'
echo '#                  in a transaction restarted it twice, or failed an assert in Debug builds.'
echo '# With the fix   : expect each transaction, the implicit one or the one that TSTART begins, to restart once from the'
echo '#                  trigger, ZYENCODE to store the same JSON as ZYENCODE o=l, and ZYDECODE to set every node'
foreach tp (0 1)
	foreach cmd (enc dec)
		echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do '$cmd'^ydb1448state("restart","",'$tp')'"'"
		$ydb_dist/yottadb -run %XCMD 'do '$cmd'^ydb1448state("restart","",'$tp')'
	end
end
echo

echo '# Stage 4 : a MUPIP INTRPT during the trigger, whose $ZINTERRUPT handles an error, outside and inside a transaction'
echo '# Before the fix : ZYENCODE stored JSON that is not the same as that of ZYENCODE o=l, or failed an assert in Debug'
echo '#                  builds, and ZYDECODE set every node, as it does with the fix'
echo '# With the fix   : expect $ZINTERRUPT to run in the trigger, which then goes on, ZYENCODE to store the same JSON as'
echo '#                  ZYENCODE o=l, and ZYDECODE to set every node'
foreach tp (0 1)
	foreach cmd (enc dec)
		echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do '$cmd'^ydb1448state("intrpt","",'$tp')'"'"
		$ydb_dist/yottadb -run %XCMD 'do '$cmd'^ydb1448state("intrpt","",'$tp')'
	end
end
echo

echo '# Stage 5 : an error that the trigger does not handle, then each command without it, and a TP restart while ZYDECODE'
echo '#           reads the second node of the JSON in ^j, which another process changed after the transaction read it'
echo '# Before the fix : the same results'
echo '# With the fix   : expect the errors, then each command to work, and one restart, from within ZYDECODE'
echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do unhandled^ydb1448state'"'"
$ydb_dist/yottadb -run %XCMD 'do unhandled^ydb1448state'
echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do chunks^ydb1448state'"'"
$ydb_dist/yottadb -run %XCMD 'do chunks^ydb1448state'
echo

echo '# Stage 6 : a ZGOTO out of the trigger on its first firing, back to the frame that runs ZYENCODE, then a ZYDECODE and a'
echo '#           ZYENCODE in triggers, and each command outside a trigger'
echo '# Before the fix : the ZGOTO left the state of ZYENCODE set, so the nested ZYDECODE got BADZYENZYDENEST, which reset it'
echo '# With the fix   : expect each ZYDECODE and ZYENCODE to run'
echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do zgoto^ydb1448state'"'"
$ydb_dist/yottadb -run %XCMD 'do zgoto^ydb1448state'
echo

echo '# Stage 7 : ZYDECODE in a subroutine, whose trigger ZGOTOs out of it on its first firing, to after in its frame, to'
echo '#           after in the frame of its caller, also with the subroutine in a transaction, and to the frame of its caller'
echo '#           with no entryref, then ZYDECODE in the trigger on ^s, which fires the trigger on ^t, with no ZGOTO and then'
echo '#           with a ZGOTO out of both triggers'
echo '# Before the fix : ZYDECODE went on after each ZGOTO, every update that it made rolled back, and each ZGOTO added Z0 to'
echo '#                  $ECODE. After the ZGOTO to after in the frame of the caller, the rest of decsub ran in that frame,'
echo '#                  and its QUIT returned from it, and with decsub in a transaction, its TCOMMIT got TLVLZERO in a'
echo '#                  Release build and a Debug build failed an assert. The ZGOTO with no entryref ended the process with'
echo '#                  ZYDECODEINCOMPL and ZGOTOINVLVL. A Debug build failed an assert in gtm_trigger() when the ZYDECODE in'
echo '#                  the trigger on ^s fired the trigger on ^t, and after the ZGOTO out of both triggers, the nested'
echo '#                  ZYDECODE got BADZYENZYDENEST in a Release build'
echo '# With the fix   : expect each ZGOTO with an entryref to go on at after, with $TLEVEL 0 and $ECODE and $ZSTATUS empty,'
echo '#                  where each ZYDECODE and ZYENCODE runs, the ZGOTO with no entryref to go on after DO decsub, with'
echo '#                  $ECODE empty, and the ZYDECODE in the trigger on ^s to set both nodes when there is no ZGOTO'
echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do zgotodec^ydb1448state(1,"zgoto")'"'"
$ydb_dist/yottadb -run %XCMD 'do zgotodec^ydb1448state(1,"zgoto")'
echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do zgotodec^ydb1448state(0,"zgoto")'"'"
$ydb_dist/yottadb -run %XCMD 'do zgotodec^ydb1448state(0,"zgoto")'
echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do zgotodec^ydb1448state(0,"zgoto",1)'"'"
$ydb_dist/yottadb -run %XCMD 'do zgotodec^ydb1448state(0,"zgoto",1)'
echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do zgotodec^ydb1448state(0,"zgotolvl")'"'"
$ydb_dist/yottadb -run %XCMD 'do zgotodec^ydb1448state(0,"zgotolvl")'
echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do intrig^ydb1448state'"'"
$ydb_dist/yottadb -run %XCMD 'do intrig^ydb1448state'
echo

echo '# Stage 8 : ZYDECODE into ^t(1) in a subroutine, whose first SET, outside a transaction, is of a spanning node, as its'
echo '#           value is longer than any block, and whose trigger ZGOTOs out of it on its first firing, to after in the'
echo '#           frame of its caller, and to that frame with no entryref, which then runs after too'
echo '# Before the fix : the ZGOTO left the state of ZYDECODE set, so the nested ZYDECODE got BADZYENZYDENEST, whose error'
echo '#                  reset only part of that state, and a Debug build then failed an assert in the nested ZYENCODE'
echo '# With the fix   : expect each ZGOTO to go on at after, with $TLEVEL 0 and $ECODE and $ZSTATUS empty, and each ZYDECODE'
echo '#                  and ZYENCODE that after runs, in the triggers and outside them, to run'
echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do spanzgoto^ydb1448state("zgoto")'"'"
$ydb_dist/yottadb -run %XCMD 'do spanzgoto^ydb1448state("zgoto")'
echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do spanzgoto^ydb1448state("zgotolvl")'"'"
$ydb_dist/yottadb -run %XCMD 'do spanzgoto^ydb1448state("zgotolvl")'

$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
