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
set	; Fire the trigger with a SET
	do init
	set ^b("k")=1
	if '$data(^ran) write "FAIL : the trigger did not run",!
	quit
zydecode	; Fire the trigger with a ZYDECODE, which sets the one node ^b("k")
	new json
	do init
	set json=1,json(1)="{""k"": 1}"
	zydecode ^b=json
	if '$data(^ran) write "FAIL : the trigger did not run",!
	quit
init	; Set the global variable that the trigger reads, and load the trigger
	kill ^b,^g,^ran
	set ^g(1)="one",^g(2)="two",^g("a")="A"
	if '$ztrigger("item","-*") write "FAIL : $ztrigger did not delete the triggers",!
	if '$ztrigger("item","+^b(sub=*) -commands=SET -xecute=""do trig^ydb1448query""") write "FAIL : $ztrigger did not load the trigger",!
	quit
trig	; Trigger code
	new x
	set x(1)="one",x(2)="two",x("a")="A",^ran=1
	do check($query(x("")),"x(1)","x"),check($query(^g("")),"^g(1)","^g")
	quit
check(actual,expect,name)	; Check the result of $QUERY() of the "" subscript of the variable <name>
	if actual=expect write "PASS : $QUERY("_name_"("""")) gives "_actual,!
	else  write "FAIL : $QUERY("_name_"("""")) gives "_actual_" but should give "_expect,!
	quit
