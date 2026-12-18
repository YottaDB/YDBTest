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
ydb1101trb	; Called by r208p11/u_inref/trollback_trestnot_lock-ydb1101.csh
	quit
	;
trb	; a TRESTNOT error in a transaction that is not restartable, then a LOCK and a TROLLBACK
	set $etrap="goto trbcont"
	do trestnot
	quit
trbcont	do chkerr
	lock ^l
	trollback
	write $select(0=$tlevel:"PASS",1:"FAIL")," : $TLEVEL is ",$tlevel," after the TROLLBACK",!
	quit
	;
exit	; a TRESTNOT error in a transaction that is not restartable, then a LOCK and process exit
	set $etrap="goto exitcont"
	do trestnot
	quit
exitcont	do chkerr
	lock ^l
	write "# The process now exits, which rolls back the transaction",!
	halt
	;
trestnot	; add a trigger named a4 twice in a transaction that is not restartable. The second $ZTRIGGER() finds the
	; trigger of the first one, which takes it to the final retry through a TP restart, which is a TRESTNOT error
	tstart
	if $ztrigger("item","+^a -command=S -xecute=""set x=4"" -name=a4")
	if $ztrigger("item","+^a -command=S -xecute=""set x=5"" -name=a4")
	write "FAIL : no TRESTNOT error",!
	quit
	;
chkerr	; check that the error is TRESTNOT
	write $select($zstatus["TRESTNOT":"PASS : the error is TRESTNOT",1:"FAIL : the error is "_$zstatus),!
	set $ecode="",$etrap="write ""FAIL : "",$zstatus,! halt"
	quit
	;
other	; from another process: check that the lock on ^l is free
	lock ^l:0
	write $select($test:"PASS : another process gets the lock on ^l",1:"FAIL : another process cannot get the lock on ^l"),!
	lock
	quit
