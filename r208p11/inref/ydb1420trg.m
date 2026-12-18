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
; Run with libydb1420_enospc preloaded, so that writing the temporary source file of a trigger fails with ENOSPC.
ydb1420trg
	quit
fire	; 50 SETs of ^c, each of which compiles the trigger on ^c
	new i,ok
	set ok=0
	for i=1:1:50 set ok=ok+$$try("set ^c=i")
	write $select(50=ok:"PASS",1:"FAIL")," : each SET of ^c got the TRIGCOMPFAIL error (",ok," of 50)",!
	do check("fire")
	quit
	;
load	; 20 $ZTRIGGER() loads of a trigger on ^e, each of which compiles the trigger
	new i,ok
	set ok=0
	for i=1:1:20 set ok=ok+(0=$ztrigger("item","+^e -commands=S -xecute=""set x=1"""))
	write $select(20=ok:"PASS",1:"FAIL")," : each $ZTRIGGER() load returned 0 (",ok," of 20)",!
	do check("load")
	quit
	;
try(cmd)	; Return 1 if cmd got the TRIGCOMPFAIL error, else 0
	new $etrap,zs
	set zs="",$etrap="set zs=$zstatus,$ecode="""" quit"
	xecute cmd
	quit (zs["TRIGCOMPFAIL")
	;
check(stage)	; Count the open file descriptors of this process that point to trgtmp files
	new cnt,file
	set file="fds_"_stage_".txt"
	zsystem "ls -l /proc/"_$job_"/fd | grep -c /ydbtmp/trgtmp > "_file
	open file:readonly use file read cnt use $principal close file:delete
	write $select(0=cnt:"PASS",1:"FAIL")," : the process has no open file descriptors to trgtmp files (it has ",cnt,")",!
	quit
