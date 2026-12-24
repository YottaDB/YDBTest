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
; YDB#1499: each label reads the terminal once and writes "after" if the READ returns. The subtest runs
; each label with white-box case 428, which makes every read of the terminal fail with EIO.
rdone	read *x  write "after",!
	quit
readfl	read x  write "after",!
	quit
readflt	read x:5  write "after",!
	quit
