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
; YDB#1448 : SimpleAPI calls, ZYDECODE, and ZYENCODE in triggers that ydb_set_s(), ydb_decode_s(), ZYDECODE, and ZYENCODE
; fire, in SimpleAPI and SimpleThreadAPI processes, and ZYDECODE and ZYENCODE in call-ins, with errors and TP restarts.
; A trigger takes no arguments, so ^act names the label of the trigger code to run.
;
ydb1448nest	;
	quit

trigger	; Add a SET trigger on ^x and one on ^t, each of which runs the label that ^act names
	if $ztrigger("item","-*")
	if $ztrigger("item","+^x(sub=*) -commands=S -xecute=""do @^act""")
	if $ztrigger("item","+^t(sub=*) -commands=S -xecute=""do @^act""")
	quit

set(act)	; SET ^x("p"), which fires the trigger, which runs act
	kill ^x,^y
	set ^n(1)=1,^act=act_"^ydb1448nest"
	set ^x("p")=1
	write "SET done",!
	quit

zydecode(act)	; ZYDECODE into ^x, which fires the trigger, which runs act, for each of its 2 nodes
	new j
	kill ^x,^y
	set ^n(1)=1,^act=act_"^ydb1448nest"
	set j=1,j(1)="{""p"":1,""q"":2}"
	zydecode ^x=j
	write "ZYDECODE done",!
	quit

zyencode(act)	; ZYENCODE a local variable into ^t, which fires the trigger, which runs act, when ZYENCODE stores the JSON
	new l
	kill ^t
	set ^n(1)=1,^act=act_"^ydb1448nest"
	set l("a")=1
	zyencode ^t=l
	write "ZYENCODE done: ",^t(1),!
	quit

nodenext	; Trigger code: an external call that calls ydb_node_next_s()
	do &nodenext
	quit

get	; Trigger code: an external call that calls ydb_get_s()
	do &get
	quit

decode	; Trigger code: an external call that calls ydb_decode_s()
	do &decode
	quit

encode	; Trigger code: an external call that calls ydb_encode_s()
	do &encode
	quit

nodenextst	; Trigger code: an external call that calls ydb_node_next_st()
	do &nodenextst
	quit

getst	; Trigger code: an external call that calls ydb_get_st()
	do &getst
	quit

query	; Trigger code: $QUERY() of a global variable and of a local variable
	new l
	set l(1)=1
	write "$QUERY(^n): ",$query(^n),!
	write "$QUERY(l): ",$query(l),!
	quit

zydecodey	; Trigger code: a ZYDECODE into ^y
	new j
	set j=1,j(1)="{""a"":1}"
	zydecode ^y($ztvalue)=j
	write "ZYDECODE in the trigger done",!
	quit

zyencodel	; Trigger code: a ZYENCODE of a local variable into a local variable
	new j,y
	set y(1)="a"
	zyencode j=y
	write "ZYENCODE in the trigger done",!
	quit

zydecodeget	; Trigger code: a ZYDECODE into ^y, whose error try writes, then an external call that calls ydb_get_s()
	do try("do zydecodey")
	do &get
	quit

restart	; Trigger code: restart the transaction on its first try
	if '$trestart trestart
	quit

none	; Trigger code that does nothing
	quit

cizy	; Call-in: a ZYDECODE and a ZYENCODE of local variables
	new j,o,t
	set j=1,j(1)="{""a"":1}"
	zydecode t=j
	zyencode o=t
	write "ZYDECODE and ZYENCODE done: ",o(1),!
	quit

cizyget	; Call-in for ydb_ci_t() and ydb_cip_t(): a ZYDECODE of a local variable, then an external call that calls ydb_get_st()
	new j,t
	set j=1,j(1)="{""a"":1}"
	zydecode t=j
	do &getst
	write "ZYDECODE, then ydb_get_st() done: ",t("a"),!
	quit

vars	; ZYENCODE and ZYDECODE with each kind of source and target: a local variable or a global variable without a trigger
	new j,l,o,t
	kill ^e,^d,^j,^l
	set (l("a"),^l("a"))=1,(l("b",1),^l("b",1))="x"
	zyencode o=l
	write "ZYENCODE o=l : ",o(1),!
	zyencode ^e=l
	write "ZYENCODE ^e=l : ",^e(1),!
	kill o,^e
	zyencode o=^l
	write "ZYENCODE o=^l : ",o(1),!
	zyencode ^e=^l
	write "ZYENCODE ^e=^l : ",^e(1),!
	set (j,^j)=1,(j(1),^j(1))="{""a"":1,""b"":[""x""]}"
	zydecode t=j
	write "ZYDECODE t=j : " zwrite t
	zydecode ^d=j
	write "ZYDECODE ^d=j : " zwrite ^d
	kill t,^d
	zydecode t=^j
	write "ZYDECODE t=^j : " zwrite t
	zydecode ^d=^j
	write "ZYDECODE ^d=^j : " zwrite ^d
	quit

