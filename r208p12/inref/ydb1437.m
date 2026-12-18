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
ydb1437	;
	; Helper routine of the r208p12/frozen_dead_crit_holder-ydb1437 subtest. See the subtest script for the test flow.
	quit

probe	;
	; Take and release the critical section of DEFAULT ($VIEW("PROBECRIT") does both) without updating the database
	new times
	set times=$view("PROBECRIT","DEFAULT")
	write "$VIEW(""PROBECRIT"",""DEFAULT"") returned",!
	quit
