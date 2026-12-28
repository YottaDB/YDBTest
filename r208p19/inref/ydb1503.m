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

; Helper routine of the r208p19/simpleapi_intrpt_tptimeout-ydb1503 subtest
ydb1503	;
	quit

holder	; Hold the lock on ^x until the file holder.stop exists, for at most 5 minutes
	new file,i
	lock +^x
	set file="holder.ready" open file:newversion close file
	for i=1:1:3000 quit:""'=$zsearch("holder.stop",-1)  hang 0.1
	quit
