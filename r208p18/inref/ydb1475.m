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
ydb1475	; Called by r208/u_inref/naked_wrong_node-ydb1475.csh as "mumps -run run^ydb1475 <group> [<case>]", which runs each
	; case of <group> (or only <case>) with ^x, ^y and ^z killed first, and as "mumps -run list^ydb1475 <group>", which
	; writes the case labels of <group>. A case ends with a global reference that the naked reference optimization can
	; compile to reuse the key of an earlier reference. For each case, the line under the group label gives the case
	; label, the expected $REFERENCE at the end of the case, a node that must exist and a node that must not exist
	; (either can be empty). Each check writes a line that starts with PASS or FAIL.
	quit
run	;
	new grp,case,i,line
	set grp=$piece($zcmdline," ",1),case=$piece($zcmdline," ",2)
	for i=1:1 set line=$text(@(grp_"+"_i)) quit:""=$piece(line,";",2)  do:((""=case)!(case=$piece(line,";",2)))
	. do one($piece(line,";",2),$piece(line,";",3),$piece(line,";",4),$piece(line,";",5))
	quit
list	;
	new grp,i,line
	set grp=$zcmdline
	for i=1:1 set line=$text(@(grp_"+"_i)) quit:""=$piece(line,";",2)  write $piece(line,";",2),!
	quit
one(lab,exp,yes,no)
	new a,b,c,err,j,js,loc,ref,t,v
	kill ^x,^y,^z
	set err=""
	do try(lab)
	set ref=$reference
	if ""'=err write "FAIL : ",lab," : error ",err,! quit
	if ref=exp write "PASS : ",lab," : $REFERENCE is ",exp,!
	else  write "FAIL : ",lab," : $REFERENCE is ",ref,", expected ",exp,!
	if ""'=yes write $select($data(@yes)#2:"PASS",1:"FAIL")," : ",lab," : ",yes," exists",!
	if ""'=no write $select($data(@no)#2:"FAIL",1:"PASS")," : ",lab," : ",no," does not exist",!
	quit
