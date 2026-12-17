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

; See adaptive_mutex_switch-ydb1396.csh for what this routine tests. It runs under gdb.
ydb1396	;
	set out="ydb1396.out"
	open out:newversion
	use out
	set ^x=0	; opens the database
	write "# Stage 1 : 2000 processes wait for crit. Do 18000 SETs. Expect a switch to the pthread mutex",!
	write "# Before the fix : FAIL, as the region still used the YDB mutex after the SETs",!
	do check(0,"the region starts with the YDB mutex")
	set ^x=0	; makes this the current region again, as gdb uses cs_addrs and %PEEKBYNAME uses another database
	if $zsigproc($job,"SIGUSR2")	; stop in gdb
	for i=1:1:18000 set ^x=i
	do check(1,"the region uses the pthread mutex after the SETs")
	write !,"# Stage 2 : 15 checks have found most attempts to get crit failing. Do 1100 SETs."
	write " Expect a switch to the YDB mutex",!
	write "# Before the fix : FAIL, as the region still used the pthread mutex after the SETs",!
	set ^x=0	; makes this the current region again, as gdb uses cs_addrs and %PEEKBYNAME uses another database
	if $zsigproc($job,"SIGUSR2")	; stop in gdb
	do check(1,"the region uses the pthread mutex before the SETs")
	for i=1:1:1100 set ^x=i
	do check(0,"the region uses the YDB mutex after the SETs")
	close out
	quit

check(want,text)
	new type
	set type=$$^%PEEKBYNAME("mutex_struct.curr_mutex_type","DEFAULT")
	write $select(type=want:"PASS: "_text,1:"FAIL: "_text_" : expected type "_want_" but found type "_type),!
	quit
