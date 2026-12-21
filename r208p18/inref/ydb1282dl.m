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
;
ydb1282dl	; YDB#1282 : the text of JANSSONDLERROR is the dlerror() message, or its first 1,023 characters if it is longer
	quit

load	; ZYENCODE and then ZYDECODE, each of which fails to load the libjansson.so that is in the first directory of
	; LD_LIBRARY_PATH, as it is not a library or lacks the functions of Jansson. dlerror() names the file in its message, so
	; a directory whose path is longer than 1,023 characters makes the message longer than that.
	new path,cmd
	set path=$piece($ztrnlnm("LD_LIBRARY_PATH"),":")_"/libjansson.so"
	for cmd="ZYENCODE","ZYDECODE" do try(cmd,path)
	quit

try(cmd,path)	; Run cmd, which is ZYENCODE or ZYDECODE, and write its error with check(), whose path names the libjansson.so
	new l,j,o,$etrap
	set $etrap="do check(cmd,path) set $ecode="""" quit"
	set l(1)=1,j=1,j(1)="{""k"":1}"
	if "ZYENCODE"=cmd zyencode o=l
	else  zydecode o=j
	write cmd," ran without an error",!
	quit

check(cmd,path)	; Write the error that cmd got, from its name on, with its text written by show()
	new z,n,text
	set z=$piece($zstatus,",",3,$length($zstatus,","))
	set n=$length(z," - in "),text=$piece($piece(z," - in ",1,n-1),"failed: ",2,$length(z,"failed: "))
	write cmd,": ",$piece(z,"failed: ",1),"failed: ",$$show(text,path)," - in ",$piece(z," - in ",n),!
	quit

show(text,path)	; text, written so that the output does not depend on path, the path of libjansson.so:
		; - if text starts with path, text with that part written as <path>
		; - if text is just the first 1,023 characters of a longer path, <the first 1,023 characters of the path>
		; - else the length of text and its last 20 characters
	new end
	quit:path=$extract(text,1,$length(path)) "<path>"_$extract(text,$length(path)+1,$length(text))
	quit:($length(path)>1023)&(text=$extract(path,1,1023)) "<the first 1,023 characters of the path>"
	set end=$extract(text,$length(text)-19,$length(text))
	quit "<NOT the expected text: "_$length(text)_" characters, ending in "_$zwrite(end)_">"
