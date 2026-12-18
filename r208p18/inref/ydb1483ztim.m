;#################################################################
;#								#
;# Copyright (c) 2026 YottaDB LLC and/or its subsidiaries.	#
;# All rights reserved.						#
;#								#
;#	This source code contains the intellectual property	#
;#	of its copyright holder(s), and is made available	#
;#	under a license.  If you do not know the terms of	#
;#	the license, please stop and do not read further.	#
;#								#
;#################################################################
; YDB#1483: stages 1 to 6 set a $ZTIMEOUT of 10 milliseconds and, on the same line, run a ZYENCODE or ZYDECODE of 50000
; nodes, which takes longer than that, so the time expires while the command runs. Each checks that the command gets no
; error and gives the same result as without the $ZTIMEOUT, that the vector runs exactly once, after the command
; finishes, and that the command does not run again after the vector. Stage 7 does the same with a MUPIP INTRPT that a
; JOB process sends during a ZYDECODE ^x=e of enough nodes to take about half a second, and $ZINTERRUPT. If the command
; finished before the event, which only a much faster system could do, the stage cannot check the order, and it says so.
ydb1483ztim
	quit
init	; Set the source variables
	new i,b
	kill ^b,^e
	for i=1:1:50000 set ^b(i)=$justify(i,20)
	merge b=^b
	zyencode ^e=b
	quit
encll	; Stage 1: ZYENCODE x=b
	new b,x
	merge b=^b
	do run("zyencode x=b","b","x")
	quit
encgl	; Stage 2: ZYENCODE ^x=b
	new b
	merge b=^b
	kill ^x
	do run("zyencode ^x=b","b","^x")
	quit
enclg	; Stage 3: ZYENCODE x=^b
	new b,x
	merge b=^b
	do run("zyencode x=^b","^b","x")
	quit
decll	; Stage 4: ZYDECODE x=e
	new b,x,e
	merge b=^b
	zyencode e=b
	do run("zydecode x=e","e","x")
	quit
decgl	; Stage 5: ZYDECODE ^x=e
	new b,e
	merge b=^b
	zyencode e=b
	kill ^x
	do run("zydecode ^x=e","e","^x")
	quit
declg	; Stage 6: ZYDECODE x=^e
	new b,x
	merge b=^b
	do run("zydecode x=^e","^e","x")
	quit
run(cmd,src,dst)	; Run cmd with a $ZTIMEOUT of 10 milliseconds, then check the error, the vector and the result
	; The vector also changes a node that a run of cmd after the vector would change too: for a ZYENCODE, it sets the node
	; (0) of the source, which would then be in the result, and for a ZYDECODE, it sets the node (1) of the result, which
	; would then get its value from the JSON again.
	new $etrap,vector,vectortime,vec,start,end,err,errtext
	set (vector,err)=0,$etrap="set err=1,errtext=$zstatus,$ecode="""" quit"
	set vec=$name(@$select("zyencode"=$extract(cmd,1,8):src_"(0)",1:dst_"(1)"))
	set vec="set vector=vector+1,vectortime=$zut,"_vec_"=""vector"""
	do x("set start=$zut,$ztimeout=""0.01:""_vec "_cmd_" set end=$zut")
	do check(cmd,src,dst,"$ZTIMEOUT vector",vector,$get(vectortime),start,$get(end),err,$get(errtext))
	quit
