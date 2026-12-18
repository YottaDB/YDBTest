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
; Helper M program used by r208p14/u_inref/statshare_nostatsdir-ydb1094.csh
; Each label runs in a new process. The label names the order of the steps: "ygs" is a $DATA(^%YGS), "view" is a
; VIEW "STATSHARE", and "x" is a SET and $DATA of ^x. The caller passes the expected value of
; $VIEW("STATSHARE","DEFAULT") after the VIEW "STATSHARE" and of $DATA(^%YGS) after the VIEW "STATSHARE".
;
ydb1094	;
	quit
	;
ygsviewygs	; $DATA(^%YGS), VIEW "STATSHARE", $DATA(^%YGS)
	new expshare,expygs,x
	set expshare=$piece($zcmdline," ",1),expygs=$piece($zcmdline," ",2)
	write "# Command : SET x=$DATA(^%YGS)",!
	set x=$data(^%YGS)
	do view(expshare)
	do ygs(expygs)
	quit
	;
ygsviewx	; $DATA(^%YGS), VIEW "STATSHARE", SET and $DATA of ^x
	new expshare,x
	set expshare=$piece($zcmdline," ",1)
	write "# Command : SET x=$DATA(^%YGS)",!
	set x=$data(^%YGS)
	do view(expshare)
	write "# Command : SET ^x=1, then WRITE $DATA(^x)",!
	set ^x=1
	write $select(1=$data(^x):"PASS",1:"FAIL")," : $DATA(^x) is ",$data(^x)," (expected 1)",!
	quit
	;
viewygs	; VIEW "STATSHARE", $DATA(^%YGS)
	new expshare,expygs
	set expshare=$piece($zcmdline," ",1),expygs=$piece($zcmdline," ",2)
	do view(expshare)
	do ygs(expygs)
	quit
	;
view(expshare)	; VIEW "STATSHARE" and check $VIEW("STATSHARE","DEFAULT")
	new share
	write "# Command : VIEW ""STATSHARE"", then WRITE $VIEW(""STATSHARE"",""DEFAULT"")",!
	view "STATSHARE"
	set share=$view("STATSHARE","DEFAULT")
	write $select(expshare=share:"PASS",1:"FAIL")," : $VIEW(""STATSHARE"",""DEFAULT"") is ",share," (expected ",expshare,")",!
	quit
	;
ygs(expygs)	; $DATA(^%YGS) after the VIEW "STATSHARE"
	new x
	write "# Command : WRITE $DATA(^%YGS)",!
	set x=$data(^%YGS)
	write $select(expygs=x:"PASS",1:"FAIL")," : $DATA(^%YGS) is ",x," (expected ",expygs,")",!
	quit
