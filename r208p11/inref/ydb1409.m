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
; YDB#1409 : READ and WRITE on a TLS socket whose peer is gone must keep returning an error in $DEVICE
; (and $ZEOF=1 for READ), and must not terminate the process.
;
; tls_io_after_peer_gone-ydb1409.csh runs "do server^ydb1409(mode)" once per mode. The port is in the
; portno environment variable. The server JOBs a TLS client (the peer label below), reads one line from the
; client, waits for the client to be gone, and then does the WRITEs and READs that the mode asks for.
;
; mode says how the client goes away after the client has sent the line.
;	"rst"	The client is sent a kill -9 while data that the server sent (the TLS session tickets, which the
;		client has not read because the client has not done a READ) is waiting to be read. The TCP
;		connection is reset, without a TLS close_notify.
;	"fin"	The client first reads a line from the server, which also reads the TLS session tickets, and is
;		then sent a kill -9. The TCP connection is closed, without a TLS close_notify.
;	"write"	Like "rst", and the server then does 3 WRITEs before the READs.
;	"close"	The client does a CLOSE, which sends a TLS close_notify.
;
; Neither the server nor the client uses a database, so the kill -9 leaves nothing to clean up.
;
ydb1409	;
	write "Run server^ydb1409(mode). See tls_io_after_peer_gone-ydb1409.csh",!
	quit
	;
server(mode)	;
	new big,dev,i,key,line,ok,pid,port,s,tst,zeof
	set $etrap="do etrap^ydb1409"
	set port=$ztrnlnm("portno"),s="server"
	open s:(listen=port_":TCP":attach="listener"):10:"SOCKET"
	else  write "FAIL : could not listen on the port",! quit
	; The output and error file names of a JOB must be literals, so build the JOB argument with indirection
	job @("peer(port,mode):(output=""peer_"_mode_".mjo"":error=""peer_"_mode_".mje"")")
	set pid=$zjob
	use s
	write /listen(1)
	write /wait(30)
	set key=$key
	if "CONNECT"'=$piece(key,"|") use $principal write "FAIL : no connection from the client, $KEY is [",key,"]",! quit
	write /tls("server",30,"server")
	set tst=$test,dev=$device
	use $principal
	if tst,'dev write "PASS : the TLS handshake succeeded",!
	else  write "FAIL : the TLS handshake failed, $TEST=",tst," $DEVICE=",dev,! quit
	use s
	if "fin"=mode write "line from server",!
	read line:30
	use $principal
	if $test,"line from client"=line write "PASS : the server read [",line,"]",!
	else  write "FAIL : the server read [",line,"], expected [line from client]",!
	; The line is the last thing the client does before the client waits to be killed, or does a CLOSE
	if "close"'=mode,$zsigproc(pid,9) write "FAIL : could not send a kill -9 to the client",!
	for i=1:1:600 quit:'$zgetjpi(pid,"isprocalive")  hang 0.1
	if $zgetjpi(pid,"isprocalive") write "FAIL : the client did not exit",! quit
	write "PASS : the client is gone",!
	if "write"=mode do
	. set $piece(big,"x",30001)=""
	. for i=1:1:3 do
	. . use s
	. . write big,!
	. . set dev=$device
	. . use $principal
	. . if 1=+dev write "PASS : WRITE ",i," returned an error in $DEVICE",!
	. . else  write "FAIL : WRITE ",i," returned $DEVICE=",dev,", expected an error",!
	for i=1:1:5 do
	. use s
	. read line:30
	. set tst=$test,zeof=$zeof,dev=$device
	. use $principal
	. set ok=(""=line)&(1=zeof)&("1,Connection reset by peer"=dev)
	. if ok write "PASS : READ ",i," returned an empty string, $ZEOF=1 and $DEVICE=",dev,!
	. else  write "FAIL : READ ",i," returned [",line,"] $TEST=",tst," $ZEOF=",zeof," $DEVICE=",dev,", expected an empty string, $ZEOF=1 and $DEVICE=1,Connection reset by peer",!
	close s
	quit
	;
peer(port,mode)	; the TLS client
	new i,line,s
	set s="client"
	open s:(connect="127.0.0.1:"_port_":TCP":attach="client"):30:"SOCKET"
	else  write "FAIL : the client could not connect",! quit
	use s
	write /tls("client",30,"client")
	if '$test use $principal write "FAIL : the client handshake failed, $DEVICE=",$device,! quit
	if "fin"=mode read line:30
	write "line from client",!
	if "close"=mode close s quit
	; Wait for the kill -9 from the server. Give up after 60 seconds in case the server is gone.
	for i=1:1:600 hang 0.1
	quit
	;
etrap	;
	use $principal
	write "FAIL : unexpected error : ",$zstatus,!
	set $ecode=""
	halt
