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
; YDB#1496: When ZYENCODE or ZYDECODE fails in the encode or decode while a $ZTIMEOUT, MUPIP INTRPT, or SIGWINCH is pending,
; the error goes to the error handler, and the $ZTIMEOUT vector, $ZINTERRUPT, or the SIGWINCH handler runs after it, at the
; next line, as after a ZYENCODE or ZYDECODE that does not fail. Each stage makes the event pending as the command starts: a
; $ZTIMEOUT of 0 expires at once, a MUPIP INTRPT that a ZSYSTEM runs arrives before the ZSYSTEM returns, and a SIGWINCH that
; $ZSIGPROC() sends arrives before $ZSIGPROC() returns, and neither SET nor ZSYSTEM acts on the event.
ydb1496
	quit
init	; ^s fails in the encode, as a node with both a value and a node "" under it has no JSON form, and ^j fails in the
	; decode, as it is not valid JSON. ^b is a source whose JSON is 1,058,893 bytes, for stage 4.
	new i,v
	set ^s(1)=1,^s(1,"")=1
	set ^j=1,^j(1)="{""a"": "
	set v=$justify("",200)
	for i=1:1:5000 set ^b(i)=v
	quit
ztimeout	; Stage 1: the 8 forms with a $ZTIMEOUT pending
	do forms("ztimeout")
	quit
intrpt	; Stage 2: the 8 forms with a MUPIP INTRPT pending
	do forms("intrpt")
	quit
forms(ev)	; Stages 1, 2, and 5: the 8 forms of ZYENCODE and ZYDECODE, each with an event pending as it starts. ev is
	; "ztimeout" for a $ZTIMEOUT, "intrpt" for a MUPIP INTRPT, or "sigwinch" for a SIGWINCH
	new s,j,cmd
	set s(1)=1,s(1,"")=1
	set j=1,j(1)=^j(1)
	for cmd="zyencode ^e=^s","zyencode x=^s","zyencode ^e=s","zyencode x=s" do once(cmd,ev)
	for cmd="zydecode ^d=^j","zydecode x=^j","zydecode ^d=j","zydecode x=j" do once(cmd,ev)
	quit
once(cmd,ev)	; Run cmd with ev pending, and write the error and the event in the order that they came
	new log,rc,x,$etrap
	set log="",$etrap="set log=log_"", ""_$piece($piece($zstatus,"","",3),""-"",3),$ecode="""""
	set $zinterrupt="set log=log_"", $ZINTERRUPT"""
	; The event is acted on as the line after the command starts, after the error trap if the error came first
	if "ztimeout"=ev xecute "set $ztimeout=""0:set log=log_"""", $ZTIMEOUT vector"""""" "_cmd
	if "intrpt"=ev xecute "zsystem ""/bin/sh -c '$ydb_dist/mupip intrpt "_$job_" >>intrpt.out 2>&1'"" "_cmd
	if "sigwinch"=ev xecute "set rc=$zsigproc($job,""SIGWINCH"") "_cmd
	write cmd,": ",$extract(log,3,$length(log)),!
	quit
nodes	; Stage 3: ZYDECODE ^d=j fails at its last node, whose 100-byte key is too long for the database's key size of 64,
	; and the $ZTIMEOUT vector sets ^d(1)
	do nodes1
	write "After the command: ^d(1)=",^d(1),!
	quit
nodes1	; Run the ZYDECODE of stage 3 in a frame of its own, which the error trap QUITs
	new j,l,z,$etrap
	set l(1)=1,l($translate($justify("",100)," ","k"))=1
	zyencode j=l
	; The error trap writes before the next line starts, where the event is acted on
	set $etrap="set z=$zstatus write ""$ETRAP: "",$piece(z,"","",3),"" "",$piece(z,"","",5),"", ^d(1)="",^d(1),! set $ecode="""" quit"
	set $ztimeout="0:write ""$ZTIMEOUT vector: ^d(1)="",^d(1) set ^d(1)=""vector"" write "", now "",^d(1),!" zydecode ^d=j
	quit
stpcrit	; Stage 4: ZYENCODE x=^b fails with STPCRIT in the encode, as the first ZYENCODE leaves y holding a JSON of more than
	; 150,000 bytes, the minimum $ZSTRPLLIM
	do stpcrit1
	write "After the command",!
	quit
stpcrit1	; Run the ZYENCODEs of stage 4 in a frame of their own, which the error trap QUITs
	new x,y,$etrap
	set $etrap="write ""$ETRAP: "",$piece($zstatus,"","",3,9),! set $ecode="""",$zstrpllim=2147483647 quit"
	zyencode y=^b set $zstrpllim=1,$ztimeout="0:write ""$ZTIMEOUT vector ran"",!" zyencode x=^b
	quit
sigwinch	; Stage 5: the 8 forms with a SIGWINCH pending. The SIGWINCH device parameter needs a terminal as the
	; principal device, so expect runs this on a pseudo-terminal, and it writes to sigwinch.txt.
	use $principal:(sigwinch="set log=log_"", SIGWINCH handler""")
	open "sigwinch.txt":newversion use "sigwinch.txt"
	do forms("sigwinch")
	close "sigwinch.txt"
	quit
