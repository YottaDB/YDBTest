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
ydb1441	;
	; Helper routine of the r208p12/incr_no_lost_update-ydb1441 subtest. See the subtest script for the test flow.
	quit
run	; $zcmdline : <number of processes> <seconds per round> <number of rounds>
	; In each round, the processes each do $INCREMENT(^x) for the given time and then record how many increments they
	; did in ^cnt($job). ^x must then equal the sum of the ^cnt nodes. Stop at the first round where it does not.
	new nproc,secs,rounds,r,j,pid,sum,bad
	set nproc=$piece($zcmdline," ",1),secs=$piece($zcmdline," ",2),rounds=$piece($zcmdline," ",3)
	set bad=0
	for r=1:1:rounds do  quit:bad
	. kill ^x,^cnt
	. ; JOB parameters cannot be expressions, so build each JOB command and XECUTE it
	. for j=1:1:nproc xecute "job child^ydb1441(secs):(output=""child_"_r_"_"_j_".mjo"":error=""child_"_r_"_"_j_".mje"")"  set pid(j)=$zjob
	. for j=1:1:nproc for  quit:'$zgetjpi(pid(j),"isprocalive")  hang 0.05
	. set sum=0,j="" for  set j=$order(^cnt(j)) quit:j=""  set sum=sum+^cnt(j)
	. if sum'=$get(^x) set bad=1 write "FAIL : round ",r," : the processes did ",sum," increments but ^x is ",$get(^x),!
	if 'bad write "PASS : in each of the ",rounds," rounds, ^x equals the number of increments the processes did",!
	quit
child(secs)
	new end,x,i
	set end=$zut+(secs*1000000)
	; Check the time only every 100 increments, so that most of the time goes to $INCREMENT
	for i=1:1 quit:(i#100=0)&($zut>end)  set x=$increment(^x)
	; The QUIT test of pass i comes before the $INCREMENT of pass i, so the process did i-1 increments
	set ^cnt($job)=i-1
	quit
