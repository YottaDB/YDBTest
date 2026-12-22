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

ydb1492	;
	; Time the creation of 4 million subtrees, then of 2 million alias containers, and then of 4 million nodes without
	; subtrees, in groups of 100,000. Each subtree needs an lvTree structure, each alias container an lv_val structure,
	; and each node an lvTreeNode structure.
	open "times.txt":newversion
	do test("subtrees",40),test("alias containers",20),test("nodes",40)
	close "times.txt"
	quit
test(what,ngroups)
	; Create ngroups groups of 100,000 and time each group. The fastest of the first 4 groups and the fastest of the
	; last 4 groups are compared, as the fastest group is the one least disturbed by other work on the system.
	new a,j,t,x,early,late,ratio
	set (early,late)=1E18
	for j=0:1:ngroups-1 do
	. set t=$zut
	. if what="subtrees" do subtrees(j*100000+1,(j+1)*100000)
	. else  if what="alias containers" do containers(j*100000+1,(j+1)*100000)
	. else  do nodes(j*100000+1,(j+1)*100000)
	. set t=$zut-t
	. set:(j<4)&(t<early) early=t
	. set:(j>(ngroups-5))&(t<late) late=t
	set ratio=late/early
	use "times.txt" write what,": early=",early," late=",late," ratio=",ratio,! use $principal
	if ratio<2.5 write "PASS: the last groups of 100,000 ",what," took less than 2.5 times as long as the first groups",!
	else  write "FAIL: the last groups of 100,000 ",what," took ",ratio," times as long as the first groups",!
	quit
subtrees(from,to)
	; Create the nodes a(i,1), each of which needs a subtree under a(i)
	new i
	for i=from:1:to set a(i,1)=1
	quit
containers(from,to)
	; Create the alias containers a(i), each of which needs a new lv_val for the variable x it points to
	new i
	for i=from:1:to kill *x set x=i,*a(i)=x
	quit
nodes(from,to)
	; Create the nodes a(i), each of which needs an lvTreeNode structure and no subtree
	new i
	for i=from:1:to set a(i)=1
	quit
