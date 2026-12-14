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
;
; Sets the 10150 nodes of ^intp that 5 non-TP imptp jobs (fillid 1 and 2, key_size 379, record_size 555, M mode)
; set in a test run, in the same order, so that a prior V6 version builds the same ^intp tree. With this tree,
; MUPIP REORG -UPGRADE needs a level 2 index block split whose right block does not fit in a block if the left one
; stops at the -index_fill_factor of the MUPIP REORG it invokes. ydb1059split.txt has one letter per SET, in order :
; "a" to "e" for jobs 1 to 5 with fillid 1, and "A" to "E" for jobs 1 to 5 with fillid 2. As in imptp, job j sets the
; key from $$^genstr(I) and the value from $$^genstr(loop), where loop counts the SETs of the job, I starts at 5**(j-1)
; and each SET multiplies I by 5**5, all modulo 50000017.
;
ydb1059split
	new file,fillid,job,i,ch,line,I,loop,prime,root,nroot
	set prime=50000017,root=5,nroot=3125
	for fillid=1,2 for job=1:1:5 do
	. set I(fillid,job)=1,loop(fillid,job)=0
	. for i=2:1:job set I(fillid,job)=(I(fillid,job)*root)#prime
	set file="ydb1059split.txt"
	open file:readonly
	for  use file read line quit:$zeof  for i=1:1:$length(line) do
	. set ch=$ascii(line,i),fillid=$select(ch>96:1,1:2),job=ch-$select(1=fillid:96,1:64)
	. set loop(fillid,job)=loop(fillid,job)+1
	. set ^intp(fillid,$justify($$^genstr(I(fillid,job)),379))=$justify($$^genstr(loop(fillid,job)),555)
	. set I(fillid,job)=(I(fillid,job)*nroot)#prime
	close file
	quit
