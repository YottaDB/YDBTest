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

; Test events that arrive while the code of a $ZINTERRUPT or a $ZTIMEOUT vector runs. Each case runs in its own process.
; The waits are upper limits: each one ends as soon as the event took effect, so that a loaded system does not change the
; outcome. The process sends itself SIGUSR1 as signal number 10, as $ZSIGPROC() of GT.M accepts only a number.
ydb1504	;
	quit

result(ok,text)
	write $select(ok:"PASS",1:"FAIL")," : ",text,!
	quit

rearm	; The vector sets $ZTIMEOUT to 0 as its last action, so the new $ZTIMEOUT expires just before the vector ends
	new i,n
	set n=0,$ztimeout="0:set:$increment(n)<5 $ztimeout=0"
	for i=1:1:300 quit:n'<5  hang 0.1
	do result(n=5,"the $ZTIMEOUT vector ran 5 times (ran "_n_")")
	quit

ztinzi	; A $ZTIMEOUT that expires during $ZINTERRUPT code runs its vector once, after the $ZINTERRUPT code ends
	new i,inzi,n
	set n=0,inzi=-1,$zinterrupt="hang 1 set inzi=n",$ztimeout="0.3:set n=n+1"
	if $zsigproc($job,10)
	for i=1:1:300 quit:n  hang 0.1
	hang 0.5
	do result(0=inzi,"the vector did not run during the $ZINTERRUPT code")
	do result(n=1,"the vector ran once (ran "_n_")")
	quit

ziinzt	; A SIGUSR1 that arrives as the last action of a $ZTIMEOUT vector runs $ZINTERRUPT once
	new i,n,x
	set n=0,$zinterrupt="set n=n+1",$ztimeout="0.1:set x=$zsigproc($job,10)"
	for i=1:1:300 quit:n  hang 0.1
	hang 0.5
	do result(n=1,"$ZINTERRUPT ran once (ran "_n_")")
	quit

tpinzt	; A TP timeout that expires in a transaction that a $ZTIMEOUT vector started ends that transaction
	new i,res
	set res="",$zmaxtptime=1,$ztimeout="0.1:do tp^ydb1504(0)"
	for i=1:1:600 quit:""'=res  hang 0.1
	do result(res["TPTIMEOUT","the transaction in the vector ended with TPTIMEOUT ("_res_")")
	quit

ztinzt	; A $ZTIMEOUT that the vector sets again, and that expires while the vector still runs, runs the vector again
	new i,n
	set n=0,$ztimeout="0.1:do ztagain^ydb1504"
	for i=1:1:300 quit:n'<2  hang 0.1
	do result(n=2,"the vector ran twice (ran "_n_")")
	quit
ztagain	new i
	set n=n+1
	quit:n>1
	set $ztimeout=0.1
	for i=1:1:5 hang 0.1
	quit

tperr	; A TP timeout that expires during $ZINTERRUPT code that ends with an error ends the transaction
	new res
	set res="",$zmaxtptime=1,$zinterrupt="do err^ydb1504"
	do tp(1)
	do result(res["TPTIMEOUT","the transaction ended with TPTIMEOUT ("_res_")")
	quit

zterr	; A $ZTIMEOUT that expires during $ZINTERRUPT code that ends with an error runs its vector
	new i,n
	set n=0,$zinterrupt="do err^ydb1504",$ztimeout="0.3:set n=n+1"
	if $zsigproc($job,10)
	for i=1:1:300 quit:n  hang 0.1
	hang 0.5
	do result(n=1,"the vector ran once (ran "_n_")")
	quit

err	; $ZINTERRUPT code that ends with an error, which the $ETRAP of the code handles
	new $etrap
	set $etrap="set $ecode="""" quit"
	hang 2
	write undefinedvariable
	quit

tp(intr)	; Run a transaction for at most 30 seconds, and set res to how the transaction ended
	new i,$etrap
	set $etrap="set res=$piece($piece($zstatus,"","",3),""-"",3),$ecode="""" trollback:$tlevel  quit"
	tstart ():serial
	if intr,$zsigproc($job,10)
	for i=1:1:300 hang 0.1
	tcommit
	set res="committed"
	quit