try(lab)
	new $etrap
	set $etrap="set err=$piece($zstatus,"","",3) trollback:$tlevel  set $ecode="""" quit"
	do @lab
	quit
f()	set ^z(9)=9
	quit 1
g()	set a=2
	quit 1
	;
	; ---------------------------------------------------------------------------------------------------------
	; Transaction restarts
	; ---------------------------------------------------------------------------------------------------------
tp	;
	;tprst;^x(2,2);^x(2,2);^x(1,2)
	;tprsta;^x(1,2);^x(1,2);^x(2,2)
	;tprstlit;^y(3);^x(1,2);^y(1,2)
	;tcommit;^y(1,2);^y(1,2);^x(1,2)
	;tpnorst;^x(1,3);^x(1,3);^x(2,2)
	;tprstcnf;^x(2,2);^x(2,2);^x(1,2)
	;tprstfrm;^x(2,2);^x(2,2);^x(1,2)
	;
tprst	; a local subscript changed inside a transaction that restarts
	set a=1,^x(a,1)=1
	tstart ():serial
	set ^x(a,2)=2
	set a=a+1
	if $trestart<1 trestart
	tcommit
	quit
tprsta	; same as tprst, with "a" restored by the restart
	set a=1,^x(a,1)=1
	tstart (a):serial
	set ^x(a,2)=2
	set a=a+1
	if $trestart<1 trestart
	tcommit
	quit
tprstlit	; literal subscripts in a transaction that restarts
	set ^x(1,1)=1
	tstart ():serial
	set ^x(1,2)=2
	set ^y(3)=3
	if $trestart<1 trestart
	tcommit
	quit
tcommit	; a reference after TCOMMIT
	set ^x(1,1)=1
	tstart ()
	set ^y(1,1)=1
	tcommit
	set ^y(1,2)=2
	quit
tpnorst	; a transaction that does not restart, between references to ^x
	set a=1,^x(a,1)=1
	tstart ():serial
	set ^x(a,2)=2
	tcommit
	set ^x(a,3)=3
	quit
tprstcnf	; same as tprst, with a restart because another process updates a node that the transaction read. The
	; transaction has no DO, as a new stack frame turns the optimization off until the next global reference.
	new pid,r
	set ^z(1)=1,a=1,^x(a,1)=1
	tstart ():serial
	set ^x(a,2)=2
	set a=a+1,r=$trestart
	if $trestart<1 if $data(^z(1)) job tprstcnfj:(output="tprstcnfj.mjo":error="tprstcnfj.mje") set pid=$zjob
	if $trestart<1 for  quit:'$zgetjpi(pid,"isprocalive")  hang 0.01
	tcommit
	if 1'=r write "FAIL : tprstcnf : the transaction restarted ",r," times instead of once",!
	quit
tprstcnfj	; job of tprstcnf
	set ^z(1)=2
	quit
tprstfrm	; same as tprst, with the change of "a" and the TRESTART in a called label
	set a=1,^x(a,1)=1
	tstart ():serial
	set ^x(a,2)=2
	do tprstfrm1
	tcommit
	quit
tprstfrm1	; The global reference after the DO turns the optimization back on before the restart
	set a=a+1
	if $trestart<1 set ^z(1)=1 trestart
	quit
	;
	; ---------------------------------------------------------------------------------------------------------
	; ZYDECODE, ZYENCODE, ZSHOW and MERGE
	; ---------------------------------------------------------------------------------------------------------
zy	;
	;zydec;^x(5,2);^x(5,2);^x(1,2)
	;zyenc;^x(1,2);^x(1,2);^x(7,2)
	;zshowloc;^x(1,2);^x(1,2);
	;zyencgl;^y(1,5);^y(1,5);
	;zydecgl;^x(1,3);^x(1,2,1,1);
	;zyencgg;^y(1,3);^x(1,2,1);
	;mergegg;^y(1,9);^x(1,2,1,1);
	;mergelg;^y(1,5);^y(1,5);
	;
zydec	; ZYDECODE into a local subscript (the JSON gives "a" the value 5)
	set ^y(1)=5
	zyencode js=^y(1)
	set a=1,^x(a,1)=1
	zydecode a=js
	set ^x(a,2)=2
	quit
zyenc	; ZYENCODE into a local subscript (the root of "j" holds the number of chunks, 1)
	set loc=3,loc(1,2)=4
	set j=7,^x(j,1)=1
	zyencode j=loc
	set ^x(j,2)=2
	quit
zshowloc	; ZSHOW into a local subscript (ZSHOW does not change the value of "a" itself)
	set a=1,^x(a,1)=1
	zshow "d":a
	set ^x(a,2)=2
	quit
zyencgl	; ZYENCODE from a global with descendants into a local
	set ^y(1)=5,^y(1,1,1)=6,^y(1,1)=1
	zyencode j=^y(1)
	set ^y(1,5)=2
	quit
zydecgl	; ZYDECODE from a local into a global
	set ^y(1)=5,^y(1,1,1)=6
	zyencode js=^y(1)
	set ^x(1,1)=1
	zydecode ^x(1,2)=js
	set ^x(1,3)=2
	quit
zyencgg	; ZYENCODE from a global with descendants into a global
	set ^y(1)=5,^y(1,1,1)=6,^x(1,1)=1
	zyencode ^x(1,2)=^y(1)
	set ^x(1,3)=3,^y(1,3)=3
	quit
mergegg	; MERGE from a global with descendants into a global
	set ^y(1)=5,^y(1,1,1)=6,^x(1,1)=1
	merge ^x(1,2)=^y(1)
	set ^x(1,3)=2,^y(1,9)=3
	quit
mergelg	; MERGE from a global with descendants into a local
	set ^y(1)=5,^y(1,1,1)=6,^y(1,1)=1
	merge v=^y(1)
	set ^y(1,5)=2
	quit
	;
	; ---------------------------------------------------------------------------------------------------------
	; VIEW and $VIEW() with a global name
	; ---------------------------------------------------------------------------------------------------------
view	;
	;ydirtree;^y(1,2);^y(1,2);
	;ydirtcmd;^y(1,2);^y(1,2);
	;region;^y(1,2);^y(1,2);
	;ygvn2gds;^y(1,2);^y(1,2);
	;noisocmd;^y(1,2);^y(1,2);
	;noisofn;^y(1,2);^y(1,2);
	;
ydirtree	set ^x(1)=1,^y(1,1)=1
	set v=$view("YDIRTREE","x")
	set ^y(1,2)=2
	quit
ydirtcmd	; VIEW "YDIRTREE" writes back the directory tree record of ^w that $VIEW("YDIRTREE") read, so nothing changes.
	; VIEW "YDIRTREE" needs a global with a directory tree record but no data.
	set ^w="" kill ^w
	set v=$view("YDIRTREE","w"),^y(1,1)=1
	view "YDIRTVAL":v,"YDIRTREE":"w"
	set ^y(1,2)=2
	quit
region	set ^x(1)=1,^y(1,1)=1
	set v=$view("REGION","^x")
	set ^y(1,2)=2
	quit
ygvn2gds	set ^x(1)=1,^y(1,1)=1
	set v=$view("YGVN2GDS","^x(1,2)")
	set ^y(1,2)=2
	quit
noisocmd	set ^x(1)=1,^y(1,1)=1
	view "NOISOLATION":"^x"
	set ^y(1,2)=2
	quit
noisofn	set ^x(1)=1,^y(1,1)=1
	set v=$view("NOISOLATION","^x")
	set ^y(1,2)=2
	quit
	;
	; ---------------------------------------------------------------------------------------------------------
	; Interrupts
	; ---------------------------------------------------------------------------------------------------------
intr	;
	;ztimeout;^x(1,3);^z(1);^z(3)
	;etrap;^x(1,3);^z(1);^z(3)
	;
ztimeout	; references after a $ZTIMEOUT handler that references another global
	set ^x(1,1)=1,^x(1,2)=2
	set $ztimeout="0.1:set ^z(1)=1"
	hang 1
	set ^x(1,1)=1,^x(1,2)=2,^x(1,3)=3
	quit
etrap	; references after an error handled by a $ETRAP that references another global
	set ^x(1,1)=1,^x(1,2)=2
	do etrapsub
	set ^x(1,1)=1,^x(1,2)=2,^x(1,3)=3
	quit
etrapsub	new $etrap
	set $etrap="set ^z(1)=1,$ecode="""" quit"
	write 1/0
	quit
	;
	; ---------------------------------------------------------------------------------------------------------
	; Expressions that save and restore $REFERENCE (run with each ydb_side_effects and ydb_boolean setting)
	; ---------------------------------------------------------------------------------------------------------
