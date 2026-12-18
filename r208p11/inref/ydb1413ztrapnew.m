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
ydb1413ztrapnew	; Called by r208p11/u_inref/ztrap_new_gcol-ydb1413.csh. "do stage^ydb1413ztrapnew(n,nosort)"
	; sets VIEW "STP_GCOL_NOSORT" to nosort (0 or 1) and $ZTRAP, NEWs $ZTRAP n times (1 to 3) in a frame, runs a
	; stringpool garbage collection in that frame, and writes the length of $ZTRAP in the frame and $ZTRAP after
	; the QUIT of the frame.
	quit
stage(n,nosort)
	view "STP_GCOL_NOSORT":nosort
	set $ztrap="write 1"
	do new(n)
	write "after quit: ztrap=",$ztrap,!
	write "end",!
	quit
new(n)	; the NEWs in a frame of their own, so that the QUIT of the frame restores $ZTRAP
	new $ztrap
	new:n>1 $ztrap
	new:n>2 $ztrap
	view "STP_GCOL"
	write "in frame: length=",$length($ztrap),!
	quit
