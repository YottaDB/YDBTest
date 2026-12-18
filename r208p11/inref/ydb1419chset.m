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
ydb1419chset	; Called by r208p11/u_inref/devparm_chset_len-ydb1419.csh
	quit
	;
seq	; CHSET, ICHSET and OCHSET values of 127, 128 and 255 bytes in the OPEN and USE of a sequential file
	new len,param
	for len=127,128,255 for param="chset","ichset","ochset" do chk("open",param,len)
	for len=128,255 do chk("use","chset",len)
	quit
	;
sock	; CHSET values of 127, 128 and 255 bytes in the OPEN of a socket device
	new len
	for len=127,128,255 do chk("socket","chset",len)
	quit
	;
term	; CHSET, ICHSET and OCHSET values of 127, 128 and 255 bytes in the OPEN and USE of the principal device, a terminal
	; The results go to term.txt, as the expect script that runs this entry does not show the terminal output
	new len,param,out
	set out="term.txt"
	open out:newversion
	for len=127,128,255 for param="chset","ichset","ochset" do chk("termopen",param,len)
	for len=127,128,255 for param="chset","ichset","ochset" do chk("termuse",param,len)
	close out
	write "TERM DONE",!
	quit
	;
chk(cmd,param,len)
	; Make a CHSET value that is not valid, of "len" bytes ("UTF", control characters and "-16LE"), and check that
	; the OPEN or USE with it issues BADCHSET with the whole value in the message
	new val,err,exp,got,desc
	set val="UTF"_$translate($justify("",len-8)," ",$char(23))_"-16LE"
	set desc=$select((cmd="use")!(cmd="termuse"):"USE",1:"OPEN")_" of a "
	set desc=desc_$select(cmd="socket":"socket device",cmd["term":"terminal",1:"sequential file")
	set desc=desc_" with "_$select(param="chset":"a ",1:"an ")_$zconvert(param,"U")_" value of "_len_" bytes"
	set err=""
	do try(cmd,param,val)
	close "ydb1419.txt","ydb1419sock"
	if cmd["term" use out
	; The message shows each control character of the value as a "."
	set exp="%YDB-E-BADCHSET, "_$translate(val,$char(23),".")_" is not a valid character mapping in this context"
	set got=$extract(err,$find(err,",%YDB-E-")-7,$length(err))
	if got=exp write "PASS : ",desc," issues BADCHSET with the value in the message",!
	else  write "FAIL : ",desc," issues ",$length(got)," characters instead of ",$length(exp),!
	quit
	;
try(cmd,param,val)
	new $etrap
	set $etrap="set err=$zstatus,$ecode="""""
	if cmd="open" xecute "open ""ydb1419.txt"":(newversion:"_param_"="""_val_""")" close "ydb1419.txt"
	if cmd="use" open "ydb1419.txt":newversion xecute "use ""ydb1419.txt"":("_param_"="""_val_""")"
	if cmd="termopen" xecute "open $principal:("_param_"="""_val_""")"
	if cmd="termuse" xecute "use $principal:("_param_"="""_val_""")"
	if cmd="socket" xecute "open ""ydb1419sock"":(listen=""ydb1419.sock:LOCAL"":"_param_"="""_val_""")::""SOCKET"""
	quit
