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
; YDB#1421 : $KEY of a SOCKET device holds at most 79 bytes. An ATTACH handle longer than about 70 bytes must be
; truncated in $KEY (not overflow $KEY), and a shorter $KEY that follows a longer one on the same device must not
; show bytes of the longer one.
;
ydb1421	;
	quit
	;
long	; OPEN LISTEN with ATTACH handles of several lengths, LOCAL and TCP
	new n,proto
	for n=1,60,64,100,200,250 do lsn(n,"LOCAL"),lsn(n,"TCP")
	quit
	;
lsn(n,proto)
	new s,h,k,addr,port,exp
	set s="s"_n_proto,h=$translate($justify("",n)," ","h")
	set addr=$select(proto="LOCAL":"sk"_n_".sock:LOCAL",1:"0:TCP")
	open s:(LISTEN=addr:ATTACH=h)::"SOCKET"
	use s set k=$key use $principal
	set port=$select(proto="LOCAL":"sk"_n_".sock",1:$piece(k,"|",3))
	set exp=$extract("LISTENING|"_h_"|"_port,1,79)
	; The length of a TCP $KEY depends on the port number, so show the length only when $KEY is truncated or LOCAL
	write $select(k=exp:"PASS",1:"FAIL")," : ",proto," LISTEN with a ",n,"-byte handle gives the expected $KEY"
	write:(79=$length(exp))!(proto="LOCAL") " of ",$length(exp)," bytes"
	write:k'=exp " (expected [",exp,"], got [",k,"])"
	write !
	close s
	quit
	;
stale	; A shorter $KEY after a 79-byte $KEY on the same device (CONNECT, then WRITE /WAIT for READ)
	new s,h,k,exp,acc
	set s="sdev",h=$translate($justify("",100)," ","h")
	open s:(LISTEN="x.sock:LOCAL":ATTACH="lx")::"SOCKET"
	; Make $KEY 79 bytes long
	open s:(LISTEN="y.sock:LOCAL":ATTACH=h)::"SOCKET"
	use s set k=$key use $principal
	write $select(79=$length(k):"PASS",1:"FAIL")," : LISTEN with a 100-byte handle gives a 79-byte $KEY",!
	; CONNECT with a short handle
	open s:(CONNECT="x.sock:LOCAL":ATTACH="c")::"SOCKET"
	use s set k=$key use $principal
	set exp="ESTABLISHED|c|x.sock"
	write $select(k=exp:"PASS",1:"FAIL")," : $KEY after CONNECT is [",exp,"]"
	write:k'=exp " (got [",k,"], ",$length(k)," bytes)"
	write !
	; Accept the connection
	use s write /wait(10) set k=$key use $principal
	set acc=$piece(k,"|",2)
	write $select(($piece(k,"|",1)="CONNECT")&($piece(k,"|",3)="x.sock"):"PASS",1:"FAIL")," : WRITE /WAIT accepts the connection",!
	; Make $KEY 79 bytes long again
	open s:(LISTEN="z.sock:LOCAL":ATTACH=h_"z")::"SOCKET"
	use s set k=$key use $principal
	write $select(79=$length(k):"PASS",1:"FAIL")," : LISTEN with a 101-byte handle gives a 79-byte $KEY",!
	; Send data from the client and wait for the accepted socket to become readable
	use s:(SOCKET="c") write "x",! use s write /wait(10,"READ") set k=$key use $principal
	set exp="READ|"_acc_"|x.sock"
	write $select(k=exp:"PASS",1:"FAIL")," : $KEY after WRITE /WAIT for READ is [READ|<accepted handle>|x.sock]"
	write:k'=exp " (got [",k,"], ",$length(k)," bytes)"
	write !
	close s
	quit
	;
client	; CONNECT with a long handle, and WRITE /WAIT for READ on that client socket, LOCAL and TCP
	; The TCP case with a 1-byte handle shows the address part of $KEY, which a long handle truncates away
	do cli("LOCAL",100),cli("TCP",100),cli("TCP",1)
	quit
	;
cli(proto,n)
	new s,h,k,exp,acc,addr,peer,port
	set s="c"_proto_n,h=$translate($justify("",n)," ","h")
	if proto="LOCAL" open s:(LISTEN="cl.sock:LOCAL":ATTACH="l")::"SOCKET" set addr="cl.sock:LOCAL",peer="cl.sock"
	else  open s:(LISTEN="0:TCP":ATTACH="l")::"SOCKET" use s set port=$piece($key,"|",3) use $principal set addr="127.0.0.1:"_port_":TCP",peer="127.0.0.1"
	open s:(CONNECT=addr:ATTACH=h)::"SOCKET"
	use s set k=$key use $principal
	set exp=$extract("ESTABLISHED|"_h_"|"_peer,1,79)
	do show(k,exp,proto_" CONNECT with a "_n_"-byte handle")
	; Accept the connection, send a line from the accepted socket and wait for the client socket to become readable
	use s write /wait(10) set acc=$piece($key,"|",2) use $principal
	use s:(SOCKET=acc) write "x",! use s write /wait(10,"READ") set k=$key use $principal
	set exp=$extract("READ|"_h_"|"_peer,1,79)
	do show(k,exp,proto_" WRITE /WAIT for READ on the client socket with a "_n_"-byte handle")
	close s
	quit
	;
show(k,exp,what)
	write $select(k=exp:"PASS",1:"FAIL")," : ",what," gives the expected $KEY of ",$length(exp)," bytes"
	write:k'=exp " (expected [",exp,"], got [",k,"])"
	write !
	quit
