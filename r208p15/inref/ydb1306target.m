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
; Test that SET @, FOR @ and $ORDER(@) use the variable that the indirect reference names, if a subscript in the
; indirect reference itself uses $GET(@), $ORDER(@) or $QUERY(@) [YDB#1306] [YDB#1318]
;
; Each label sets every variable it uses, runs one command, and checks all variables that the command could change.
;
ydb1306target	;
	quit

setget	; SET @ with $GET(@) in the subscript
	new (act)
	set y="a(3)",z="b(5)",a(3)=2,b(5)=4
	set @"x($get(@y))"=$get(@z)+1
	do chk("x(2)",$get(x(2),"undefined"),5),chk("b(5)",b(5),4)
	quit

setord	; SET @ with $ORDER(@) in the subscript
	new (act)
	set y="a("""")",z="b(5)",a(3)=2,b(5)=4
	set @"x($order(@y,1))"=$get(@z)+1
	do chk("x(3)",$get(x(3),"undefined"),5),chk("b(5)",b(5),4)
	quit

setqry	; SET @ with $QUERY(@) in the subscript. Only a second argument that is not a literal makes $QUERY(@) use a slot.
	new (act)
	set y="a("""")",z="b(5)",a(3)=2,b(5)=4,d=1
	set @"x($query(@y,d))"=$get(@z)+1
	do chk("x(""a(3)"")",$get(x("a(3)"),"undefined"),5),chk("b(5)",b(5),4)
	quit

forget	; FOR @ with $GET(@) in the subscript, and a loop body that sets another indirect target
	new (act)
	set y="a(3)",z="b(5)",a(3)=2,b(5)=0,cnt=0
	for @"x($get(@y))"=1:1:3 set cnt=cnt+1,@z=cnt*100 quit:cnt>10
	do chk("number of iterations",cnt,3),chk("x(2)",$get(x(2),"undefined"),3),chk("b(5)",b(5),300)
	quit

ordget	; $ORDER(@) with $GET(@) in the subscript and in the second argument
	new (act)
	set y="a(3)",z="d",a(3)=2,d=1,x(2)="",x(7)=""
	set r=$order(@"x($get(@y))",$get(@z))
	do chk("$ORDER() result",r,7)
	quit

nested	; SET @ with a target that is named by a nested indirection
	new (act)
	set w="x($get(@y))",y="a(3)",z="b(5)",a(3)=2,b(5)=4
	set @"@w"=$get(@z)+1
	do chk("x(2)",$get(x(2),"undefined"),5),chk("b(5)",b(5),4)
	quit

multi	; SET with two indirect targets
	new (act)
	set y="a(3)",z="b(5)",a(3)=2,b(5)=4
	set (@"x($get(@y))",@"q($get(@y),""k"")")=$get(@z)+1
	do chk("x(2)",$get(x(2),"undefined"),5),chk("q(2,""k"")",$get(q(2,"k"),"undefined"),5),chk("b(5)",b(5),4)
	quit

gcol	; SET @ with a right side that does garbage collections. The subscript is a string that is only in the stringpool.
	new (act)
	set y="a(3)",a(3)="sub"_$job
	set @"x($get(@y))"=$$dogcol()
	do chk("x(""sub""_$JOB)",$get(x("sub"_$job),"undefined"),7)
	quit

dogcol()	;
	new i,s
	for i=1:1:2000 set s(i#50)=$justify(i,1000)
	view "stp_gcol"
	for i=1:1:2000 set s(i#50)=$translate($justify(i,1000)," ","z")
	quit 7

setgbl	; SET @ with $GET(@) in the subscript, all global variables
	kill ^a,^b,^x
	new (act)
	set y="^a(3)",z="^b(5)",^a(3)=2,^b(5)=4
	set @"^x($get(@y))"=$get(@z)+1
	do chk("^x(2)",$get(^x(2),"undefined"),5),chk("^b(5)",^b(5),4)
	quit

mrgget	; MERGE @ with $GET(@) in the subscript
	new (act)
	set y="a(3)",z="b(5)",a(3)=2,b(5)=4,b(5,1)="one"
	merge @"x($get(@y))"=@z
	do chk("x(2)",$get(x(2),"undefined"),4),chk("x(2,1)",$get(x(2,1),"undefined"),"one"),chk("b(5)",b(5),4)
	quit

chk(what,actual,expect)
	write $select(actual=expect:"PASS",1:"FAIL")," : ",what," is ",$select(""=actual:"""""",1:actual)," (expected ",expect,")",!
	quit
