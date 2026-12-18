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
ydb1438	;
	; Helper routine of the r208p13/rundown_killed_frozen-ydb1438 subtest. See the subtest script for the test flow.
	quit

procA	;
	; Two updates, each followed by an epoch, which flushes the file header to the database file. Then create a.done,
	; and keep the database open until b.done exists (at most 300 seconds).
	new i
	set ^a=1 view "EPOCH" set ^b=2 view "EPOCH"
	open "a.done":newversion close "a.done"
	for i=1:1:3000 quit:$$exists("b.done")  hang 0.1
	write "process A : ^a=",^a," ^b=",^b,!
	quit

procB	;
	; One update followed by an epoch, while process A has the database open
	set ^c=3 view "EPOCH"
	write "process B : ^a=",^a," ^c=",^c,!
	quit

procX	;
	; One update followed by an epoch. The subtest runs this process as the last process that has the database open,
	; and kills it while it exits.
	set ^x=1 view "EPOCH"
	write "process X : ^x=",^x,!
	quit

exists(file)	;
	; Return 1 if "file" exists, else 0. Stream -1 makes $ZSEARCH start a new search on each call.
	quit ""'=$zsearch(file,-1)
