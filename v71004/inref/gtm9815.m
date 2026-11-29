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
; Helper routines of the dmode_intrpt_stackleak-gtm9815 subtest. See that subtest for the overall scheme.
gtm9815	;
	quit

intrpt	; Send SIGUSR1 (what MUPIP INTRPT sends) "count" times to process "pid", which is at the Direct Mode prompt.
	; Before each signal, this routine sets ^sig to the number of that signal. The $ZINTERRUPT code of that process
	; copies ^sig to ^cnt. Wait for ^cnt to change before sending the next signal so that every signal runs the
	; $ZINTERRUPT code. A process ignores a SIGUSR1 that arrives while $ZINTERRUPT code is still running, and ^cnt
	; changes a little before the $ZINTERRUPT code of the previous signal is done. So if ^cnt does not change in a
	; second, send the signal again (up to 30 times). A signal that is sent twice and runs the $ZINTERRUPT code
	; twice does no harm, because the code sets ^cnt to the same value both times.
	new pid,count,i,j,try,ok
	set pid=$piece($zcmdline," ",1),count=$piece($zcmdline," ",2)
	set ok=1
	for i=1:1:count  do  quit:'ok
	. set ^sig=i
	. for try=1:1:30  do  quit:'ok!($get(^cnt)=i)
	. . if $zsigproc(pid,"SIGUSR1") set ok=0 write "TEST-E-FAIL : could not send SIGUSR1 number ",i,!  quit
	. . for j=1:1:1000  quit:$get(^cnt)=i  hang 0.001
	. if ok,$get(^cnt)'=i set ok=0 write "TEST-E-FAIL : $ZINTERRUPT code did not run for SIGUSR1 number ",i,!
	quit