json	; ZYDECODE JSON with every kind of value into a local and a global variable, ZYENCODE each back, and the empty array l("ea")
	; after an element is added to it, then ZYENCODE a node that has both a value and a "" subscript, which JSON cannot hold
	new j,l,o
	view "LVNULLSUBS"
	kill ^g
	set j=1,j(1)=$$jsontext
	zydecode l=j,^g=j
	zyencode o=l
	write "ZYENCODE o=l : ",o(1),!
	kill o
	zyencode o=^g
	write "ZYENCODE o=^g : ",o(1),!
	; An element added to the empty array "ea" makes it an array of one element
	set l("ea",0)="x"
	kill o
	zyencode o=l("ea")
	write "ZYENCODE o=l(""ea"") after SET l(""ea"",0)=""x"" : ",o(1),!
	set l("c")=1,l("c","")=2
	do try("zyencode o=l")
	quit

jsontext()	; JSON with every kind of value: numbers, constants, a "" key, and empty and nested objects and arrays
	new j
	set j="{""int"":1,""real"":1.5,""long"":42.689803664099244,""big"":1.5e50,""negzero"":-0.0,""t"":true,""f"":false,"
	set j=j_"""n"":null,""eo"":{},""ea"":[],""arr"":[1,[2,3],{""x"":[]}],""deep"":{""e"":{""f"":1}},""v"":{"""":5,""b"":1},"
	set j=j_"""s"":""text""}"
	quit j

nullcoll	; ZYENCODE of a local and a global variable whose subscripts are 0, "", and "a", with GT.M null collation, then
		; $QUERY() of the "" node, which gives the first node at its level, except while ZYENCODE runs
	new j,l,o
	view "LVNULLSUBS"
	kill ^g
	set j=1,j(1)="{""0"":1,"""":[7],""a"":2}"
	zydecode l=j,^g=j
	zyencode o=l
	write "ZYENCODE o=l : ",o(1),!
	kill o
	zyencode o=^g
	write "ZYENCODE o=^g : ",o(1),!
	write "$QUERY(l("""")) : ",$query(l("")),!
	write "$QUERY(^g("""")) : ",$query(^g("")),!
	quit

errors	; Errors in ZYDECODE and ZYENCODE, each followed by the same command without the error
	new j,o,t,u
	kill ^d,^e,^u
	set j=1,j(1)="{""a"":"
	do try("zydecode t=j")
	do try("zydecode ^d=j")
	set j(1)="{""a"":1}"
	zydecode t=j,^d=j
	write "ZYDECODE after the errors: ",t("a")," ",^d("a"),!
	do try("zyencode o=u")
	do try("zyencode o=^u")
	set u(1)=1,^u(1)=2
	zyencode o=u,^e=^u
	write "ZYENCODE after the errors: ",o(1)," ",^e(1),!
	quit

try(cmd)	; XECUTE cmd, and write the error it gets
	new $etrap
	set $etrap="write cmd,"" : "",$piece($zstatus,"","",3,99),! set $ecode="""" quit"
	xecute cmd
	quit

tprestart(cmd)	; In a transaction, ZYDECODE into ^x or ZYENCODE into ^t, whose trigger restarts the transaction on its first try
	new j,l,trestart
	kill ^x,^t
	set ^act="restart^ydb1448nest"
	set j=1,j(1)="{""p"":1,""q"":2}",l("a")=1
	tstart ():transactionid="batch"
	if "zydecode"=cmd zydecode ^x=j
	if "zyencode"=cmd zyencode ^t=l
	set trestart=$trestart
	tcommit
	if "zydecode"=cmd write "ZYDECODE in a transaction done ($TRESTART=",trestart,"): ",^x("p"),^x("q"),!
	if "zyencode"=cmd write "ZYENCODE in a transaction done ($TRESTART=",trestart,"): ",^t(1),!
	quit

blkmod(cmd,last)	; In a transaction, read ^b(1), or ^b(200) if last, which is in a later block, then have another process
			; change that node, so that ZYENCODE of ^b, or ZYDECODE into ^b, finds the block changed and restarts the
			; transaction from within the command. first is set if the command finishes on the first try.
	new done,first,i,j,o,sub,trestart
	kill ^b
	for i=1:1:200 set ^b(i)=$justify(i,100)
	set sub=$select(last:200,1:1),j=1,j(1)="{""1"":1}"
	tstart ():transactionid="batch"
	if $data(^b(sub))
	if '$trestart zsystem "$ydb_dist/yottadb -run %XCMD 'set ^b("_sub_")=$justify(-"_sub_",100)'"
	if "zyencode"=cmd zyencode o=^b
	if "zydecode"=cmd zydecode ^b=j
	set:'$trestart first=1
	set trestart=$trestart
	tcommit
	set done="$TRESTART="_trestart_", finished on the first try="_$data(first)
	if "zyencode"=cmd write "ZYENCODE o=^b in a transaction done (",done,"): ",$length(o(1))," bytes",!
	if "zydecode"=cmd write "ZYDECODE ^b=j in a transaction done (",done,"): ",^b(1),!
	quit
