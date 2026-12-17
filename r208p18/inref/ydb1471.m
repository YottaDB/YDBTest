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

ydb1471	;
	new start,elapsed,count
	set ^y(1)=1
	write "# Stage 1 : make jnldir not writable and run MUPIP FREEZE -ONLINE -ON. Expect the freeze to fail, and no",!
	write "#           process to inhibit KILLs after that",!
	write "# Before the fix : FAIL, as the count of processes inhibiting KILLs stayed at 1",!
	zsystem "chmod 555 jnldir; $gtm_dist/mupip freeze -online -on DEFAULT >& freeze.out"
	write $select($zsystem:"PASS: the freeze failed",1:"FAIL: the freeze did not fail"),!
	set count=$$^%PEEKBYNAME("node_local.inhibit_kills","DEFAULT")
	write $select(0=count:"PASS: no process inhibits KILLs",1:"FAIL: the count of processes inhibiting KILLs is "_count),!
	write !,"# Stage 2 : KILL ^y. Expect the KILL to take less than 60 seconds",!
	write "# Before the fix : FAIL, as the KILL took 120 seconds",!
	set start=$horolog
	kill ^y
	set elapsed=$$^difftime($horolog,start)
	write $select(60>elapsed:"PASS: the KILL did not wait",1:"FAIL: the KILL took "_elapsed_" seconds"),!
	quit
