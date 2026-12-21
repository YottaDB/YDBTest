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
ydb1282buf	; YDB#1282 : ZYENCODE writes the JSON into one buffer that grows, and gives subscripts and values buffers that grow
		; only when they need to, and ZYDECODE uses subscripts where they are. Each stage encodes or decodes variables whose
		; JSON, subscripts, or values are around the sizes where a buffer has to grow, and checks that decoding the JSON
		; gives back the variable, or that the JSON or the error is the one expected.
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

stage3(part)	; If part is 1, ZYENCODE of:
		; - l(1), with subscripts of 3,000 and 7,000 bytes under it, for which the buffer of the subscript grows past the
		;   2,046 bytes, twice the longest key, that an encode keeps for the next one, and then grows again. As it is the
		;   first ZYENCODE in the process, the level of l, above l(1), has no buffers yet when ZYENCODE frees the long one.
		; - local and global variables whose subscripts are 63, 64, 65, 127, 128, and 1,000 bytes long, at depths of 1, 2,
		;   and 31, around the 64 bytes, with room for a NUL, that the buffer of each subscript starts with. A global
		;   variable is only as deep as its key size of 1,019 bytes allows.
		; If part is 2, ZYENCODE of:
		; - a local variable and then a global variable whose subscripts at one level are 100, 500, and 1,000 bytes long, so
		;   that the buffer of the subscript grows for each subscript of the local variable, and stays for the global one
		; - twice, a local variable whose subscripts under l(1) are 600, 700, and 1,300 bytes long, for which doubling the
		;   buffer of the subscript would pass 2,046 bytes, so that it gets 2,046 bytes, which the second ZYENCODE uses
		; The buffers stay from one ZYENCODE to the next, so the driver runs each part in a process of its own. $ZSTATUS
		; stays empty, as the INVSTRLEN status that gives a subscript more room is not an error.
	new len,depth,l,o,y,t
	if 1=part do
	. set l(1,$$str("a",3000))=1,l(1,$$str("b",7000))=2
	. zyencode o=l(1)
	. zydecode y=o
	. merge t=l(1)
	. write "l(1), subscripts of 3000 and 7000 bytes under it: ",$length(o(1)),"-byte JSON string, "
	. write $select($$same("t","y"):"ZYDECODE gives back the node",1:"ZYDECODE gives NOT the same"),!
	. for len=63,64,65,127,128,1000 for depth=1,2,31 do
	. . kill l,^g
	. . do tree("l",len,depth),round("l","local variable, subscripts of "_len_" bytes at depth "_depth)
	. . quit:((len+2)*depth+3)>1019
	. . do tree("^g",len,depth),round("^g","global variable, subscripts of "_len_" bytes at depth "_depth)
	if 2=part do
	. kill l,^g
	. set l($$str("a",100))=1,l($$str("b",500))=2,l($$str("c",1000))=3
	. merge ^g=l
	. do round("l","local variable, subscripts of 100, 500, and 1000 bytes at one level")
	. do round("^g","global variable, subscripts of 100, 500, and 1000 bytes at one level")
	. kill l
	. set l(1,$$str("a",600))=1,l(1,$$str("b",700))=2,l(1,$$str("c",1300))=3
	. do round("l","local variable, subscripts of 600, 700, and 1300 bytes under l(1)")
	. do round("l","the same local variable again")
	write "$ZSTATUS is """,$zstatus,"""",!
	quit

stage4(g)	; ZYENCODE of a local variable if g is 0, or of a global variable if g is 1, with values of 1,023, 1,024, 1,025,
		; 100,000, 1,000,000, and 1,048,576 bytes, the longest string, around the 1,024 bytes that the buffer for values
		; starts with, which hold a value of up to 1,023 bytes and the NUL that ZYENCODE writes after the digits of a number
		; to convert it. Each comes after a value half as long, so that the buffer can grow twice. ydb_get_s() reads the
		; values of local and global variables in different code, and the buffer stays from one ZYENCODE to the next, so the
		; driver runs each g in a process of its own. $ZSTATUS stays empty, as the INVSTRLEN status that gives the buffer
		; more room is not an error.
	new len,l,x
	set x=$select(g:"^g",1:"l")
	for len=1023,1024,1025,100000,1000000,1048576 do
	. kill l,^g
	. set l(1)=$$str("a",len\2),l(2)=$$str("b",len),l(3)=len
	. merge:g ^g=l
	. do round(x,$select(g:"global",1:"local")_" variable, values of "_len_" bytes")
	write "$ZSTATUS is """,$zstatus,"""",!
	quit

stage5(e)	; ZYENCODE, with GT.M null collation, of a local variable and a global variable whose subscripts at one level are 0,
		; 1, and a string of 10, 63, 64, 65, 100, or 1,000 bytes, and a "" subscript too if e is 1. To tell an array from
		; an object, ZYENCODE reads the subscripts of the level in order from 0 with ydb_subscript_next_s(), which without
		; "" gives the long one after 1. With GT.M null collation, "" collates after the integers and before the strings,
		; so with "", it ends the order, and ZYENCODE reads the last subscript of the level with ydb_subscript_previous_s()
		; of "", which gives the long one. The driver runs each e in a process of its own, so that each of those calls is
		; the first to read a long subscript into a buffer too short for it. ZYDECODE stores a "" key as the value of the
		; node that holds it, so this checks the JSON itself, not a decode of it. $ZSTATUS stays empty, as the INVSTRLEN
		; status that gives a subscript more room is not an error.
	new len,s,l,x
	for len=10,63,64,65,100,1000 do
	. set s=$$str("s",len)
	. kill l,^g
	. set l(0)="x",l(1)="y",l(s)="z"
	. set:e l("")="e"
	. merge ^g=l
	. for x="l","^g" do check(x,"{""0"": ""x"", ""1"": ""y"", "_$select(e:""""": ""e"", ",1:"")_""""_s_""": ""z""}",len,e)
	write "$ZSTATUS is """,$zstatus,"""",!
	quit

check(x,expect,len,e)	; ZYENCODE the variable named x, and write whether that gives the JSON in expect
	new o
	zyencode o=@x
	write $select("l"=x:"local",1:"global")," variable, ",$select(e:"with",1:"without")," """", a last subscript of ",len
	write " bytes: ",$select(o(1)=expect:"the expected JSON",1:"NOT the expected JSON: "_o(1)),!
	quit

