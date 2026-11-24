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
gtm10597	;
	; Helper routine of the v71004/jnlbuf_stopkill-gtm10597 subtest. See the subtest script for the test flow.
	quit

start	; Start a process that does 1000 updates and wait for that process to terminate.
	; $ZCMDLINE is "<stage> <who>" where <stage> is "stop" or "kill" and <who> is "first" or "second".
	; The process is started with the JOB command (and not from the shell) so that the shell does not report
	; the termination of the first process by a signal.
	new stage,who,file,jobarg,pid,alivepid
	set stage=$piece($zcmdline," ",1),who=$piece($zcmdline," ",2)
	set file=who_"_"_stage
	; Job parameters need string literals, hence the indirection
	set jobarg="updates(stage,who):(output="""_file_".outx"":error="""_file_".errx"")"
	job @jobarg
	set pid=$zjob
	; A process that loops indefinitely is what this subtest guards against, hence the limited wait
	set alivepid=$$xwaitforproctodie^waitforproctodie(pid,300)
	if alivepid="" write "The ",who," process terminated",! quit
	write "FAIL : the ",who," process ",pid," is alive after 300 seconds. Stopping the process.",!
	zsystem "$gtm_dist/mupip stop "_pid
	quit

updates(stage,who)	;
	; The first process does a VIEW "JNLWAIT" after each update. That makes the process itself clean up the phase2
	; commit of the update in the journal buffer outside of a commit and without holding crit, which is where the
	; white-box test case terminates the process. Without crit, the termination is not repaired by the next process
	; salvaging crit, and a MUPIP STOP is not deferred because of crit.
	; The second process starts with a VIEW "JNLFLUSH", which waits for the journal file to be written before the
	; process commits anything. An update first would make the commit of the second process repair the journal
	; buffer, so the second process would not depend on the V7.1-004 changes.
	new i
	if "first"=who for i=1:1:1000 set ^x(stage,who,i)=$justify(i,200) view "JNLWAIT"
	else  view "JNLFLUSH" for i=1:1:1000 set ^x(stage,who,i)=$justify(i,200)
	quit

check	; Check how far each of the two processes of the stage ($ZCMDLINE) got
	new stage,last
	set stage=$zcmdline
	set last=+$order(^x(stage,"first",""),-1)
	do result("The first process was terminated before finishing its updates",last<1000,"last update is "_last)
	set last=+$order(^x(stage,"second",""),-1)
	do result("The second process finished its 1000 updates",last=1000,"last update is "_last)
	quit

result(what,ok,detail)	;
	write what," : ",$select(ok:"PASS",1:"FAIL ("_detail_")"),!
	quit
