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
ydb1416	;
	; Helper routine of the r208p11/gbldef_concurrent_coll-ydb1416 subtest. See the subtest script for the test flow.
	quit

stage	; Run one stage. $ZCMDLINE is the stage : "set", "get", "tp", "other", "act" or "newgvt".
	new stage,i,f,pid,jobarg
	set stage=$zcmdline
	kill ^X,^Y
	if '$$kill^%GBLDEF("^X") write "FAIL : $$kill^%GBLDEF(""^X"") returned 0",!	; start with the default collation
	for f="ready.txt","go.txt","done.txt" if ""'=$zsearch(f,-1) open f close f:delete
	; Job parameters need string literals, hence the indirection
	set jobarg="second(stage):(output=""second_"_stage_".outx"":error=""second_"_stage_".errx"")"
	; In stage "newgvt", the second process runs under gdb (see the subtest script) and writes the pid of that process to pid.txt
	if "newgvt"=stage zsystem "./gdb_newgvt.csh"
	else  job @jobarg set pid=$zjob
	for i=1:1:6000 quit:""'=$zsearch("ready.txt",-1)  hang 0.01
	; Stage "act" changes the alternative collation sequence (act) of ^X, the other stages its numeric collation (nct)
	if "act"=stage do check("$$set^%GBLDEF(""^X"",0,1) returns 1",1=$$set^%GBLDEF("^X",0,1),"")
	else  do check("$$set^%GBLDEF(""^X"",1,0) returns 1",1=$$set^%GBLDEF("^X",1,0),"")
	set f="go.txt" open f:newversion close f
	for i=1:1:6000 quit:""'=$zsearch("done.txt",-1)  hang 0.01
	do check("The second process finished",""'=$zsearch("done.txt",-1),"")
	if "newgvt"=stage set f="pid.txt" open f:readonly use f read pid use $principal close f
	do waitforproctodie^waitforproctodie(pid,300)
	write "# Output of the second process follows",!
	do show("second_"_stage_".outx")	; .outx and .errx so that the test framework does not flag the expected COLLCHANGED
	do show("second_"_stage_".errx")
	if "act"=stage do  quit
	. do check("^X(""%G"",""a"") is ""a""","a"=$get(^X("%G","a")),$get(^X("%G","a")))
	. do check("^X(""%G"",""b"") collates before ^X(""%G"",""a"")","b"=$order(^X("%G","")),$order(^X("%G","")))
	do check("^X(""%G"",1) is 1",1=$get(^X("%G",1)),$get(^X("%G",1)))
	do check("^X(""%G"",10) collates before ^X(""%G"",9)","10"=$order(^X("%G",1)),$order(^X("%G",1)))
	quit

secondgdb	; The second process of stage "newgvt". Output goes to a file as gdb runs this process.
	new f
	set f="pid.txt" open f:newversion use f write $job,! close f
	set f="second_newgvt.outx" open f:newversion use f
	do second("newgvt")
	close f
	quit

second(stage)	; The second process. Gets the collation of ^X, then waits for the first process to change the collation.
	; In stage "newgvt", the process opens the database but does not access ^X before the change.
	new f,i
	if "newgvt"=stage set ^Y=1
	else  set ^X(1)=1 kill ^X
	set f="ready.txt" open f:newversion close f
	for i=1:1:6000 quit:""'=$zsearch("go.txt",-1)  hang 0.01
	if "other"=stage set ^Y=1	; access another global first
	; The first try can get a COLLCHANGED error. The second try must work.
	for i=1:1:2 quit:$$try(stage,i)
	if "act"=stage set ^X("%G","b")="b"
	else  set ^X("%G",9)=9,^X("%G",10)=10
	set f="done.txt" open f:newversion close f
	quit

try(stage,i)	; Return 1 if the operation of "stage" worked, 0 if the operation got an error
	new $etrap,ok
	set ok=0
	set $etrap="write ""Try "",i,"" : "",$piece($zstatus,"","",3),! set $ecode="""" quit 0"
	if "get"=stage set ok=(""=$get(^X("%G",1))) set ^X("%G",1)=1
	if ("set"=stage)!("other"=stage)!("newgvt"=stage) set ^X("%G",1)=1 set ok=1
	if "tp"=stage tstart ():serial set ^X("%G",1)=1 tcommit  set ok=1
	if "act"=stage set ^X("%G","a")="a" set ok=1
	write "Try ",i," : ",$select(ok:"no error",1:"unexpected result"),!
	quit ok

show(file)	;
	new line,$etrap
	set $etrap="set $ecode="""" close file quit"
	open file:readonly
	use file
	for  read line quit:$zeof  use $principal write line,! use file
	close file
	quit

check(what,ok,value)	;
	write what," : ",$select(ok:"PASS",1:"FAIL ["_value_"]"),!
	quit
