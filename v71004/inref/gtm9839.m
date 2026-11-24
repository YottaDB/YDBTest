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
gtm9839	;
	; Helper routine of the v71004/reorgencr_keyfetch-gtm9839 subtest. See the subtest script for the test flow.
	quit

load	;
	new i
	for i=1:1:2000 set ^x(i)=$justify(i,200)
	quit

reader	; Write the result to the file named in $ZCMDLINE (and not to $PRINCIPAL, where the messages of gdb go)
	new file,result
	set result="^x(1000) is "_$select($justify(1000,200)=$get(^x(1000)):"correct",1:"WRONG")
	set file=$zcmdline
	open file:newversion use file write result,! close file
	quit
