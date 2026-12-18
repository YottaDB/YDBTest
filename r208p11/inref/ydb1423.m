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
; YDB#1423 : a process that gets STACKOFLOW with VIEW "TRACE" on, in a database that has had triggers, must exit with
; the STACKOFLOW status and without a core.
;
ydb1423	;
	quit
	;
trig	; add a trigger and delete it, so the database has had triggers
	if $ztrigger("item","+^zzb -commands=S -xecute=""set z=1"" -name=zzt1")
	if $ztrigger("item","-zzt1")
	quit
	;
so	; turn on VIEW "TRACE", then recurse; the $ETRAP keeps recursing after the STACKCRIT error until STACKOFLOW
	view "TRACE":1:"^%RACE"
	set $etrap="set $ecode="""" do rec"
	do rec
	quit
rec	do rec
	quit
	;
check	; check the exit status (in $zcmdline after the output file name) and the output of "so"
	; The exit handler writes the trace data to ^%RACE. In a database that has had triggers, that update starts an implicit
	; transaction, which needs an M stack entry. Whether the M stack still has room for it depends on how full the stack
	; was when the process exited, which depends on the run mode and the platform. Without room, the update gets a second
	; STACKOFLOW, so the trace data is not written and the exit handler reports MPROFRUNDOWN. Either outcome is fine, as
	; long as the process exits with the STACKOFLOW status (116) and without a core (status 131 is a SIGQUIT with a core).
	new file,status,line,nso,nmprof,nother,ok
	set file=$piece($zcmdline," ",1),status=$piece($zcmdline," ",2)
	set (nso,nmprof,nother)=0
	open file:readonly use file
	for  read line quit:$zeof  do
	. if line["-F-STACKOFLOW," set nso=nso+1 quit
	. if line["-E-MPROFRUNDOWN," set nmprof=nmprof+1 quit
	. if (line["%YDB-")!(line["%GTM-") set nother=nother+1
	close file
	write $select(116=status:"PASS",1:"FAIL")," : the process exits with the STACKOFLOW status 116 (status ",status,")",!
	write $select(0=nother:"PASS",1:"FAIL")," : no message other than STACKOFLOW and MPROFRUNDOWN (",nother," other)",!
	set ok=((1=nso)&(0=nmprof)&($data(^%RACE)>0))!((2=nso)&(1=nmprof)&('$data(^%RACE)))
	write $select(ok:"PASS",1:"FAIL")," : either one STACKOFLOW and the trace data written, or a second STACKOFLOW in the"
	write " trace data update and MPROFRUNDOWN"
	write:'ok " (",nso," STACKOFLOW, ",nmprof," MPROFRUNDOWN, $data(^%RACE)=",$data(^%RACE),")"
	write !
	quit
	;
clean	; remove the trace data of the previous run
	kill ^%RACE
	quit
