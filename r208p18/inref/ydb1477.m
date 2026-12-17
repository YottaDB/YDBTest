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
; Trigger definition changes that the originating instance accepts and the replicating instance cannot apply (see
; r208/u_inref/updproc_trigfail_pair-ydb1477.csh)
;
ydb1477	;
	quit
	;
parse	; Originating instance (r2.06 or older) : a trigger subscript with two values next to each other, which the trigger
	; parser of r2.06 and older accepts and later releases reject with "Invalid subscript"
	write "$ztrigger() returned ",$ztrigger("item","+^x1(1""a"") -commands=S -xecute=""set y=1"""),!
	set ^last=1
	quit
	;
tpsubs	; Originating instance (r2.06 or older) : in one TP transaction, a SET and a trigger whose subscript is a string too
	; long to fit in a key, which r2.06 and older accept and later releases reject with "Subscript too long to fit in a key"
	new sub
	set sub=$translate($justify("",1030)," ","x")
	tstart ()
	set ^z=1
	write "$ztrigger() returned ",$ztrigger("item","+^a("""_sub_""") -commands=S -xecute=""set y=1"""),!
	tcommit
	set ^last=1
	quit
	;
suppl	; Originating instance : a trigger named dd on ^e
	write "$ztrigger() returned ",$ztrigger("item","+^e -name=dd -commands=S -xecute=""set ^ee=1"""),!
	set ^last=1
	quit
	;
local	; Supplementary replicating instance : its own trigger named dd on ^d, before replication starts
	write "$ztrigger() returned ",$ztrigger("item","+^d -name=dd -commands=S -xecute=""set ^dd=1"""),!
	quit
	;
check	; Replicating instance : write whether the update process applied anything from the originating instance
	write "$data(^z)=",$data(^z)," $data(^last)=",$data(^last),!
	write "triggers on ^x1, ^a and ^e : "
	if $ztrigger("select","^x1,^a,^e")
	write "(end of list)",!
	quit
	;
applied	; Replicating instance : exit status 0 if the update process applied the last update (^last) of the originating instance
	halt:$data(^last)
	zhalt 1
