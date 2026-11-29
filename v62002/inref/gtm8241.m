;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;								;
; Copyright (c) 2015 Fidelity National Information		;
; Services, Inc. and/or its subsidiaries. All rights reserved.	;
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
gtm8241	;
	;
	; Test that processes blocking on a lock do not attempt to get crit on the db (thereby not creating crit contention)
	; If invoked using "mumps -run gtm8241 1" implies kill lock-holder process.
	;
	set ^proceed=0
	set jnolock=1,jnodisp=1,jmaxwait=0,^njobs=10
	do ^job("child^gtm8241",^njobs,"""""")
	lock +^parent	; hold LOCK that jobbed off children need to test whether they do frequent grab_crits or not
	set ^proceed=1	; release children so they try to LOCK
	do ^waitlkeshow(^njobs) ; wait until all children are blocking on this lock
	;
	hang 1
	if +$zcmdline=1 zsy "kill -9 "_$j
	hang 4						; sleep 4 more seconds (a total of 5) while holding the lock
	;
	lock -^parent	; release lock so children proceed
	do wait^job	; wait for all children to die
	;
	; Verify that blocked processes did not try to acquire crit while the holder pid is still alive.
	; Each child records the number of crit obtains of that child (the CAT statistic of ZSHOW "G", which is per process)
	; right before the LOCK command and right after the LOCK command returns. The database-wide CAT statistic (from
	; $VIEW("PROBECRIT")) is not used for this, because a process adds increments to the database-wide statistics only
	; once in a while, so that statistic can go up while the children are blocked due to crit obtains from before.
	; We expect the average crit obtains per blocked process to be close to 0. Check for that.
	set cat=0
	for i=1:1:^njobs set cat=cat+^critobtains(i)
	set cat=cat/^njobs
	if cat>0.1  do
	. write "test1 : Test FAIL : Average # of crit attempts per blocked process = ",cat," : Expecting it to be < 0.1",!
	. zshow "*":^log(1)	; record local variable state in a global for debugging purposes
	. halt
	else  write "test1 : Test PASS",!
	quit

child	;
	for  quit:^proceed=1  hang 0.1
	set ^waitstart(jobindex)=$h
	set critbefore=$$critobtains
	lock +^parent(jobindex)
	set critafter=$$critobtains
	set ^acquired(jobindex)=$h
	set ^critobtains(jobindex)=critafter-critbefore
	quit

critobtains()	; return the number of crit obtains of this process in region DEFAULT (the CAT statistic of ZSHOW "G")
	new stats,i,cat
	zshow "G":stats
	set cat=0,i=""
	for  set i=$order(stats("G",i)) quit:i=""  if stats("G",i)[",REG:DEFAULT," set cat=$piece($piece(stats("G",i),",CAT:",2),",",1)
	quit cat

verify	; invoked by the shell to see how processes reacted when we killed the lock holder
	do wait^job
	set difftotal=0
	for i=1:1:^njobs  do
	. set starttime=^waitstart(i),endtime=^acquired(i),difftime=$$^difftime(endtime,starttime)
	. if $incr(difftotal,difftime)
	set avgdifftime=difftime/^njobs
	if (avgdifftime>2) do
	. write "test2 : Test FAIL : Took ",avgdifftime," seconds to get lock after holding process died. Expected ~ 1",!
	. zsh "*":^log(2)	; record local variable state in a global for debugging purposes
	else  write "test2 : Test PASS",!
	quit

