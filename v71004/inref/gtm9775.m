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
gtm9775	;
	; Helper routine of the v71004/zintrpt_rapid-gtm9775 subtest. See the subtest script for the test flow.
	; Start the process that gets interrupted and the two processes that send the interrupts, and wait for all three.
	new target,i,pids,alive,jobarg
	job target:(output="target.mjo":error="target.mje")
	set target=$zjob
	; Wait for the target to set $ZINTERRUPT up. An interrupt before that would use the default $ZINTERRUPT.
	for i=1:1:600 quit:""'=$zsearch("target.ready",-1)  hang 0.1
	if ""=$zsearch("target.ready",-1) write "FAIL : target process did not start in 60 seconds",! quit
	for i=1:1:2 do
	. ; Job parameters need string literals, hence the indirection
	. set jobarg="sender(target):(output=""sender"_i_".mjo"":error=""sender"_i_".mje"")"
	. job @jobarg
	. set pids(i)=$zjob
	set pids(3)=target
	set alive=$$xwaitforalltodie^waitforproctodie(.pids,300)
	if ""'=alive write "FAIL : process(es) ",alive," alive after 300 seconds",! quit
	write "All processes are done. Output of the interrupted process follows.",!
	do show("target.mjo")
	do show("target.mje")
	quit

target	;
	new f,end,x,i
	set $zinterrupt="set x=1 notacommand (("	; does not compile
	set f="target.ready" open f:newversion close f
	set end=$zut+5000000
	for  set x=$increment(i) quit:$zut>end
	set end=$zut+5000000
	for  xecute "set x=$increment(i)" quit:$zut>end
	write "Interrupted process ran for 10 seconds : PASS",!
	quit

sender(pid)	;
	; Send a SIGUSR1 (what MUPIP INTRPT sends) to "pid" for 12 seconds, or until that process is gone.
	; The 12 seconds are measured by the sender and cover the 10 seconds of M code of the interrupted process, which
	; started before the senders. The senders do not wait for that process to finish its 10 seconds: interrupted at
	; this rate (on a loaded system, or an ASAN build), it can spend all its time on the interrupts and not get back
	; to the $ZUT check that ends its FOR loop, so it can finish only once the senders stop.
	new n,end
	quit:pid<2	; never signal a process group or every process
	set end=$zut+12000000
	for  quit:$zsigproc(pid,"SIGUSR1")  if '($increment(n)#1000),$zut>end quit
	quit

show(file)	;
	new line,$etrap
	set $etrap="set $ecode="""" close file quit"
	open file:readonly
	use file
	for  read line quit:$zeof  use $principal write line,! use file
	close file
	quit
