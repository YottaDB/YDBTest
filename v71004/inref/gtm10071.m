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
gtm10071	;
	quit

init	; Set enough nodes for a global variable tree with more than one level
	new i
	for i=1:1:20000 set ^x(i)=$justify(i,100)
	quit

read	; Read ^x(15000) and write whether the value is right to the file named by the first argument
	new file
	set file=$zpiece($zcmdline," ",1)
	open file:newversion
	use file
	write $select($justify(15000,100)=$get(^x(15000)):"right value",1:"WRONG value"),!
	close file
	quit

check(file)	; Check the system calls that strace recorded for the waiting process
	new line,timedout,sleeps,woken
	set (timedout,sleeps,woken)=0
	open file:readonly
	use file
	for  read line quit:$zeof  do
	. if line["FUTEX_WAIT_BITSET",line["ETIMEDOUT" set timedout=timedout+1
	. if line["FUTEX_WAIT_BITSET",line[") = 0 " set woken=woken+1
	. if line["clock_nanosleep(" set sleeps=sleeps+1
	close file
	use $principal
	write "GTM_TEST_DEBUGINFO : waits that timed out = ",timedout,", waits that were woken = ",woken
	write ", clock_nanosleep calls = ",sleeps,!
	write "# The waiting process waited on the condition variable (100 or more timed waits) : "
	write $select(100<=timedout:"PASS",1:"FAIL ["_timedout_"]"),!
	write "# The waiting process did not sleep with clock_nanosleep() (fewer than 20 calls) : "
	write $select(20>sleeps:"PASS",1:"FAIL ["_sleeps_"]"),!
	quit
