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
;
ydb1440	; ZYENCODE to a global variable whose region has a maximum record size too small for a chunk of the JSON string or
	; for the number of chunks, which ZYENCODE stores in the destination node. Each stage runs in its own process on its
	; own database, whose maximum record size the caller sets.
	quit
stage1	; ZYENCODE ^gvn=lvn, with a maximum record size of 0
	new x
	set x("a")=1
	do check("zyencode ^y=x","REC2BIG","(1) is greater than maximum (0)")
	quit
stage2	; ZYENCODE ^gvn=^gvn, with a maximum record size of 0. A node with an empty value fits in a record of 0 bytes.
	set ^src("a")=""
	do check("zyencode ^y=^src","REC2BIG","(1) is greater than maximum (0)")
	quit
stage3	; ZYENCODE ^gvn=lvn, with a maximum record size of 1 and a JSON string of 16 chunks, as the number 16 needs 2 bytes
	new x
	set x("a")=1,x("b")=2
	do jsonlen("x",16)
	do check("zyencode ^y=x","REC2BIG","(2) is greater than maximum (1)")
	quit
stage4	; ZYENCODE ^gvn=^gvn, with a maximum record size of 1 and a JSON string of 16 chunks
	set ^src("a")=1,^src("b")=2
	do jsonlen("^src",16)
	do check("zyencode ^y=^src","REC2BIG","(2) is greater than maximum (1)")
	quit
stage5	; ZYENCODE ^gvn=lvn, with a maximum record size of 2 and a JSON string of 198 bytes, so 99 chunks, as the number 99
	; fits in 2 bytes
	new x
	set x("a")=$translate($justify("",189)," ","b")
	do jsonlen("x",198)
	do check("zyencode ^y=x","","")
	if 99=$get(^y) write "PASS : ^y is 99 (the number of chunks)",!
	else  write "FAIL : ^y is ",$get(^y),", expected 99",!
	do decode("x")
	quit
stage6	; ZYENCODE ^gvn=lvn, with a maximum record size of 2 and a JSON string of 199 bytes, so 100 chunks, as the number
	; 100 needs 3 bytes
	new x
	set x("a")=$translate($justify("",190)," ","b")
	do jsonlen("x",199)
	do check("zyencode ^y=x","REC2BIG","(3) is greater than maximum (2)")
	quit
jsonlen(src,exp)	; check that the JSON string of @src is exp bytes, by encoding it in a local variable
	new l
	zyencode l=@src
	if exp=$zlength(l(1)) write "PASS : the JSON string is ",exp," bytes",!
	else  write "FAIL : the JSON string is ",$zlength(l(1))," bytes, expected ",exp,!
	quit
decode(src)	; check that ZYDECODE of ^y gives back @src, which has the one node @src@("a")
	new d
	zydecode d=^y
	if (10=$data(d))&(d("a")=@src@("a"))&(""=$order(d("a"))) write "PASS : ZYDECODE of ^y gives back the source",!
	else  write "FAIL : ZYDECODE of ^y does not give back the source",! zwrite d
	quit
check(cmd,experr,exptext)	; run cmd, and check the error it issues (if any), that its $zstatus has exptext, and that ^y
	; has no node if it issues an error
	new err,zs
	do try(cmd)
	if experr=err write "PASS : ",$select(""=err:"no error",1:err)," as expected",!
	else  write "FAIL : got [",err,"] but expected [",experr,"]",!
	if ""=experr quit
	if zs[exptext write "PASS : ",err," reports a record size ",exptext,!
	else  write "FAIL : $zstatus is ",zs,!
	if $piece(zs,"Global variable: ",2)="^y" write "PASS : ",err," reports the destination ^y",!
	else  write "FAIL : $zstatus is ",zs,!
	if 0=$data(^y) write "PASS : $data(^y)=0 (nothing was stored)",!
	else  write "FAIL : $data(^y)=",$data(^y),", expected 0",! zwrite ^y
	quit
try(cmd)	; XECUTE cmd, and set err to the mnemonic of the error it issues (if any) and zs to its $zstatus
	new $etrap
	set err="",zs="",$etrap="set zs=$zstatus,err=$piece($piece($zstatus,"","",3),""-"",3),$ecode="""" quit"
	xecute cmd
	quit
