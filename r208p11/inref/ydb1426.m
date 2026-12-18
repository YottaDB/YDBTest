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
ydb1426	;
	; Helper routine of the r208p11/multi_proc_shm_leftover-ydb1426 subtest. See the subtest script for the test flow.
	quit

regions	;
	new a,b,c
	set a=$view("REGION","^a"),b=$view("REGION","^b"),c=$view("REGION","^c")
	write "Three different regions : ",$select((a'=b)&(b'=c)&(a'=c):"PASS",1:"FAIL ["_a_","_b_","_c_"]"),!
	quit

updates	;
	new i
	for i=1:1:20000 set ^a(i)=i,^b(i)=i,^c(i)=i
	quit

check	; Check the database after the recovery
	new ok,i
	set ok=1
	for i=1:1:20000 if ($get(^a(i))'=i)!($get(^b(i))'=i)!($get(^c(i))'=i) set ok=0 quit
	write "The recovered database has all the updates : ",$select(ok:"PASS",1:"FAIL [node "_i_"]"),!
	quit