stage6	; ZYENCODE of a local variable whose subscripts are 200 bytes long, 10 levels deep, with a value that is not valid UTF-8 at
	; the deepest level, after the buffers of the subscripts above it have grown, and then ZYENCODE of the same tree without
	; that value in the same process, with the buffers that the first ZYENCODE kept after its error
	new l,o,i,sub
	set sub="" for i=1:1:10 set sub=sub_$select(i>1:",",1:"")_""""_$$str(i#10,200)_""""
	set @("l("_sub_",1)")="good",@("l("_sub_",2)")=$char(255)
	do
	. new $etrap
	. set $etrap="write ""the first ZYENCODE got "",$$err,! set $ecode="""" quit"
	. zyencode o=l
	. write "the first ZYENCODE stored ",o," chunks",!
	kill @("l("_sub_",2)")
	do round("l","the same local variable without that value")
	quit

stage7	; ZYENCODE of a local variable and a global variable whose own value is $char(0)_"[]", which makes them an empty array,
	; first with no nodes under them, and then with nodes 0 and 1, and last with no value of their own and nodes 0 and 1
	new l,o
	set l=$char(0)_"[]"
	zyencode o=l write "local variable, no nodes under it: ",o(1),!
	kill ^g merge ^g=l
	kill o zyencode o=^g write "global variable, no nodes under it: ",o(1),!
	set l(0)="a",l(1)="b"
	kill o zyencode o=l write "local variable, nodes 0 and 1: ",o(1),!
	kill ^g merge ^g=l
	kill o zyencode o=^g write "global variable, nodes 0 and 1: ",o(1),!
	zkill l,^g
	kill o zyencode o=l write "local variable, no value of its own, nodes 0 and 1: ",o(1),!
	kill o zyencode o=^g write "global variable, no value of its own, nodes 0 and 1: ",o(1),!
	quit

span	; ZYENCODE of ^x, with a 300-byte subscript under ^x(2), and of ^y, with a 1,000-byte value at ^y(2), where the global
	; directory maps ^x(2) and ^y(2) to a region with a key size of 1,019 bytes and a record size of 4,080 bytes, and the rest
	; of ^x and ^y to one with a key size of 64 bytes and a record size of 256 bytes. So the subscript is longer than the key
	; size, and the value longer than the record size, of the region of the root of each allows.
	new $etrap,x
	set $etrap="write ""ZYENCODE of "",x,"" got "",$$err,! set $ecode="""" quit"
	kill ^x,^y
	set ^x(1)=1,^x(2,$$str("k",300))=2,^y(1)=1,^y(2)=$$str("v",1000)
	for x="^x","^y" do
	. do round(x,$select("^x"=x:"^x, with a 300-byte subscript under ^x(2)",1:"^y, with a 1000-byte value at ^y(2)"))
	quit

