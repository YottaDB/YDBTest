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
ydb1282err	; YDB#1282 : ZYENCODE and ydb_encode_s() free their Jansson tree after an error, and ZYDECODE into a local variable
		; with subscripts leaves no copies of them allocated when reading the JSON fails
	quit

zyenc	; A call-in for ydb1282leak: ZYENCODE of a local variable with a value that is not valid UTF-8, under a node whose
	; subscripts are long, so that the tree that ZYENCODE builds before the error has nodes at several levels. $ETRAP
	; handles the error, counts it in ^errs, and puts the names of the errors in ^errs(1), for ydb1282leak to report.
	new t,o,$etrap
	set $etrap="set ^errs=$get(^errs)+1,^errs(1)=$$names($zstatus),$ecode="""" quit"
	do tree(.t)
	zyencode o=t
	quit

tree(t)	; The local variable that zyenc and ydb1282leak encode: a node whose value is valid, next to one whose value is not
	set t($$str("a",200),$$str("b",300),"ok")=1,t($$str("a",200),$$str("b",300),$$str("c",150))=$char(255)
	quit

zydec(n)	; A call-in for ydb1282heap: ZYDECODE of JSON in 2 chunks, from a local variable if the first letter of n is "l", or
		; from a global variable if it is "g", into one with subscripts that the second letter names in the same way. $ETRAP
		; handles the error, counts it in ^errs, and puts the names of the errors in ^errs(1), for ydb1282heap to report.
	new s,t,$etrap
	set $etrap="set ^errs=$get(^errs)+1,^errs(1)=$$names($zstatus),$ecode="""" quit"
	set s=2,s(1)="{""a"":""",s(2)=$$str("x",100)_"""}"
	kill ^s,^t
	merge:"g"=$extract(n) ^s=s
	if "ll"=n zydecode t(1)=s
	if "lg"=n zydecode ^t(1)=s
	if "gl"=n zydecode t(1)=^s
	if "gg"=n zydecode ^t(1)=^s
	quit

noreg	; ZYENCODE of ^g(4), whose walk, after its last node, looks for the next node in ^g(5:), which the global directory maps to
	; a region whose database file does not exist, so a SimpleAPI call that ZYENCODE makes returns an error. Then ZYENCODE of
	; ^g(4,1), which shows that the error left no tree behind for the next ZYENCODE. It writes only the names of the errors,
	; as the arguments of DBFILERR, such as the path of the database file, change from run to run, and ZYENCODE issues
	; DBFILERR again after ZYENCODEINCOMPL without them.
	new o
	set ^g(4,1)=1,^g(4,2)=2
	do
	. new $etrap
	. set $etrap="write ""ZYENCODE of ^g(4) got "",$$names($zstatus),! set $ecode="""" quit"
	. zyencode o=^g(4)
	. write "ZYENCODE of ^g(4) stored ",o(1),!
	kill o
	zyencode o=^g(4,1)
	write "ZYENCODE of ^g(4,1) stored ",o(1),!
	quit

leakdec	; ZYDECODE into a(1,"two"), a local variable with subscripts, 1,000 times from each of these sources, which make it fail
	; as it reads the JSON:
	; - a global variable whose count of chunks is not a positive integer
	; - a global variable that lacks a chunk
	; - a local variable whose count of chunks is not a positive integer
	; - a local variable that lacks a chunk
	; $ZUSEDSTOR stays the same if the failed ZYDECODE leaves no copies of the subscripts of a(1,"two") allocated. Then
	; ZYDECODE into a(1,"two") from a global variable and a local variable that hold the JSON.
	new case,g,a
	for case="gcount","gchunk","lcount","lchunk" do dec(case,1000)
	kill ^g,g,a
	set ^g=2,^g(1)="{""k"":",^g(2)="[1,2]}",g=1,g(1)="{""k"":3}"
	zydecode a(1,"two")=^g
	write "ZYDECODE into a(1,""two"") from a global variable: " zwrite a
	kill a
	zydecode a(1,"two")=g
	write "ZYDECODE into a(1,""two"") from a local variable: " zwrite a
	quit

dec(case,n)	; ZYDECODE into a(1,"two") n times from the source that case names, and write the error and how $ZUSEDSTOR changed.
		; The ZYDECODE before them is not counted, as the first in a process allocates memory that the process keeps.
	new i,g,err,before,grew
	kill ^g
	set:"gcount"=case ^g="",^g(1)="{}"
	set:"gchunk"=case ^g=2,^g(1)="{""k"":"
	set:"lcount"=case g=0,g(1)="{}"
	set:"lchunk"=case g=2,g(1)="{""k"":"
	do dec1(case,.g,.err)
	set before=$zusedstor
	for i=1:1:n do dec1(case,.g,.err)
	set grew=$zusedstor-before
	write $select("g"=$extract(case):"global",1:"local")," variable, "
	write $select("count"=$extract(case,2,6):"its count",1:"a chunk")
	write " not right: ",err,", and after ",n," more, $ZUSEDSTOR "
	write $select('grew:"is the same",1:"grew by "_grew_" bytes"),!
	quit

dec1(case,g,err)	; One ZYDECODE into a(1,"two") from the source that case names, whose error $ETRAP stores in err
	new a,$etrap
	set $etrap="set err=$piece($zstatus,"","",3,$length($zstatus,"","")),$ecode="""" quit"
	if "g"=$extract(case) zydecode a(1,"two")=^g
	else  zydecode a(1,"two")=g
	quit

names(z)	; The names of the errors in z, a $ZSTATUS, without their text, as in "%YDB-W-ZYENCODEINCOMPL, %YDB-E-DBFILERR"
	new names,i
	set names=""
	for i=2:1:$length(z,",%") set names=names_$select(""=names:"",1:", ")_"%"_$piece($piece(z,",%",i),",")
	quit names

str(c,len)	; A string of len copies of the character c
	quit $translate($justify("",len)," ",c)
