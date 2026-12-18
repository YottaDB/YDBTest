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
; Each entry point does a ZYENCODE or ZYDECODE whose target has a 500,000 byte subscript after $ZMALLOCLIM
; is set below the memory already in use, so the allocation for that subscript crosses $ZMALLOCLIM.
; $ETRAP is set before $ZMALLOCLIM, because the SET of $ETRAP allocates memory, and the MALLOCCRIT warning
; would then be issued at the next line, before the ZYENCODE or ZYDECODE.
ydb1101zy
	quit
enc	; ZYENCODE
	set m(1)=3
	set $etrap="do err(""ZYENCODE"")"
	do fill
	zyencode j($justify(1,500000))=m
	write "FAIL : the ZYENCODE did not issue an error",!
	quit
	;
dec	; ZYDECODE
	set m(1)=3
	zyencode n=m
	set $etrap="do err(""ZYDECODE"")"
	do fill
	zydecode j($justify(1,500000))=n
	write "FAIL : the ZYDECODE did not issue an error",!
	quit
	;
fill	; Use more memory than the 2.5MB minimum of $ZMALLOCLIM, then set $ZMALLOCLIM to that minimum
	for i=1:1:20000 set x(i)=$justify(i,100)
	set $zmalloclim=1
	quit
	;
err(cmd)	; $ETRAP for the error from the ZYENCODE or ZYDECODE
	new zs,size,addr
	set zs=$zstatus,$etrap="",$ecode=""
	write "# $ZSTATUS : ",$$mask(zs),!
	write $select(zs["MALLOCCRIT":"PASS",1:"FAIL")," : $ZSTATUS has the MALLOCCRIT warning",!
	set size=$piece($piece(zs,"request for ",2)," ",1),addr=$piece($piece(zs," bytes from 0x",2),",",1)
	write $select((0<size)&(""'=$translate(addr,"0")):"PASS",1:"FAIL")
	write " : MALLOCCRIT shows the size and the address of the failed allocation (they are not 0)",!
	write $select(0=$data(j):"PASS",1:"FAIL")," : the "_cmd_" did not create j ($data(j) is ",$data(j),")",!
	; The process continues and the next ZYENCODE works, because MALLOCCRIT is issued once until $ZMALLOCLIM is SET again
	zyencode k=m
	write $select(11=$data(k):"PASS",1:"FAIL")," : a later ZYENCODE works ($data(k) is ",$data(k),")",!
	halt
	;
mask(str)	; The size and the address of the failed allocation vary
	new a,b
	set a=$piece(str,"request for ",1),b=$piece(str," bytes from 0x",2)
	quit:(""=b) str
	quit a_"request for <size> bytes from 0x<address>"_$piece(b,",",2,$length(b,","))
