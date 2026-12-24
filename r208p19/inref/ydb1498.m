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

ydb1498	;
	; Set $ZTIMEOUT, with a vector, while the live strings in the string pool grow, so that the steps of the SET
	; garbage collect the string pool, and often expand it, which moves the strings in the string pool.
	do sameVector,newVector
	quit
sameVector	; The value of each SET is in the string pool, and has the same long vector, so that the copy of the vector
	; in the string pool, which the SET makes for the compile, is often the step that garbage collects. The timeout
	; part of the value has to be read from where the garbage collection moved the value.
	new a,i,v,x,size,expand,bad
	set v=":set zz=1 ; "_$justify("",3000),(expand,bad)=0
	for i=1:1:3000 do  quit:bad
	. set a(i)=$justify(i,1000)
	. set x=($random(10)+3600)_v,size=+$view("SPSIZE")
	. set $ztimeout=x
	. set:+$view("SPSIZE")>size expand=expand+1
	. if $piece($ztimeout,":")<3000 set bad=1 write "FAIL: $ZTIMEOUT is ",$piece($ztimeout,":")," after a SET to ",$piece(x,":"),!
	set $ztimeout=-1
	quit:bad
	write "PASS: $ZTIMEOUT has the timeout that was set, in each of the 3000 SETs with the same vector",!
	if expand write "PASS: the string pool was expanded during at least one of those SETs",!
	else  write "FAIL: the string pool was not expanded during any of those SETs",!
	quit
newVector	; Each SET has a new vector, of a random length, so that each SET compiles its vector, and the compile can
	; garbage collect the string pool, which moves the copy of the vector that the compile adds to the indirection cache.
	new a,i,t,v,size,expand,bad
	set (expand,bad)=0
	for i=1:1:20000 do  quit:bad
	. set a(i)=$justify(i,200+$random(800))
	. set v=":set zz="""_$justify(i,$random(3000)+1)_""""
	. set t=$random(10)+3600,size=+$view("SPSIZE")
	. set $ztimeout=t_v
	. set:+$view("SPSIZE")>size expand=expand+1
	. if $piece($ztimeout,":")<3000 set bad=1 write "FAIL: $ZTIMEOUT is ",$piece($ztimeout,":")," after a SET to ",t,!
	set $ztimeout=-1
	quit:bad
	write "PASS: $ZTIMEOUT has the timeout that was set, in each of the 20000 SETs with a new vector",!
	if expand write "PASS: the string pool was expanded during at least one of those SETs",!
	else  write "FAIL: the string pool was not expanded during any of those SETs",!
	quit
expiry	; With an indirection cache of one entry (gtm_max_indrcache_count=1), each iteration sets $ZTIMEOUT to a short
	; timeout and a new vector, and then does two XECUTEs, which remove the vector from the cache, so that the expiry
	; compiles the vector again while the live strings in the string pool grow, and the compile can garbage collect
	; the string pool.
	new a,i,j,v,zz,fired,size,expand,bad
	set (expand,bad)=0
	for i=1:1:20000 do  quit:bad
	. set a(i)=$justify(i,200+$random(800))
	. set v=":set fired=1 ; "_$justify(i,$random(3000)+1),fired=0
	. set $ztimeout="0.001"_v
	. xecute "set zz="_i
	. xecute "set zz=-"_i
	. set size=+$view("SPSIZE")
	. for j=1:1:100000 quit:fired  hang 0.0001
	. set:+$view("SPSIZE")>size expand=expand+1
	. if 'fired set bad=1 write "FAIL: the $ZTIMEOUT vector did not run after the expiry in iteration ",i,!
	quit:bad
	write "PASS: the $ZTIMEOUT vector ran after each of the 20000 expiries",!
	if expand write "PASS: the string pool was expanded while waiting for at least one of those expiries",!
	else  write "FAIL: the string pool was not expanded while waiting for any of those expiries",!
	quit
