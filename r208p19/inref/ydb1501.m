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

; Test that a TP timeout that expires while a $ZINTERRUPT runs takes effect once the $ZINTERRUPT ends.
; The process sends itself SIGUSR1 (signal 10 on Linux, so that the routine also runs on GT.M, whose $ZSIGPROC() takes
; only a number) right after TSTART. The $ZINTERRUPT hangs for 2 seconds, so the 1 second TP timeout expires while the
; $ZINTERRUPT runs. In the third transaction, the $ZINTERRUPT also sets $ZTIMEOUT after the HANG, that is, after the TP
; timeout expired.
ydb1501	;
	set $zinterrupt="do zintr^ydb1501"
	set $zmaxtptime=1,setzt=0
	do tp(1,1)
	write "# A later TP transaction without a $ZINTERRUPT also gets TPTIMEOUT",!
	do tp(2,0)
	write "# A TP timeout is not lost if the $ZINTERRUPT sets $ZTIMEOUT after the TP timeout expired",!
	set setzt=1
	do tp(3,1)
	set $ztimeout=-1
	quit

tp(n,intr)	;
	new start,elapsed
	set zintrran=0,timedout=0
	set start=$zut
	do run(intr)
	set elapsed=($zut-start)\1000
	if intr do
	. if zintrran write "PASS: TP ",n,": the $ZINTERRUPT ran",!
	. else  write "FAIL: TP ",n,": the $ZINTERRUPT did not run",!
	if timedout write "PASS: TP ",n,": the transaction ended with TPTIMEOUT",!
	else  write "FAIL: TP ",n,": the transaction committed after ",elapsed," milliseconds instead of ending with TPTIMEOUT",!
	if timedout,intr do
	. if elapsed'<2000 write "PASS: TP ",n,": the TPTIMEOUT came after the $ZINTERRUPT ended",!
	. else  write "FAIL: TP ",n,": the TPTIMEOUT came after ",elapsed," milliseconds, before the $ZINTERRUPT ended",!
	quit

run(intr)	;
	new i,$etrap
	; An error (TPTIMEOUT) ends this frame: the $ETRAP rolls back the transaction and QUITs to tp
	set $etrap="set timedout=($zstatus[""TPTIMEOUT"") set $ecode="""" trollback:$tlevel  quit"
	tstart ():serial
	if intr,$zsigproc($job,10)
	; Wait up to 30 seconds for the TP timeout, so that a loaded system does not change the outcome
	for i=1:1:300 hang 0.1
	tcommit
	quit

zintr	;
	set zintrran=1
	hang 2
	set:setzt $ztimeout=60
	quit

; Test that a $ZTIMEOUT that "try_event_pop" takes off the queue, just before a job interrupt arrives, still takes effect.
; Needs a Debug build with white-box case 429, which gives every other $ZTIMEOUT that "try_event_pop" takes off the queue
; a job interrupt before the $ZTIMEOUT can be made pending. The process sends itself SIGUSR1. The first $ZINTERRUPT sets
; a 1 second $ZTIMEOUT and hangs for 2 seconds, so the $ZTIMEOUT expires while the $ZINTERRUPT runs and is queued. When
; the $ZINTERRUPT ends, "try_event_pop" takes the $ZTIMEOUT off the queue and white-box case 429 adds the job interrupt,
; which runs the $ZINTERRUPT a second time.
requeue	;
	new i
	set zintrcnt=0,fired=0
	set $zinterrupt="do zintr2^ydb1501"
	if $zsigproc($job,10)
	; Wait up to 30 seconds for the $ZTIMEOUT, so that a loaded system does not change the outcome
	for i=1:1:300 quit:fired  hang 0.1
	if fired write "PASS: the $ZTIMEOUT vector ran",!
	else  write "FAIL: the $ZTIMEOUT vector did not run within 30 seconds",!
	if 2=zintrcnt write "PASS: the $ZINTERRUPT ran twice, for the SIGUSR1 and for the job interrupt of white-box case 429",!
	else  write "FAIL: the $ZINTERRUPT ran ",zintrcnt," times instead of 2",!
	quit

zintr2	;
	set zintrcnt=zintrcnt+1
	set:1=zintrcnt $ztimeout="1:set fired=1"
	hang 2
	quit
