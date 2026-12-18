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
ydb1454	;
	; Helper routine of the r208p14/ctrap_during_ctrap_reset-ydb1454 subtest. See the subtest script for the test flow.
	quit

target	; cnt is not NEWed as the $ETRAP code updates it
	new i,file
	set cnt=0
	set $etrap="set cnt=cnt+1,$ecode="""" goto trapped^ydb1454"
	use $principal:(ctrap=$char(3):nocenable)
	set file="ready.txt" open file:newversion close file
	for i=1:1:3000 hang 0.01
	set file="result.txt" open file:newversion use file
	write "FAIL : no CTRAP error in 30 seconds",!
	close file
	halt

trapped	; The $ETRAP code goes here after each CTRAP error. The CTRAP that the white box case makes arrive while the first
	; CTRAP error is reset is a second CTRAP error, at an M line of the FOR loop below.
	new file
	if cnt=1 for i=1:1:500 hang 0.01
	set file="result.txt" open file:newversion use file
	write "The CTRAP that arrived during the reset was a second CTRAP error : "
	write $select(2=cnt:"PASS",1:"FAIL ("_cnt_" CTRAP errors)"),!
	close file
	halt
