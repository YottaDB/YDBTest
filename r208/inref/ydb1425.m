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
; YDB#1425 : in an error trap, $ZPOSITION and the first line of ZSHOW "S" must name the line with the error, also for
; a $ETRAP and an error from a DO or ZGOTO that fails before the called code runs, as the last code of the line.
;
; Each line of the "routines" table below is one routine: the routine name, the M position of the error of the
; routine, and the lines of the routine ("\t" stands for a tab). The routines dortn (DO of a routine that does not
; exist), dolab (DO of a label that does not exist) and zgrtn (ZGOTO to a routine that does not exist) have the call
; as the last code of a line, so with $ETRAP the error trap used to name the next line. The other routines have an
; error that is not the last code of a line, or a DO that is the last code of the routine, and check that these
; stay right.
;
ydb1425	;
	quit
	;
routines	;
	;;dortn|dortn+1^dortn|dortn\tset x=1|\tdo ^nosuchrtnydb1425|\tset x=2|\tquit
	;;dolab|dolab+1^dolab|dolab\tset x=1|\tdo nolabel|\tset x=2|\tquit
	;;zgrtn|zgrtn+1^zgrtn|zgrtn\tset x=1|\tzgoto $zlevel:^nosuchrtnydb1425|\tset x=2|\tquit
	;;dolast|dolast+1^dolast|dolast\tset x=1|\tdo ^nosuchrtnydb1425
	;;domore|domore+1^domore|domore\tset x=1|\tdo ^nosuchrtnydb1425 set x=2|\tset x=3|\tquit
	;;extfn|extfn+1^extfn|extfn\tset x=1|\tset x=$$^nosuchrtnydb1425|\tset x=2|\tquit
	;;divzero|divzero+1^divzero|divzero\tset x=1|\tset x=1/0|\tset x=2|\tquit
	;;
	;
gen	; write the routines of the table
	new i,line,name,f,j
	for i=1:1 set line=$piece($text(routines+i),";;",2) quit:line=""  do
	. set name=$piece(line,"|",1),f=name_".m"
	. open f:newversion use f
	. for j=3:1:$length(line,"|") write $$tabs($piece(line,"|",j)),!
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
run	; call each routine with a $ETRAP, then with a $ZTRAP, and check the M position of the error that the trap records
	new i,line,name,exp,trap,loc,pos,stk,ok
	for trap="$ETRAP","$ZTRAP" do stage(trap) for i=1:1 set line=$piece($text(routines+i),";;",2) quit:line=""  do
	. set name=$piece(line,"|",1),exp=$piece(line,"|",2)
	. kill loc,pos,stk
	. do call(name,trap)
	. set loc=$get(loc),pos=$get(pos)
	. write $select(loc=exp:"PASS",1:"FAIL")," : ",trap," : ",name," : $ZSTATUS has the position ",exp
	. write:loc'=exp " (has ",loc,")"
	. write !
	. write $select(pos=exp:"PASS",1:"FAIL")," : ",trap," : ",name," : $ZPOSITION in the error trap is ",exp
	. write:pos'=exp " (is """,pos,""")"
	. write !
	. set ok=($get(stk("S",1))=(exp_"    ($ZTRAP)"))
	. write $select(ok:"PASS",1:"FAIL")," : ",trap," : ",name," : ZSHOW ""S"" in the error trap starts with ",exp," ($ZTRAP)"
	. write:'ok " (starts with """,$get(stk("S",1)),""")"
	. write !
	quit
	;
stage(trap)	; write the heading of the stage of trap, with what the stage did before the fix and what the stage expects
	if "$ETRAP"=trap do  quit
	. write "# Stage 1 : call each routine with a $ETRAP",!
	. write "# Before the fix : $ZPOSITION and ZSHOW ""S"" in the error trap named the next line for dortn, dolab and zgrtn",!
	. write "#                  (dortn+2^dortn, dolab+2^dolab and zgrtn+2^zgrtn), so those 6 checks failed. $ZSTATUS, and",!
	. write "#                  the routines dolast, domore, extfn and divzero, were right",!
	. write "# With the fix   : expect every check to pass",!
	write "# Stage 2 : call each routine with a $ZTRAP",!
	write "# Before the fix : every check passed, as a $ZTRAP already named the line with the error",!
	write "# With the fix   : expect every check to pass",!
	quit
call(name,trap)	; call routine name with an error trap (trap is "$ETRAP" or "$ZTRAP")
	; that records $ZSTATUS, $ZPOSITION and ZSHOW "S"
	new $etrap,$ztrap,x,rec	; the routines use x
	set rec="set loc=$piece($zstatus,"","",2),pos=$zposition zshow ""S"":stk"
	; The $ETRAP returns to this frame. The $ZTRAP would retry the line with the error,
	; so the $ZTRAP goes to "ret" instead.
	if "$ETRAP"=trap set $etrap=rec_" set $ecode="""" quit"
	else  set $ztrap=rec_" zgoto "_$zlevel_":ret^ydb1425"
	do @("^"_name)
ret	quit
