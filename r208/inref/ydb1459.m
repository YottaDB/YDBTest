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
ydb1459	;
	quit
	;
setup	; ^x fits in one leaf block under its root block
	new i
	for i=1:1:5 set ^x(i)=i
	quit
	;
update	; The first search of this process for ^x reads the leaf block number as 0 (WBTEST_SEARCH_CHILD_ZERO).
	; The SET has to restart once and then update the real leaf block.
	new nr0
	set ^x(3)="new"
	set nr0=$$nr0()
	write $select(1=nr0:"PASS",1:"FAIL")," : the SET of ^x(3) restarted once in its first try (NR0 is ",nr0,")",!
	quit
	;
nr0()	; The number of non-TP restarts in the first try of this process in region DEFAULT
	new zs,i,nr0
	zshow "G":zs
	set nr0=""
	for i=0:0 set i=$order(zs("G",i)) quit:'i  if zs("G",i)["REG:DEFAULT," set nr0=$piece($piece(zs("G",i),",NR0:",2),",",1)
	quit nr0
	;
verify	; ^x holds the 5 nodes, with ^x(3) updated
	new i,exp,ok
	set ok=1
	for i=1:1:5 set exp=$select(3=i:"new",1:i) if $get(^x(i))'=exp set ok=0 write "FAIL : ^x(",i,") is ",$get(^x(i))," but should be ",exp,!
	if 5'=$order(^x(""),-1) set ok=0 write "FAIL : the last subscript of ^x is ",$order(^x(""),-1)," but should be 5",!
	write $select(ok:"PASS",1:"FAIL")," : ^x holds its 5 nodes, with ^x(3) updated to ""new""",!
	quit
	;
setupsib	; ^y(1) to ^y(1000) hold 200 bytes each, so ^y has many leaf blocks under its index blocks
	new i
	for i=1:1:1000 set ^y(i)=$justify(i,200)
	quit
	;
scanfwd	; $ORDER through ^y crosses from a leaf block to its right sibling, and the first "gvcst_rtsib" of this
	; process reads the block number of the sibling path as 0 (WBTEST_RTSIB_CHILD_ZERO). The $ORDER has
	; to restart once, and the scan still has to visit every node of ^y in order.
	new i,k,ok,nr0
	set ok=1,k=""
	for i=1:1:1000 set k=$order(^y(k)) if k'=i set ok=0 quit
	if ok,""'=$order(^y(k)) set ok=0
	write $select(ok:"PASS",1:"FAIL")," : $ORDER visits ^y(1) to ^y(1000) in order",!
	set nr0=$$nr0()
	write $select(1=nr0:"PASS",1:"FAIL")," : the $ORDER that went to the right sibling restarted once in its first try (NR0 is ",nr0,")",!
	quit
	;
scanbwd	; $ORDER(,-1) through ^y crosses from a leaf block to its left sibling, and the first "gvcst_lftsib" of
	; this process reads the block number of the sibling path as 0 (WBTEST_LFTSIB_CHILD_ZERO). The
	; $ORDER(,-1) has to restart once, and the scan still has to visit every node of ^y in reverse order.
	new i,k,ok,nr0
	set ok=1,k=""
	for i=1000:-1:1 set k=$order(^y(k),-1) if k'=i set ok=0 quit
	if ok,""'=$order(^y(k),-1) set ok=0
	write $select(ok:"PASS",1:"FAIL")," : $ORDER(,-1) visits ^y(1000) to ^y(1) in reverse order",!
	set nr0=$$nr0()
	write $select(1=nr0:"PASS",1:"FAIL")," : the $ORDER(,-1) that went to the left sibling restarted once in its first try (NR0 is ",nr0,")",!
	quit
