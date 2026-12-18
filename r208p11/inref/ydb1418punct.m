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
ydb1418punct	; Called by r208p11/u_inref/pattern_dfa_overflow-ydb1418.csh
	; 27 different punctuation characters (class P) after the string literal "a" (class L)
	new q
	set q="!#$%&'()*+,-./:;<=>?@[\]^_`"
	do chk^ydb1418pat("""a""_q?1""a""1.q",("a"_q)?1"a"1."!#$%&'()*+,-./:;<=>?@[\]^_`",1)
	do chk^ydb1418pat("""a""_q_q?1""a""1.q",("a"_q_q)?1"a"1."!#$%&'()*+,-./:;<=>?@[\]^_`",1)
	do chk^ydb1418pat("""a""?1""a""1.q","a"?1"a"1."!#$%&'()*+,-./:;<=>?@[\]^_`",0)
	do chk^ydb1418pat("""b""_q?1""a""1.q",("b"_q)?1"a"1."!#$%&'()*+,-./:;<=>?@[\]^_`",0)
	do chk^ydb1418pat("""a""_$extract(q,1,26)?1""a""1.q",("a"_$extract(q,1,26))?1"a"1."!#$%&'()*+,-./:;<=>?@[\]^_`",0)
	do chk^ydb1418pat("""a""_q_""!""?1""a""1.q",("a"_q_"!")?1"a"1."!#$%&'()*+,-./:;<=>?@[\]^_`",0)
	quit
