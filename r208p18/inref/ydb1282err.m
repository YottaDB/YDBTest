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
ydb1282err	; YDB#1282 : ZYENCODE and ydb_encode_s() free their Jansson tree after an error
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

names(z)	; The names of the errors in z, a $ZSTATUS, without their text, as in "%YDB-W-ZYENCODEINCOMPL, %YDB-E-DBFILERR"
	new names,i
	set names=""
	for i=2:1:$length(z,",%") set names=names_$select(""=names:"",1:", ")_"%"_$piece($piece(z,",%",i),",")
	quit names

str(c,len)	; A string of len copies of the character c
	quit $translate($justify("",len)," ",c)
