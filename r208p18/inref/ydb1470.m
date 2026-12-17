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

ydb1470	;
	do test(1,"write @x@(1)",";",1)
	do test(2,"write $get(@x@(1))",";",1)
	do test(3,"set @x@(1)=5",";",1)
	do test(4,"write $order(@x@(1))",";",1)
	do test(5,"write @x@(1)","; a comment)",1)
	do test(6,"write @x@(1)","",0)
	do test(7,"write @x@(2)","y(1)",0)
	quit

test(stage,code,x,bad)
	; The string "s" has to be the last one created in the stringpool before the indirection, so build it at run time,
	; right before. An XECUTE of "code" would create other strings, so each indirection is in a line of its own.
	new s,p,y,out
	write !,"# Stage ",stage," : ",code," with x=",$zwrite(x),!
	write:bad "# Before the fix : FAIL, as the string was abc, after the indirection",!
	set p="abc",y(1,2)="y(1,2)",out=""
	open "out.txt":newversion use "out.txt"
	do @("run"_stage)
	close "out.txt"
	use $principal
	write $select(s="abc)":"PASS: the string is still abc)",1:"FAIL: the string is now "_s),!
	quit

run1	new $etrap set $etrap="set $ecode="""" quit"
	set s=p_")" write @x@(1)
	quit
run2	new $etrap set $etrap="set $ecode="""" quit"
	set s=p_")" write $get(@x@(1))
	quit
run3	new $etrap set $etrap="set $ecode="""" quit"
	set s=p_")" set @x@(1)=5
	quit
run4	new $etrap set $etrap="set $ecode="""" quit"
	set s=p_")" write $order(@x@(1))
	quit
run5	new $etrap set $etrap="set $ecode="""" quit"
	set s=p_")" write @x@(1)
	quit
run6	new $etrap set $etrap="set $ecode="""" quit"
	set s=p_")" write @x@(1)
	quit
run7	new $etrap set $etrap="set $ecode="""" quit"
	set s=p_")" write @x@(2)
	quit
