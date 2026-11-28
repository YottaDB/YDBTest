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
; YDB#1424 : the M position of a LABELNOTFND error from a GOTO to a label that does not exist ($ZSTATUS, $ZPOSITION and
; ZSHOW "S" in an error trap) must be the line of the GOTO, not the last line of the routine.
;
; Each line of the "routines" table below is one routine: the routine name, the M position at which the error of the
; routine must be reported, whether the reference is a GOTO (the case this subtest is about) or a DO or an extrinsic
; function (whose position was already right; for these only $ZSTATUS is checked), and the lines of the routine ("\t"
; stands for a tab). The label "last" at the end of each routine is the line that the error used to be reported at.
;
ydb1424	;
	quit
	;
routines	;
	;;gtmid|gtmid+2^gtmid|goto|gtmid\t; GOTO in the middle of the routine|\tset x=1|\tgoto nolabel|\tset x=2|\tquit|last\tquit
	;;gtonly|+1^gtonly|goto|\tgoto nolabel
	;;gtfor|gtfor^gtfor|goto|gtfor\tfor k=1:1:3 goto:k=2 nolabel|\tquit|last\tquit
	;;gtdot|gtdot+2^gtdot|goto|gtdot\tdo|\t. set x=1|\t. goto nolabel|\tquit|last\tquit
	;;gtargpc|gtargpc+1^gtargpc|goto|gtargpc\tset x=1|\tgoto ok:x=0,nolabel:x=1|ok\tquit|last\tquit
	;;gtmore|gtmore+1^gtmore|goto|gtmore\tset x=1|\tgoto nolabel set x=2|last\tquit
	;;dolab|dolab+1^dolab|do|dolab\tset x=1|\tdo nolabel|\tquit|last\tquit
	;;extfn|extfn^extfn|do|extfn\tset x=$$nolabel|\tquit|last\tquit
	;;
	;
gen	; write the routines of the table
	new i,line,name,f,j,src
	for i=1:1 set line=$piece($text(routines+i),";;",2) quit:line=""  do
	. set name=$piece(line,"|",1),f=name_".m"
	. open f:newversion use f
	. for j=4:1:$length(line,"|") set src=$piece(line,"|",j) write $$tabs(src),!
	. close f
	quit
	;
tabs(s)	; replace each "\t" in s with a tab
	new r
	set r=""
	for  quit:s'["\t"  set r=r_$piece(s,"\t",1)_$char(9),s=$piece(s,"\t",2,$length(s,"\t"))
	quit r_s
	;
list	; write the names of the routines of the table (for the compile command of the subtest)
	new i,line
	for i=1:1 set line=$piece($text(routines+i),";;",2) quit:line=""  write $piece(line,"|",1),".m "
	write !
	quit
	;
run	; run each routine with an error trap that records the M position of the error, and check the positions
	new i,line,name,exp,kind,loc,pos,stk,ok
	for i=1:1 set line=$piece($text(routines+i),";;",2) quit:line=""  do
	. set name=$piece(line,"|",1),exp=$piece(line,"|",2),kind=$piece(line,"|",3)
	. kill loc,pos,stk
	. do call(name)
	. write $select(loc=exp:"PASS",1:"FAIL")," : ",name," : $ZSTATUS has the position ",exp
	. write:loc'=exp " (has ",loc,")"
	. write !
	. quit:"goto"'=kind
	. write $select(pos=exp:"PASS",1:"FAIL")," : ",name," : $ZPOSITION in the error trap is ",exp
	. write:pos'=exp " (is """,pos,""")"
	. write !
	. set ok=($get(stk("S",1))=(exp_"    ($ZTRAP)"))
	. write $select(ok:"PASS",1:"FAIL")," : ",name," : ZSHOW ""S"" in the error trap starts with ",exp," ($ZTRAP)"
	. write:'ok " (starts with """,$get(stk("S",1)),""")"
	. write !
	quit
	;
call(name)	; call routine name with an error trap that records $ZSTATUS, $ZPOSITION and ZSHOW "S"
	new $etrap,k,x	; the routines use k and x
	set $etrap="set loc=$piece($zstatus,"","",2),pos=$zposition zshow ""S"":stk set $ecode="""" quit"
	do @("^"_name)
	quit
