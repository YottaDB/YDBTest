;#################################################################
;#								#
;# Copyright (c) 2026 YottaDB LLC and/or its subsidiaries.	#
;# All rights reserved.						#
;#								#
;#	This source code contains the intellectual property	#
;#	of its copyright holder(s), and is made available	#
;#	under a license.  If you do not know the terms of	#
;#	the license, please stop and do not read further.	#
;#								#
;#################################################################
; YDB#1495: ZYENCODE into a local variable x stores the JSON in chunks of up to 1 MiB, in the nodes x(1), x(2), and so on.
; Each stage sets $ZSTRPLLIM to its minimum, so that ZYENCODE gets STPCRIT as it copies the first chunk to the string pool,
; and checks in the error trap that x is undefined.
ydb1495
	quit
init	; Set ^s(1) to ^s(5000) to 200 spaces, whose JSON is 1,058,893 bytes, and so takes two chunks
	new i,v
	set v=$justify("",200)
	for i=1:1:5000 set ^s(i)=v
	quit
gbl	; Stage 1: ZYENCODE x=^s, from a global variable
	new x,$etrap
	set $etrap="do check(.x) set $ecode="""" quit"
	set $zstrpllim=1
	zyencode x=^s
	write "FAIL: ZYENCODE x=^s did not get an error",!
	quit
lcl	; Stage 2: ZYENCODE x=s, from a local variable copy of ^s
	new s,x,$etrap
	merge s=^s
	set $etrap="do check(.x) set $ecode="""" quit"
	set $zstrpllim=1
	zyencode x=s
	write "FAIL: ZYENCODE x=s did not get an error",!
	quit
check(x)	; Remove the string pool limit, write the error, and check that x is undefined
	set $zstrpllim=2147483647
	write $piece($zstatus,",",3,9),!
	if $data(x) write "FAIL: $data(x(1))=",$data(x(1)),", $extract(x(1),1,10)=",$zwrite($extract($get(x(1)),1,10)),!
	else  write "PASS: x is undefined",!
	quit
