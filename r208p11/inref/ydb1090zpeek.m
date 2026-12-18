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
ydb1090zpeek	; Called by r208p11/u_inref/zpeek_norplinfo-ydb1090.csh. "do stage^ydb1090zpeek(mnemonic)" runs, with no
	; global reference before it, a $ZPEEK() of the first 4 bytes of the replication structure that the mnemonic
	; names. An error is reported as "error=<mnemonic of the error>".
	quit
stage(mnemonic)
	new x
	set $etrap="do err^ydb1090zpeek"
	do peek(mnemonic)
	write "end",!
	quit
peek(mnemonic)	; the $ZPEEK() in a frame of its own, so that the stage goes on after the error
	set x=$zpeek(mnemonic,0,4,"U")
	write "value=",x,!
	quit
err	; report the mnemonic of the error and go on with the next line of the stage
	use $principal
	write "error=",$piece($piece($zstatus,",",3),"-",3),!
	set $ecode=""
	quit
