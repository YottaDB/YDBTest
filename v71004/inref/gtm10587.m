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
gtm10587	;
	; Helper routine of the v71004/srcshut_waitjnlpool-gtm10587 subtest. See the subtest script for the test flow.
	; Attach to the journal pool and stay attached until the Source Server shutdown command says (in srcshut.out)
	; that the command is waiting for this process.
	new file,i,seen
	set file="attached.pid" open file:newversion use file write $job,! close file
	set ^a=1	; an update to a replicated database attaches the process to the journal pool
	write "Attached to the journal pool",!
	; The shutdown command waits for 2 seconds only, so check often. Give up after about 60 seconds.
	set seen=0
	for i=1:1:6000 set seen=$$seen("srcshut.out","Waiting for sole jnlpool access") quit:seen  hang 0.01
	write "Process saw the ""Waiting for sole jnlpool access"" message : ",$select(seen:"PASS",1:"FAIL"),!
	quit

seen(file,text)	; Return 1 if "file" exists and has a line that contains "text", else 0
	new line,found,$etrap
	quit:""=$zsearch(file,-1) 0
	set found=0
	set $etrap="set $ecode="""" close file quit found"
	open file:readonly
	use file
	for  read line quit:$zeof  if line[text set found=1 quit
	close file
	quit found
