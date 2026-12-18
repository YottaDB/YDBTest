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
ydb1419key	; Called by r208p11/u_inref/devparm_key_len-ydb1419.csh
	quit
	;
write	; write a line to the file named by the first argument, opened with the KEY (or OKEY) named by the second and
	; third arguments, a key name of that many bytes ("k" repeated)
	new file,param,key
	set file=$piece($zcmdline," ",1),param=$piece($zcmdline," ",2),key=$translate($justify("",$piece($zcmdline," ",3))," ","k")
	xecute "open file:(newversion:"_param_"="""_key_""")"
	use file write "YDB1419-PLAIN-TEXT",! close file
	quit
	;
read	; read the line back from the file named by the first argument, opened with the KEY (or IKEY) named by the
	; second and third arguments, a key name of that many bytes ("k" repeated)
	new file,param,key,line,name
	set file=$piece($zcmdline," ",1),param=$piece($zcmdline," ",2),key=$translate($justify("",$piece($zcmdline," ",3))," ","k")
	set name=$zconvert(param,"U")
	; Without the fix, an IKEY read returns the encrypted bytes, which can get BADCHAR in UTF-8 mode
	new $etrap
	set $etrap="use $principal write ""FAIL : the read with the "",name,"" got "",$piece($zstatus,"","",3),! halt"
	xecute "open file:(readonly:"_param_"="""_key_""")"
	use file read line close file
	write $select("YDB1419-PLAIN-TEXT"=line:"PASS : the line read back with the "_name_" is the line written",1:"FAIL : the line read back with the "_name_" is not the line written"),!
	quit
