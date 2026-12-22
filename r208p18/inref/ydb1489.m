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
; [YDB#1489] ZYDECODE into a global variable stores a node that the region of the node allows
;
; The global directory maps ^y to DEFAULT, with a key size of 64 and a record size of 256, and ^y(2) to BIG, with a key
; size of 1019 and a record size of 4080.
;
ydb1489	;
	quit

fits	; Stage 1 : a key of 300 bytes, and a value of 1,000 bytes, under the key "2", which maps to BIG
	new k,v
	set k=$translate($justify("",300)," ","k"),v=$translate($justify("",1000)," ","v")
	kill ^y
	do dec("{""1"": 1, ""2"": {"""_k_""": 2}}")
	if ($get(^y(1))=1)&($get(^y(2,k))=2) write "PASS : ZYDECODE stored ^y(1)=1 and ^y(2,<300 bytes>)=2",!
	else  write "FAIL : ZYDECODE did not store ^y(1)=1 and ^y(2,<300 bytes>)=2",!
	kill ^y
	do dec("{""1"": 1, ""2"": {""a"": """_v_"""}}")
	if ($get(^y(1))=1)&($get(^y(2,"a"))=v) write "PASS : ZYDECODE stored ^y(1)=1 and ^y(2,""a"")=<1,000 bytes>",!
	else  write "FAIL : ZYDECODE did not store ^y(1)=1 and ^y(2,""a"")=<1,000 bytes>",!
	quit

toobig	; Stage 2 : a key and a value that are too long for the region of their node, BIG or DEFAULT
	new k,v,w
	set k=$translate($justify("",1018)," ","k"),v=$translate($justify("",5000)," ","v"),w=$translate($justify("",300)," ","w")
	kill ^y
	do cmp("set "_$name(^y(2,k))_"=2","{""2"": {"""_k_""": 2}}",0)
	do cmp("set ^y(2,""a"")=v","{""2"": {""a"": """_v_"""}}",1)
	do cmp("set ^y(1)=w","{""1"": """_w_"""}",1)
	quit

roundtrip	; Stage 3 : ZYENCODE of ^y with the nodes of stage 1, and ZYDECODE of the JSON of ZYENCODE into ^y after a KILL of ^y
	new k,v,j1,j2,i,same,$etrap
	set k=$translate($justify("",300)," ","k"),v=$translate($justify("",1000)," ","v")
	kill ^y
	set ^y(1)=1,^y(2,k)=2,^y(2,"a")=v
	zyencode j1=^y
	kill ^y
	set $etrap="write ""ZYDECODE got "",$piece($zstatus,"","",3,$length($zstatus,"","")),! set $ecode="""" quit"
	do
	. zydecode ^y=j1
	set $etrap=""
	if $data(^y) zyencode j2=^y
	set same=(j1=$get(j2))
	for i=1:1:j1 set same=same&($get(j1(i))=$get(j2(i)))
	if same&($get(^y(2,k))=2)&($get(^y(2,"a"))=v) write "PASS : ZYDECODE stored the nodes that ZYENCODE read",!
	else  write "FAIL : ZYDECODE did not store the nodes that ZYENCODE read",!
	quit

dec(json)	; ZYDECODE of json into ^y, which writes the errors that the ZYDECODE issues
	new j,$etrap
	set $etrap="write ""ZYDECODE got "",$piece($zstatus,"","",3,$length($zstatus,"","")),! set $ecode="""" quit"
	set j=1,j(1)=json
	zydecode ^y=j
	quit

cmp(setcmd,json,show)	; Compare the errors of a ZYDECODE of json into ^y, after ZYDECODEINCOMPL, with those of setcmd
	; show says whether to write the errors, or only their length
	new set,zy,incompl
	set set=$$err(setcmd,""),zy=$$err("zydecode ^y=j",json)
	set incompl="%YDB-W-ZYDECODEINCOMPL, Error encountered during ZYDECODE; operation may be incomplete,"
	if show write "SET      : ",$zwrite(set),!
	else  write "The errors of the SET are ",$length(set)," bytes long, and start with ",$zwrite($extract(set,1,100)),!
	if (set'="no error")&(zy=(incompl_set)) write "PASS : ZYDECODE issued the errors of ",$extract(setcmd,1,11),"... after ZYDECODEINCOMPL",!
	else  write "FAIL : ZYDECODE issued ",$zwrite(zy),!
	quit

err(cmd,json)	; XECUTE cmd, with the JSON in j, and return the errors that cmd issues, without the code and location of $ZSTATUS
	new z
	do x(cmd,json)
	quit z

x(cmd,json)	; XECUTE cmd for err(), which sets z in the $ETRAP of x()
	new j,$etrap
	set $etrap="set z=$piece($zstatus,"","",3,$length($zstatus,"","")),$ecode="""" quit"
	set j=1,j(1)=json,z="no error"
	xecute cmd
	quit
