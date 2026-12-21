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
;
ydb1282buf	; YDB#1282 : ZYENCODE writes the JSON into one buffer that grows. stage1 encodes local variables whose JSON is
		; around the sizes where the buffer has to grow, and checks that decoding the JSON gives back each variable.
	quit

stage1	; ZYENCODE of a local variable whose JSON is 4,095, 4,096, 4,097, and 1,000,000 bytes long. ZYENCODE writes the JSON, with a
	; NUL after it, into a buffer that starts with 4,096 bytes, so the JSON of 4,095 bytes fits, that of 4,096 or 4,097 bytes
	; makes the buffer double, and that of 1,000,000 bytes, with a value more than twice as long as the buffer, makes it grow to
	; the length it needs and 4,096 bytes more, for the rest of the JSON.
	new len,l
	for len=4095,4096,4097,1000000 do
	. kill l
	. set l(1)=$$str("v",len-9)	; {"1": "..."} is 9 bytes longer than the value
	. do round("l","l(1), a value of "_(len-9)_" bytes")
	quit

round(x,label)	; ZYENCODE the variable named x, ZYDECODE the JSON into a local variable, and write whether that gives back x
	new o,y,len,i
	zyencode o=@x
	set len=0 for i=1:1:o set len=len+$length(o(i))
	zydecode y=o
	write label,": ",len,"-byte JSON string, "
	write $select($$same(x,"y"):"ZYDECODE gives back the variable",1:"ZYDECODE gives NOT the same"),!
	quit

same(%x,%y)	; 1 if the variables named %x and %y have the same nodes and values, else 0. The names start with %, so that they
		; hide no variable of the caller that %x or %y names.
	new %nx,%ny
	if $data(@%x)'=$data(@%y) quit 0
	if $data(@%x)#2,@%x'=@%y quit 0
	set %nx=%x,%ny=%y
	for  set %nx=$query(@%nx),%ny=$query(@%ny) quit:(""=%nx)!(""=%ny)  quit:$$subs(%nx,%x)'=$$subs(%ny,%y)  quit:@%nx'=@%ny
	quit (""=%nx)&(""=%ny)

subs(node,name)	; The subscripts of node, a node of the variable named name, as $QUERY() writes them
	quit $extract(node,$length(name)+1,$length(node))

str(c,len)	; A string of len copies of the character c
	quit $translate($justify("",len)," ",c)
