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
ydb1452	; ZYDECODE a JSON string into a variable and ZYENCODE the variable back. The JSON strings have a "" key next to
	; keys that are integers from 0, which ZYDECODE stores as a "" subscript next to the subscripts 0 to n - 1.
	; With GT.M null collation, a "" subscript collates after the integers and before the strings, and with standard
	; null collation, before every other subscript. ZYENCODE writes the keys of an object in collation order, so the
	; expected JSON string depends on the null collation.
	quit
case	; Run one case. $ZCMDLINE is "<case> <var> <coll>": <case> is a case number from 1 to 9, <var> is "gvn" for the
	; global variable ^t or "lvn" for the local variable t, and <coll> is "gtm" for GT.M null collation or "std"
	; for standard null collation, which the caller sets with the region or with ydb_lct_stdnull
	new i,var,coll,json,expect,j,o
	set i=$piece($zcmdline," ",1),var=$piece($zcmdline," ",2),coll=$piece($zcmdline," ",3)
	set json=$piece($text(cases+i),";",2),expect=$piece($text(cases+i),";",$select("gtm"=coll:3,1:4))
	set j=1,j(1)=json
	if "gvn"=var kill ^t zydecode ^t=j zyencode o=^t
	else  kill t zydecode t=j zyencode o=t
	if o(1)=expect write "PASS : case ",i," : ",json," gives ",o(1),!
	else  write "FAIL : case ",i," : ",json," gives ",o(1)," but should give ",expect,!
	quit
query	; $ZCMDLINE is "gvn" for the global variable ^t or "lvn" for the local variable t. With GT.M null collation, $QUERY()
	; of a node whose last subscript is "" gives the first node at that level, so $QUERY(^t("")) gives ^t(0). ZYENCODE
	; makes $QUERY() take a last subscript of "" as a subscript like any other, but only while ZYENCODE runs, so check
	; that $QUERY() after a ZYENCODE still gives the first node.
	new var,j,o,q,expect
	set var=$zcmdline,j=1,j(1)="{"""": [], ""0"": 1}"
	if "gvn"=var kill ^t zydecode ^t=j zyencode o=^t set q=$query(^t("")),expect="^t(0)"
	else  kill t zydecode t=j zyencode o=t set q=$query(t("")),expect="t(0)"
	if q=expect write "PASS : $QUERY() of the """" subscript after ZYENCODE gives ",q,!
	else  write "FAIL : $QUERY() of the """" subscript after ZYENCODE gives ",q," but should give ",expect,!
	quit
	; Each line is ;<JSON string>;<ZYENCODE result with GT.M null collation>;<ZYENCODE result with standard null collation>
cases	;
	;{"": [], "0": 1};{"0": 1, "": []};{"": [], "0": 1}
	;{"": {}, "0": 1};{"0": 1, "": {}};{"": {}, "0": 1}
	;{"0": 1, "": [7]};{"0": 1, "": [7]};{"": [7], "0": 1}
	;{"0": 1, "": [7], "a": 2};{"0": 1, "": [7], "a": 2};{"": [7], "0": 1, "a": 2}
	;{"x": {"0": 1, "": {"b": 7}}, "y": 2};{"x": {"0": 1, "": {"b": 7}}, "y": 2};{"x": {"": {"b": 7}, "0": 1}, "y": 2}
	;[{"0": 1, "": [7]}, 2];[{"0": 1, "": [7]}, 2];[{"": [7], "0": 1}, 2]
	;[1, 2, 3];[1, 2, 3];[1, 2, 3]
	;{"0": 1, "1": 2, "": []};{"0": 1, "1": 2, "": []};{"": [], "0": 1, "1": 2}
	;{"0": 1, "": [], "a": 2};{"0": 1, "": [], "a": 2};{"": [], "0": 1, "a": 2}
