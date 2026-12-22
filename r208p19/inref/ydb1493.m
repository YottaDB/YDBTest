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

ydb1493	; [YDB#1493] checks of references to subscripted local variables with 1 to 5 subscripts
	quit
	;
opcodes	; Stage 1 : writes a routine with references that have 1 to 4 subscripts for the caller to compile with -machine
	new file
	set file="ydb1493a.m"
	open file:newversion
	use file
	write "ydb1493a",!
	write " set x(1)=1,x(1,2)=1,x(1,2,3)=1,x(1,2,3,4)=1",!
	write " set y=x(1),y=x(1,2),y=x(1,2,3),y=x(1,2,3,4)",!
	write " set y=$data(x(1)),y=$data(x(1,2)),y=$data(x(1,2,3)),y=$data(x(1,2,3,4))",!
	write " quit",!
	close file
	quit
	;
check(what,got,expect)
	if got=expect write "PASS : ",what,! quit
	write "FAIL : ",what," : expected [",expect,"] but got [",got,"]",!
	quit
	;
values	; Stage 2
	new x,y,a,b,c,d,e,s,ind,got
	set (a,b,c,d,e)=1
	set x(1)=11,x(1,2)=12,x(1,2,3)=13,x(1,2,3,4)=14,x(1,2,3,4,5)=15
	do check("literal integer subscripts",x(1)_x(1,2)_x(1,2,3)_x(1,2,3,4)_x(1,2,3,4,5),"1112131415")
	for s=1:1:5 set ind="x("_$piece("a,b,c,d,e",",",1,s)_")",@ind=s
	do check("subscripts in variables, set through indirection",x(a)_x(a,b)_x(a,b,c)_x(a,b,c,d)_x(a,b,c,d,e),"12345")
	set x("s")="s1",x("s","t")="s2",x("s","t","u")="s3",x("s","t","u","v")="s4"
	do check("literal string subscripts",x("s")_x("s","t")_x("s","t","u")_x("s","t","u","v"),"s1s2s3s4")
	set a="s",b="t",c="u",d="v"
	do check("string subscripts in variables",x(a)_x(a,b)_x(a,b,c)_x(a,b,c,d),"s1s2s3s4")
	set a="s"_$char(116)	; a string computed at run time that is not a literal
	set x(a)="st1",x(a,a)="st2",x(a,a,a)="st3"
	do check("string subscripts computed at run time",x("st")_x("st","st")_x("st","st","st"),"st1st2st3")
	set x("1")="one",x(1.5)="n1",x(1.5,"2.50")="n2",x("01")="s01",x(1,"-0")="m0",x(1,-0)="z0"
	do check("numeric and numeric-looking subscripts",x(1)_x("1.5")_x(1.5,"2.50")_x("01")_x(1,"-0")_x(1,0),"onen1n2s01m0z0")
	; 1.2345 and 1234567 are not stored as integers. 1.2345 is set first and stays the root of the tree, so the lookup of
	; each integer subscript below compares the subscript with 1.2345.
	set y(1.2345)="f",y(1)="a",y(2)="b",y(3)="c",y(1234567)="g"
	set got=y(1)_y(2)_y(3)_y(1234567)_y(1.2345)_$get(y(4),"u")_$data(y(0))
	do check("integer subscripts in a tree with numbers that are not stored as integers",got,"abcgfu0")
	set got=$get(x(9))_$get(x(1,9))_$get(x(1,2,9))_$get(x(1,2,3,9))_$get(x(9,9,9),"d")
	do check("$GET of nodes that do not exist",got,"d")
	set got=$data(x(1))_$data(x(1,2))_$data(x(1,2,3))_$data(x(1,2,3,4))_$data(x(1,2,3,4,5))
	do check("$DATA of nodes that exist",got,"111111111")
	do check("$DATA of nodes that do not exist",$data(x(7))_$data(x(1,7))_$data(x(1,2,7))_$data(x(7,7,7)),"0000")
	kill x
	do check("$INCREMENT",$incr(x(1))_$incr(x(1,2))_$incr(x(1,2,3))_$incr(x(1,2,3,4))_$incr(x(1))_$incr(x(1,2,3),5),"111126")
	quit
	;
errors	; Stage 3
	new x,y,i,ref,expect,$etrap
	set x(1)=1,x(1,2)=1,x(1,2,3)=1,x(1,2,3,4)=1,x("s","t")=1
	for ref="x(9)","x(1,9)","x(1,2,9)","x(1,2,3,9)","x(1,2,3,4,9)","x(9,9,9)","y(1)","y(1,2)","y(1,2,3)","x(""s"",""t"",""u"")" do
	. do check("LVUNDEF for "_ref,$$err("set z="_ref),"LVUNDEF, Undefined local variable: "_ref)
	view "NOUNDEF"
	do check("NOUNDEF",x(9)_x(1,9)_x(1,2,9)_x(1,2,3,9)_x(9,9)_x(9,9,9)_y(1)_y(1,2)_y(1,2,3)_"|","|")
	view "UNDEF"
	for ref="x("""")","x(1,"""")","x(1,2,"""")","x(1,2,3,"""")" do
	. do check("LVNULLSUBS mode : $DATA("_ref_")",$$err("set z=$data("_ref_")"),"")
	. do check("LVNULLSUBS mode : LVUNDEF for "_ref,$$err("set z="_ref),"LVUNDEF, Undefined local variable: "_ref)
	. do check("LVNULLSUBS mode : SET "_ref,$$err("set "_ref_"=1"),"")
	do check("LVNULLSUBS mode : values",x("")_x(1,"")_x(1,2,"")_x(1,2,3,""),"1111")
	kill x("") kill x(1,"") kill x(1,2,"") kill x(1,2,3,"")
	view "NOLVNULLSUBS"
	for ref="x("""")","x(1,"""")","x(1,2,"""")","x(1,2,3,"""")" do
	. do check("NOLVNULLSUBS mode : $DATA("_ref_")",$$err("set z=$data("_ref_")"),"")
	. do check("NOLVNULLSUBS mode : SET "_ref,$$err("set "_ref_"=1"),"LVNULLSUBS, Null subscripts not allowed in local variables")
	view "NEVERLVNULLSUBS"
	for ref="x("""")","x(1,"""")","x(1,2,"""")","x(1,2,3,"""")" do
	. set expect="LVNULLSUBS, Null subscripts not allowed in local variables"
	. do check("NEVERLVNULLSUBS mode : $DATA("_ref_")",$$err("set z=$data("_ref_")"),expect)
	. do check("NEVERLVNULLSUBS mode : "_ref,$$err("set z="_ref),expect)
	. do check("NEVERLVNULLSUBS mode : SET "_ref,$$err("set "_ref_"=1"),expect)
	view "LVNULLSUBS"
	quit
	;
err(cmd)	; returns the mnemonic and text of the error that "cmd" gets, or "" if "cmd" gets no error
	new $etrap,z
	set $etrap="set $ecode="""" zgoto "_$zlevel_":errret^ydb1493"
	xecute cmd
	quit ""
errret	quit $piece($zstatus,"-E-",2)
	;
tpalias	; Stage 4
	new y,a,b,c,d,e,f
	set y(1)=1,y(1,2)=2,y(1,2,3)=3
	tstart (y):serial
	if '$trestart set y(1)=10,y(1,2)=20,y(1,2,3)=30,y(4,5,6)=40 trestart
	do check("TRESTART restores nodes with 1 to 3 subscripts",y(1)_y(1,2)_y(1,2,3)_$data(y(4))_$data(y(4,5,6)),"12300")
	set y(1,2,3)=31,y(7)=7,y(7,8)=78
	tcommit
	do check("TCOMMIT keeps nodes with 1 to 3 subscripts",y(1,2,3)_y(7)_y(7,8),"31778")
	set a=5,*b=a,c(1)=1,*c(2)=a,*c(1,2)=a,*c(1,2,3)=a,b=6
	set *d=c(2),*e=c(1,2),*f=c(1,2,3)
	do check("alias containers with 1 to 3 subscripts",d_e_f_$zdata(c(2))_$zdata(c(1,2))_$zdata(c(1,2,3)),"666101111101")
	set c(2)=7,c(1,2)=8,c(1,2,3)=9
	do check("SET of a node that is an alias container",a_b_c(2)_c(1,2)_c(1,2,3)_$zdata(c(2)),"667891")
	quit
	;
random	; Stage 5 : random SET, KILL, ZKILL, $GET and $DATA on x() with 1 to 3 subscripts. m() has one node for each
	; node of x(), with all the subscripts of the node of x() in one subscript. m() is a large array with one subscript
	; whereas x() has small and large subtrees, so the two use different lookup code and are checked against each other.
	new x,m,vals,nvals,i,j,n,op,s,key,ref,fail,cnt,q,max
	set vals="1,2,3,10,1234567,1.2345,25,1.5,-2,""a"",""b"",""ab"",""abc"",""5a"",""-x"","".y"",""zz"""
	set nvals=$length(vals,","),fail=0
	for max=3,6,nvals do  quit:fail'=0
	. kill x,m
	. for i=1:1:20000 do  quit:fail'=0
	. . set n=1+$random(3),key="k",ref="x("
	. . for j=1:1:n set s=$piece(vals,",",1+$random(max)),ref=ref_$select(j>1:",",1:"")_s,key=key_"|"_s
	. . set ref=ref_")",op=$random(10)
	. . if op<5 set @ref=i,m(key)=i quit
	. . if op=5 kill @ref do killm(key) quit
	. . if op=6 zkill @ref kill m(key) quit
	. . if op=7,$get(@ref)'=$get(m(key)) set fail="$GET("_ref_") is ["_$get(@ref)_"], expected ["_$get(m(key))_"]" quit
	. . if op>7,$data(@ref)'=$$datam(key) set fail="$DATA("_ref_") is "_$data(@ref)_", expected "_$$datam(key) quit
	. quit:fail'=0
	. ; Check that x() has the nodes of m() and no others
	. set cnt=0,q="x"
	. for  set q=$query(@q) quit:q=""  do  quit:fail'=0
	. . set cnt=cnt+1,key="k"
	. . for j=1:1:$qlength(q) set s=$qsubscript(q,j),key=key_"|"_$select(s=+s:s,1:""""_s_"""")
	. . if @q'=$get(m(key)) set fail=q_" is ["_@q_"], expected ["_$get(m(key))_"]"
	. set key="" for  set key=$order(m(key)) quit:key=""  set cnt=cnt-1
	. if (fail=0),cnt set fail="x() and m() differ by "_cnt_" in the number of nodes"
	do check("60,000 random operations in 3 passes with 3, 6 and "_nvals_" distinct subscripts at a level",fail,0)
	quit
	;
killm(key)	; removes from m() the node for "key" and the nodes for the descendants of "key"
	new s,pfx
	kill m(key)
	set pfx=key_"|",s=pfx
	for  set s=$order(m(s)) quit:$extract(s,1,$length(pfx))'=pfx  kill m(s)
	quit
	;
datam(key)	; returns what $DATA of the node of x() for "key" should be
	new pfx
	set pfx=key_"|"
	quit $data(m(key))+$select($extract($order(m(pfx)),1,$length(pfx))=pfx:10,1:0)
