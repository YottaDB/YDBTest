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
; Processes for the stages of r208p13/socket_wait_outofband-ydb1444. The waiter does a WRITE /WAIT with no timeout on a
; listening socket. The checker then waits for the out-of-band event (a MUPIP INTRPT, or a $ZTIMEOUT that the waiter
; sets) to be handled, and connects to the socket to end the WRITE /WAIT. The waiter passes the port of the socket and
; the pid of the waiter in the file waiter.port, and does not update the database before the WRITE /WAIT. A database
; update starts a flush timer, whose signal would interrupt the wait about a second later and so hide an event that the
; wait missed.
;
ydb1444
	quit

waiter	; $ZCMDLINE is the stage: 1 for a MUPIP INTRPT, 2 for a $ZTIMEOUT of 2 seconds
	new s,stage,f,port
	set stage=+$zcmdline
	set $zinterrupt="set ^handled=1"
	set s="s1444"
	open s:(listen="0:TCP":attach="l"):10:"socket"
	else  write "FAIL: the waiter could not open the listening socket",! quit
	use s
	set port=$piece($key,"|",3)
	set f="waiter.port" open f:newversion use f write port,!,$job,!,"done",! close f
	use s
	if 2=stage set $ztimeout="2:set ^handled=1 halt"
	write /wait
	set ^waitkey=$piece($key,"|",1)
	quit

waitport	; Wait for the waiter to listen, and write the pid of the waiter
	new i,pid
	for i=1:1:600 set pid=$$readport(2) quit:pid  hang 0.1
	if 'pid write "FAIL: the waiter did not listen within 60 seconds",! quit
	write pid,!
	quit

readport(line)	; Line 1 (the port) or 2 (the pid) of waiter.port, or 0 if the waiter has not written all of the file
	new f,x,i
	set f="waiter.port"
	if ""=$zsearch(f,-1) quit 0
	open f:readonly use f
	for i=1:1:3 read x(i) quit:$zeof
	close f
	quit $select("done"=$get(x(3)):+x(line),1:0)

check	; $ZCMDLINE is the event: "MUPIP INTRPT" or "$ZTIMEOUT". Expect the event to be handled in less than 20 seconds,
	; then connect to end the WRITE /WAIT (if the waiter still waits)
	new event,i,c,ok,port
	set event=$zcmdline
	set port=$$readport(1)
	for i=1:1:200 quit:$data(^handled)  hang 0.1
	if $data(^handled) write "PASS: the WRITE /WAIT handled the ",event," in less than 20 seconds",!
	else  write "FAIL: the WRITE /WAIT did not handle the ",event," within 20 seconds",!
	set c="c1444"
	open c:(connect="127.0.0.1:"_port_":TCP":attach="c"):10:"socket"
	set ok=$test
	; The $ZTIMEOUT code halts the waiter, so the connection only ends a WRITE /WAIT that did not handle the $ZTIMEOUT
	if "$ZTIMEOUT"=event close:ok c quit
	if 'ok write "FAIL: could not connect to the waiter",! quit
	for i=1:1:600 quit:$data(^waitkey)  hang 0.1
	if "CONNECT"=$get(^waitkey) write "PASS: the WRITE /WAIT then returned with $KEY CONNECT",!
	else  write "FAIL: the WRITE /WAIT did not return CONNECT within 60 seconds of the connection, $KEY: ",$get(^waitkey),!
	close c
	quit
