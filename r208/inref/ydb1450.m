;################################################################
;								#
; Copyright (c) 2026 YottaDB LLC and/or its subsidiaries.	#
; All rights reserved.						#
;								#
;	This source code contains the intellectual property	#
;	of its copyright holder(s), and is made available	#
;	under a license.  If you do not know the terms of	#
;	the license, please stop and do not read further.	#
;								#
;################################################################

ydb1450	;
	quit

; WRITE /ACCEPT on a LOCAL socket whose peer connects and closes the connection without passing a socket
accept	;
	new s,h,zs,ec
	set s="srv"
	open s:(listen="accept.sock:LOCAL":ioerror="TRAP")::"SOCKET"
	job acceptpeer
	use s
	write /wait(60)
	if "CONNECT"'=$piece($key,"|",1) use $principal write "FAIL : WRITE /WAIT returned $KEY=",$key,! quit
	new $etrap
	set $etrap="set zs=$zstatus,ec=$ecode,$ecode="""" goto acceptdone"
	write /accept(.h,,60)
	use $principal
	write "FAIL : WRITE /ACCEPT did not issue an error",!
	quit
acceptdone	;
	use $principal
	do waitpeer
	do check(zs,ec,"SOCKACCEPT","Connection reset by peer")
	quit

acceptpeer	;
	new c
	set c="cli"
	open c:(connect="accept.sock:LOCAL")::"SOCKET"
	close c
	quit

; WRITE /PASS on a LOCAL socket whose peer has closed the connection
pass	;
	new c,i,zs,ec
	job passpeer
	for i=1:1:600 quit:""'=$zsearch("pass.sock")  hang 0.1
	set c="cli"
	open c:(connect="pass.sock:LOCAL":attach="conn":ioerror="TRAP")::"SOCKET"
	open "lsn":(listen="topass.sock:LOCAL":attach="topass")::"SOCKET"
	use "lsn":(detach="topass")
	; The peer closes the connection and halts. Wait for the peer to halt so that WRITE /PASS finds the connection closed.
	do waitpeer
	use c:(socket="conn")
	new $etrap
	set $etrap="set zs=$zstatus,ec=$ecode,$ecode="""" goto passdone"
	write /pass(,60,"topass")
	use $principal
	write "FAIL : WRITE /PASS did not issue an error",!
	quit
passdone	;
	use $principal
	do check(zs,ec,"SOCKPASS","Broken pipe")
	quit

passpeer	;
	new s
	set s="srv"
	open s:(listen="pass.sock:LOCAL")::"SOCKET"
	use s
	write /wait(60)
	close s
	quit

waitpeer	;
	new i
	for i=1:1:600 quit:'$zgetjpi($zjob,"isprocalive")  hang 0.1
	if $zgetjpi($zjob,"isprocalive") write "FAIL : the JOB process ",$zjob," did not halt in 60 seconds",!
	quit

; Check that the error is the expected one, and that $ZSTATUS has the text of the error and of the system error
check(zs,ec,mnemonic,syserr)	;
	new text,ok
	set text=$piece(zs,",",3,$length(zs,","))
	set ok=($zmessage(+zs)[("-E-"_mnemonic_","))&(ec=(",Z"_+zs_","))
	write $select(ok:"PASS",1:"FAIL")," : the error is ",mnemonic,!
	set ok(1)=(text[("-E-"_mnemonic_","))
	write $select(ok(1):"PASS",1:"FAIL")," : $ZSTATUS has the text of the ",mnemonic," error",!
	set ok(2)=(text["-E-ENO")&(text[syserr)
	write $select(ok(2):"PASS",1:"FAIL")," : $ZSTATUS has the text of the system error (",syserr,")",!
	if 'ok!'ok(1)!'ok(2) write "# $ZSTATUS = ",zs,!,"# $ECODE = ",ec,!
	quit
