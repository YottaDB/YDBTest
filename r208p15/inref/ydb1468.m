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
; Test that a FOR in the final retry of a transaction does all its iterations if the process is sent a SIGTERM (the
; signal that MUPIP STOP sends) during the FOR, so that the transaction commits all of its updates or none [YDB#1468]
;
; Also test that a FOR does all its iterations if a SIGWINCH event is pending when the FOR body turns the SIGWINCH
; handler off, so that the FOR does not end early in a process that keeps running [YDB#1468]
;
ydb1468	;
	quit

incr	; FOR with a positive step
	do begin
	tstart ():serial
	if $trestart<3 trestart
	for i=1:1:1000 set ^x(i)=i if i=500 set rc=$zsigproc($job,15)
	set ^last=i
	tcommit
	quit

decr	; FOR with a negative step
	do begin
	tstart ():serial
	if $trestart<3 trestart
	for i=1000:-1:1 set ^x(i)=i if i=500 set rc=$zsigproc($job,15)
	set ^last=i
	tcommit
	quit

frac	; FOR with a step that is not an integer
	do begin
	tstart ():serial
	if $trestart<3 trestart
	for i=0.5:0.5:500 set ^x(i)=i if i=250 set rc=$zsigproc($job,15)
	set ^last=i
	tcommit
	quit

nest	; FOR inside a FOR. The signal is sent in the inner FOR.
	do begin
	tstart ():serial
	if $trestart<3 trestart
	for i=1:1:10 for j=1:1:100 set ^x(i,j)=j if (i=5)&(j=50) set rc=$zsigproc($job,15)
	set ^last=i_","_j
	tcommit
	quit

last	; The signal is sent in the last iteration, so the FOR must not do another one
	do begin
	tstart ():serial
	if $trestart<3 trestart
	for i=1:1:1000 set ^x(i)=i if i=1000 set rc=$zsigproc($job,15)
	set ^last=i
	tcommit
	quit

first	; The signal is sent in the first try of the transaction, when the process can terminate right away
	do begin
	tstart ():serial
	for i=1:1:1000 set ^x(i)=i if i=500 set rc=$zsigproc($job,15)
	set ^last=i
	tcommit
	quit

winch	; The FOR body sends SIGWINCH (signal 28 on Linux) and then turns the handler off. $zcmdline is the case:
	; 1 = USE $PRINCIPAL:NOSIGWINCH, 2 = USE $PRINCIPAL:SIGWINCH with no value
	new case,n,hit,i,rc
	set case=$zcmdline,(n,hit)=0
	use $principal:(sigwinch="set hit=hit+1")
	if case=1 for i=1:1:10 set n=n+1 if i=5 set rc=$zsigproc($job,28) use $principal:nosigwinch
	if case=2 for i=1:1:10 set n=n+1 if i=5 set rc=$zsigproc($job,28) use $principal:sigwinch
	open "winch.txt":newversion use "winch.txt"
	write $select(n=10:"PASS",1:"FAIL")," : the FOR ran ",n," iterations (expected 10)",!
	write $select(hit=0:"PASS",1:"FAIL")," : the handler ran ",hit," times (expected 0)",!
	close "winch.txt"
	quit

begin	kill ^x,^last
	quit

check	; $zcmdline is <expected number of nodes of ^x> <expected value of ^last>
	new expn,expl,n,ref,last
	set expn=$piece($zcmdline," ",1),expl=$piece($zcmdline," ",2)
	set n=0,ref="^x" for  set ref=$query(@ref) quit:ref=""  set n=n+1
	set last=$get(^last,"undefined")
	write $select(n=expn:"PASS",1:"FAIL")," : ^x has ",n," nodes (expected ",expn,")",!
	write $select(last=expl:"PASS",1:"FAIL")," : ^last is ",last," (expected ",expl,")",!
	quit
