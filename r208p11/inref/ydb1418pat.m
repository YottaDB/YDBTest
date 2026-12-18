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
ydb1418pat	; Called by r208p11/u_inref/pattern_dfa_overflow-ydb1418.csh
	quit
	;
indir	; the same patterns, compiled at run time through indirection
	new q,u,pq,pu
	set q="!#$%&'()*+,-./:;<=>?@[\]^_`",u="ABCDEFGHIJKLMNOPQRSTUVWXYZ"
	set pq="1""a""1."""_q_"""",pu="1."""_u_""""
	do chk("""a""_q?@pq",("a"_q)?@pq,1)
	do chk("""b""_q?@pq",("b"_q)?@pq,0)
	do chk("u_u?@pu",(u_u)?@pu,1)
	do chk("""ABC""?@pu","ABC"?@pu,0)
	quit
	;
fits	; a control: 25 different punctuation characters fit in the DFA tables
	new q
	set q="!#$%&'()*+,-./:;<=>?@[\]^"
	do chk("""a""_q?1""a""1.q",("a"_q)?1"a"1."!#$%&'()*+,-./:;<=>?@[\]^",1)
	do chk("""b""_q?1""a""1.q",("b"_q)?1"a"1."!#$%&'()*+,-./:;<=>?@[\]^",0)
	quit
	;
chk(desc,actual,expect)
	if actual=expect write "PASS : ",desc," returns ",actual,!
	else  write "FAIL : ",desc," returns ",actual,", expected ",expect,!
	quit
