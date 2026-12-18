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

ydb1212	; Helper for r208p13/srcshut_pid_reused-ydb1212
	quit

standin	; Stand-in for a process that reused the pid of a source server. Write the pid of this process to standin.pid,
	; then wait (at most 10 minutes) until standin.stop exists.
	new i
	open "standin.pid":newversion use "standin.pid" write $job,! close "standin.pid"
	for i=1:1:600 quit:""'=$zsearch("standin.stop",-1)  hang 1
	quit
