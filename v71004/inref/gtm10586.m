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
gtm10586	;
	; Helper routine of the v71004/ctrap_intrpt_flood-gtm10586 subtest. See the subtest script for the test flow.
	quit

target	; ct and zi are not NEWed as the $ETRAP and $ZINTERRUPT code below update them
	new end,x,i,file
	set (ct,zi)=0
	set $zinterrupt="set zi=zi+1"
	set $etrap="set ct=ct+1,$ecode="""" goto loop^gtm10586"
	use $principal:(ctrap=$char(3):nocenable)
	set file="pid.txt" open file:newversion use file write $job,! close file
	set file="pid.done" open file:newversion close file
	set end=$zut+10000000
loop	;
	for  set x=$increment(i) quit:$zut>end
	set file="result.txt"
	open file:newversion
	use file
	write "Process ran for 10 seconds : PASS",!
	write "More than one CTRAP was handled : ",$select(ct>1:"PASS",1:"FAIL ("_ct_")"),!
	write "More than one interrupt was handled : ",$select(zi>1:"PASS",1:"FAIL ("_zi_")"),!
	close file
	set file="counts.txt" open file:newversion use file write "ct=",ct," zi=",zi," i=",i,! close file
	halt

sender	; Send a SIGUSR1 (what MUPIP INTRPT sends) to the process whose pid is in $ZCMDLINE for 12 seconds, or until that
	; process is gone or has written result.txt (both time and result.txt checked every 10000 signals). The sender does
	; not wait for result.txt, for the reason given above the typing loop of ctrap_intrpt_flood-gtm10586.exp.
	new pid,n,end
	set pid=+$zcmdline
	quit:pid<2	; never signal a process group or every process
	set end=$zut+12000000
	for  quit:$zsigproc(pid,"SIGUSR1")  if '($increment(n)#10000),(""'=$zsearch("result.txt",-1))!($zut>end) quit
	quit