wbdecode	; With white-box case 427 at a count of 2, every second system_realloc() fails, so each ZYDECODE of JSON in 2 chunks
		; reads the first chunk into a new buffer, and then fails as it grows that buffer, to just the length of the JSON,
		; for the last chunk, from a local and a global variable, into a local and a global variable with subscripts. Each
		; case then runs 10 more times, and writes whether $ZUSEDSTOR stayed the same, which shows that the failed ZYDECODE
		; left nothing allocated with gtm_malloc(), such as the copies of the subscripts of a local variable that it decodes
		; into. $ZUSEDSTOR does not count the buffer of the JSON, which system_realloc() gets from realloc(), so the
		; json_error_free-ydb1282 subtest checks that.
	new s,n,i,err,before,grew
	set s=2,s(1)="{""a"":""",s(2)=$$str("x",5000)_"""}"
	kill ^s merge ^s=s
	for n="ll","lg","gl","gg" do
	. do wbdec1(n,.s,.err)
	. set before=$zusedstor
	. for i=1:1:10 do wbdec1(n,.s,.err)
	. set grew=$zusedstor-before
	. write $$name(n),": ",err,", and after 10 more, $ZUSEDSTOR "
	. write $select('grew:"is the same",1:"grew by "_grew_" bytes"),!
	quit

wbdec1(n,s,err)	; One ZYDECODE for wbdecode, from and into the variables that n names, as in name(). It sets err to the error
		; that ZYDECODE got, or to the length of the value that it stored.
	new t,$etrap
	set $etrap="set err=$$err,$ecode="""" quit"
	kill ^t
	if "ll"=n zydecode t(1)=s
	if "lg"=n zydecode ^t(1)=s
	if "gl"=n zydecode t(1)=^s
	if "gg"=n zydecode ^t(1)=^s
	set err="ZYDECODE stored a value of "_$length($select("g"=$extract(n,2):^t(1,"a"),1:t(1,"a")))_" bytes"
	quit

