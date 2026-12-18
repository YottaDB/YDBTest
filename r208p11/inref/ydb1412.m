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
ydb1412	; Called by r208p11/u_inref/goto_label_naked-ydb1412.csh. Each stageN label is a stage.
	quit
stage1	; $DATA() at a label entered by GOTO, after a skipped line that references the same global at a different depth
	new t,q,r
	set ^x(77,0)="h",^x(77,"B","X",1)="",t=1
	set q=$data(^x(77,"B","X")) if t goto stage1a
	set r=$order(^x(77,0))
stage1a	write "$data=",$data(^x(77,"B","X")),!
	write "$reference=",$reference,!
	quit
stage2	; $GET() with a local subscript at a label entered by GOTO, after a reference to another global
	new t,q,i
	set ^x(77,5,0)="a^b^C",^y(1)="",t=1,i=5
	set q=$data(^y(1)) if t goto stage2a
	write $get(^x(77,i,0))
stage2a	write "$get=",$get(^x(77,i,0)),!
	write "$reference=",$reference,!
	quit
stage3	; a SET at a label entered by GOTO, after a reference to another global
	new t,q
	set ^x(77,0)="h",^y(1)="",t=1
	set q=$data(^y(1)) if t goto stage3a
	set ^x(77,0)="h"
stage3a	set ^x(77,"B","X",2)="W"
	write "$reference=",$reference,!
	quit
stage4	; a loop that finds the next free entry by re-entering its own label with GOTO
	new z
	set ^x(52,0)="F^52^1^1",^x(52,1,0)="a",^x(52,2,0)="b",^x(52,3,0)="c"
	set z=$piece(^x(52,0),"^",3)
stage4a	set z=z+1 if $data(^x(52,z,0)) goto stage4a
	write "z=",z,!
	write "$reference=",$reference,!
	quit
stage5	; stage 1 with an indirect GOTO to the label
	new t,q,r,lab
	set ^x(77,0)="h",^x(77,"B","X",1)="",t=1,lab="stage5a"
	set q=$data(^x(77,"B","X")) if t goto @lab
	set r=$order(^x(77,0))
stage5a	write "$data=",$data(^x(77,"B","X")),!
	write "$reference=",$reference,!
	quit
stage6	; stage 1 with a postconditional GOTO to the label
	new t,q,r
	set ^x(77,0)="h",^x(77,"B","X",1)="",t=1
	set q=$data(^x(77,"B","X")) goto:t stage6a
	set r=$order(^x(77,0))
stage6a	write "$data=",$data(^x(77,"B","X")),!
	write "$reference=",$reference,!
	quit
stage7	; a SET after a BREAK, where Direct Mode references another global before ZCONTINUE
	set ^y(1)="",^x(77,0)="h"
	break
	set ^x(77,"B","X",2)="W"
	write "$reference=",$reference,!
	quit