expr	;
	;incr1;^x(1,3);;
	;incr2;^x(1,3);;
	;incr3;^x(1,3);;
	;ord1;^x(1,3);;
	;ord2;^x(1,3);;
	;qry1;^x(1,3);;
	;get1;^x(1,3);;
	;get2;^x(1,3);;
	;piece1;^x(1,3);;
	;piece2;^x(1,3);;
	;piece3;^x(1,3);;
	;extr1;^x(1,3);;
	;merge1;^x(1,3);;
	;merge2;^x(1,3);;
	;merge3;^x(1,3);;
	;zyenc1;^x(1,3);;
	;zydec1;^x(1,3);;
	;view1;^x(1,3);;
	;dot1;^x(1,3);^x(1,2);
	;pcond1;^x(1,3);;
	;pcond2;^x(1,3);;
	;sel1;^x(1,3);;
	;bool1;^x(1,3);;
	;multi1;^x(1,3);;
	;name1;^x(1,3);;
	;zp1;^x(1,3);;
	;data1;^x(1,3);;
	;exf1;^x(1,3);;
	;setlv1;^x(2,3);^x(2,3);
	;incrlv1;^x(2,3);^x(2,3);
	;ordlv1;^x(2,3);^x(2,3);
	;
exprinit	; data for the expr cases
	set a=1,b=1
	set (^x(1,1),^x(1,2),^x(1,3),^x(2,1),^x(2,2),^y(1),^y(1,1),^y(2))=1
	quit
