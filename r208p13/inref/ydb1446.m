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
ydb1446	;
	; Labels used by the r208p13/final_retry_bufownerstuck-ydb1446 subtest
	quit

fill	; Fill ^a with enough nodes that ^a(1) is in a leaf block below the root block of ^a
	new i
	for i=1:1:2000 set ^a(i)=$justify(i,200)
	if 2000=$order(^a(""),-1) write "PASS : ^a(1) to ^a(2000) are set",!
	else  write "FAIL : the last subscript of ^a is ",$order(^a(""),-1),", expected 2000",!
	quit

reader	; Runs with white-box case 418, which makes the read of the leaf block of ^a(1) from disk sleep
	new val
	do writepid("reader_pid.txt")
	set ^ready=1
	set val=$get(^a(1))
	if $justify(1,200)=val write "PASS : the reader read ^a(1)",!
	else  write "FAIL : the reader read ^a(1) as [",val,"], expected $JUSTIFY(1,200)",!
	quit

waiter	; Reads ^a(1) in the final retry of a TP transaction while the reader holds the read lock on its leaf block
	new start,val
	do writepid("waiter_pid.txt")
	set start=$horolog
	for  quit:$data(^ready)  hang 0.1  if 120<$$^difftime($horolog,start) write "FAIL : ^ready not set in 120 seconds",! quit
	quit:'$data(^ready)
	; Give the reader time to reach the white-box sleep after it sets ^ready
	hang 1
	tstart ():serial
	if $data(^ready)
	; TRESTART up to the final retry, in which the transaction holds crit
	trestart:$trestart<3
	write "# The waiter is in the final retry ($TRESTART=",$trestart,") and reads ^a(1)",!
	set val=$get(^a(1))
	tcommit
	if $justify(1,200)=val write "PASS : the waiter read ^a(1) and committed the transaction",!
	else  write "FAIL : the waiter read ^a(1) as [",val,"], expected $JUSTIFY(1,200)",!
	quit

writepid(file)
	open file:newversion
	use file
	write $job,!
	close file
	quit
