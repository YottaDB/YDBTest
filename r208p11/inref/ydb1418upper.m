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
ydb1418upper	; Called by r208p11/u_inref/pattern_dfa_overflow-ydb1418.csh
	; all 26 upper-case letters (class U)
	new u
	set u="ABCDEFGHIJKLMNOPQRSTUVWXYZ"
	do chk^ydb1418pat("u?1.u",u?1."ABCDEFGHIJKLMNOPQRSTUVWXYZ",1)
	do chk^ydb1418pat("u_u?1.u",(u_u)?1."ABCDEFGHIJKLMNOPQRSTUVWXYZ",1)
	do chk^ydb1418pat("""ABC""?1.u","ABC"?1."ABCDEFGHIJKLMNOPQRSTUVWXYZ",0)
	quit
