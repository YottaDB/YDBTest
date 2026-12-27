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

notimeoutlit	;
	; Each label below is copied, by the gen label, to a routine of its own, so that the object file of each routine has
	; the literals of one command without a timeout (a READ, LOCK, OPEN, JOB, ZALLOCATE or ZDEALLOCATE), or of a READ
	; without a timeout among 40 other literals (nrmanylit), which makes the compile keep the literals in a hash table.
	; nrmerge has an OPEN without a timeout and then the literal 922337.203, the number of the timeout literal, as the
	; fourth literal of the routine, so that the compile, which looks for an equal literal with is_equ() up to the fourth
	; literal in a Debug build and up to the 32nd in a Release build, makes the two literals one.
	; nrmanylit also has the literal "685477580922337203" after the READ, which the hash table finds by the string.
	quit
gen	; Write routine <label>.m with the code of <label> below
	new lab,line,i,f
	for lab="nrread","nrlock","nropen","nrjob","nrzalloc","nrzdealloc","nrmanylit","nrmerge" do
	. set f=lab_".m"
	. open f:newversion use f
	. for i=1:1 set line=$text(@(lab_"x+"_i)) quit:(""=line)!("end"=$piece(line,";;",2))  write $piece(line,";;",2,9999),!
	. close f
	quit
nrreadx	;
	;;nrread	open "/dev/null" use "/dev/null" read x use $principal close "/dev/null"
	;;	write "PASS : READ without a timeout of /dev/null returned an empty string: [",x,"]",!
	;;	quit
	;;end
nrlockx	;
	;;nrlock	lock ^a
	;;	write "PASS : LOCK without a timeout locked ^a",!
	;;	lock
	;;	quit
	;;end
nropenx	;
	;;nropen	open "nropen.txt":newversion
	;;	close "nropen.txt"
	;;	write "PASS : OPEN without a timeout opened nropen.txt",!
	;;	quit
	;;end
nrjobx	;
	;;nrjob	new pid
	;;	job child^nrjob
	;;	set pid=$zjob
	;;	for  quit:'$zgetjpi(pid,"isprocalive")  hang 0.1
	;;	write "PASS : JOB without a timeout started a process that ran and ended",!
	;;	quit
	;;child	quit
	;;end
nrzallocx	; No ZDEALLOCATE, which compiles the same literal; ^b is deallocated when the process ends
	;;nrzalloc	zallocate ^b
	;;	write "PASS : ZALLOCATE without a timeout allocated ^b",!
	;;	quit
	;;end
nrzdeallocx	;
	;;nrzdealloc	zallocate ^c:0
	;;	zdeallocate
	;;	write "PASS : ZDEALLOCATE without a timeout deallocated ^c",!
	;;	quit
	;;end
nrmanylitx	;
	;;nrmanylit	new a,i,ok
	;;	set a(1)="a01",a(2)="a02",a(3)="a03",a(4)="a04",a(5)="a05",a(6)="a06",a(7)="a07",a(8)="a08",a(9)="a09",a(10)="a10",a(11)="a11",a(12)="a12",a(13)="a13",a(14)="a14",a(15)="a15",a(16)="a16",a(17)="a17",a(18)="a18",a(19)="a19",a(20)="a20"
	;;	set a(21)="a21",a(22)="a22",a(23)="a23",a(24)="a24",a(25)="a25",a(26)="a26",a(27)="a27",a(28)="a28",a(29)="a29",a(30)="a30",a(31)="a31",a(32)="a32",a(33)="a33",a(34)="a34",a(35)="a35",a(36)="a36",a(37)="a37",a(38)="a38",a(39)="a39",a(40)="a40"
	;;	open "/dev/null" use "/dev/null" read x use $principal close "/dev/null"
	;;	set ok=1 for i=1:1:40 set:a(i)'=("a"_$translate($justify(i,2)," ","0")) ok=0
	;;	write $select(ok:"PASS",1:"FAIL")," : READ without a timeout among 40 other literals returned, and the 40 literals are intact",!
	;;	set s="6854775809",s=s_"22337203"
	;;	set n="685477580922337203"+0
	;;	write $select(s=n:"PASS",1:"FAIL")," : the number of the literal ""685477580922337203"" is ",n,!
	;;	quit
	;;end
nrmergex	; The literals are "/dev/null", the timeout literal, the empty device parameters of the OPEN and 922337.203
	;;nrmerge	open "/dev/null" set x=922337.203
	;;	set e="922337",e=e_".203",ok=(e=x)
	;;	close "/dev/null"
	;;	write $select(ok:"PASS : the literal 922337.203 after an OPEN without a timeout has the string 922337.203",1:"FAIL : the literal 922337.203 after an OPEN without a timeout has a string of length "_$length(x)),!
	;;	quit
	;;end
