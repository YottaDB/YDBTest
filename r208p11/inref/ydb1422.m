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
; YDB#1422 : a job interrupt that is pending when $ZJOBEXAM() is called must not be lost. $ZINTERRUPT must run after
; the $ZJOBEXAM(), $ZININTERRUPT must be 0 afterwards, later job interrupts must run $ZINTERRUPT, and later TP restarts,
; ZWRITEs, $QUERY() loops, $ZTIMEOUT settings and $ZJOBEXAM() calls must work.
;
; Each entry point is one stage and runs in its own process. A job interrupt comes either from a SIGUSR1 that the process
; sends to itself (the same as MUPIP INTRPT; $JOB is checked to be positive first) on the same line as the $ZJOBEXAM(),
; or, with $ZTEXIT true, from the end of the implicit transaction that the first update of a global in a database that
; has had triggers runs to read the triggers. "trig" gives the database such a history.
;
ydb1422	;
	quit
	;
trig	; add a trigger and delete the trigger, so the database has had triggers
	if $ztrigger("item","+^zzb -commands=S -xecute=""set z=1"" -name=zzt1")
	if $ztrigger("item","-zzt1")
	set ^g(1)=1,^q(1)=1,^q(2)=2
	quit
	;
seta	; give ^a a node, so that a KILL of ^a updates the database (run in a separate process before each KILL stage)
	set ^a(1)=1
	quit
	;
init	; common setup: $ZINTERRUPT counts its invocations in cnt
	set cnt=0,$zinterrupt="set cnt=cnt+1",y=1
	if $job'>0 write "FAIL : $JOB is not positive, not sending a signal",! halt
	quit
	;
desc	; write the comment of the label of stage $zcmdline, which describes the stage
	new d
	set d=$piece($text(@$zcmdline),";",2,99) set:";"=$extract(d) d=$extract(d,2,$length(d))
	for  quit:(" "'=$extract(d))&($char(9)'=$extract(d))  set d=$extract(d,2,$length(d))
	write "# ",d,!
	quit
	;
check(cond,text)
	write $select(cond:"PASS",1:"FAIL")," : ",text,!
	quit
	;
after(expcnt)	; checks after the $ZJOBEXAM(): $ZINTERRUPT ran expcnt times, $ZININTERRUPT is 0, a TP restart works
	new t
	do check($zininterrupt=0,"$ZININTERRUPT is 0 after the $ZJOBEXAM()")
	do check(cnt=expcnt,"$ZINTERRUPT ran "_expcnt_" time(s) after the $ZJOBEXAM() (ran "_cnt_")")
	set t=""
	tstart ():serial
	set t=t_$trestart
	trestart:$trestart<1
	tcommit
	do check(t="01","a TSTART/TRESTART transaction restarts once and commits ($TRESTART values "_t_")")
	quit
	;
sig	; a job interrupt (SIGUSR1) on the same line as $ZJOBEXAM(); then a second job interrupt
	do init
	zsystem "kill -USR1 "_$job set x=$zjobexam("")
	do check($zininterrupt=0,"$ZININTERRUPT is 0 after the $ZJOBEXAM()")
	do check(cnt=1,"$ZINTERRUPT ran once for the interrupt that arrived before the $ZJOBEXAM() (ran "_cnt_")")
	zsystem "kill -USR1 "_$job hang 0.5
	do check(cnt=2,"$ZINTERRUPT ran for a second interrupt too (ran "_cnt_" times in all)")
	quit
	;
trestart	; a job interrupt on the same line as $ZJOBEXAM(); then a TRESTART
	do init
	zsystem "kill -USR1 "_$job set x=$zjobexam("")
	do after(1)
	quit
	;
