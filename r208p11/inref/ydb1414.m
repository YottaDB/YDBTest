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
ydb1414	;
	; Helper routine of the r208p11/gbldef_blkidlen_err-ydb1414 subtest. See the subtest script for the test flow.
	quit

stage1	;
	new dist,ret,rec,get
	; Give ^abc a directory tree record, as $$set^%GBLDEF() itself does. Depending on the random settings of the test
	; framework, that record is a root block number alone or followed by collation information, so do not show the record.
	set ^abc="" kill ^abc
	set rec=$view("YDIRTREE","abc"),get=$$get^%GBLDEF("abc")
	; %PEEKBYNAME reads $ydb_dist/gtmhelp.gld, so pointing ydb_dist elsewhere makes %PEEKBYNAME fail
	set dist=$ztrnlnm("ydb_dist")
	view "SETENV":"ydb_dist":"/nonexistent"
	set ret=$$set^%GBLDEF("abc",1,0)
	view "SETENV":"ydb_dist":dist
	do check("$$set^%GBLDEF(""abc"",1,0) with %PEEKBYNAME failing returns 0",0=ret,ret)
	do check("The directory tree record of ^abc is unchanged",rec=$view("YDIRTREE","abc"),$zlength($view("YDIRTREE","abc"))_" bytes")
	do check("$$get^%GBLDEF(""abc"") is unchanged",get=$$get^%GBLDEF("abc"),$$get^%GBLDEF("abc"))
	do check("$GET(^abc) returns an empty string",""=$get(^abc),$get(^abc))
	write "# With %PEEKBYNAME working, %GBLDEF works as before",!
	do check("$$set^%GBLDEF(""abc"",1,0) returns 1",1=$$set^%GBLDEF("abc",1,0),"")
	do check("$$get^%GBLDEF(""abc"") returns 1,0,0","1,0,0"=$$get^%GBLDEF("abc"),$$get^%GBLDEF("abc"))
	do check("$$kill^%GBLDEF(""abc"") returns 1",1=$$kill^%GBLDEF("abc"),"")
	do check("$$get^%GBLDEF(""abc"") returns 0",0=$$get^%GBLDEF("abc"),$$get^%GBLDEF("abc"))
	quit

stage2	;
	new blk
	set ^abc="" kill ^abc	; make sure that ^abc has a directory tree record, which VIEW "YDIRTREE" needs
	; The record is the 8-byte root block number (the subtest makes sure the database is not a V6 one), followed by
	; collation information if the global has any
	set blk=$zextract($view("YDIRTREE","abc"),1,8)
	write "# Expect a YDIRTSZ error for a value of just collation information (4 bytes)",!
	do ydirtree($zchar(1,1,0,0))
	write "# Expect a YDIRTSZ error for a root block number followed by 1 byte (9 bytes)",!
	do ydirtree(blk_$zchar(1))
	write "# Expect no error for a root block number followed by collation information (12 bytes)",!
	do ydirtree(blk_$zchar(1,1,0,0))
	do check("$$get^%GBLDEF(""abc"") returns 1,0,0","1,0,0"=$$get^%GBLDEF("abc"),$$get^%GBLDEF("abc"))
	write "# Expect no error for a root block number (8 bytes)",!
	do ydirtree(blk)
	do check("The directory tree record of ^abc is 8 bytes",8=$zlength($view("YDIRTREE","abc")),$zlength($view("YDIRTREE","abc")))
	do check("$GET(^abc) returns an empty string",""=$get(^abc),$get(^abc))
	quit

stage3	;
	new blk,len,rec
	set ^abc="" kill ^abc	; make sure that ^abc has a directory tree record, which VIEW "YDIRTREE" needs
	; The database is a V6 one, so the record is a 4-byte root block number, followed by collation information if the
	; global has any
	set rec=$view("YDIRTREE","abc"),blk=$zextract(rec,1,4),len=$zlength(rec)
	do check("The directory tree record of ^abc has a 4-byte root block number",(4=len)!(8=len),len_" bytes")
	write "# Expect a YDIRTSZ error for an 8-byte root block number followed by collation information (12 bytes)",!
	do ydirtree(blk_$zchar(0,0,0,0)_$zchar(1,1,0,0))
	write "# Expect a YDIRTSZ error for a root block number followed by 1 byte (5 bytes)",!
	do ydirtree(blk_$zchar(1))
	write "# Expect no error for a root block number followed by collation information (8 bytes)",!
	do ydirtree(blk_$zchar(1,1,0,0))
	do check("$$get^%GBLDEF(""abc"") returns 1,0,0","1,0,0"=$$get^%GBLDEF("abc"),$$get^%GBLDEF("abc"))
	write "# Expect no error for a root block number (4 bytes)",!
	do ydirtree(blk)
	do check("The directory tree record of ^abc is 4 bytes",4=$zlength($view("YDIRTREE","abc")),$zlength($view("YDIRTREE","abc")))
	do check("$GET(^abc) returns an empty string",""=$get(^abc),$get(^abc))
	quit

ydirtree(value)	;
	new $etrap
	set $etrap="write ""Error : "",$piece($zstatus,"","",3,4),! set $ecode="""" quit"
	view "YDIRTVAL":value,"YDIRTREE":"abc"
	write "No error",!
	quit

check(what,ok,value)	;
	write what," : ",$select(ok:"PASS",1:"FAIL ["_value_"]"),!
	quit
