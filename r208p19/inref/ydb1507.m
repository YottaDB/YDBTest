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

ydb1507	;
	quit

updates	; Set nodes $piece($zcmdline," ",1) to $piece($zcmdline," ",2) of ^x and ^y
	new i
	for i=$piece($zcmdline," ",1):1:$piece($zcmdline," ",2) set (^x(i),^y(i))=$justify(i,20)
	quit

verify	; Verify that ^x and ^y have exactly the nodes 1 to $zcmdline, with the right values, and then do an update
	new last,i,errs
	set last=+$zcmdline,errs=0
	for i=1:1:last do
	. set:$justify(i,20)'=$get(^x(i)) errs=errs+1
	. set:$justify(i,20)'=$get(^y(i)) errs=errs+1
	set i="" for  set i=$order(^x(i)) quit:""=i  set:(1>i)!(last<i) errs=errs+1
	set i="" for  set i=$order(^y(i)) quit:""=i  set:(1>i)!(last<i) errs=errs+1
	write $select(errs:errs_" wrong nodes",1:"OK"),!
	set (^x("last"),^y("last"))=last
	kill ^x("last"),^y("last")
	set ^done(last)=1
	quit

check	; Verify that the update that a previous process did in "verify" is there
	write $select($data(^done(+$zcmdline)):"OK",1:"no update"),!
	quit
