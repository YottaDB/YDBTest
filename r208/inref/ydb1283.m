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
; YDB#1283 : ZYDECODE and ZYENCODE must read and write JSON numbers the same way whatever locale the process has set.
;
; ydb1283_locale.c sets LC_NUMERIC to a locale with a decimal comma, then calls in to the labels below.
;
ydb1283	;
	quit

decode(json,var) ; ZYDECODE json into the variable named by var and return the JSON that ZYENCODE writes for it
	new in,out
	kill @var
	set in=1,in(1)=json
	zydecode @var=in
	zyencode out=@var
	; The JSON is short enough for ZYENCODE to store it all in out(1)
	quit out(1)

numbers(var) ; Set M numbers in the variable named by var and return the JSON that ZYENCODE writes for it
	new out
	kill @var
	set @var@(0)=1.5,@var@(1)=.1,@var@(2)=42.689803664099244,@var@(3)=1E20
	zyencode out=@var
	; The JSON is short enough for ZYENCODE to store it all in out(1)
	quit out(1)
