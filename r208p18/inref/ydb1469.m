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
; Helper for the r208p18/zyencode_spanreg-ydb1469 subtest. The global directory of the subtest maps the nodes below ^y, ^z,
; ^c and ^k("abcdefghijklmn") to other regions than the nodes themselves.
;
ydb1469	quit
stage1	; ZYENCODE ^gvn=lvn
	new x
	do fill(.x)
	zyencode ^y=x
	do chunks
	quit
stage2	; ZYENCODE ^gvn=^gvn
	new x
	kill ^y
	do fill(.x)
	merge ^src=x
	zyencode ^y=^src
	do chunks
	quit
stage3	; ZYDECODE lvn=^gvn
	new d
	do setjson
	do try("zydecode d=^y")
	do result("",""),same(.d)
	quit
stage4	; ZYDECODE ^gvn=^gvn
	new d
	do setjson
	do try("zydecode ^dst=^y")
	merge d=^dst
	do result("",""),same(.d)
	quit
stage5	; ZYENCODE where a chunk maps to a region with a maximum record size of 0
	new x
	do fill(.x)
	do try("zyencode ^z=x")
	do result("REC2BIG","Record size (1) is greater than maximum (0) for region: REC0"),nothing("^z")
	quit
stage6	; ZYENCODE where the key of a chunk is too long for the region of that chunk
	new x
	do fill(.x)
	do try("zyencode ^k(""abcdefghijklmn"")=x")
	do result("GVSUBOFLOW","(22) is greater than maximum (20) for region: KEY20"),nothing("^k")
	quit
stage7	; ZYENCODE where the number of chunks does not fit in the region of the destination node
	new x
	do fill(.x)
	do try("zyencode ^c=x")
	do result("REC2BIG","Record size (2) is greater than maximum (1) for region: REC1"),nothing("^c")
	quit
stage9	; ZYENCODE ^gvn=lvn, where the chunks of ^w map to 8 map entries that alternate between R2 and R3
	new x,l,i,json,bad,reg,prev,entries,d,dbad
	for i=1:1:120 set x(i)="value number "_i
	zyencode ^w=x
	zyencode l=x
	set json="",bad=0,prev="",entries=0
	for i=1:1:^w do
	. set reg=$view("REGION","^w("_i_")")
	. set:reg'=prev entries=entries+1,prev=reg
	. if $data(^|"one.gld"|w(i)) set bad=bad+1
	. if (i<^w)&($length($get(^w(i)))'=$select("R2"=reg:40,"R3"=reg:60,1:-1)) set bad=bad+1
	. set json=json_$get(^w(i))
	if 8=entries write "PASS: the chunks map to 8 map entries that alternate between R2 and R3",!
	else  write "FAIL: the chunks map to ",entries," map entries, expected 8",!
	if 'bad write "PASS: no chunk is in DEFAULT, and each chunk but the last fills a record of its region",!
	else  write "FAIL: ",bad," of ",^w," chunks are in DEFAULT, or not as long as the maximum record size of the region",!
	if json=l(1) write "PASS: the chunks in R2 and R3 have the whole JSON string",!
	else  write "FAIL: the chunks in R2 and R3 do not have the whole JSON string",!
	zydecode d=^w
	set dbad=0
	for i=1:1:120 set:$get(d(i))'=x(i) dbad=1
	if 'dbad write "PASS: ZYDECODE gives back the source",!
	else  write "FAIL: ZYDECODE does not give back the source",!
	quit
before8	; Store what ZYENCODE without the fix stores for x(1)=1, with the chunk in the region of ^y
	kill ^y,^|"one.gld"|y
	set ^|"one.gld"|y=1,^|"one.gld"|y(1)="{""1"": 1}"
	if 0=$data(^y(1)) write "PASS: the chunk is not in R2 before the move",!
	else  write "FAIL: the chunk is in R2 before the move",!
	quit
stage8	; ZYDECODE of the moved chunk
	new d
	if ($get(^y(1))="{""1"": 1}")&(0=$data(^|"one.gld"|y(1))) write "PASS: the chunk is in R2, and not in DEFAULT",!
	else  write "FAIL: the chunk is not in R2, or still in DEFAULT",!
	do try("zydecode d=^y")
	do result("","")
	if 1=$get(d(1)) write "PASS: ZYDECODE gives back the source",!
	else  write "FAIL: ZYDECODE does not give back the source",!
	quit
fill(x)	; Set the local that the stages encode. The JSON string is 484 bytes.
	new i
	for i=1:1:20 set x(i)="value number "_i
	quit
setjson	; SET the nodes that ZYENCODE should store for fill(), so that the chunks are in R2 and R3
	new x,l,i,pos,len
	kill ^y,^|"one.gld"|y
	do fill(.x)
	zyencode l=x
	set pos=1
	for i=1:1 quit:pos>$length(l(1))  set len=$select(3>i:40,1:60),^y(i)=$extract(l(1),pos,pos+len-1),pos=pos+len,^y=i
	quit
chunks	; Check the chunks that ZYENCODE stored in ^y, and that ZYDECODE gives back the source
	new x,l,i,json,bad,d
	do fill(.x)
	zyencode l=x
	set json="",bad=0
	for i=1:1:^y do
	. if $data(^|"one.gld"|y(i)) set bad=bad+1
	. if $length($get(^y(i)))>$select(3>i:40,1:60) set bad=bad+1
	. set json=json_$get(^y(i))
	if 'bad write "PASS: no chunk is in DEFAULT, or longer than the maximum record size of its region",!
	else  write "FAIL: ",bad," of ",^y," chunks are in DEFAULT, or longer than the maximum record size of the region",!
	if json=l(1) write "PASS: the chunks in R2 and R3 have the whole JSON string",!
	else  write "FAIL: the chunks in R2 and R3 do not have the whole JSON string",!
	zydecode d=^y
	do same(.d)
	quit
same(d)	; Check that d has the same nodes as the local of fill()
	new x,i,bad
	do fill(.x)
	set bad=0
	for i=1:1:20 set:$get(d(i))'=x(i) bad=1
	if 'bad write "PASS: ZYDECODE gives back the source",!
	else  write "FAIL: ZYDECODE does not give back the source",!
	quit
nothing(gvn)	; Check that gvn has no node in any region
	new i,bad,one
	set one="^|""one.gld""|"_$extract(gvn,2,99),bad=$data(@gvn)'=0
	if $data(@one) set bad=1
	if 'bad write "PASS: nothing was stored",!
	else  write "FAIL: ZYENCODE stored nodes",!
	quit
result(experr,exptext)	; Check the error that try() saved in err and zs
	if (err=experr)&((""=experr)!(zs[exptext)) write "PASS: ",$select(""=err:"no error",1:err_" error with the text "_exptext),!
	else  write "FAIL: expected [",experr,"] with the text [",exptext,"] but got [",zs,"]",!
	quit
try(cmd)	; XECUTE cmd, and set err to the mnemonic of the error (if any) and zs to $zstatus
	new $etrap
	set err="",zs="",$etrap="set zs=$zstatus,err=$piece($piece($zstatus,"","",3),""-"",3),$ecode="""" quit"
	xecute cmd
	quit
