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
;
; Terminal READs for the stages of r208p13/tt_read_outofband_wait-ydb1443. Each entry writes a "started" line just
; before its READ, so the expect script knows the READ is about to wait for input. $ZINTERRUPT code cannot write to
; the device whose READ it interrupted (ZINTRECURSEIO), so the $ZINTERRUPT and $ZTIMEOUT code create the file
; event.done instead, which the expect script waits for.
;
ydb1443
	quit

readintrpt	; READ x, interrupted by a MUPIP INTRPT
	set $zinterrupt="open ""event.done"":newversion close ""event.done"""
	write "# READ x started",!
	read x
	write "# READ x returned: ",x,!
	quit

rdoneintrpt	; READ *x, interrupted by a MUPIP INTRPT
	set $zinterrupt="open ""event.done"":newversion close ""event.done"""
	write "# READ *x started",!
	read *x
	write "# READ *x returned: ",x,!
	quit

readctrap	; READ x, interrupted by a Ctrl-C that is a CTRAP character
	set $etrap="write ""# $ETRAP ran: "",$piece($zstatus,"","",3),! halt"
	use $principal:(ctrap=$char(3):nocenable)
	write "# READ x started",!
	read x
	write "# READ x returned: ",x,!
	quit

readztimeout	; READ x, interrupted by a $ZTIMEOUT that expires 2 seconds after it is set
	set $ztimeout="2:open ""event.done"":newversion close ""event.done"" halt"
	write "# READ x started",!
	read x
	write "# READ x returned: ",x,!
	quit
