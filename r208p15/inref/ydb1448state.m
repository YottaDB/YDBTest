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
; YDB#1448 : ZYDECODE and ZYENCODE keep their state when a trigger that they fire handles an error, gets a MUPIP INTRPT,
; or restarts the transaction, and when a ZYDECODE or ZYENCODE that the trigger runs gets BADZYENZYDENEST, which the
; trigger handles, and the state of the command is reset when a ZGOTO out of the trigger abandons it, and execution goes
; on where the ZGOTO says. A trigger takes no arguments, so ^act and ^nested say what the trigger code on ^t does.
;
ydb1448state	;
	quit

trigger	; Add SET triggers with an empty $ETRAP, so an error that the trigger code does not handle goes back to the command: on ^t,
	; two that run trig, for nodes with one subscript and with two, and on ^s, one that runs decsub, a ZYDECODE into ^t
	if $ztrigger("item","-*")
	if $ztrigger("item","+^t(sub=*) -commands=S -xecute=""new $etrap set $etrap="""""""" do trig^ydb1448state""")
	if $ztrigger("item","+^t(sub=*,sub2=*) -commands=S -xecute=""new $etrap set $etrap="""""""" do trig^ydb1448state""")
	if $ztrigger("item","+^s(sub=*) -commands=S -xecute=""new $etrap set $etrap="""""""" do decsub^ydb1448state""")
	quit

trig	; Trigger code: on the first firing, do what ^act says; on every firing, run the command that ^nested names, if any
	if 1=$increment(^cnt) do first(^act)
	if ""'=^nested do nested(^nested)
	quit

first(act)	; "error" divides by zero, which $ETRAP handles, "unhandled" divides by zero with no $ETRAP, "restart" restarts the
		; transaction on its first try and saves $TRESTART in ^restarted on the next, "intrpt" sends this process a MUPIP
		; INTRPT and waits for $ZINTERRUPT to run, "zgoto" ZGOTOs out of the trigger to after, at the level in ^lvl, and
		; "zgotolvl" ZGOTOs to that level with no entryref
	do:"error"=act handled
	write:"unhandled"=act 1/0
	trestart:("restart"=act)&'$trestart
	set:"restart"=act ^restarted=$trestart
	do:"intrpt"=act intrpt
	zgoto:"zgoto"=act ^lvl:after^ydb1448state
	zgoto:"zgotolvl"=act ^lvl
	quit

handled	; A division by zero that $ETRAP handles, noting that in ^handled, so the trigger goes on
	new $etrap
	set $etrap="set ^handled=1,$ecode="""" quit"
	write 1/0
	quit

intrpt	; A MUPIP INTRPT of this process, whose $ZINTERRUPT runs in the trigger while it waits, for up to 60 seconds
	new i
	zsystem "/bin/sh -c '$ydb_dist/mupip intrpt "_$job_" >/dev/null 2>&1'"	; sh, as ZSYSTEM uses $SHELL, which can be tcsh
	for i=1:1:600 quit:^zint  hang 0.1
	quit

nested(cmd)	; A ZYDECODE or ZYENCODE from a global variable to a local variable, which gets BADZYENZYDENEST, as the command that
		; fired the trigger is running. That command's source is a local variable and its target a global variable, so only
		; the trigger depth tells that this one is nested. $ETRAP handles the error, so the trigger and that command go on.
	new $etrap,o,t
	set $etrap="write ""  nested "",cmd,"" : "",$piece($zstatus,"","",3,99),! set $ecode="""" quit"
	zydecode:"zydecode"=cmd t=^nj
	zyencode:"zyencode"=cmd o=^nl
	write "  nested ",cmd," ran",!
	quit