wbencode	; With white-box case 427 at a count of 1, every system_realloc() fails, for ZYENCODE of a local variable with:
		; - a 10,000-byte value, as ZYENCODE grows the buffer of the JSON
		; - a 10,000-byte subscript, as ZYENCODE grows the buffer of the JSON for it. Jansson writes it as the key of an
		;   object, and leaves the key out when that fails, to go on with the rest of the JSON.
		; - a 100-byte value, whose JSON fits, so that the only system_realloc() of ZYENCODE cuts the buffer to the length
		;   of the JSON. ZYENCODE then keeps the longer buffer and stores the JSON.
	new l,o,len,what
	for what="10000-byte value","10000-byte subscript","100-byte value" do
	. new $etrap
	. set $etrap="write what,"": "",$$err,! set $ecode="""" quit"
	. kill l,o
	. set len=+what
	. if what["value" set l(1)=$$str("v",len)
	. else  set l($$str("k",len))=1
	. zyencode o=l
	. write what,": ZYENCODE stored a JSON string of ",$length(o(1))," bytes",!
	quit

stage10	; ZYDECODE of the same JSON string, held in 1, 2, 3, 7, and 10 chunks, from a local variable and from a global variable,
	; into a local variable and into a global variable, both with the subscripts 1, 1.2345, and "x", compared with what a
	; ZYDECODE from 1 chunk gives. ZYDECODE copies the subscripts of a local variable from its nodes, which hold an integer such
	; as 1 in another form than a number such as 1.2345. Then ZYENCODE of the last local and global variable, whose arrays and
	; objects are nested in others and followed by more at the same level, with a node that has a value and nodes under it.
	new json,k,ref,s,t,n
	set json=$$json()
	set s=1,s(1)=json kill ref zydecode ref(1,1.2345,"x")=s
	for k=1,2,3,7,10 do
	. do chunks(json,k,.s) kill ^s merge ^s=s
	. for n="ll","lg","gl","gg" do
	. . kill t,^t
	. . if "ll"=n zydecode t(1,1.2345,"x")=s
	. . if "lg"=n zydecode ^t(1,1.2345,"x")=s
	. . if "gl"=n zydecode t(1,1.2345,"x")=^s
	. . if "gg"=n zydecode ^t(1,1.2345,"x")=^s
	. . write k," chunk",$select(k>1:"s",1:""),", ",$$name(n),": "
	. . write $select($$same("ref",$select("l"=$extract(n,2):"t",1:"^t")):"the same tree",1:"NOT the same tree"),!
	kill t merge t=^t
	do round("t","local variable from the JSON string"),round("^t","global variable from the JSON string")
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

tree(x,len,depth)	; Set two nodes in the variable named x, at the given depth, whose subscripts are len bytes long and differ
			; at the last level
	new sub,i
	set sub="" for i=1:1:depth-1 set sub=sub_""""_$$str(i#10,len)_""","
	set @(x_"("_sub_""""_$$str("a",len)_""")")=1,@(x_"("_sub_""""_$$str("b",len)_""")")=2
	quit

chunks(json,k,s)	; Split json into k chunks in s, all but the last of the same length
	new size,i
	kill s
	set size=$length(json)+k-1\k,s=k
	for i=1:1:k set s(i)=$extract(json,i-1*size+1,i*size)
	quit

json()	; A JSON string of about 2,000 bytes, with strings, numbers, objects in an array, arrays in an array, and a "" key
	new j,i
	set j="{""name"":"""_$$str("n",300)_""",""list"":["
	for i=1:1:50 set j=j_$select(i>1:",",1:"")_"{""i"":"_i_",""s"":"""_$$str("s",20)_"""}"
	quit j_"],""m"":[[1,2],[3,[4]]],""n"":-12.5,""v"":{"""":""value"",""w"":1}}"

name(n)	; "from a local variable into a global variable" for n="lg", where the first letter of n is the source and the second the
	; target, "l" for a local variable and "g" for a global variable
	new from,into
	set from=$select("l"=$extract(n):"local",1:"global"),into=$select("l"=$extract(n,2):"local",1:"global")
	quit "from a "_from_" variable into a "_into_" variable"

err()	; $ZSTATUS from its error message on, less the source file and line that a SYSCALL error names, which change with the code
	new z
	set z=$piece($zstatus,",",3,$length($zstatus,","))
	quit:z'[" -- called from module " z
	quit $piece(z," -- called from module ")_","_$piece($piece(z," at line ",2),",",2,$length(z,","))

str(c,len)	; A string of len copies of the character c
	quit $translate($justify("",len)," ",c)
