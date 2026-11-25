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
ydb1411	;
	quit

init	; Set some nodes
	new i
	for i=1:1:1000 set ^x(i)=$justify(i,100)
	quit

upd	; Open the database, wait for go.txt, then do the first update of this process in a TP transaction
	new $etrap,i,x
	set $etrap="write ""FAIL : "",$zstatus,! set $ecode="""" halt"
	set x=$get(^x(1))	; opens the database before the online rollback
	open "ready.txt":newversion close "ready.txt"
	for i=1:1:1200 quit:$length($zsearch("go.txt"))  hang 0.1
	tstart ():serial
	set ^z=1
	tcommit
	write "TP transaction committed, ^z=",^z,!
	quit