intr	; Stage 7: MUPIP INTRPT, from a JOB process, during a ZYDECODE ^x=e
	new i,n,b,e,intr,intrtime,start,end,err,errtext,child,try,late,$etrap
	; MUPIP INTRPT takes about 0.1 seconds to arrive, and a Debug build decodes about 10 times slower than a Release
	; build, so time a ZYDECODE of 20000 nodes, and decode as many nodes as take about half a second, from 100000 to
	; 1000000. On a loaded system, the JOB process may take longer than that to send MUPIP INTRPT, so if the signal
	; comes after the ZYDECODE finishes, try again with twice as many nodes, up to 3 attempts.
	for i=1:1:20000 set b(i)=i
	zyencode e=b
	kill ^y set start=$zut zydecode ^y=e set end=$zut kill ^y
	set n=20000*500000\(end-start+1)
	set:n<100000 n=100000 set:n>1000000 n=1000000
	set $zinterrupt="set intr=intr+1,intrtime=$zut,^x(1)=""vector"""
	set $etrap="set err=1,errtext=$zstatus,$ecode="""" quit"
	for try=1:1:3 do  quit:1'=late
	. for i=$order(b(""),-1)+1:1:n set b(i)=i
	. kill e zyencode e=b
	. kill ^x,^sent,intrtime,end,errtext
	. set (intr,err,late)=0
	. job child($job):(output="child.mjo":error="child.mje")
	. set child=$zjob
	. do x("set start=$zut zydecode ^x=e set end=$zut")
	. for i=1:1:6000 quit:'$zgetjpi(child,"isprocalive")  hang 0.01
	. if $zgetjpi(child,"isprocalive") set late=-1 quit
	. if '$data(^sent) set late=-2 quit
	. ; MUPIP INTRPT returns after it sends the signal, so if ^sent, the time after that, is before the end of the
	. ; ZYDECODE, the signal came during the ZYDECODE.
	. if 'err,^sent>$get(end) set late=1,n=2*n
	if -1=late write "FAIL: the JOB process that sends MUPIP INTRPT did not finish",! quit
	if -2=late write "FAIL: the JOB process did not send MUPIP INTRPT",! quit
	if late write "NOTE: MUPIP INTRPT came after zydecode ^x=e finished in all 3 attempts, so the stage was not tested",! quit
	do check("zydecode ^x=e","e","^x","$ZINTERRUPT",intr,$get(intrtime),start,$get(end),err,$get(errtext))
	quit
x(code)	; XECUTE code in a frame of its own, so that a QUIT in $ETRAP after an error in code returns to the caller
	xecute code
	quit
child(ppid)	; Send MUPIP INTRPT to ppid once its ZYDECODE ^x=e has set ^x(1000), then set ^sent to the time
	new i
	for i=1:1:60000 quit:$data(^x(1000))  hang 0.001
	zsystem "$gtm_dist/mupip intrpt "_ppid
	set ^sent=$zut
	quit
check(cmd,src,dst,what,count,time,start,end,err,errtext)	; Check the error, the count and time of what, and the result
	new res,chk,exp,once
	if err write "FAIL: ",cmd," got an error: ",errtext,! quit
	write "PASS: ",cmd," got no error",!
	; The vector runs after cmd, so if cmd took less than its 10 milliseconds, the vector has not run yet
	if (end-start)<10000 write "NOTE: ",cmd," took less than 10 milliseconds, so the order was not tested",! quit
	if 1'=count write "FAIL: the ",what," ran ",count," times, not once",! quit
	write "PASS: the ",what," ran once",!
	if time<end write "FAIL: the ",what," ran before ",cmd," finished",!
	else  write "PASS: the ",what," ran after ",cmd," finished",!
	; Undo the change of the vector, after checking that cmd did not run again after it. A ZYENCODE puts the JSON in
	; chunks whose size depends on the destination, so ZYDECODE its result first.
	if "zyencode"=$extract(cmd,1,8) do
	. zydecode res=@dst
	. set once='$data(res(0))
	. kill @src@(0),res(0)
	else  do
	. set once=("vector"=@dst@(1))
	. set @dst@(1)=b(1)
	. merge res=@dst
	if once write "PASS: ",cmd," did not run again after the ",what,!
	else  write "FAIL: ",cmd," ran again after the ",what,!
	; Compare the JSON of the result, from a ZYENCODE to a local variable, with the JSON of b
	zyencode chk=res
	zyencode exp=b
	if $$same("chk","exp") write "PASS: ",$select("zyencode"=$extract(cmd,1,8):"a ZYDECODE of "_dst,1:dst)," is the same as b",!
	else  write "FAIL: ",$select("zyencode"=$extract(cmd,1,8):"a ZYDECODE of "_dst,1:dst)," is not the same as b",!
	quit
same(a,b)	; Return 1 if the local variables named a and b have the same top node and nodes with one subscript
	new i
	if @a'=@b quit 0
	for i=1:1:@a quit:@a@(i)'=@b@(i)
	quit @a@(i)=@b@(i)
