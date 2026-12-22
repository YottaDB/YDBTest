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
; [YDB#1488] ZYENCODE and ZYDECODE issue an error of a database operation with all of the arguments of the error, and
; the errors after the error
;
; Each stage compares the errors that ZYENCODE or ZYDECODE issues after ZYENCODEINCOMPL or ZYDECODEINCOMPL with the errors
; that a SET of the same node issues, which have all their arguments.
;
ydb1488	;
	quit

dbfilerr	; Stage 1 : DBFILERR, with the name of the file and the errno, from a node in ^g(5:)
	set ^g(4,1)=1
	do cmp("set ^g(5)=1","zyencode o=^g(4)","",1)
	do cmp("set ^g(5)=1","zydecode ^g=j","{""5"": 1}",1)
	quit

gvsuboflow	; Stage 2 : GVSUBOFLOW, with the lengths and the region, and then GVIS, from a node in ^y(2), which maps to SMALL
	new s
	set s=$translate($justify("",40)," ","s")
	do cmp("set "_$name(^y(2,s,s))_"=1","zydecode ^y=j","{""2"": {"""_s_""": {"""_s_""": 1}}}",1)
	quit

rec2big	; Stage 3 : REC2BIG, with the sizes and the region, and then GVIS, from a node in ^y(2), which maps to SMALL
	new v
	set v=$translate($justify("",300)," ","v")
	do cmp("set ^y(2,""a"")=v","zydecode ^y=j","{""2"": {""a"": """_v_"""}}",1)
	quit

longkey	; Stage 4 : GVSUBOFLOW for a key of 1,018 bytes in DEFAULT, whose GVIS makes $ZSTATUS longer than 1,183 bytes
	new k
	set k=$translate($justify("",1018)," ","k")
	do cmp("set "_$name(^w(k))_"=1","zydecode ^w=j","{"""_k_""": 1}",0)
	quit

nulsubsc	; Stage 5 : NULSUBSC, with the operation and the file name, and then GVIS, from a node in ^y(2), which maps to SMALL
	do cmp("set ^y(2,"""",""b"")=1","zydecode ^y=j","{""2"": {"""": {""b"": 1}}}",1)
	quit

dbpriverr	; Stage 6 : DBPRIVERR, with the file name, from a node of ^r, which maps to the read-only database of RDONLY
	do cmp("set ^r(1)=1","zydecode ^r=j","{""1"": 1}",1)
	quit

settext	; Stage 7, first process : write the errors of a SET of ^y(1), which opens DEFAULT, and then of ^y(2,"a"), which opens
	; SMALL, whose database shmget() the white box test makes fail, to settext.txt
	new file
	set file="settext.txt"
	open file:newversion use file write $$err("set ^y(1)=0 set ^y(2,""a"")=1",""),! close file
	quit

dbfilerrtext	; Stage 7, second process : DBFILERR, with the file name, and then TEXT and the errno, from a ZYDECODE into ^y that
	; opens DEFAULT, and then SMALL for ^y(2,"a"), whose database shmget() the white box test makes fail
	new file,set
	set file="settext.txt"
	open file:readonly use file read set close file
	do cmpset(set,"set ^y(1)=0 set ^y(2,""a"")=1","zydecode ^y=j","{""2"": {""a"": 1}}",1)
	quit

cmp(setcmd,zycmd,json,show)	; Compare the errors of zycmd, after ZYENCODEINCOMPL or ZYDECODEINCOMPL, with those of setcmd
	; show says whether to write the errors, or only their length
	do cmpset($$err(setcmd,""),setcmd,zycmd,json,show)
	quit

cmpset(set,setcmd,zycmd,json,show)	; Compare the errors of zycmd with set, the errors of setcmd
	new zy,incompl
	set zy=$$err(zycmd,json)
	set incompl=$select("zyencode"=$extract(zycmd,1,8):"%YDB-W-ZYENCODEINCOMPL",1:"%YDB-W-ZYDECODEINCOMPL")
	set incompl=incompl_", Error encountered during "_$$FUNC^%UCASE($extract(zycmd,1,8))_"; operation may be incomplete,"
	if show do
	. write "SET      : ",$zwrite(set),!
	. write "ZY*CODE  : ",$zwrite(zy),!
	else  write "The errors of the SET are ",$length(set)," bytes long, and end with ",$zwrite($extract(set,$length(set)-5,$length(set))),!
	if (set'="no error")&(zy=(incompl_set)) write "PASS : ",zycmd," issued the errors of ",$extract(setcmd,1,11),"... after ",$piece(incompl,",",1),!
	else  write "FAIL : ",zycmd," issued ",$zwrite(zy),!
	quit

err(cmd,json)	; XECUTE cmd, with the JSON in j, and return the errors that cmd issues, without the code and location of $ZSTATUS
	new z
	do x(cmd,json)
	quit z

x(cmd,json)	; XECUTE cmd for err(), which sets z in the $ETRAP of x()
	new j,o,$etrap
	set $etrap="set z=$piece($zstatus,"","",3,$length($zstatus,"","")),$ecode="""" quit"
	set j=1,j(1)=json,z="no error"
	xecute cmd
	quit
