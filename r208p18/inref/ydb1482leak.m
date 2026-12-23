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
; YDB#1482: ZYENCODE copies the subscripts of its source variable into buffers for the encode. Each stage below runs a
; ZYENCODE that fails with an error, many times, and checks that every run fails with the expected error and that
; $ZUSEDSTOR does not grow by 1 byte or more per failure. The subscripts are 1 to 3 bytes long, so a build that leaks the
; buffers grows by at least 3 bytes per failure. The first failure is not counted, so that memory that the first run
; allocates once does not count as a leak.
ydb1482leak
	quit
init	; Load the trigger that makes every update of ^dst fail, and set the global variables of the stages
	if '$ztrigger("item","+^dst(sub=*,chunk=*) -commands=S -xecute=""set $ecode="""",U1482,""""""") write "FAIL: $ZTRIGGER()",!
	set ^src(1,2,3,"a")=1
	quit
encgbl	; Stage 1: ZYENCODE ^dst("k")=^src(1,2,3) fails in the trigger on ^dst
	do run("zyencode ^dst(""k"")=^src(1,2,3)",500,"U1482")
	quit
enclcl	; Stage 2: ZYENCODE ^dst("k")=l(1,2,3) fails in the trigger on ^dst
	new l
	set l(1,2,3,"a")=1
	do run("zyencode ^dst(""k"")=l(1,2,3)",500,"U1482")
	quit
encstp	; Stage 3: ZYENCODE x=s(1,...,10) fails with STPCRIT while it stores the JSON in x
	new i,s,v
	set v=$justify("",200)
	for i=1:1:5000 set s(1,2,3,4,5,6,7,8,9,10,i)=v
	do run("kill x set $zstrpllim=1 zyencode x=s(1,2,3,4,5,6,7,8,9,10)",100,"STPCRIT")
	quit
encztim	; Stage 4: ZYENCODE x=s(1,...,10) of 5001 nodes fails with JANSSONENCODEERROR, with a $ZTIMEOUT of 1 millisecond that
	; expires during the encode, which takes about 6 milliseconds in a Release build
	new s,i,vec
	for i=1:1:5000 set s(1,2,3,4,5,6,7,8,9,10,i)=i
	; A node with a value and a node under it is not valid JSON, so the encode fails at the last node
	set s(1,2,3,4,5,6,7,8,9,10,5001)=1,s(1,2,3,4,5,6,7,8,9,10,5001,"")=1
	set vec=0
	do run("set $ztimeout=""0.001:set vec=vec+1"" zyencode x=s(1,2,3,4,5,6,7,8,9,10)",300,"JANSSONENCODEERROR")
	if 300=vec write "PASS: the $ZTIMEOUT vector ran in each of the 300 runs",!
	else  write "FAIL: the $ZTIMEOUT vector ran in ",vec," of the 300 runs",!
	quit
run(cmd,n,err)	; Run cmd n times, each time in a frame whose $ETRAP counts the error, then check the errors and $ZUSEDSTOR
	new i,s0,errs,other,last,grow
	set (errs,other)=0,last=""
	do sortbuf
	for i=1:1:n do once(cmd) set:1=i s0=$zusedstor
	set grow=$zusedstor-s0
	if (errs=n)&(0=other) write "PASS: all ",n," runs failed with ",err,!
	else  write "FAIL: ",errs," of ",n," runs failed with ",err,", ",other," failed with another error, the last was: ",last,!
	if grow<(n-1) write "PASS: $ZUSEDSTOR grew by less than 1 byte per failure after the first",!
	else  write "FAIL: $ZUSEDSTOR grew by ",grow," bytes over ",n-1," failures",!
	quit
sortbuf	; The first garbage collection of the string pool that sorts 64 or more strings allocates a buffer that the process
	; keeps. Run one now, with 100 strings in the pool, as with a $ZTIMEOUT pending, the first can come after the first run.
	new i,t
	for i=1:1:100 set t(i)=$justify(i,10)
	view "STP_GCOL"
	quit
once(cmd)	; $ETRAP code ends with a QUIT from the XECUTE frame, so execution goes on after the XECUTE after an error too
	new $etrap,trapped
	set $etrap="do trap^ydb1482leak",trapped=0
	xecute cmd
	set:'trapped other=other+1,last="no error"
	quit
trap	set trapped=1
	if ($zstatus[("-"_err_","))!($ecode[(","_err_",")) set errs=errs+1
	else  set other=other+1,last=$zstatus
	; $ZSTRPLLIM=0 would set the floor of 150000 bytes, not remove the limit, so set the largest limit instead
	set $ecode="",$zstrpllim=2147483647
	quit
