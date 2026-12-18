;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;								;
; Copyright (c) 2026 YottaDB LLC and/or its subsidiaries.	;
; All rights reserved.						;
;								;
;	This source code contains the intellectual property	;
;	of its copyright holder(s), and is made available	;
;	under a license.  If you do not know the terms of	;
;	the license, please stop and do not read further.	;
;								;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
ydb1455	;
	; Helper routine of the r208p14/ctrap_pops_queued_intrpt-ydb1455 subtest. See the subtest script for the test flow.
	quit

target	; The command line names the case (1 or 2). The variables below are not NEWed as the $ZINTERRUPT, $ETRAP, SIGWINCH
	; and $ZTIMEOUT code update them. invector is 1 while the $ZTIMEOUT vector runs, 2 after it ends, and 3 after
	; the CTRAP error. zinvec counts the $ZINTERRUPT runs while the $ZTIMEOUT vector runs.
	new file,i
	set case=+$zcmdline
	set (ctrap,zi,zinvec,winch,invector)=0
	set $etrap="set ctrap=ctrap+1,invector=3,$ecode="""" goto done^ydb1455"
	set $zinterrupt="set zi=zi+1 set:1=invector zinvec=zinvec+1"
	use $principal:(ctrap=$char(3):nocenable)
	if 2=case use $principal:(sigwinch="set winch=winch+1")
	set $ztimeout="0.1:do ztv^ydb1455"
	set file="ready.txt" open file:newversion use file write $job,! close file use $principal
	zcompile "big.m"
	for i=1:1:3000 hang 0.01
	set file="result.txt" open file:newversion use file
	write "FAIL : no CTRAP error",!
	close file
	halt

ztv	; The $ZTIMEOUT vector. It runs no DO or QUIT and does not set $ECODE before the wait ends, as each of those pops the
	; event queue, and it waits with a loop and not with HANG, as HANG acts on a pending event.
	new t
	set invector=1,file="invector.txt" open file:newversion close file
	set t=$zut+3E6 for  quit:$zut>t
	set invector=2
	quit

done	; The $ETRAP code goes here after the CTRAP error. The expect script then sends a MUPIP INTRPT.
	new i,file
	set file="indone.txt" open file:newversion close file
	for i=1:1:1000 quit:2<=zi  hang 0.01
	set file="result.txt" open file:newversion use file
	write "One CTRAP error : ",$select(1=ctrap:"PASS",1:"FAIL ("_ctrap_" CTRAP errors)"),!
	write "$ZINTERRUPT ran in the $ZTIMEOUT vector for the first MUPIP INTRPT : "
	write $select(1=zinvec:"PASS",1:"FAIL ("_zinvec_" runs)"),!
	write "$ZINTERRUPT ran for both MUPIP INTRPTs : ",$select(2=zi:"PASS",1:"FAIL ("_zi_" runs)"),!
	if 2=case write "The SIGWINCH code ran : ",$select(1=winch:"PASS",1:"FAIL ("_winch_" runs)"),!
	close file
	halt