implicit	; a job interrupt on the same line as $ZJOBEXAM(); then a transaction restart caused by another process
	; (the other process updates ^x after the transaction read ^x)
	new d,v,t
	do init
	set ^x=0,d=$ztrnlnm("gtm_dist")
	zsystem "kill -USR1 "_$job set x=$zjobexam("")
	do check($zininterrupt=0,"$ZININTERRUPT is 0 after the $ZJOBEXAM()")
	set t=""
	tstart ():serial
	set t=t_$trestart,v=^x
	if $trestart=0 zsystem d_"/mumps -run upd^ydb1422"
	set ^x=v+1
	tcommit
	do check(t="01","the transaction restarts once because of the update by the other process ($TRESTART values "_t_")")
	do check(^x=101,"^x is 101 after the restarted transaction (is "_^x_")")
	quit
upd	set ^x=100
	quit
	;
ztset	; $ZTEXIT true; the first SET of a global in this process queues a job interrupt before the $ZJOBEXAM()
	do init
	set $ztexit=1
	set ^a(1)=2 set x=$zjobexam("")
	set $ztexit=0
	do after(1)
	quit
	;
ztkill	; the same with a KILL
	do init
	set $ztexit=1
	kill ^a set x=$zjobexam("")
	set $ztexit=0
	do after(1)
	quit
	;
;
; The following stages run in direct mode, as fuzz testing ran its inputs: "dm^ydb1422" writes the lines of a stage to
; <stage>.dm, which the subtest feeds to "mumps -dir". Each stage loses the interrupt as in ztkill (in direct mode the
; event that the KILL queues is not recognized before the $ZJOBEXAM() on the next line), then does one thing that,
; without the fix, recognizes the lost interrupt a second time while $ZININTERRUPT is still 1.
dm	; write the direct mode lines of stage $zcmdline to <stage>.dm
	new stage,i,line,f
	set stage=$zcmdline,f=stage_".dm"
	open f:newversion use f
	for i=1:1 set line=$text(@(stage_"+"_i)) quit:line'[";;"  write $piece(line,";;",2,99),!
	close f
	quit
	;
nextline	;; the next line start
	;;do init^ydb1422 set $ztexit=1
	;;kill ^a
	;;set x=$zjobexam("")
	;;set z=1
	;;set $ztexit=0 do after^ydb1422(1)
	;
gzwrite	;; a ZWRITE of a global
	;;do init^ydb1422 set $ztexit=1
	;;set ^b=1
	;;set x=$zjobexam("")
	;;zwrite ^g
	;;set $ztexit=0 do after^ydb1422(1)
	;
zjobexam2	;; a second $ZJOBEXAM()
	;;do init^ydb1422 set $ztexit=1
	;;kill ^a
	;;set x=$zjobexam("")
	;;set x=$zjobexam("")
	;;set $ztexit=0 do after^ydb1422(1)
	;
query	;; a $QUERY() loop over a global
	;;do init^ydb1422 set $ztexit=1
	;;kill ^a
	;;set x=$zjobexam("")
	;;set q="^q"
	;;for  set q=$query(@q) quit:q=""  write q,"=",@q,!
	;;set $ztexit=0 do after^ydb1422(1)
	;
tpztimeout	;; a TSTART, a ZWRITE in the transaction, then setting $ZTIMEOUT (the TROLLBACK with $ZTEXIT true runs $ZINTERRUPT again)
	;;do init^ydb1422 set $ztexit=1
	;;kill ^a
	;;set x=$zjobexam("")
	;;tstart ()
	;;zwrite y
	;;set $ztimeout=60
	;;trollback
	;;set $ztimeout=-1,$ztexit=0 do after^ydb1422(2)
	;
ztimeout	;; setting a $ZTIMEOUT that expires at once, then a ZWRITE
	;;do init^ydb1422 set $ztexit=1
	;;kill ^a
	;;set x=$zjobexam("")
	;;set $ztimeout="0:set z=1"
	;;zwrite y
	;;set $ztimeout=-1,$ztexit=0 do after^ydb1422(1)
	;