incr1	do exprinit set ^x(1,1)=1,v=$increment(^x(1,2),^y(1)),^x(1,3)=3 quit
incr2	do exprinit set ^x(1,1)=1,v=$increment(^x(1,2),$$f()),^x(1,3)=3 quit
incr3	do exprinit set ^y(1)=1,^x(1,1)=1,v=$increment(^x(1,2),^y(1)) set ^x(1,3)=3 quit
ord1	do exprinit set ^x(1,1)=1,^y(1)=1,v=$order(^x(1,1),^y(1)),^x(1,3)=3 quit
ord2	do exprinit set ^x(1,1)=1,^y(1)=1,v=$order(^x(1,1),$$f()),^x(1,3)=3 quit
qry1	do exprinit set ^x(1,1)=1,^y(1)=1,v=$query(^x(1,1),^y(1)),^x(1,3)=3 quit
get1	do exprinit set ^x(1,1)=1,v=$get(^y(1),^x(1,2)),^x(1,3)=3 quit
get2	do exprinit set ^x(1,1)=1,^y(1)=1,v=$get(^x(1,2),^y(1)),^x(1,3)=3 quit
piece1	do exprinit set ^x(1,1)="a^b",^y(1)=1,$piece(^x(1,1),"^",2)=^y(1),^x(1,3)=3 quit
piece2	do exprinit set ^x(1,1)="a^b",$piece(^x(1,1),"^",2)=$$f(),^x(1,3)=3 quit
piece3	do exprinit set ^x(1,1)="a^b",^y(1)=1,$extract(^x(1,1),2)=^y(1) set ^x(1,3)=3 quit
extr1	do exprinit set ^x(1,1)="ab",^y(1)=1,$zextract(^x(1,1),2)=^y(1) set ^x(1,3)=3 quit
merge1	do exprinit set ^y(1,1)=1,^x(1,1)=1 merge ^x(1,2)=^y(1,1) set ^x(1,3)=3 quit
merge2	do exprinit set ^y(1,1)=1,^x(1,1)=1 merge ^y(1,2)=^x(1,1) set ^y(1,3)=3,^x(1,3)=3 quit
merge3	do exprinit set ^y(1)=1,^x(1,1)=1 merge v=^y(1) set ^x(1,3)=3 quit
zyenc1	do exprinit set ^y(1,1)=1,^x(1,1)=1 zyencode v=^y(1) set ^x(1,3)=3 quit
zydec1	do exprinit zyencode j=^y(1) set ^x(1,1)=1 zydecode ^y(3)=j set ^x(1,3)=3 quit
view1	do exprinit set ^x(1,1)=1 set v=$view("REGION","^y") set ^x(1,3)=3 quit
dot1	do exprinit set ^x(1,1)=1 do  set ^y(1)=1
	. set ^x(1,2)=2
	set ^x(1,3)=3 quit
pcond1	do exprinit set ^x(1,1)=1,^y(1)=1 set:$$f() ^x(1,2)=2 set ^x(1,3)=3 quit
pcond2	do exprinit set ^x(1,1)=1,^y(1)=1 set:^y(1)&$$f() ^x(1,2)=2 set ^x(1,3)=3 quit
sel1	do exprinit set ^x(1,1)=1,^y(1)=1,v=$select(^y(1)&$$f():^x(1,2),1:0) set ^x(1,3)=3 quit
bool1	do exprinit set ^x(1,1)=1,^y(1)=1 if ^x(1,1)&$$f()&^y(1) set ^x(1,3)=3 quit
multi1	do exprinit set ^x(1,1)=1,(^x(1,2),^y(1))=$$f() set ^x(1,3)=3 quit
name1	do exprinit set ^x(1,1)=1,^y(1,1)=1,v=$name(^(2)) set ^x(1,3)=3 quit
zp1	do exprinit set ^x(1,1)=1,^y(1)=1,v=$zprevious(^x(1,1)) set ^x(1,3)=3 quit
data1	do exprinit set ^x(1,1)=1,v=$data(^x(1,1))+$$f()+$data(^x(1,2)) set ^x(1,3)=3 quit
exf1	do exprinit set ^x(1,1)=1,v=^x(1,1)_$$f()_^x(1,2) set ^x(1,3)=3 quit
setlv1	do exprinit set ^x(a,1)=1,v=^x(a,1)+$$g()+^x(a,2) set ^x(a,3)=3 quit
incrlv1	do exprinit set ^x(a,1)=1,v=$increment(^x(a,2),$$g()) set ^x(a,3)=3 quit
ordlv1	do exprinit set ^x(a,1)=1,v=$order(^x(a,1),$$g()) set ^x(a,3)=3 quit
	;
	; ---------------------------------------------------------------------------------------------------------
	; Control flow
	; ---------------------------------------------------------------------------------------------------------