enc(act,nested,tp)	; ZYENCODE of a local variable into ^t, in a transaction if tp, with a JSON string that takes 6 records,
			; then compare it with ZYENCODE of the same variable to a local variable
	new i,l,o,s,trestart
	kill ^t
	set ^cnt=0,^act=act,^nested=nested,^zint=0,^handled=0,^restarted=0,^nj=1,^nj(1)="{""a"":1}",^nl(1)="a"
	for i=1:1:3000 set l(i)=$justify(i,100)
	set $zinterrupt="set ^zint=1 new $etrap set $etrap=""set $ecode="""""""" quit"" write 1/0"
	tstart:tp ():transactionid="batch"
	zyencode ^t=l
	set trestart=$trestart
	tcommit:tp
	zyencode o=l
	set s="" for i=1:1:^t set s=s_^t(i)
	write "ZYENCODE ^t=l done",$select(tp:" in a transaction ($TRESTART="_trestart_")",1:""),": ",^t," records"
	write $select(s=o(1):", the same as",1:", NOT the same as")," ZYENCODE o=l",$select(^zint:", $ZINTERRUPT ran",1:"")
	write $select(^handled:", $ETRAP ran",1:""),$select(^restarted:", the trigger restarted ($TRESTART="_^restarted_")",1:""),!
	quit

dec(act,nested,tp)	; ZYDECODE of JSON in 2 nodes of a local variable into ^t, in a transaction if tp, which fires the trigger
			; for each of the 3 nodes it sets
	new j,trestart
	kill ^t
	set ^cnt=0,^act=act,^nested=nested,^zint=0,^handled=0,^restarted=0,^nj=1,^nj(1)="{""a"":1}",^nl(1)="a"
	set j=2,j(1)="{""p"":1,",j(2)="""q"":2,""r"":3}"
	set $zinterrupt="set ^zint=1 new $etrap set $etrap=""set $ecode="""""""" quit"" write 1/0"
	tstart:tp ():transactionid="batch"
	zydecode ^t=j
	set trestart=$trestart
	tcommit:tp
	write "ZYDECODE ^t=j done",$select(tp:" in a transaction ($TRESTART="_trestart_")",1:"")
	write ": ^t(""p""), ^t(""q""), and ^t(""r"") are "
	write ^t("p"),", ",^t("q"),", and ",^t("r"),$select(^zint:", $ZINTERRUPT ran",1:"")
	write $select(^handled:", $ETRAP ran",1:""),$select(^restarted:", the trigger restarted ($TRESTART="_^restarted_")",1:""),!
	quit

unhandled	; An unhandled error in triggers fired by ZYENCODE and by ZYDECODE, then each command without the error
	do try("enc"),try("dec")
	do enc("","",0),dec("","",0)
	quit

try(cmd)	; enc or dec with an unhandled division by zero in the trigger; write the error that comes back to the command
	new $etrap
	set $etrap="write cmd,"" : "",$piece($zstatus,"","",3,99),! set $ecode="""" quit"
	do:"enc"=cmd enc("unhandled","",0)
	do:"dec"=cmd dec("unhandled","",0)
	quit

chunks	; In a transaction, ZYDECODE ^d=^j, where another process changes ^j(2), the second chunk of the JSON, after the transaction
	; reads it, so the transaction restarts from within ZYDECODE while it reads its chunks. The nodes under ^j(1) put ^j(2) in
	; another block. first is set if ZYDECODE finishes on the first try.
	new done,first,i,trestart
	kill ^d,^j
	set ^j=2,^j(1)="{""p"":1,",^j(2)="""q"":2}"
	for i=1:1:200 set ^j(1,i)=$justify(i,100)
	tstart ():transactionid="batch"
	if $data(^j(2))
	zsystem:'$trestart "$ydb_dist/yottadb -run %XCMD 'set ^j(2)="" """"q"""":2}""'"
	zydecode ^d=^j
	set:'$trestart first=1
	set trestart=$trestart
	tcommit
	set done="$TRESTART="_trestart_", finished on the first try="_$data(first)
	write "ZYDECODE ^d=^j done in a transaction (",done,"): ^d(""p"") and ^d(""q"") are "
	write ^d("p")," and ",^d("q"),!
	quit

zgoto	; ZYENCODE of a local variable into ^t, whose trigger, on its first firing, ZGOTOs out of ZYENCODE to after in this frame
	new l
	kill ^t
	set ^cnt=0,^act="zgoto",^nested="",^lvl=$zlevel,^nj=1,^nj(1)="{""a"":1}",^nl(1)="a"
	set l(1)="a"
	zyencode ^t=l
	write "ZYENCODE ^t=l finished",!
	quit

after	; Where the ZGOTO goes on: write whether ^t is defined, $TLEVEL, which the ZGOTO leaves 0, and $ECODE and $ZSTATUS, which it
	; leaves empty, then SET ^t(1) and ^t(2), whose triggers run a ZYDECODE and then a ZYENCODE, then run each command outside a
	; trigger as well, to show that both commands work again after the ZGOTO
	new j,l,o,t
	write "ZGOTO done: ^t is ",$select($data(^t):"",1:"not "),"defined, $TLEVEL is ",$tlevel,", $ECODE is """,$ecode
	write """, and $ZSTATUS is """,$zstatus,"""",!
	set ^act="",^nested="zydecode",^t(1)=1
	set ^nested="zyencode",^t(2)=1
	set j=1,j(1)="{""a"":1}",l(1)="a"
	do outside("zydecode t=j"),outside("zyencode o=l")
	quit

outside(cmd)	; XECUTE a ZYDECODE or ZYENCODE outside a trigger, and write the error it gets, or that it ran
	new $etrap
	set $etrap="write ""  "",cmd,"" : "",$piece($zstatus,"","",3,99),! set $ecode="""" quit"
	xecute cmd
	write "  ",cmd," ran",!
	quit

