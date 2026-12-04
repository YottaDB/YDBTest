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
xcna1439	; Helper routines for the r208/extcall_tpnotacidsafe-ydb1439 subtest
	quit
	;
xctable	; Write the entries of the external call table, with keywords chosen at random so that runs cover both orders
	; of SIGSAFE and TPNOTACIDSAFE, and upper and lower case:
	;   unsafe		no keyword, or SIGSAFE alone (which does not skip the TPNOTACID check)
	;   safe, safeset	TPNOTACIDSAFE alone, SIGSAFE before TPNOTACIDSAFE, or SIGSAFE after TPNOTACIDSAFE
	;   both		SIGSAFE before or after TPNOTACIDSAFE, after a space following the colon
	; Each keyword is in upper or lower case at random.
	new tab
	set tab=$char(9)
	write "unsafe:",tab,tab,"ydb_long_t",tab,"ret_arg(I:ydb_long_t)",$select($random(2):":"_$$case("SIGSAFE"),1:""),!
	write "safe:",tab,tab,"ydb_long_t",tab,"ret_arg(I:ydb_long_t):",$$keywords($random(3)),!
	write "both:",tab,tab,"ydb_long_t",tab,"ret_arg(I:ydb_long_t): ",$$keywords(1+$random(2)),!
	write "safeset:",tab,"ydb_long_t",tab,"set_y(I:ydb_long_t):",$$keywords($random(3)),!
	quit
	;
keywords(order)	; TPNOTACIDSAFE alone (order 0), SIGSAFE before TPNOTACIDSAFE (1), or SIGSAFE after TPNOTACIDSAFE (2)
	quit:0=order $$case("TPNOTACIDSAFE")
	quit:1=order $$case("SIGSAFE")_" "_$$case("TPNOTACIDSAFE")
	quit $$case("TPNOTACIDSAFE")_" "_$$case("SIGSAFE")
	;
case(keyword)	; "keyword" in upper or lower case, at random
	quit $select($random(2):keyword,1:$zconvert(keyword,"L"))
	;
run(entry)	; Restart a transaction and call the external call table entry "entry" in each try
	; After the call, record whether this process holds crit on DEFAULT. In the final retry ($TRESTART 3 and
	; later), the process holds crit when the try starts. TSTART () restores no local variable on a restart, so
	; "crit" keeps the values of earlier tries.
	; With "unsafe", restart until the call raises TPNOTACID. With the other entries, the process stays in the
	; final retry, where TRESTART is allowed only once (TRESTMAX), so restart until $TRESTART is 4.
	new crit,res,t
	set $etrap="goto err^xcna1439"
	kill ^x,^y
	tstart ():serial
	set ^x($trestart)=$trestart
	set res=$select(entry="unsafe":$&xcna1439.unsafe($trestart),entry="safe":$&xcna1439.safe($trestart),entry="both":$&xcna1439.both($trestart),1:$&xcna1439.safeset($trestart))
	set crit($trestart)=($$^%PEEKBYNAME("node_local.in_crit","DEFAULT")=$job)
	if $select("unsafe"=entry:6,1:4)>$trestart trestart
	tcommit
	do show
	write "Committed. ^x has ",$$count("^x")," nodes, ^y has ",$$count("^y")," nodes",!
	quit
	;
show	; Show whether the process held crit on DEFAULT after the call, in each try
	for t=0:1:6 write "$TRESTART=",t," : ",$select('$data(crit(t)):"no call",crit(t):"crit held after the call",1:"crit not held after the call"),!
	quit
	;
err	; An error in the transaction: show the error and the tries so far, and roll the transaction back
	write "Error : ",$piece($zstatus,",",3,4),!
	trollback
	set $ecode=""
	do show
	quit
	;
count(gbl)	; Number of nodes of the global "gbl"
	new n,x
	set n=0,x=gbl
	for  set x=$query(@x) quit:""=x  set n=n+1
	quit n
