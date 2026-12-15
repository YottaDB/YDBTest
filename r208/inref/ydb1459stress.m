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
ydb1459	;
ydb1459stress	;
	quit
	;
setup	; ^y(1) to ^y(300) hold 900 NUL bytes each, one node per data block of 1024 bytes
	new i
	for i=1:1:300 set ^y(i)=$translate($justify("",900)," ",$char(0))
	quit
	;
stress(secs)	; Run 2 setter, 2 tree and 7 churn processes for secs seconds, then check what they found
	new i,j,type,n,t,done,cnt,bad
	set ^stop=0
	kill ^done,^result
	for type="setter","tree","churn" do
	. set n=$select("churn"=type:7,1:2)
	. for i=1:1:n job @(type_"^ydb1459stress:(output="""_type_i_".mjo"":error="""_type_i_".mje"")")
	hang secs
	set ^stop=1
	; Each process stops at the end of its current loop iteration, which takes far less than a second
	for t=1:1:600 quit:11=$get(^done)  hang 0.5
	set done=$get(^done)
	write $select(11=done:"PASS",1:"FAIL")," : all 11 processes ended normally (",done," did)",!
	for type="setter","tree" do
	. set (cnt,bad)=0,j=""
	. for  set j=$order(^result(type,j)) quit:""=j  set cnt=cnt+$piece(^result(type,j),",",1),bad=bad+$piece(^result(type,j),",",2)
	. set ^result(type)=cnt_","_bad
	. if "setter"=type write $select(0=bad:"PASS",1:"FAIL")," : the 2 setter processes read back every value they SET",!
	. if "tree"=type write $select(0=bad:"PASS",1:"FAIL")," : the 2 tree processes found every global they built intact",!
	quit
	;
setter	; SET new nodes after the end of ^x, so each search takes the last record of each index block, and read
	; each value back right away
	new i,key,val,bad
	set bad=0
	for i=1:1 quit:$get(^stop)  do
	. set key=$zut_"-"_$job,val="v"_i
	. set ^x(key)=val
	. if $get(^x(key))'=val set bad=bad+1 if bad<10 write "BAD READ BACK ^x(""",key,""") = """,$extract($get(^x(key)),1,20),"""",!
	set ^result("setter",$job)=i_","_bad
	if $increment(^done)
	quit
	;
tree	; Build a new global with 20 nodes of 400 bytes (a level 1 root block over about 10 leaf blocks), SET
	; node 99, check node 99 and all 21 nodes, then KILL the global, over and over
	new n,g,i,val,cnt,k,bad
	set bad=0
	for n=1:1 quit:$get(^stop)  do
	. set g="^t"_$job_"z"_n
	. for i=1:1:20 set @g@(i)=$justify(i,400)
	. set val="v"_n,@g@(99)=val
	. if $get(@g@(99))'=val set bad=bad+1 if bad<10 write "BAD READ BACK ",g,"(99) = """,$extract($get(@g@(99)),1,20),"""",!
	. set cnt=0,k="" for  set k=$order(@g@(k)) quit:""=k  set cnt=cnt+1
	. if 21'=cnt set bad=bad+1 if bad<10 write "BAD NODE COUNT ",g," : ",cnt,!
	. kill @g
	set ^result("tree",$job)=n_","_bad
	if $increment(^done)
	quit
	;
churn	; Read random nodes of ^y, so that the 64 global buffers keep being reused for ^y data blocks, which
	; hold NUL bytes
	new i,x
	for i=1:1 quit:$get(^stop)  set x=$get(^y($random(300)+1))
	if $increment(^done)
	quit