flow	;
	;go1;^x(77,"B",2);^x(77,"B",2);^y("B",2)
	;go2;^x(77,"B",2);^x(77,"B",2);^y("B",2)
	;go3;^x(77,"B",2);^x(77,"B",2);^y("B",2)
	;go4;^x(77,"B",2);^x(77,"B",2);^y("B",2)
	;go5;^x(77,"B",2);^x(77,"B",2);^y("B",2)
	;go6;^x(77,"B",2);^x(77,"B",2);^y("B",2)
	;go7;^x(77,"B",2);^x(77,"B",2);^y("B",2)
	;go8;^x(77,"B",2);^x(77,"B",2);^y("B",2)
	;for1;^x(2,2);^x(2,2);^x(1,2)
	;for2;^x(2,2);^x(2,2);^x(1,2)
	;for3;^x(3,2);^x(3,2);^x(1,2)
	;for4;^x(2,2);^x(2,2);^x(1,2)
	;for5;^x(3,2);^x(3,2);^x(1,2)
	;
go1	set ^y(1)=1,^x(77,0)="h",t=1 if $data(^y(1)),t goto go1a+1
go1a	set ^x(77,0)="h"
	set ^x(77,"B",2)="W" quit
go2	set ^y(1)=1,^x(77,0)="h",t=1 if $data(^y(1)),t goto go2+2
	set ^x(77,0)="h"
	set ^x(77,"B",2)="W" quit
go3	set ^y(1)=1,^x(77,0)="h",t=1 if $data(^y(1)),t goto go3a^ydb1475
	set ^x(77,0)="h"
go3a	set ^x(77,"B",2)="W" quit
go4	set ^y(1)=1,^x(77,0)="h",t=1 if $data(^y(1)),t xecute "goto go4a"
	set ^x(77,0)="h"
go4a	set ^x(77,"B",2)="W" quit
go5	set ^y(1)=1,^x(77,0)="h",t=1 if $data(^y(1)) goto go5a:t
	set ^x(77,0)="h"
go5a	set ^x(77,"B",2)="W" quit
go6	set ^y(1)=1,^x(77,0)="h",t=1,v="go6a+1" if $data(^y(1)),t goto @v
go6a	set ^x(77,0)="h"
	set ^x(77,"B",2)="W" quit
go7	set ^y(1)=1,^x(77,0)="h",t=1 if $data(^y(1)),t zgoto $zlevel:go7a
	set ^x(77,0)="h"
go7a	set ^x(77,"B",2)="W" quit
go8	set ^y(1)=1,^x(77,0)="h",t=1 if $data(^y(1)),t goto go8a+1^ydb1475
go8a	set ^x(77,0)="h"
	set ^x(77,"B",2)="W" quit
for1	set a=1,^x(a,1)=1 for a=2 set ^x(a,2)=2
	quit
for2	set a=1,^x(a,1)=1 for a=2:1:2 set ^x(a,2)=2
	quit
for3	set a=1,^x(a,1)=1 for a=2,3 set ^x(a,2)=2
	quit
for4	set a=1,^x(a,1)=1 for a=2 quit
	set ^x(a,2)=2 quit
for5	set a=1,^x(a,1)=1 for a=2:1 quit:a>2
	set ^x(a,2)=2 quit
	;
	; ---------------------------------------------------------------------------------------------------------
	; Literal subscripts that look alike, and a trigger
	; ---------------------------------------------------------------------------------------------------------
misc	;
	;lit1;^x("01",2);^x("01",2);^x(1,2)
	;lit2;^x(1,2);^x(1,2);^x("01",2)
	;lit3;^x("1E1",2);^x("1E1",2);^x(10,2)
	;lit4;^x(".50",2);^x(".50",2);^x(.5,2)
	;lit5;^x("-0",2);^x("-0",2);^x(0,2)
	;lit6;^x("1.0",2);^x("1.0",2);^x(1,2)
	;trig;^x(1,3);^y(9,9);^y(9,3)
	;
lit1	set ^x(01,1)=1,^x("01",2)=2 quit
lit2	set ^x("01",1)=1,^x(01,2)=2 quit
lit3	set ^x(1E1,1)=1,^x("1E1",2)=2 quit
lit4	set ^x(.50,1)=1,^x(".50",2)=2 quit
lit5	set ^x(-0,1)=1,^x("-0",2)=2 quit
lit6	set ^x(1.0,1)=1,^x("1.0",2)=2 quit
trig	; a SET that fires a trigger that references another global
	view "ZTRIGGER_OUTPUT":0
	if $ztrigger("item","+^x(sub=:,sub2=:) -commands=S -xecute=""set ^y(9,9)=1""")
	set ^x(1,1)=1,^x(1,2)=2,^x(1,3)=3
	quit