zgotodec(lvl,act,tp)	; DO decsub, in a transaction if tp, whose ZYDECODE into ^t fires the trigger, which on its first firing
			; does what act says, "zgoto" or "zgotolvl", at the level $ZLEVEL+lvl: 1 for the frame of decsub, or 0 for
			; this frame, which called it
	kill ^t
	set ^cnt=0,^act=act,^nested="",^lvl=$zlevel+lvl,^nj=1,^nj(1)="{""a"":1}",^nl(1)="a"
	do decsub($get(tp))
	write "DO decsub finished: ^t(""p"") is ",$select($data(^t("p")):"",1:"not "),"defined, and $ECODE is """,$ecode,"""",!
	quit

decsub(tp)	; ZYDECODE of JSON in a local variable into ^t, in a transaction if tp, which the trigger on ^s also runs
	new j
	set j=1,j(1)="{""p"":1,""q"":2}"
	tstart:$get(tp) ():transactionid="batch"
	zydecode ^t=j
	tcommit:$get(tp)
	write "ZYDECODE ^t=j finished",!
	quit

intrig	; SET ^s(1), whose trigger runs decsub, whose ZYDECODE fires the trigger on ^t, then the same with the trigger on ^t, on its
	; first firing, ZGOTOing out of both triggers to after in this frame
	kill ^s,^t
	set ^cnt=0,^act="",^nested="",^lvl=$zlevel,^nj=1,^nj(1)="{""a"":1}",^nl(1)="a"
	set ^s(1)=1
	write "SET ^s(1) done: ^t(""p"") and ^t(""q"") are ",^t("p")," and ",^t("q"),!
	kill ^s,^t
	set ^cnt=0,^act="zgoto"
	set ^s(1)=1
	write "SET ^s(1) finished",!
	quit

spanzgoto(act)	; DO spansub, whose ZYDECODE into ^t(1) sets a spanning node first, which fires the trigger, which on its first
		; firing does what act says at the level of this frame: "zgoto" ZGOTOs to after, and "zgotolvl" ZGOTOs with no
		; entryref, so that this frame goes on after DO spansub, where it runs after too
	kill ^t
	set ^cnt=0,^act=act,^nested="",^lvl=$zlevel,^nj=1,^nj(1)="{""a"":1}",^nl(1)="a"
	do spansub
	do after
	quit

spansub	; ZYDECODE into ^t(1) of a JSON array whose first element is longer than any block, so that it sets ^t(1,0), outside a
	; transaction, as a spanning node. With a subscript in the target, yed_done_after_zgoto() has a copy of it to free
	new j
	set j=1,j(1)="["""_$translate($justify("",65100)," ","x")_""",2]"
	zydecode ^t(1)=j
	write "ZYDECODE ^t(1)=j finished",!
	quit
