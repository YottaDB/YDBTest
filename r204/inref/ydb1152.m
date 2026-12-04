;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;								;
; Copyright (c) 2025-2026 YottaDB LLC and/or its subsidiaries.	;
; All rights reserved.						;
;								;
;	This source code contains the intellectual property	;
;	of its copyright holder(s), and is made available	;
;	under a license.  If you do not know the terms of	;
;	the license, please stop and do not read further.	;
;								;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

ydb1152 ;
	do T2^ydb1152
	do T3^ydb1152
	do T4^ydb1152
	do T5^ydb1152
	do T6^ydb1152
	do T7^ydb1152
	do T8^ydb1152
	do T9^ydb1152
	do T10^ydb1152
	do T11^ydb1152
	do T12^ydb1152
	do T13^ydb1152
	do T14^ydb1152
	do T15^ydb1152
	do T16^ydb1152
	do T17^ydb1152
	do T18^ydb1152

	quit

T0a ;
	write "## Test 0a: Various tests of code paths in sr_port/m_zyencode.c and sr_port/m_zydecode.c.",!
	write "## See also: https://gitlab.com/YottaDB/DB/YDB/-/merge_requests/1767#note_2956960973",!
	set $etrap="set $ecode="""" do incrtrap^incrtrap"	; Needed to transfer control to next M line after error (instead of stopping execution) in various error cases below
	; sr_port/m_zyencode.c tests
	write "# Run [s src(""key"")=""value""]",!
	s src("key")="value"
	write "# Run [s lhs=""dst"",rhs=""src"",sub=1]",!
	s lhs="dst",rhs="src",sub=1
	write "# Run [zyen dst(1,=src ; 46]",!
	zyen dst(1,=src ; 46
	write "# Run [zyen ^dst(1,=src ; 62]",!
	zyen ^dst(1,=src ; 62
	write "# Run [zyen @lhs@ ; 80]",!
	zyen @lhs@ ; 80
	write "# Run [zyen @lhs ; 83-86]",!
	zyen @lhs ; 83-86
	write "# Run [zyen 123=src ; 108-109]",!
	zyen 123=src ; 108-109
	write "# Run [zyen dst,=src ; 113-114]",!
	zyen dst,=src ; 113-114
	write "# Run [zyen dst=src(1, ; 123]",!
	zyen dst=src(1, ; 123
	write "# Run [zyen dst=^src(1, ; 130]",!
	zyen dst=^src(1, ; 130
	write "# Run [zyen @lhs=@rhs@ ; 138-139]",!
	zyen @lhs=@rhs@ ; 138-139
	write "# Run [zyen dst=123 ; 151-152]",!
	zyen dst=123 ; 151-152
	write "# Run [zyen dst(sub)=@rhs ; 162-164]",!
	zyen dst(sub)=@rhs ; 162-164
	; sr_port/m_zydecode.c
	write "# Run [s src=1,src(1)=""{""""key"":""""value""""}""]"
	s src=1,src(1)="{""key"":""value""}"
	write "# Run [s lhs=""dst"",rhs=""src"",sub=1]",!
	s lhs="dst",rhs="src",sub=1
	write "# Run [zyde dst(1,=src ; 46]",!
	zyde dst(1,=src ; 46
	write "# Run [zyde ^dst(1,=src ; 62]",!
	zyde ^dst(1,=src ; 62
	write "# Run [zyde @lhs@ ; 80]",!
	zyde @lhs@ ; 80
	write "# Run [zyde @lhs ; 83-86]",!
	zyde @lhs ; 83-86
	write "# Run [zyde 123=src ; 108-109]",!
	zyde 123=src ; 108-109
	write "# Run [zyde dst,=src ; 113]",!
	zyde dst,=src ; 113
	write "# Run [zyde dst=src(1, ; 123]",!
	zyde dst=src(1, ; 123
	write "# Run [zyde dst=^src(1, ; 130]",!
	zyde dst=^src(1, ; 130
	write "# Run [zyde @lhs=@rhs@ ; 138-139]",!
	zyde @lhs=@rhs@ ; 138-139
	write "# Run [zyde dst=123 ; 151-152]",!
	zyde dst=123 ; 151-152
	write "# Run [zyde dst(sub)=@rhs ; 162-164]",!
	zyde dst(sub)=@rhs ; 162-164
	write !

	quit

T0b ;
	write "## Test 0b: Various tests of code paths in sr_port/m_zyencode.c, sr_port/op_indzyencode.c, sr_port/op_zyencode.c, sr_port/op_zydecode.c, sr_port/m_zydecode.c, and sr_port/op_indzydecode.c.",!
	write "## See also: https://gitlab.com/YottaDB/DB/YDB/-/merge_requests/1767#note_2956960973",!
	write "## Run a series of commands and expect a series runtime error in each case.",!
	set $etrap="set $ecode="""" do incrtrap^incrtrap"	; Needed to transfer control to next M line after error (instead of stopping execution) in various error cases below
	; sr_port/m_zyencode.c tests
	write "# Run [s src(""key"")=""value""]",!
	s src("key")="value"
	write "# Run [s lhs=""dst"",rhs=""src"",sub=1]",!
	s lhs="dst",rhs="src",sub=1
	write "# Run [zyen dst(1,=src ; 46]",!
	zyen dst(1,=src ; 46
	write "# Run [zyen ^dst(1,=src ; 62]",!
	zyen ^dst(1,=src ; 62
	write "# Run [zyen @lhs@ ; 80]",!
	zyen @lhs@ ; 80
	write "# Run [zyen @lhs ; 83-86]",!
	zyen @lhs ; 83-86
	write "# Run [zyen @lhs=src]",!
	zyen @lhs=src ; 100-102
	write "# Run [zyen 123=src ; 108-109]",!
	zyen 123=src ; 108-109
	write "# Run [zyen dst,=src ; 113-114]",!
	zyen dst,=src ; 113-114
	write "# Run [zyen dst=src(1, ; 123]",!
	zyen dst=src(1, ; 123
	write "# Run [zyen dst=^src(1, ; 130]",!
	zyen dst=^src(1, ; 130
	write "# Run [zyen @lhs=@rhs@ ; 138-139]",!
	zyen @lhs=@rhs@ ; 138-139
	write "# Run [zyen dst=123 ; 151-152]",!
	zyen dst=123 ; 151-152
	write "# Run [zyen dst(sub)=@rhs ; 162-164]",!
	zyen dst(sub)=@rhs ; 162-164
	; sr_port/op_indzyencode.c tests
	write "# Run [s src(""key"")=""value""]",!
	s src("key")="value"
	write "# Run [s rhs=""src"",at=""@rhs""]",!
	s rhs="src",at="@rhs"
	write "# Run [zyen dst=@at ; 76, 78-86]",!
	zyen dst=@at ; 76, 78-86
	write "# Run [s at=123]",!
	s at=123
	write "# Run [zyen dst=@at ;]",!
	zyen dst=@at ;
	; sr_port/op_zyencode.c tests
	write "# Run [zyen ^lhs=^empty ; 103: make sure that ^empty has a $DATA of 0]",!
	zyen ^lhs=^empty ; 103: make sure that ^empty has a $DATA of 0
	write "# Run [s ^src(1,$zch(136))=5]",!
	s ^src(1,$zch(136))=5
	write "# Run [zyen dst=@at ;]",!
	zyen ^dst=^src(1) ; 155
	write "# Run [s src(1,$zch(136))=5]",!
	s src(1,$zch(136))=5
	write "# Run [zyen dst=src(1) ; 355]",!
	zyen dst=src(1) ; 355
	write "# Run [zyen ^dst=src(1) ; 450-458]",!
	zyen ^dst=src(1) ; 450-458
	; sr_port/m_zydecode.c
	write "# Run [s src=1,src(1)=""{""""key"":""""value""""}""]"
	s src=1,src(1)="{""key"":""value""}"
	write "# Run [s lhs=""dst"",rhs=""src"",sub=1]",!
	s lhs="dst",rhs="src",sub=1
	write "# Run [zyde dst(1,=src ; 46]",!
	zyde dst(1,=src ; 46
	write "# Run [zyde ^dst(1,=src ; 62]",!
	zyde ^dst(1,=src ; 62
	write "# Run [zyde @lhs@ ; 80]",!
	zyde @lhs@ ; 80
	write "# Run [zyde @lhs ; 83-86]",!
	zyde @lhs ; 83-86
	write "# Run [zyde @marray=@json ; 100-102] (also tests sr_port/format_key_mvals.c:48, per https://gitlab.com/YottaDB/DB/YDB/-/merge_requests/1767#note_2973059636)",!
	s marray="src(1)",json="src"
	zyde @marray=@json
	write "# Run [zyde 123=src ; 108-109]",!
	zyde 123=src ; 108-109
	write "# Run [zyde dst=src(1, ; 123]",!
	zyde dst=src(1, ; 123
	write "# Run [zyde dst=^src(1, ; 130]",!
	zyde dst=^src(1, ; 130
	write "# Run [zyde @lhs=@rhs@ ; 138-139]",!
	zyde @lhs=@rhs@ ; 138-139
	write "# Run [zyde dst=123 ; 151-152]",!
	zyde dst=123 ; 151-152
	write "# Run [zyde dst(sub)=@rhs ; 162-164]",!
	zyde dst(sub)=@rhs ; 162-164
	; sr_port/op_indzydecode.c
	s src=1,src(1)="{""key"":""value""}"
	s rhs="src",at="@rhs"
	write "# Run [zyde dst=@at ; 76, 78-86]",!
	zyde dst=@at ; 76, 78-86
	s at=123
	write "# Run [zyde dst=@at ; 88]",!
	zyde dst=@at ; 88
	; sr_port/op_zydecode.c
	s ^src=0,^src(1)="{""key"":""value""}"
	write "# Run [zyde dst=^src ; 275-281]",!
	zyde dst=^src ; 275-281
	write "# Run [zyde dst=^src ; 328-332]",!
	k ^src(1) s ^src=1
	zyde dst=^src ; 328-332
	write "# Run [zyde ^dst(1)=src ; 542-553, 561]",!
	s src=1,src(1)="{""key"":""value""}"
	zyde ^dst(1)=src ; 542-553, 561
	write "# Run [zyde ^dst=src ; 550-559]",!
	s src=2,src(1)="{""key"":"
	zyde ^dst=src ; 550-559

	quit

T1 ;
	write "### Test 1a: Canonical numbers encoded as strings in JSON, and are longer than the record_size, produce a PARAMINVALID error when decoded",!
	set $etrap="set $ecode="""" do incrtrap^incrtrap"	; Needed to transfer control to next M line after error (instead of stopping execution)
	write "# Run [set json(1)=""[""""1234567890123456""""]"",json=1]",!
	set json(1)="[""1234567890123456""]",json=1
	write "# Expect a PARAMINVALID to be generated",!
	write "# Run [zydecode ^marray=json]",!
	zydecode ^marray=json
	write !

	write "### Test 1b: Integers with more than 16 digits keep all their digits in ZYDECODE",!
	write "# Run [set json(1)=""[12345678901234567]""]",!
	set json(1)="[12345678901234567]"
	write "# Run [zydecode marray=json]",!
	zydecode marray=json
	write "# Expect number in marray(0) to be 12345678901234567",!
	write "# Run [write marray(0)]",!
	write marray(0),!
	write "# Run [set json(1)=""[-12345678901234567]""]",!
	set json(1)="[-12345678901234567]"
	write "# Run [zydecode marray=json]",!
	zydecode marray=json
	write "# Expect number in marray(0) to be -12345678901234567",!
	write "# Run [write marray(0)]",!
	write marray(0),!
	write !

	write "### Test 1c: Reals that need more than 15 significant digits keep all of them in ZYDECODE",!
	write "# Run [set json(1)=""[123.45678901234567]""]",!
	set json(1)="[123.45678901234567]"
	write "# Run [zydecode marray=json]",!
	zydecode marray=json
	write "# Expect number in marray(0) to be 123.45678901234567",!
	write "# Run [write marray(0)]",!
	write marray(0),!
	write "# Run [set json(1)=""[-123456.78901234567]""]",!
	set json(1)="[-123456.78901234567]"
	write "# Run [zydecode marray=json]",!
	zydecode marray=json
	write "# Expect number in marray(0) to be -123456.78901234567",!
	write "# Run [write marray(0)]",!
	write marray(0),!
	write "# Run [kill json]",!
	kill json
	write "# Run [set ^marray(0)=123.789]",!
	set ^marray(0)=123.789
	write "# Run [zyencode json=^marray]",!
	zyencode json=^marray
	write "# Expect JSON array in json(1) to be 123.789",!
	write "# Run [write json(1),!]",!
	write json(1),!
	write !

	quit

T2 ;
	write "#### Test 2: ZYENCODE error cases",!
	set $etrap="set $ecode="""" do incrtrap^incrtrap"	; Needed to transfer control to next M line after error (instead of stopping execution) in various error cases below
	write "# Run [set src(""key1"")=""value1""]",!
	set src("key1")="value1"
	write "# Run [set src(""key1"",""key2"")=""value1""]",!
	set src("key1","key2")="value1"
	write "# Run [set ^src(""key1"")=""value1""]",!
	set ^src("key1")="value1"
	write "# Run [set ^src(""key1"",""key2"")=""value1""]",!
	set ^src("key1","key2")="value1"
	write !

	write "### Test 2a: Source is descendant of destination (%YDB-E-ZYENCODEDESC)",!
	write "# Run [zyencode src(""key1"")=src(""key1"",""key2"")]",!
	write "# Expect '%YDB-E-ZYENCODEDESC, ZYENCODE operation not possible. src(""key1"",""key2"") is a descendant of src(""key1"")'",!
	zyencode src("key1")=src("key1","key2")
	write "# Run [set x=""a""]",!
	set x="a"
	write "# Run [zyencode x=x]",!
	write "# Expect '%YDB-E-ZYENCODEDESC, ZYENCODE operation not possible. x is a descendant of x",!
	zyencode x=x
	write !

	write "### Test 2b: Destination is descendant of source (%YDB-E-ZYENCODEDESC)",!
	write "# Run [zyencode src(""key1"",""key2"")=src(""key1"")]'",!
	write "# Expect '%YDB-E-ZYENCODEDESC, ZYENCODE operation not possible. src(""key1"",""key2"") is a descendant of src(""key1"")'",!
	zyencode src("key1","key2")=src("key1")
	write "# Run [zyencode ^src(""key1"",""key2"")=^src(""key1"")]'",!
	write "# Expect '%YDB-E-ZYENCODEDESC, ZYENCODE operation not possible. ^src(""key1"",""key2"") is a descendant of ^src(""key1"")'",!
	zyencode ^src("key1","key2")=^src("key1")
	write !

	write "### Test 2c: Undefined local variable passed as source raises %YDB-E-ZYENCODESRCUNDEF",!
	write "# Run [zyencode dest=notanlvn]'",!
	write "# Expect '%YDB-E-ZYENCODESRCUNDEF'",!
	zyencode dest=notanlvn
	write !

	write "### Test 2d: Errors from the underlying ydb_encode_s()",!
	write "## Test $ZSTATUS is set and %YDB-W-ZYENCODEINCOMPL issued",!
	write "# Run [set x=$ZCH(167)]",!
	set x=$ZCH(167)
	write "# Run [zyencode dest=x]",!
	write "# Expect '%YDB-W-ZYENCODEINCOMPL' to be emitted with $ZSTATUS=%YDB-E-JANSSONENCODEERROR",!
	zyencode dest=x
	write "## Test invalid node value between multiple nodes at same subscript level",!
	kill ^y,z
	write "# Run [set ^y=3,^y(1)=""value1"",^y(2)=$ZCH(167),^y(3)=""value3""]",!
	set ^y=3,^y(1)="value1",^y(2)=$ZCH(167),^y(3)="value3"
	write "# Run [zyencode z=^y]",!
	write "# Expect '%YDB-W-ZYENCODEINCOMPL' to be emitted with $ZSTATUS=%YDB-E-JANSSONENCODEERROR",!
	zyencode z=^y
	write "# Run [zyencode z=^y(2)]",!
	write "# Expect '%YDB-W-ZYENCODEINCOMPL' to be emitted with $ZSTATUS=%YDB-E-JANSSONENCODEERROR",!
	zyencode z=^y(2)
	write "## Test invalid subscript value in separate subtree under a single root node",!
	kill ^y,z
	write "# Run [set ^y(1,2,3)=1,^y(4,$ZCH(167),6)=2]",!
	set ^y(1,2,3)=1,^y(4,$ZCH(167),6)=2
	write "# Run [zyencode z=^y]",!
	write "# Expect '%YDB-W-ZYENCODEINCOMPL' to be emitted with $ZSTATUS=%YDB-E-JANSSONENCODEERROR",!
	zyencode z=^y
	write "## Test invalid subscript value in subtree under a single root node",!
	kill ^y,z
	write "# Run [set ^y(1)=1,^y(1,$ZCH(167))=2]",!
	set ^y(1)=1,^y(1,$ZCH(167))=2
	write "# Run [zyencode z=^y]",!
	write "# Expect '%YDB-W-ZYENCODEINCOMPL' to be emitted with $ZSTATUS=%YDB-E-JANSSONENCODEERROR",!
	zyencode z=^y
	write "## Test invalid subscript value in subtree with its own subtree under a single root node",!
	kill ^y,z
	write "# Run [set ^y(1)=1,^y(1,$ZCH(167))=2,^y(1,$ZCH(167),3)=3]",!
	set ^y(1)=1,^y(1,$ZCH(167))=2,^y(1,$ZCH(167),3)=3
	write "# Run [zyencode z=^y]",!
	write "# Expect '%YDB-W-ZYENCODEINCOMPL' to be emitted with $ZSTATUS=%YDB-E-JANSSONENCODEERROR",!
	zyencode z=^y

	write !
	quit

T3 ;
	kill src
	set $etrap="set $ecode="""" do incrtrap^incrtrap"	; Needed to transfer control to next M line after error (instead of stopping execution) in various error cases below

	write "#### Test 3: ZYDECODE error cases",!
	write "# Run [set src(""key1"")=""value1""]",!
	set src("key1")="value1"
	write "# Run [set src(""key1"",""key2"")=""value1""]",!
	set src("key1","key2")="value1"
	write "# Run [set ^src(""key1"")=""value1""]",!
	set ^src("key1")="value1"
	write "# Run [set ^src(""key1"",""key2"")=""value1""]",!
	set ^src("key1","key2")="value1"
	write !

	write "### Test 3a: Source is descendant of destination (%YDB-E-ZYDECODEDESC)",!
	write "# Run [zydecode src(""key1"")=src(""key1"",""key2"")]'",!
	write "# Expect '%YDB-E-ZYDECODEDESC, ZYDECODE operation not possible. src(""key1"",""key2"") is a descendant of src(""key1"")'",!
	zydecode src("key1")=src("key1","key2")
	write "# Expect '%YDB-E-ZYDECODEDESC, ZYDECODE operation not possible. ^src(""key1"",""key2"") is a descendant of ^src(""key1"")'",!
	zydecode ^src("key1")=^src("key1","key2")
	write !

	write "### Test 3b: Destination is descendant of source (%YDB-E-ZYDECODEDESC)",!
	write "# Run [zydecode src(""key1"",""key2"")=src(""key1"")]'",!
	write "# Expect '%YDB-E-ZYDECODEDESC, ZYDECODE operation not possible. src(""key1"",""key2"") is a descendant of src(""key1"")'",!
	zydecode src("key1","key2")=src("key1")
	write "# Run [zydecode ^src(""key1"",""key2"")=^src(""key1"")]'",!
	write "# Expect '%YDB-E-ZYDECODEDESC, ZYDECODE operation not possible. ^src(""key1"",""key2"") is a descendant of ^src(""key1"")'",!
	zydecode ^src("key1","key2")=^src("key1")
	write !

	write "### Test 3c: Various %YDB-E-ZYDECODEWRONGCNT scenarios",!
	write "## T3c1: Root node of source = 0 (%YDB-E-ZYDECODEWRONGCNT)",!
	write "# Run [set src=0]",!
	set src=0
	write "# Run [zydecode dest=src(""key1"",""key2"")]'",!
	write "# Expect '%YDB-E-ZYDECODEWRONGCNT'",!
	zydecode dest=src("key1","key2")
	write !
	write "## T3c2: Root node of source < 0 (%YDB-E-ZYDECODEWRONGCNT)",!
	write "# Run [set src=-1]",!
	set src=-1
	write "# Run [zydecode dest=src(""key1"",""key2"")]'",!
	write "# Expect '%YDB-E-ZYDECODEWRONGCNT'",!
	zydecode dest=src("key1","key2")
	write !
	write "## T3c3: Root node of source = non-numeric string (%YDB-E-ZYDECODEWRONGCNT)",!
	write "# Run [set src=""abc""]",!
	set src="abc"
	write "# Run [zydecode dest=src(""key1"",""key2"")]'",!
	write "# Expect '%YDB-E-ZYDECODEWRONGCNT'",!
	zydecode dest=src("key1","key2")
	write !
	write "## T3c4: Root node of source = positive floating point value (%YDB-E-ZYDECODEWRONGCNT)",!
	write "# Run [set src=1.1]",!
	set src=1.1
	write "# Run [zydecode dest=src(""key1"",""key2"")]'",!
	write "# Expect '%YDB-E-ZYDECODEWRONGCNT'",!
	zydecode dest=src("key1","key2")
	write !
	write "## T3c5: Source is empty LVN, destination is empty GVN (%YDB-E-ZYDECODEWRONGCNT)",!
	kill ^a,a
	write "# Run [zydecode ^a=a]",!
	write "# Expect '%YDB-E-ZYDECODEWRONGCNT'",!
	zydecode ^a=a
	write !
	write "## T3c6: Source is empty GVN, destination is the same GVN (%YDB-E-ZYDECODEWRONGCNT)",!
	kill ^b
	write "# Run [zydecode ^b=^b]",!
	write "# Expect '%YDB-E-ZYDECODEWRONGCNT'",!
	zydecode ^b=^b
	write !
	write "## T3c7: Source is empty LVN, destination is the same LVN (%YDB-E-ZYDECODEWRONGCNT)",!
	kill b
	write "# Run [zydecode b=b]",!
	write "# Expect '%YDB-E-ZYDECODEWRONGCNT'",!
	zydecode b=b
	write !
	write "## T3c8: Source is empty LVN, destination is the different empty LVN (%YDB-E-ZYDECODEWRONGCNT)",!
	kill c,d
	write "# Run [zydecode c=d]",!
	write "# Expect '%YDB-E-ZYDECODEWRONGCNT'",!
	zydecode c=d
	write !
	write "## T3c9: Source is empty LVN, destination is an empty GVN (%YDB-E-ZYDECODEWRONGCNT)",!
	kill ^d,e
	write "# Run [zydecode ^d=e]",!
	write "# Expect '%YDB-E-ZYDECODEWRONGCNT'",!
	zydecode ^d=e
	write !
	write "## T3c10: Source is LVN set to 0 (explicitly indicating an empty JSON tree), destination is an empty GVN or LVN (%YDB-E-ZYDECODEWRONGCNT)",!
	write "# Run [set d=0]",!
	set d=0
	write "# Run [zydecode ^e=d]",!
	write "# Expect '%YDB-E-ZYDECODEWRONGCNT'",!
	zydecode ^e=d
	write "# Run [zydecode e=d]",!
	write "# Expect '%YDB-E-ZYDECODEWRONGCNT'",!
	zydecode e=d
	write !

	write "## Test 3d: LVN in series starting from root node's positive integer doesn't exist (%YDB-E-LVUNDEF)",!
	write "# Run:",!
	write "#  [kill]",!
	kill
	write "#  [set src=3]",!
	set src=3
	write "#  [set src(1)=""{""""key1"""":""""value1"""",""]",!
	set src(1)="{""key1"":""value1"","
	write "#  (skip setting src(2))",!
	write "#  [set src(3)=""""key3"""":""""value3""""}""]",!
	set src(3)="""key3"":""value3""}"
	write "# Run [zydecode dest=src]'",!
	write "# Expect '%YDB-E-LVUNDEF'",!
	zydecode dest=src
	kill
	write !

	write "## Test 3e: GVN in series starting from root node's positive integer doesn't exist (%YDB-E-GVUNDEF)",!
	write "# Run:",!
	write "#  [set ^src=3]",!
	set ^src=3
	write "#  [set ^src(1)=""{""""key1"""":""""value1"""",""]",!
	set ^src(1)="{""key1"":""value1"","
	write "#  (skip setting ^src(2))",!
	write "#  [set ^src(3)=""""key3"""":""""value3""""}""]",!
	set ^src(3)="""key3"":""value3""}"
	write "# Run [zydecode ^dest=^src]",!
	write "# Expect '%YDB-E-GVUNDEF'",!
	zydecode ^dest=^src
	write !

	write "## Test 3f: Error from the underlying ydb_decode_s(): $ZSTATUS is set and %YDB-W-ZYDECODEINCOMPL issued",!
	set ^src=1
	set ^src(1)="{""key1"":"""_$ZCH(167)_"""}"
	write "# Expect '%YDB-W-ZYDECODEINCOMPL' to be emitted with $ZSTATUS=%YDB-E-JANSSONINVALIDJSON",!
	zydecode dest=^src
	write !

	write "## Test 3g: ZYDECODEINCOMPL and JANSSONINVALIDJSON errors issued when using ZYDECODE to decode a node containing `$C(0)` from a node previously encoded with ZYENCODE",!
	write "# Run [x(1)=$c(0)]",!
	set x(1)=$c(0)
	write "# Run [zyencode y=x]",!
	zyencode y=x
	write "# Run [zydecode z=y]",!
	write "# Expect '%YDB-W-ZYDECODEINCOMPL' to be emitted with $ZSTATUS=%YDB-E-JANSSONINVALIDJSON",!
	zydecode z=y
	write !

	write "## Test 3h: ZYDECODEINCOMPL and GVSUBOFLOW errors issued when using subscripts that meet or exceed key size (256 in this case)",!
	write "# Run [set x($justify(1,256))=1]",!
	kill x,y,z,^z
	set x($justify(1,256))=1
	write "# Run [zyencode y=x]",!
	zyencode y=x
	write "# Run [zyencode ^z=y]",!
	write "# Expect '%YDB-W-ZYDECODEINCOMPL' to be emitted with $ZSTATUS=%YDB-E-GVSUBOFLOW",!
	zydecode ^z=y
	write "# Run [set x($justify(1,64),$justify(1,64),$justify(1,64),$justify(1,64))=1]",!
	kill x,y,z,^z
	set x($justify(1,64),$justify(1,64),$justify(1,64),$justify(1,64))=1
	write "# Run [zyencode y=x]",!
	zyencode y=x
	write "# Run [zyencode ^z=y]",!
	write "# Expect '%YDB-W-ZYDECODEINCOMPL' to be emitted with $ZSTATUS=%YDB-E-GVSUBOFLOW",!
	zydecode ^z=y
	write "# Run [set x($justify(1,257))=1]",!
	kill x,y,z,^z
	set x($justify(1,257))=1
	write "# Run [zyencode y=x]",!
	zyencode y=x
	write "# Run [zyencode ^z=y]",!
	write "# Expect '%YDB-W-ZYDECODEINCOMPL' to be emitted with $ZSTATUS=%YDB-E-GVSUBOFLOW",!
	zydecode ^z=y
	write "# Run [set x($justify(1,65),$justify(1,64),$justify(1,64),$justify(1,64))=1]",!
	kill x,y,z,^z
	set x($justify(1,65),$justify(1,64),$justify(1,64),$justify(1,64))=1
	write "# Run [zyencode y=x]",!
	zyencode y=x
	write "# Run [zyencode ^z=y]",!
	write "# Expect '%YDB-W-ZYDECODEINCOMPL' to be emitted with $ZSTATUS=%YDB-E-GVSUBOFLOW",!
	zydecode ^z=y
	write !

	quit

T4 ;
	write "### Test 4: ZYENCODE properly handles input trees containing ~1MiB of data (YDB max string length)",!
	write "### See also the discussion at: https://gitlab.com/YottaDB/DB/YDB/-/merge_requests/1767#note_2854162278",!

	write "## Test 4a: ZYENCODE properly handles input trees containing exactly 1MiB (1048576 bytes) of data",!
	do runZyencodeTest^ydb1152("T4a",1048576)
	write !

	write "## Test 4b: ZYENCODE properly handles input trees containing exactly 1MiB-1 (1048575 bytes) of data",!
	do runZyencodeTest^ydb1152("T4b",1048575)
	write !

	write "## Test 4c: ZYENCODE properly handles input trees containing exactly 1MiB-2 (1048574 bytes) of data",!
	do runZyencodeTest^ydb1152("T4c",1048574)
	write !

	write "## Test 4d: ZYENCODE properly handles input trees containing exactly 1MiB+1 (1048577 bytes) of data",!
	do runZyencodeTest^ydb1152("T4d",1048577)
	write !

	write "## Test 4e: ZYENCODE properly handles input trees containing exactly 1MiB+2 (1048578 bytes) of data",!
	do runZyencodeTest^ydb1152("T4e",1048578)
	write !

	quit

T5 ;
	write "### Test 5: ZYENCODE properly handles input trees containing random data sizes and arbitrary data types",!
	write "### See also the discussion at: https://gitlab.com/YottaDB/DB/YDB/-/merge_requests/1767#note_2854162278",!
	write "## Test 5a: ZYENCODE properly handles input trees containing random data sizes, up to 3MiB",!
	do runZyencodeTest^ydb1152("T5a",$$minRand(1048576*3))
	write "## Test 5b: ZYENCODE properly handles input trees containing random data sizes, < 1MiB",!
	do runZyencodeTest^ydb1152("T5b",$$minRand(1048576))
	write "## Test 5c: ZYENCODE properly handles input nodes containing arbitrary data types",!
	kill ^x,^y,^z,z
	write "# Run [set ^x=$C(0)_""null""]",!
	set ^x=$C(0)_"null"
	write "# Run [zyencode z=^x]",!
	write "# Expect no errors",!
	zyencode z=^x
	write "# Run [set ^y=$C(0)_""true""]",!
	set ^y=$C(0)_"true"
	write "# Run [zyencode z=^y]",!
	write "# Expect no errors",!
	zyencode z=^y
	write "# Run [set ^z=$C(0)_""false""]",!
	set ^z=$C(0)_"false"
	write "# Run [zyencode z=^z]",!
	write "# Expect no errors",!
	zyencode z=^z
	write "# Run [set ^x(1)=1.1]",!
	set ^x(1)=1.1
	write "# Run [zyencode z=^x]",!
	write "# Expect no errors",!
	zyencode z=^x
	write "# Run [set ^x(2)=""1.1""]",!
	set ^x(2)="1.1"
	write "# Run [zyencode z=^x]",!
	write "# Expect no errors",!
	zyencode z=^x
	write !

	quit

T6 ;
	write "### Test 6: ZYDECODE properly handles input trees containing ~1MiB of data (YDB max string length)",!
	write "### See also the discussion at: https://gitlab.com/YottaDB/DB/YDB/-/merge_requests/1767#note_2854162278",!

	write "## Test 6a: ZYDECODE properly handles input trees containing exactly 1MiB (1048576 bytes) of data",!
	do runZydecodeTest^ydb1152("T6a",1048576)
	write !

	write "## Test 6b: ZYDECODE properly handles input trees containing exactly 1MiB-1 (1048575 bytes) of data",!
	do runZydecodeTest^ydb1152("T6b",1048575)
	write !

	write "## Test 6c: ZYDECODE properly handles input trees containing exactly 1MiB-2 (1048574 bytes) of data",!
	do runZydecodeTest^ydb1152("T6c",1048574)
	write !

	write "## Test 6d: ZYDECODE properly handles input trees containing exactly 1MiB+1 (1048577 bytes) of data",!
	do runZydecodeTest^ydb1152("T6d",1048577)
	write !

	write "## Test 6e: ZYDECODE properly handles input trees containing exactly 1MiB+2 (1048578 bytes) of data",!
	do runZydecodeTest^ydb1152("T6e",1048578)
	write !

	quit

T7 ;
	write "### Test 7: ZYDECODE properly handles input trees containing arbitrary types and random data sizes",!
	write "### See also the discussion at: https://gitlab.com/YottaDB/DB/YDB/-/merge_requests/1767#note_2854162278",!
	write "## Test 7a: ZYDECODE properly handles input trees containing arbitrary (random) data sizes, up to 3MiB",!
	do runZydecodeTest^ydb1152("T7a",$$minRand(1048576*3))
	write "## Test 7b: ZYDECODE properly handles input trees containing arbitrary (random) data sizes, < 1MiB",!
	do runZydecodeTest^ydb1152("T7b",$$minRand(1048576))
	write !
	write "## Test 7c: ZYDECODE properly handles input trees containing arbitrary data types",!
	kill f,g
	write "# Run [set f=2,f(1)=""{""""array"""": [""""1"""", 2, """"3"""", 4, """"5""""], """"key"""": """"value"""", """"null"""": "",f(2)=""null, """"string"""": """"null"""", """"real"""": 3.1459, """"realString"""": """"3.1459"""", """"bool1"""": true, """"bool2"""": false}""",!
	set f=2,f(1)="{""array"": [""1"", 2, ""3"", 4, ""5""], ""key"": ""value"", ""null"": ",f(2)="null, ""string"": ""null"", ""real"": 3.1459, ""realString"": ""3.1459"", ""bool1"": true, ""bool2"": false}"
	write "# Run [zydecode g=f]",!
	write "# Expect decode to complete without error",!
	zydecode g=f
	write "# ZWRITE decoded output [zwrite g]",!
	zwrite g
	write !
	quit

T8 ;
	write "### Test 8: Data encoded with ZYENCODE can be decoded with ZYDECODE and re-encoded with ZYENCODE to produce the same result as the initial ZYENCODE call",!
	; Initialize test variables
	set testNum="T8"
	set dataSize=$$minRand(1048576*3)
	do initTest^ydb1152(testNum)
	; Store subscripted GVN values in abbreviated LVNs for readability
	set in=^testConfig(testNum,"in")
	set out=^testConfig(testNum,"out")
	set supp=^testConfig(testNum,"supp")
	set enc=^testConfig(testNum,"enc")

	write "# Run the [populateTree] label to generate a tree with "_dataSize_" bytes of data in the ["""_in_"""] variable",!
	do populateTree^ydb1152(testNum,dataSize)
	write "# Run [zyencode "_enc_"="_in_"] to encode the generated tree into JSON format in the "_enc_" variable",!
	zyencode @enc=@in
	write "# Log generated JSON",!
	do logJSONToFile^ydb1152(testNum_"a",enc)
	write "# Confirm encoding output is valid",!
	do validateEncodedOutput^ydb1152(testNum,dataSize,enc)

	write "# Run [zydecode "_out_"="_enc_"] to decode the encoded tree from JSON format into the "_out_" variable",!
	zydecode @out=@enc
	do validateDecodedOutput^ydb1152(testNum)

	set file="node-"_testNum_"b-"_dataSize_".out"
	set openParen=$find(out,"(")
	set outBase=$select(openParen:$extract(out,0,openParen-2),1:out)
	write "# Log "_outBase_" to "_file_" file",!
	open file:(newversion:stream:nowrap:chset="M")
	use file
	set $x=0 ; Prevent newline
	zwrite @outBase ; Log the node to a file
	close file

	write "# Run [zyencode "_supp_"="_out_"] to encode the generated tree into JSON format in the "_supp_" variable",!

	zyencode @supp=@out
	set file="node-"_testNum_"c-"_dataSize_".out"
	set openParen=$find(supp,"(")
	set suppBase=$select(openParen:$extract(supp,0,openParen-2),1:supp)
	write "# Log "_suppBase_" to "_file_" file",!
	open file:(newversion:stream:nowrap:chset="M")
	use file
	set $x=0 ; Prevent newline
	zwrite @suppBase ; Log the node to a file
	close file

	write "# Log generated JSON",!
	do logJSONToFile^ydb1152(testNum_"b",supp)
	write "# Confirm encoding output is valid",!
	do validateEncodedOutput^ydb1152(testNum,dataSize,supp)
	write !

	quit

T9 ;
	write "### Test 9: No ZYDECODEWRONGCNT for trees with many subscripts at the same level",!
	write "### For details, see discussion at https://gitlab.com/YottaDB/DB/YDB/-/merge_requests/1767#note_2844227740",!
	write "## Test 9a: Using global variables",!
	set subslen=10,vallen=2**14
	write "# Set a random length subscript, up to ("_subslen_")",!
	set subs=$$^%RANDSTR(subslen)
	write "# Set a random length value, up to ("_vallen_")",!
	set val=$$^%RANDSTR(vallen)

	kill ^x,^y,^z
	set maxi=10000
	write "# Set "_maxi_" global variable nodes to the random value",!
	for i=1:1:maxi set ^x(subs,i)=val
	write "# Use ZYENCODE to encode the nodes",!
	zyencode ^y=^x
	write "# Use ZYDECODE to decode the nodes, expect no ZYDECODEWRONGCNT error",!
	zydecode ^z=^y

	write "## Test 9b: Using local variables"
	set subslen=10,vallen=2**14
	write "# Set a random length subscript, up to ("_subslen_")",!
	set subs=$$^%RANDSTR(subslen)
	write "# Set a random length value, up to ("_vallen_")",!
	set val=$$^%RANDSTR(vallen)

	kill x,y,z
	set maxi=10000
	write "# Set "_maxi_" local variable nodes to the random value",!
	for i=1:1:maxi set x(subs,i)=val
	write "# Use ZYENCODE to encode the nodes",!
	zyencode y=x
	write "# Use ZYDECODE to decode the nodes, expect no ZYDECODEWRONGCNT error",!
	zydecode z=y
	write !

	quit

T10 ;
	write "### Test 10: Confirm no errors for subscripts or values less than the string length of 4294967295",!
	write "## Test 10a: Using global variables",!
	set maxsubslen=64,maxvallen=2**14
	write "# Set a random length subscript, up to the maximum ("_maxsubslen_")",!
	set subs=$$^%RANDSTR($random(maxsubslen))
	write "# Set a random length value, up to the maximum ("_maxvallen_")",!
	set val=$$^%RANDSTR($random(maxvallen))
	kill ^x,^y,^z
	set maxi=10000
	write "# Set "_maxi_" global variable nodes to the random value",!
	for i=1:1:maxi set ^x(subs,i)=val
	write "# Use ZYENCODE to encode the nodes, expect no errors",!
	zyencode ^y=^x
	write "# Use ZYDECODE to decode the nodes, expect no ZYDECODEWRONGCNT error",!
	zydecode ^z=^y

	write "## Test 10b: Using local variables",!
	set maxsubslen=64,maxvallen=2**14
	write "# Set a random length subscript, up to the maximum length ("_maxsubslen_")",!
	set subs=$$^%RANDSTR($random(maxsubslen))
	write "# Set a random length value, up to the maximum ("_maxvallen_")",!
	set val=$$^%RANDSTR($random(maxvallen))
	kill x,y,z
	set maxi=10000
	write "# Set "_maxi_" local variable nodes to the random value",!
	for i=1:1:maxi set x(subs,i)=val
	write "# Use ZYENCODE to encode the nodes, expect no errors",!
	zyencode y=x
	write "# Use ZYDECODE to decode the nodes, expect no ZYDECODEWRONGCNT error",!
	zydecode z=y
	write !

	quit

T11 ;
	new lcl,x
	write "### Test 11: ZYENCODE behavior with null subscripts",!
	write "## Test 11a: No assert failure for ZYENCODE with null subscript and string node value",!
	write "## See: https://gitlab.com/YottaDB/DB/YDB/-/merge_requests/1767#note_2854172324",!
	set lcl(5,"")="five_null"
	zyencode ^x=lcl(5,"")
	write "## Test 11b: No hang for ZYENCODE with null subscript and integer node value",!
	write "## See: https://gitlab.com/YottaDB/DB/YDB/-/merge_requests/1767#note_2854172331",!
	set x(5,"")=1
	zyencode ^y=x
	write !

	quit

T12 ;
	write "### Test 12: ZYDECODE can nest with triggers",!
	write "### See: https://gitlab.com/YottaDB/DB/YDB/-/merge_requests/1767#note_2854196286",!
	write "## Test 12a: Trigger combination 1, expect no ASSERT failures",!
	do T12b^ydb1152("T12c")
	write "## Test 12b: Trigger combination 2, expect no ASSERT failures",!
	do T12b^ydb1152("T12d")
	write !

	quit

T12b(tnum) ;
	set $etrap="set $ecode="""" do incrtrap^incrtrap"	; Needed to transfer control to next M line after error (instead of stopping execution)
	write "# Set triggers",!
	set ZT=$ztrigger("ITEM","-*")
	set ZT=$ztrigger("ITEM","+^x(*) -commands=S -xecute=""do "_tnum_"^ydb1152""")
	write "# Set nodes in LVN",!
	for i=1:1:1000 set x(i)=$j(i,20)
	write "# Run ZYENCODE to encode nodes into ^x",!
	zyencode ^x=x
	write "# Run MERGE of ^x into ^y",!
	merge ^y=^x
	write "# Kill ^x",!
	kill ^x
	write "# Run ZYDECODE of ^y into ^x",!
	write "# Expect no ASSERT failure",!
	zydecode ^x=^y

	quit

T12c ;
	set $etrap="set $ecode="""" do incrtrap^incrtrap"	; Needed to transfer control to next M line after error (instead of stopping execution)
	set a=1
	zyencode b=a
	zydecode c=b
	quit

T12d ;
	set a=1
	zyencode ^b=a
	zydecode c=^b
	quit

T13 ;
	write "### Test 13: ZYDECODE works with triggers using an object (see test cases at https://gitlab.com/YottaDB/DB/YDB/-/merge_requests/1767#note_2956960973)",!
	set $etrap="set $ecode="""" do incrtrap^incrtrap"	; Needed to transfer control to next M line after error (instead of stopping execution)
	kill x	; Remove any prior random subscripted nodes in x (e.g. x("",1)) as they can cause ^dst to not be updated
		; in rare cases (and the ^dst trigger to not be fired) in the "zydecode ^dst=src" command below.
		; See https://gitlab.com/YottaDB/DB/YDBTest/-/work_items/911#note_3238240567 for more details.
	set x="test"
	zyencode src=x
	set ZT=$ztrigger("ITEM","-*")
	set ZT=$ztrigger("ITEM","+^dst -commands=S -xecute=""do T13a^ydb1152""")
	zydecode ^dst=src

	set ZT=$ztrigger("ITEM","+^dst2 -commands=S -xecute=""do T13b^ydb1152""")
	zydecode ^dst2=src
	write !
	quit

T13a ;
	write "# Test sr_port/op_zydecode_arg.c:82",!
	zydecode ^dst=src
	quit

T13b ;
	write "# Test sr_port/op_zydecode_arg.c:120",!
	merge ^src=src
	zydecode dst=^src
	quit

T14 ;
	write "### Test 14: ZYDECODE works with triggers using an array (see test cases at https://gitlab.com/YottaDB/DB/YDB/-/merge_requests/1767#note_2956960973)",!
	set $etrap="set $ecode="""" do incrtrap^incrtrap"	; Needed to transfer control to next M line after error (instead of stopping execution)
	set X(0)="test"
	zyencode SRC=X
	set ZT=$ztrigger("ITEM","-*")
	set ZT=$ztrigger("ITEM","+^DST(*) -commands=S -xecute=""do T14a^ydb1152""")
	zydecode ^DST=SRC

	set ZT=$ztrigger("ITEM","+^DST2(*) -commands=S -xecute=""do T14b^ydb1152""")
	zydecode ^DST2=SRC
	write !
	quit

T14a ;
	write "# Test sr_port/op_zydecode_arg.c:82",!
	zydecode ^DST=SRC
	quit

T14b ;
	write "# Test sr_port/op_zydecode_arg.c:120",!
	merge ^SRC=SRC
	zydecode DST=^SRC
	quit

T15 ;
	write "### Test 15: ZYDECODE and ZYENCODE work with JSON arrays with more than 31 elements without issue",!
	write "## Test 15a: Decoding a JSON array with more than 31 elements works without issue",!
	set $etrap="set $ecode="""" do incrtrap^incrtrap"	; Needed to transfer control to next M line after error (instead of stopping execution)
	write "# Run [kill f]",!
	kill f
	write "# Run [set f=2,f(1)=""{""""array"""": [1, 2, 3, 4, 5, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1], """"key"""": """"value"""", """"null"""": """,!
	set f=2,f(1)="{""array"": [1, 2, 3, 4, 5, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1], ""key"": ""value"", ""null"": "
	write "# Run [set f(2)=""null, """"string"""": """"null""""}""]",!
	set f(2)="null, ""string"": ""null""}"
	write "# Run [zydecode g=f]",!
	write "# Expect no error messsages to occur",!
	zydecode g=f
	write "## Test 15b: Encoding the M array created by 2i correctly creates a JSON array without issue",!
	write "# Run [kill f]",!
	kill f
	write "# Run [zyencode f=g(""array"")]",!
	write "# Expect no error messages to occur, and a proper JSON array to be encoded",!
	zyencode f=g("array")
	write f(1),!
	write !

	quit

T16 ;
	write "### Test 16: ZYENCODE encodes into JSON arrays when all the conditions are met, otherwise it encodes into JSON objects",!
	write "## Test 16a: Encoding an M array that does not match the condition for a JSON array, it starts with a subscript other than 0",!
	set $etrap="set $ecode="""" do incrtrap^incrtrap"	; Needed to transfer control to next M line after error (instead of stopping execution)
	kill marray
	write "# Run [set marray(0)=""zero"",marray(1)=""one"",marray(2)=""two"",marray(3)=""three"",marray(4)=""four"",marray(5)=""five"",marray(6)=""six""]",!
	set marray(0)="zero",marray(1)="one",marray(2)="two",marray(3)="three",marray(4)="four",marray(5)="five",marray(6)="six"
	write "# Run [set marray(7)=""seven"",marray(8)=""eight"",marray(9)=""nine"",marray(10)=""ten"",marray(11)=""eleven"",marray(12)=""twelve""]",!
	set marray(7)="seven",marray(8)="eight",marray(9)="nine",marray(10)="ten",marray(11)="eleven",marray(12)="twelve"
	write "# Run [set marray(-1)=""negative one""]",!
	set marray(-1)="negative one"
	write "# Run [zyencode json=marray]",!
	zyencode json=marray
	write json(1),!
	write "# Run [kill marray(-1)]",!
	kill marray(-1)
	write "## Test 16b: Encoding an M array that does not match the condition for a JSON array, it doesn't strictly increment by an integer for each element",!
	write "# Run [kill marray(5)]",!
	kill marray(5)
	write "# Run [zyencode json=marray]",!
	zyencode json=marray
	write json(1),!
	write "# Run [set marray(5)=""five""]",!
	set marray(5)="five"
	write "## Test 16c: Encoding an M array that does not match the condition for a JSON array, it has a subscript at the same level which is not an integer",!
	write "# Run [set marray(""key"")=""value""]",!
	set marray("key")="value"
	write "# Run [zyencode json=marray]",!
	zyencode json=marray
	write json(1),!
	write "# Run [kill marray(""key"")]",!
	kill marray("key")
	write "## Test 16d: Encoding an M array that does not match the condition for a JSON array, its parent node contains data",!
	write "# Run [set marray=""numbers""]",!
	set marray="numbers"
	write "# Run [zyencode json=marray]",!
	zyencode json=marray
	write json(1),!
	write !

	quit

T17 ;
	write "### Test 17: Canonical numbers that are prefixed with NUL, are properly encoded as JSON strings, and survive a round trip",!
	write "## Test 17a: Create an M array with canonical numbers that are prefixed with $C(0) and then encode it to JSON",!
	set $etrap="set $ecode="""" do incrtrap^incrtrap"	; Needed to transfer control to next M line after error (instead of stopping execution)
	write "# Run [kill g,f]",!
	kill g,f
	write "# Run [set f(""integerString"")=$C(0)_""1701""]",!
	set f("integerString")=$C(0)_"1701"
	write "# Run [set f(""realString"")=$C(0)_""17.01""]",!
	set f("realString")=$C(0)_"17.01"
	write "# Run [zyencode g=f]",!
	write "# Expect no error messsages to occur",!
	zyencode g=f
	write "## Test 17b: Decode JSON created by 17a and confirm the round-trip of the original M array and the encoded JSON is correct",!
	write "# Run [kill f]",!
	kill f
	write "# Run [zydecode f=g]",!
	write "# Expect no error messages to occur, and a proper JSON array to be encoded, and a correct round-trip of the M array",!
	zydecode f=g
	write "# Run [zwrite f,g]",!
	zwrite f,g
	write !

	quit

T18 ;
	write "### Test 18: Miscellaneous tests to increase code coverage",!
	write "## Test 18a: Decoding a JSON value that is not an object or an array should return an error",!
	set $etrap="set $ecode="""" do incrtrap^incrtrap"	; Needed to transfer control to next M line after error (instead of stopping execution)
	write "# Run [kill m,j]",!
	kill m,j
	write "# Run [set j=1,j(1)=""null""]",!
	set j=1,j(1)="null"
	write "# Expect JANSSONINVALIDJSON error messsage to occur",!
	write "# Run [zydecode m=j]",!
	zydecode m=j
	write "## Test 18b: Encoding an M subtree in to an M local variable with 31 subscripts, thus resulting in 32 subscripts, should return a MAXNRSUBSCRIPTS error",!
	write "# Run [kill m,j,^m,^j]",!
	kill m,j,^m,^j
	write "# Run [set m(1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1)=31]",!
	set m(1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1)=31
	write "# Expect MAXNRSUBSCRIPTS error messsage to occur",!
	write "# Run [zyencode j(1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1)=m]",!
	zyencode j(1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1)=m
	write "# Run [kill j]",!
	kill j
	write "# Run [set ^m(1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1)=31]",!
	set ^m(1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1)=31
	write "# Expect MAXNRSUBSCRIPTS error messsage to occur",!
	write "# Run [zyencode j(1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1)=^m]",!
	zyencode j(1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1)=^m
	write "## Test 18c: Encoding an M subtree in to an M global variable with 31 subscripts, thus resulting in 32 subscripts, should return a MAXNRSUBSCRIPTS error",!
	write "# Run [kill ^j]",!
	kill ^j
	write "# Expect MAXNRSUBSCRIPTS error messsage to occur",!
	write "# Run [zyencode ^j(1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1)=m]",!
	zyencode ^j(1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1)=m
	write "# Run [kill ^j]",!
	kill ^j
	write "# Run [set ^m(1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1)=31]",!
	set ^m(1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1)=31
	write "# Expect MAXNRSUBSCRIPTS error messsage to occur",!
	write "# Run [zyencode ^j(1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1)=^m]",!
	zyencode ^j(1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1,2,3,4,5,6,7,8,9,0,1)=^m
	write "## Test 18d: Encoding an M subtree in to an M local variable with encoded nested JSON objects in a JSON array should work without error",!
	write "# Run [kill j,m]",!
	kill j,m
	write "# Run [set m(0)=""one"",m(0,0,0,0)=""""]",!
	set m(0)="one",m(0,0,0,0)=""
	write "# Expect no error",!
	write "# Run [zyencode j=m]",!
	zyencode j=m
	write "# Run [zwrite j]",!
	zwrite j
	write "## Test 18e: Encoding M strings of digits that break canonical form as JSON strings, and canonical numbers of 18 digits as JSON numbers",!
	write "# Run [kill j,m]",!
	kill j,m
	write "# Run [set m(0)=-123456789012345678,m(1)=""-"",m(2)=""01"",m(3)=""-01"",m(4)=-1.234567890123456789,m(5)=""-."",m(6)=""01.5""]",!
	write "# Run [set m(7)=""-01.5"",m(8)=""1.2.3"",m(9)=""1.0""]",!
	set m(0)=-123456789012345678,m(1)="-",m(2)="01",m(3)="-01",m(4)=-1.234567890123456789,m(5)="-.",m(6)="01.5"
	set m(7)="-01.5",m(8)="1.2.3",m(9)="1.0"
	write "# Expect no error, m(0) to be encoded exactly, and m(4), which M stores as -1.23456789012345678, to be encoded as the nearest double",!
	write "# Run [zyencode j=m]",!
	zyencode j=m
	write "# Run [zwrite j]",!
	zwrite j
	write "## Test 18f: Encoding an M subtree in to an M local variable with disparate nodes without error",!
	write "# Run [kill j,m]",!
	kill j,m
	write "# Run [set m(0,1,2,3,4,5)=1,m(""a"",""b"")=2]",!
	set m(0,1,2,3,4,5)=1,m("a","b")=2
	write "# Expect no error",!
	write "# Run [zyencode j=m]",!
	zyencode j=m
	write "# Run [zwrite j]",!
	zwrite j
	write "## Test 18g: Encoding an M subtree with invalid UTF-8 bytes while creating a JSON array should return a JANSSONENCODEERROR error",!
	write "# Run [kill j,m]",!
	kill j,m
	write "# Run [set m(0)=1,m(1)=$ZCH(136)]",!
	set m(0)=1,m(1)=$ZCH(136)
	write "# Expect '%YDB-W-ZYENCODEINCOMPL' to be emitted with $ZSTATUS=%YDB-E-JANSSONENCODEERROR",!
	write "# Run [zyencode j=m]",!
	zyencode j=m
	write !

	quit

T19a ;
	write "set maxlen=2**20",!
	write "set maxstr=$$^%RANDSTR(maxlen)",!
	for i=1:1:31 do
	. set xstr="set x(" for j=1:1:i-1 set xstr=xstr_"maxstr,"
	. set xstr=xstr_"maxstr)=maxstr"
	. write xstr,!
	write "zyencode y=x zydecode z=y"

	quit

T19b ;
	write "set x($justify(1,2**20))=1",!
	write "zyencode y=x",!
	write "zydecode ^z=y",!

	quit

T20a ;
	write "# ("_$zhorolog_") Start test routine",!
	write "# ("_$zhorolog_") Choose random subscript and value lengths:",!
	set maxsubslen=32,maxvallen=256
	set subslen=$random(maxsubslen)+1
	set vallen=$random(maxvallen)+1
	set ^ready=0
	set break=$RANDOM(3)
	zwrite subslen,vallen

	set subs=$$^%RANDSTR(subslen)
	set val=$$^%RANDSTR(vallen)

	kill ^x,^y,^z
	set maxi=100000
	set ^T20=$job
	write "# ("_$zhorolog_") Set "_maxi_" nodes to the random value",!
	for i=1:1:maxi set ^x(subs,i)=val

	write "# ("_$zhorolog_") Run ZYENCODE to encode the tree",!
	set:break=0 ^ready=1
	zyencode ^y=^x
	write "# ("_$zhorolog_") Run ZYDECODE to decode the newly encoded tree",!
	set:break=1 ^ready=1
	zydecode ^z=^y

	write "# ("_$zhorolog_") ZKILL each node in the decoded tree",!
	set:break=2 ^ready=1
	for i=1:1:maxi zkill:^z(subs,i)=val ^z(subs,i)
	write "# ("_$zhorolog_") Confirm all decoded nodes killed",!
	if $data(^z) write "TEST-E-FAIL",!  zshow "s"  zwrite ^z  halt

	quit

T20b ;
	write "# ("_$zhorolog_") Wait for test routine to signal ready for termination",!
	for i=1:1  quit:$get(^ready,0)  hang 0.001
	write "# ("_$zhorolog_") Issue MUPIP INTRPT to test routine",!
	zsystem "$ydb_dist/mupip intrpt "_^T20

	quit

T21 ;
	set maxsubslen=32,maxvallen=256
	set subslen=maxsubslen
	set vallen=maxvallen
	zwrite subslen,vallen
	write "# Randomly generate a subscript and value",!
	write "# Run [set subs=$$^%RANDSTR(subslen)]",!
	set subs=$$^%RANDSTR(subslen)
	write "# Run [set val=$$^%RANDSTR(vallen)]",!
	set val=$$^%RANDSTR(vallen)

	kill ^x,^y
	set maxi=10000
	write "# Set "_maxi_" nodes containing the random subscript to the random value",!
	for i=1:1:maxi s ^x(subs,i)=val
	write "# Run ZYENCODE to encode the tree",!
	zyencode ^y=^x
	write "# Run ZYDECODE to decode the newly encoded tree",!
	zydecode ^z=^y
	write "# ZKILL each node in the decoded tree",!
	for i=1:1:maxi zkill:^z(subs,i)=val ^z(subs,i)
	write "# Confirm all decoded nodes killed",!
	if $data(^z) write "TEST-E-FAIL",!  zshow "s"  halt

	quit

T22 ;
	write "set x($j(1,256))=1",!
	write "zyencode ^y=x",!
	write "zyencode @""y""=^x",!

	quit

T23a ;
	set ^stop=0,^njobs=32
	set tnum="T23"
	set totaljobs=^njobs*2

	write "# Set nodes for encoding",!
	kill ^x
	; Loop for a max of 15 seconds OR 10000 iterations whichever comes first.
	set start=$horolog
	for i=1:1:10000  quit:$$^difftime($horolog,start)>15  set ^x(i)=$j(i,20)

	write "# Start "_^njobs_" child jobs to test ZYDECODEINCMPL error scenario",!
	for i=1:1:^njobs do
	. set jobstr="job "_tnum_"b^ydb1152:(output="""_tnum_".mjo"_i_""":error="""_tnum_".mje"_i_""")"
	. xecute jobstr
	. set ^job(i)=$zjob,^jobindex($zjob)=i

	write "# Start "_^njobs_" child jobs to test ZYENCODEINCMPL error scenario",!
	for i=1:1:^njobs do
	. set jobnum=i+^njobs
	. set jobstr="job "_tnum_"c^ydb1152:(output="""_tnum_".mjo"_jobnum_""":error="""_tnum_".mje"_jobnum_""")"
	. xecute jobstr
	. set ^job(jobnum)=$zjob,^jobindex($zjob)=jobnum

	write "# Wait for all child processes to die from ZYENCODEINCOMPL and ZYDECODEINCOMPL error scenarios, i.e. "_totaljobs_" processes",!
	for i=1:1:totaljobs  do
	. set pid=^job(i)
	. for  quit:'$zgetjpi(pid,"ISPROCALIVE")  hang 0.1
	write "# All child processes terminated",!

	quit

T23b ;
	; Test for ZYDECODEINCOMPL
	set $etrap="zwrite $zstatus  trollback:$tlevel  halt"
	; Loop for a max of 15 seconds OR 10000 iterations whichever comes first.
	set start=$horolog
	for i=1:1:10000 do  quit:$$^difftime($horolog,start)>15
	. tstart ():serial
	. zyencode ^y($j)=^x
	. zydecode ^z($j)=^y($j)
	. tcommit

	quit

T23c ;
	; Test for ZYENCODEINCOMPL
	set $etrap="zwrite $zstatus  trollback:$tlevel  halt"
	; Loop for a max of 15 seconds OR 10000 iterations whichever comes first.
	set start=$horolog
	for i=1:1:10000 do  quit:$$^difftime($horolog,start)>15
	. tstart ():serial
	. zyencode ^w($j)=^x
	. tcommit

	quit

T24 ;
	write "### Test 24: ZYDECODE null subscript behavior",!
	kill x,y,z
	write "# Set various nodes using null subscripts",!
	set x("","","a")=1
	set x("","a","")=2
	set x("a","","")=3
	set x("a","","b")=4
	set x("a","b","")=5
	set x("","a","c")=6

	write "# Run [zwrite x]",!
	zwrite x

	write "# Run [zyencode y=x]",!
	zyencode y=x
	write "# Run [zwrite y]",!
	zwrite y

	write "# Run [zydecode z=y]",!
	zydecode z=y
	write "# Run [zwrite z]. Expect all six values, each one whose last subscript is null at the node above it, as ZYENCODE writes both a node's value and a null subscript as the key """"",!
	zwrite z

	quit

T25 ;
	write "### Test 25: ZYDECODE and ZYENCODE convert numbers between M and JSON without losing precision or changing their type",!
	set $etrap="set $ecode="""" do incrtrap^incrtrap"	; Needed to transfer control to next M line after error (instead of stopping execution)
	write "## Test 25a: JSON integers that fit in 64 bits and reals in their shortest form come back as the same JSON numbers",!
	write "# Expect integers of more than 18 digits to be stored after a NUL prefix, and 1.5e20 to be stored as an M number",!
	do roundTrip^ydb1152("[42.689803664099244, 1234567890123456789, 12345678901234567, 9223372036854775807, -1234567890123456789, 1.5e20, 0.1]")
	write "# Expect the 18-digit integers, the most M numbers hold, to be stored as M numbers, and the smallest 64-bit integer after a NUL prefix",!
	do roundTrip^ydb1152("[123456789012345678, -123456789012345678, -9223372036854775808]")
	write "## Test 25b: JSON numbers outside the range of M, and -0.0, are stored after a NUL prefix, and come back as the same JSON numbers",!
	write "# Expect 1e46 and 1e-43, the largest and smallest powers of 10 in the range of M, to be stored as M numbers, and the others after a NUL prefix",!
	do roundTrip^ydb1152("[1e47, -1.5e50, 1e-44, -2.5e-300, 1.7976931348623157e308, 5e-324, -0.0, 1e46, 1e-43]")
	write "## Test 25c: A JSON real with an integer value that fits in a 64-bit integer comes back as a JSON integer, and the JSON integer -0 as 0",!
	do roundTrip^ydb1152("[1.0, 1e3, 2.5e2, -0]")
	write "## Test 25d: M numbers are encoded as JSON numbers, integers of up to 18 digits exactly",!
	write "# Run [kill x,^x,o]",!
	kill x,^x,o
	write "# Run [set x(0)=42.689803664099244,x(1)=123456789012345678,x(2)=-123456789012345678,x(3)=1E20,x(4)=.1,x(5)=1E46,x(6)=1E-43]",!
	set x(0)=42.689803664099244,x(1)=123456789012345678,x(2)=-123456789012345678,x(3)=1E20,x(4)=.1,x(5)=1E46,x(6)=1E-43
	write "# Run [zyencode o=x]",!
	zyencode o=x
	write "# Run [zwrite o]",!
	zwrite o
	write "# Run [merge ^x=x]",!
	merge ^x=x
	write "# Run [kill o zyencode o=^x]",!
	kill o
	zyencode o=^x
	write "# Run [zwrite o]",!
	zwrite o
	write "## Test 25e: ZYENCODE encodes a NUL-prefixed number as a JSON number only in the exact form ZYDECODE stores it, and any other form as a JSON string",!
	write "# Run [kill x,^x,o]",!
	kill x,^x,o
	write "# Run [set x(0)=$C(0)_""1.5E+50"",x(1)=$C(0)_""1.50E+50"",x(2)=$C(0)_""1E+050"",x(3)=$C(0)_""5E+10"",x(4)=$C(0)_""-0.0"",x(5)=$C(0)_""-0.00""]",!
	set x(0)=$C(0)_"1.5E+50",x(1)=$C(0)_"1.50E+50",x(2)=$C(0)_"1E+050",x(3)=$C(0)_"5E+10",x(4)=$C(0)_"-0.0",x(5)=$C(0)_"-0.00"
	write "# Run [set x(6)=$C(0)_""1234567890123456789"",x(7)=$C(0)_""123456789012345678"",x(8)=$C(0)_""12345678901234567890"",x(9)=$C(0)_""-0"",x(10)=$C(0)_""1E+20""]",!
	set x(6)=$C(0)_"1234567890123456789",x(7)=$C(0)_"123456789012345678",x(8)=$C(0)_"12345678901234567890",x(9)=$C(0)_"-0",x(10)=$C(0)_"1E+20"
	write "# Expect x(0), x(4), and x(6) to be encoded as JSON numbers, x(7), which is how ZYDECODE stores the JSON string ""123456789012345678"", as that string,",!
	write "# and the others, which are not in a form ZYDECODE stores, such as x(10), whose exponent is in the range of M, as JSON strings that keep their NUL prefix",!
	write "# Run [zyencode o=x]",!
	zyencode o=x
	write "# Run [zwrite o]",!
	zwrite o
	write "# Run [merge ^x=x]",!
	merge ^x=x
	write "# Run [kill o zyencode o=^x]",!
	kill o
	zyencode o=^x
	write "# Run [zwrite o]",!
	zwrite o
	write "## Test 25f: ZYDECODE stores a JSON string after a NUL prefix exactly when M takes it as a canonical number",!
	write "# Expect ""-0"" and ""0.5"", which are not canonical, and ""1234567890123456789"", which has more digits than M numbers hold, to be stored without a NUL prefix, and the others after one",!
	do roundTrip^ydb1152("[""-0"", "".12345678901234567"", ""-.12345678901234567"", ""123456789012345678"", ""1234567890123456789"", ""0.5""]")
	write "## Test 25g: ZYENCODE encodes ""-0"", ""-0.5"", and ""+1"", which are not canonical numbers, as JSON strings, and doesn't take the subscript ""-0"" as the array index 0",!
	write "# Run [kill x,^x,o]",!
	kill x,^x,o
	write "# Run [set x(0)=""-0"",x(1)=""-0.5"",x(2)="".5"",x(3)=""+1""]",!
	set x(0)="-0",x(1)="-0.5",x(2)=".5",x(3)="+1"
	write "# Expect only x(2) to be encoded as a JSON number",!
	write "# Run [zyencode o=x]",!
	zyencode o=x
	write "# Run [zwrite o]",!
	zwrite o
	write "# Run [merge ^x=x]",!
	merge ^x=x
	write "# Run [kill o zyencode o=^x]",!
	kill o
	zyencode o=^x
	write "# Run [zwrite o]",!
	zwrite o
	write "# Run [kill x,^x,o]",!
	kill x,^x,o
	write "# Run [set x(""-0"")=1]",!
	set x("-0")=1
	write "# Expect a JSON object with the key ""-0"", not a JSON array",!
	write "# Run [zyencode o=x]",!
	zyencode o=x
	write "# Run [zwrite o]",!
	zwrite o
	write "# Run [merge ^x=x]",!
	merge ^x=x
	write "# Run [kill o zyencode o=^x]",!
	kill o
	zyencode o=^x
	write "# Run [zwrite o]",!
	zwrite o
	write "## Test 25h: A real that needs 17 digits makes ZYENCODE write each real with the fewest digits it needs, which leaves JSON strings as they are",!
	write "# Expect the string, with 0.10 after an escaped quote, to come back unchanged, and 1.5e-7 to come back with no leading zero in its exponent",!
	do roundTrip^ydb1152("[""x\""0.10"", 1.7976931348623157e308, 1.5e-7]")

	quit

T26 ;
	write "### Test 26: ZYDECODE and ZYENCODE keep empty JSON objects and arrays, and objects whose keys are 0 through n - 1",!
	set $etrap="set $ecode="""" do incrtrap^incrtrap"	; Needed to transfer control to next M line after error (instead of stopping execution)
	write "## Test 26a: An empty JSON object or array at the top is stored as $C(0)_""{}"" or $C(0)_""[]"", and comes back",!
	do roundTrip^ydb1152("{}")
	do roundTrip^ydb1152("[]")
	write "## Test 26b: Empty JSON objects and arrays inside objects and arrays come back",!
	do roundTrip^ydb1152("{""a"": {}, ""b"": [], ""c"": [[]], ""d"": [{}]}")
	do roundTrip^ydb1152("[[[]], {}, [{}], []]")
	write "## Test 26c: A JSON object whose keys are 0 through n - 1 is stored with $C(0)_""{}"" at its node, so it doesn't come back as an array",!
	do roundTrip^ydb1152("{""0"": ""x"", ""1"": ""y""}")
	do roundTrip^ydb1152("[{""0"": ""a""}, {""0"": {""0"": {}}}]")
	write "# Expect an object whose keys are not 0 through n - 1 to need no $C(0)_""{}""",!
	do roundTrip^ydb1152("{""0"": ""a"", ""2"": ""b""}")
	write "## Test 26d: An empty JSON object or array under the key """" is stored under a null subscript, so it comes back, also next to keys 0 through n - 1 and as the only key",!
	do roundTrip^ydb1152("{"""": {}, ""a"": 1}")
	do roundTrip^ydb1152("{"""": [], ""0"": 1}")
	do roundTrip^ydb1152("{"""": {}, ""0"": 1}")
	do roundTrip^ydb1152("{"""": {}}")
	do roundTrip^ydb1152("{""a"": {"""": []}}")
	write "# Expect LVNULLSUBS where null subscripts aren't allowed in local variables, and nothing stored, as the key """" comes first",!
	do noNullSubs^ydb1152("{"""": {}, ""a"": 1}")
	write "## Test 26e: ZYENCODE encodes $C(0)_""{}"" and $C(0)_""[]"" that an M program sets as {} and [], and at a node with nodes under it encodes neither as the key """"",!
	write "# Run [kill x,^x,o]",!
	kill x,^x,o
	write "# Run [set x=$C(0)_""[]"",x(1)=2]",!
	set x=$C(0)_"[]",x(1)=2
	write "# Expect an object with no key """", as the subscript under x is not 0 through n - 1",!
	write "# Run [zyencode o=x]",!
	zyencode o=x
	write "# Run [zwrite o]",!
	zwrite o
	write "# Run [merge ^x=x]",!
	merge ^x=x
	write "# Run [kill o zyencode o=^x]",!
	kill o
	zyencode o=^x
	write "# Run [zwrite o]",!
	zwrite o
	write "# Run [kill x,^x,o]",!
	kill x,^x,o
	write "# Run [set x=$C(0)_""[]"",x(0)=2,x(1)=3]",!
	set x=$C(0)_"[]",x(0)=2,x(1)=3
	write "# Expect an array, as the subscripts under x are 0 through n - 1",!
	write "# Run [zyencode o=x]",!
	zyencode o=x
	write "# Run [zwrite o]",!
	zwrite o
	write "# Run [merge ^x=x]",!
	merge ^x=x
	write "# Run [kill o zyencode o=^x]",!
	kill o
	zyencode o=^x
	write "# Run [zwrite o]",!
	zwrite o
	write "# Run [kill x,^x,o]",!
	kill x,^x,o
	write "# Run [set x=$C(0)_""{}"",x(5)=1]",!
	set x=$C(0)_"{}",x(5)=1
	write "# Expect an object with no key """"",!
	write "# Run [zyencode o=x]",!
	zyencode o=x
	write "# Run [zwrite o]",!
	zwrite o
	write "# Run [merge ^x=x]",!
	merge ^x=x
	write "# Run [kill o zyencode o=^x]",!
	kill o
	zyencode o=^x
	write "# Run [zwrite o]",!
	zwrite o
	write "# Run [kill x,^x,o]",!
	kill x,^x,o
	write "# Run [set x(0)=$C(0)_""{}"",x(1)=$C(0)_""[]""]",!
	set x(0)=$C(0)_"{}",x(1)=$C(0)_"[]"
	write "# Expect a JSON array of an empty object and an empty array",!
	write "# Run [zyencode o=x]",!
	zyencode o=x
	write "# Run [zwrite o]",!
	zwrite o
	write "# Run [merge ^x=x]",!
	merge ^x=x
	write "# Run [kill o zyencode o=^x]",!
	kill o
	zyencode o=^x
	write "# Run [zwrite o]",!
	zwrite o
	write "# Run [kill x,^x,o]",!
	kill x,^x,o
	write "# Run [set x=""{}"",x(1)=""[]""]",!
	set x="{}",x(1)="[]"
	write "# Expect the strings ""{}"" and ""[]"", which have no NUL prefix",!
	write "# Run [zyencode o=x]",!
	zyencode o=x
	write "# Run [zwrite o]",!
	zwrite o
	write "# Run [merge ^x=x]",!
	merge ^x=x
	write "# Run [kill o zyencode o=^x]",!
	kill o
	zyencode o=^x
	write "# Run [zwrite o]",!
	zwrite o
	write "## Test 26f: A non-empty JSON object or array under the key """" is stored under a null subscript, so it comes back",!
	do roundTrip^ydb1152("{""a"": 1, """": {""a"": 2}}")
	do roundTrip^ydb1152("{"""": [1, 2]}")
	do roundTrip^ydb1152("[{""x"": {"""": {""0"": ""y""}}}]")
	write "# Expect LVNULLSUBS where null subscripts aren't allowed in local variables, and nothing stored, as the key """" comes first",!
	do noNullSubs^ydb1152("{"""": {""a"": 2}, ""a"": 1}")
	write "# Expect MAXNRSUBSCRIPTS, and nothing stored, for a non-empty object under the key """" under 31 other keys, as its null subscript would be the 32nd",!
	new i,json
	set json="{"""": {""a"": 1}}"
	for i=1:1:31 set json="{""k"": "_json_"}"
	do decodeError^ydb1152(json)
	write "## Test 26g: After ZYDECODE, adding nodes under an empty object or array, or changing the keys of an object whose keys are 0 through n - 1, adds no key """" to what ZYENCODE writes",!
	write "# Expect $C(0)_""{}"" to keep a node an object, and a node with $C(0)_""[]"" to be an array if the subscripts under it are 0 through n - 1 and an object if not",!
	do editTrip^ydb1152("{""0"": ""a"", ""1"": ""b""}","set t(""c"")=1","set ^t(""c"")=1")
	do editTrip^ydb1152("{""0"": ""a"", ""1"": ""b""}","kill t(0)","kill ^t(0)")
	do editTrip^ydb1152("{""items"": {}}","set t(""items"",""a"")=1","set ^t(""items"",""a"")=1")
	do editTrip^ydb1152("{""items"": {}}","set t(""items"",0)=1","set ^t(""items"",0)=1")
	do editTrip^ydb1152("{""list"": []}","set t(""list"",0)=""a""","set ^t(""list"",0)=""a""")
	do editTrip^ydb1152("{""list"": []}","set t(""list"",""k"")=""a""","set ^t(""list"",""k"")=""a""")
	do editTrip^ydb1152("[{}, []]","set t(0,""a"")=1,t(1,0)=2","set ^t(0,""a"")=1,^t(1,0)=2")
	do editTrip^ydb1152("[[]]","set t(0,""k"")=1","set ^t(0,""k"")=1")
	do editTrip^ydb1152("[]","set t(0)=1,t(1)=2","set ^t(0)=1,^t(1)=2")

	quit

T27 ;
	write "### Test 27: ZYENCODE issues an error instead of losing the value of a node that has a """" subscript under it",!
	set $etrap="set $ecode="""" do incrtrap^incrtrap"	; Needed to transfer control to next M line after error (instead of stopping execution)
	write "## Test 27a: A node with a value and a """" subscript under it, which ZYENCODE would both encode as the key """", issues JANSSONENCODEERROR, which names the node, and nothing is stored",!
	do encodeError^ydb1152("set x(""a"")=1,x(""a"","""")=2")
	do encodeError^ydb1152("set x=1,x("""")=2,x(""b"")=3")
	do encodeError^ydb1152("set x(""a b"",-1.5)=1,x(""a b"",-1.5,"""",""c"")=2")
	do encodeError^ydb1152("set x(0)=1,x(0,"""")=2,x(1)=3")
	do encodeError^ydb1152("set x($C(1)_""q"")=1,x($C(1)_""q"","""")=2")
	write "## Test 27b: $C(0)_""{}"" or $C(0)_""[]"" at a node with a """" subscript under it is not a value, so ZYENCODE issues no error and encodes the """" subscript as the key """"",!
	do encodeNodes^ydb1152("set x=$C(0)_""{}"",x("""")=5")
	do encodeNodes^ydb1152("set x=$C(0)_""[]"",x("""",1)=1")
	write "## Test 27c: The error names the node by its full name when ZYENCODE encodes a subtree",!
	write "# Run [kill x,^x,o]",!
	kill x,^x,o
	write "# Run [set x(""a"",""b"")=1,x(""a"",""b"","""")=2]",!
	set x("a","b")=1,x("a","b","")=2
	write "# Run [zyencode o=x(""a"")]",!
	zyencode o=x("a")
	write "# Run [merge ^x=x]",!
	merge ^x=x
	write "# Run [zyencode o=^x(""a"")]",!
	zyencode o=^x("a")
	write "# Run [write $data(o)]",!
	write $data(o),!

	quit

initTest(testNum)
	; Randomly choose whether to use a global variable for input
	set inVar=$select($RANDOM(2):"^",1:"")_testNum_"I"
	set in=inVar
	; Randomly choose whether to use a global variable for ZYENCODE output
	set encVar=$select($RANDOM(2):"^",1:"")_testNum_"E"
	set enc=encVar
	; Randomly choose whether to use a global variable for output
	set outVar=$select($RANDOM(2):"^",1:"")_testNum_"O"
	set out=outVar
	; Randomly choose whether to use a global variable for secondary output
	set suppVar=$select($RANDOM(2):"^",1:"")_testNum_"S"
	set supp=suppVar

	; Make sure the test variables are empty
	kill @in,@enc,@out,@supp

	; Randomly assign additional subscripts to test data stored in deeply nested trees
	set inSubs="",encSubs="",outSubs="",suppSubs=""
	set numInSubs=$RANDOM(30) ; Subscript max 32 - 2 (2 subs required by populateTree)
	set numEncSubs=$RANDOM(30) ; Subscript max 32 - 2 (2 subs required by populateTree)
	set numOutSubs=$RANDOM(30) ; Subscript max 32 - 2 (2 subs required by populateTree)
	set numSuppSubs=$RANDOM(30) ; Subscript max 32 - 2 (2 subs required by populateTree)
	set maxSubs=$select((numInSubs>numOutSubs):numInSubs,1:numOutSubs)
	set maxSubs=$select((numEncSubs>maxSubs):numEncSubs,1:maxSubs)
	set maxSubs=$select((numSuppSubs>maxSubs):numSuppSubs,1:maxSubs)
	for i=1:1:maxSubs  do
	. set:i<=numInSubs inSubs=inSubs_i_","
	. set:i<=numEncSubs encSubs=encSubs_i_","
	. set:i<=numOutSubs outSubs=outSubs_i_","
	. set:i<=numSuppSubs suppSubs=suppSubs_i_","
	; Compose full node specification for input, output, encoded, and supplementary variables
	set:inSubs'="" in=in_"("_$$R^%TRIM(inSubs,",")_")"
	set:encSubs'="" enc=enc_"("_$$R^%TRIM(encSubs,",")_")"
	set:outSubs'="" out=out_"("_$$R^%TRIM(outSubs,",")_")"
	set:suppSubs'="" supp=supp_"("_$$R^%TRIM(suppSubs,",")_")"

	set ^testConfig(testNum,"in")=in
	set ^testConfig(testNum,"inVar")=inVar
	set ^testConfig(testNum,"inSubs")=inSubs
	set ^testConfig(testNum,"numInSubs")=numInSubs
	set ^testConfig(testNum,"enc")=enc
	set ^testConfig(testNum,"encVar")=encVar
	set ^testConfig(testNum,"encSubs")=encSubs
	set ^testConfig(testNum,"out")=out
	set ^testConfig(testNum,"outVar")=outVar
	set ^testConfig(testNum,"outSubs")=outSubs
	set ^testConfig(testNum,"supp")=supp
	set ^testConfig(testNum,"suppVar")=suppVar
	set ^testConfig(testNum,"suppSubs")=suppSubs

	quit

logJSONToFile(filename,out) ;
	set file=filename_".json"
	write "# Log encoded JSON to file ["_file_"]",!
	open file:(newversion:stream:nowrap:chset="M")
	use file
	for i=1:1:@out  do
	. set node=$$extendNode^ydb1152(out,i)
	. set $x=0 ; Prevent newline
	. write @node
	close file

	quit

validateEncodedOutput(testNum,dataSize,out) ;
	; Calculate the number of expected nodes based on the M max string length of 1 MiB.
	; If the data size is not a multiple of 1 MiB, then there will be an additional node
	; with the remaining data.
	set expectedNodes=(dataSize\MiB)+(dataSize#MiB'=0)
	write "# Confirm the root node reports the correct number of output nodes. Expect "_expectedNodes_":",!
	if expectedNodes=@out  do
	. write "PASS"
	else  do
	. write "FAIL"
	write " : Expected "_expectedNodes_" output node(s). Got "_@out_" output node(s).",!

	write "# Confirm the JSON output is of the correct size.  Expect "_dataSize_":",!
	set resultSize=0
	for i=1:1:expectedNodes  do
	. set node=$$extendNode^ydb1152(out,i)
	. set resultSize=resultSize+$length(@node)
	if resultSize=dataSize  do
	. write "PASS"
	else  do
	. write "FAIL"
	write " : Expected JSON output of size "_dataSize_". Got JSON output of size "_resultSize_".",!

	quit

validateDecodedOutput(testNum,out) ;
	; Store subscripted GVN values in abbreviated LVNs for readability
	set in=^testConfig(testNum,"in")
	set out=^testConfig(testNum,"out")
	set numInSubs=^testConfig(testNum,"numInSubs")

	write "# Check each node of the decoded data against the input data.",!
	write "# Expect the values to be identical.",!
	if $find(out,"(")  do
	. set outBase=$extract(out,0,$find(out,")")-2)_","
	else  do
	. set outBase=out_"("

	set fail=0
	for  set in=$query(@in) quit:in=""!fail   do
	. ; Construct the corresponding output node by adding the relevant trailing subscripts from the input node,
	. ; i.e. those added by populateTree to those randomly specified by initTest.
	. set startPosition=$find(in,($select(numInSubs>0:numInSubs_",",1:"(")))
	. if numInSubs>0  do
	. . set out=outBase_$extract(in,startPosition,$length(in))
	. else  do
	. . set out=outBase_$extract(in,startPosition,$length(in))
	. ; Compare the input and output nodes
	. if @in'=@out  do
	. . set fail=1
	. . write "FAIL: ZYDECODE output node does not match corresponding node in input tree:",!
	. . write in,"=",@in,!
	. . write out,"=",@out,!
	write:'fail "PASS: ZYDECODE output mirrors input data",!

	quit

extendNode(base,trailingSub) ;
	new node

	if $find(base,"(")  do
	. ; The output variable contains subscripts
	. set node=$extract(base,0,$find(out,")")-2)_","
	else  do
	. ; The output variable does not contain subscripts
	. set node=base_"("
	set node=node_trailingSub_")"

	quit node

populateTree(testNum,dataSize) ;
	set file="populate-"_testNum_"-"_dataSize_".out"
	open file
	use file
	write "# Set target output data size to "_dataSize,!
	set MiB=1048576
	set targetChars=dataSize
	write "# Set tree size: "
	set breadth=4
	set depth=4
	set pair=2
	set done=0,toggle=0
	for i=1:1  quit:done  do
	. set numChunks=breadth*depth
	. if (dataSize/numChunks)>MiB  do
	. . set:toggle breadth=breadth+1
	. . set:'toggle depth=depth+1
	. . set toggle='toggle
	. else  do
	. . set done=1
	write breadth_"x"_depth,!

	write "# Compute number of formatting characters expected in the output string",!
	set numQuotes=(numChunks*pair*pair)+(depth*pair)
	set numBrackets=(breadth*pair)+pair
	set numColons=(numChunks)+depth
	set numCommas=((breadth-1)*depth)+depth-1
	set numSpaces=numCommas+numColons
	set numDigits=0
	for i=1:1:breadth  do
	. set numDigits=numDigits+$length(i)
	. for j=1:1:depth  do
	. . set numDigits=numDigits+$length(j)
	set numFormatChars=(numQuotes+numBrackets+numColons+numCommas+numSpaces+numDigits)
	write "  numCommas="_numCommas,!
	write "  numQuotes="_numQuotes,!
	write "  numBrackets="_numBrackets,!
	write "  numColons="_numColons,!
	write "  numSpaces="_numSpaces,!
	write "  numDigits="_numDigits,!
	write "  numFormatChars="_numFormatChars,!

	write "# Compute the expected number of data characters, i.e. targetChars - numformatChars",!
	set numDataChars=targetChars-numFormatChars
	write "numDataChars="_numDataChars,!
	write "# Compute the number of characters remaining after dividing the total number of data characters by the number of chunks",!
	set shortfall=(numDataChars#(numChunks))
	write "shortfall="_shortfall,!
	write "# If the number of data characters is cannot be evenly divided, subtract the remainder from the total",!
	set:shortfall>0 numDataChars=numDataChars-shortfall
	write "numDataChars-shortfall="_numDataChars,!
	write "# Compute the expected total number of characters, including both formatting and data characters",!
	set expectedTotalChars=numDataChars+numFormatChars
	write "expectedTotalChars="_expectedTotalChars,!
	write "# Compute data node chunk size",!
	set chunkSize=((numDataChars)\(numChunks))
	write "chunkSize="_chunkSize,!

	write "# Populate "_testNum_" with "_numChunks_" "_chunkSize_" size chunks",!
	for i=1:1:breadth  do
	. for j=1:1:depth  do
	. . ; Add the remaining characters to the last data chunk only
	. . set node=^testConfig(testNum,"inVar")_"("_^testConfig(testNum,"inSubs")_i_","_j_")"
	. . write "# Populating node: "_node,!
	. . set @node=$$^%RANDSTR(chunkSize+$select((i=breadth)&(j=depth):shortfall,1:0),"32:1:126","AN")
	close file

	set file="node-"_testNum_"-"_dataSize_".out"
	open file:(newversion:stream:nowrap:chset="M")
	use file
	set $x=0 ; Prevent newline
	zwrite @^testConfig(testNum,"inVar") ; Log the node to a file
	close file

	quit

runZyencodeTest(testNum,dataSize)
	set $etrap="use $p write !,""$ZSTATUS=""_$ZSTATUS,! halt"
	; Initialize test variables
	do initTest^ydb1152(testNum)
	; Store subscripted GVN values in abbreviated LVNs for readability
	set in=^testConfig(testNum,"in")
	set out=^testConfig(testNum,"out")
	set inVar=^testConfig(testNum,"inVar")

	write "# Run the [populateTree] label to generate a tree with "_dataSize_" bytes of data in the ["""_inVar_"""] variable",!
	do populateTree^ydb1152(testNum,dataSize)

	write "# Set a GVN to update $REFERENCE and store the last GVN referenced by ZYENCODE.",!
	set ^last="^last"
	set:$find(in,"^") ^last=in
	set:$find(out,"^") ^last=out
	write "# Run [zyencode "_out_"="_in_"] to encode the generated tree into JSON format in the "_inVar_" variable",!
	zyencode @out=@in
	write "# Store the value of $REFERENCE",!
	set ref=$REFERENCE
	write "# Confirm $REFERENCE (the naked indicator) is correctly set to the "_^last_" variable:",!
	if ref=^last  do
	. write "PASS: "
	else  do
	. write "FAIL: "
	write "$REFERENCE="_ref,!

	do logJSONToFile^ydb1152(testNum,out)
	do validateEncodedOutput^ydb1152(testNum,dataSize,out)

	quit

runZydecodeTest(testNum,dataSize)
	; Initialize test variables
	do initTest^ydb1152(testNum)
	; Store subscripted GVN values in abbreviated LVNs for readability
	set in=^testConfig(testNum,"in")
	set enc=^testConfig(testNum,"enc")
	set out=^testConfig(testNum,"out")

	write "# Run the [populateTree] label to generate a tree with "_dataSize_" bytes of data in the ["""_testNum_"""] variable",!
	do populateTree(testNum,dataSize)

	write "# Run [zyencode "_enc_"="_in_"] to encode the generated tree into JSON format in the "_enc_" variable",!
	zyencode @enc=@in
	; Set a GVN to update $REFERENCE and store the last GVN referenced by ZYENCODE.
	set ^last="^last"
	set:$find(enc,"^") ^last=enc
	set:$find(out,"^") ^last=out
	write "# Run ZYDECODE to decode encoded input data",!
	write "# Run [zydecode "_out_"="_enc_"] to decode the encoded tree from JSON format into the "_out_" variable",!
	zydecode @out=@enc
	set ref=$REFERENCE
	write "# Confirm $REFERENCE (the naked indicator) is correctly set to the "_^last_" variable:",!
	if ref=^last  do
	. write "PASS: "
	else  do
	. write "FAIL: "
	write "$REFERENCE="_ref,!

	do validateDecodedOutput^ydb1152(testNum)

	quit

; Generate a random number that is greater than or equal to 200, to prevent
; erroneous test failures when generating input data, since data sizes less than
; 200 are not supported by the populateTree label.
minRand(x) ;
	quit $RANDOM(x-200)+200

roundTrip(json) ; ZYDECODE a JSON string into a local and a global variable and ZYENCODE each back to JSON.
	new j,o,t
	write "# Run [kill ^t]",!
	kill ^t
	write "# Run [set j=1,j(1)="_$zwrite(json)_"]",!
	set j=1,j(1)=json
	write "# Run [zydecode t=j]",!
	zydecode t=j
	write "# Run [zwrite t]",!
	zwrite t
	write "# Run [zyencode o=t]",!
	zyencode o=t
	write "# Run [zwrite o]",!
	zwrite o
	write "# Run [zydecode ^t=j]",!
	zydecode ^t=j
	write "# Run [zwrite ^t]",!
	zwrite ^t
	write "# Run [kill o zyencode o=^t]",!
	kill o
	zyencode o=^t
	write "# Run [zwrite o]",!
	zwrite o

	quit

decodeError(json) ; ZYDECODE a JSON string that ZYDECODE rejects into a local and a global variable and show that nothing was stored.
	new j,t
	write "# Run [kill ^t]",!
	kill ^t
	write "# Run [set j=1,j(1)="_$zwrite(json)_"]",!
	set j=1,j(1)=json
	write "# Run [zydecode t=j]",!
	zydecode t=j
	write "# Run [write $data(t)]",!
	write $data(t),!
	write "# Run [zydecode ^t=j]",!
	zydecode ^t=j
	write "# Run [write $data(^t)]",!
	write $data(^t),!

	quit

noNullSubs(json) ; ZYDECODE a JSON string into a local variable while null subscripts aren't allowed in local variables.
	new j,t
	write "# Run [view ""NOLVNULLSUBS""]",!
	view "NOLVNULLSUBS"
	write "# Run [set j=1,j(1)="_$zwrite(json)_"]",!
	set j=1,j(1)=json
	write "# Run [zydecode t=j]",!
	zydecode t=j
	write "# Run [view ""LVNULLSUBS""]",!
	view "LVNULLSUBS"
	write "# Run [write $data(t)]",!
	write $data(t),!

	quit

editTrip(json,ledit,gedit) ; ZYDECODE a JSON string into a local and a global variable, change each with the M code in ledit or gedit, and ZYENCODE each back to JSON.
	new j,o,t
	write "# Run [kill ^t]",!
	kill ^t
	write "# Run [set j=1,j(1)="_$zwrite(json)_"]",!
	set j=1,j(1)=json
	write "# Run [zydecode t=j]",!
	zydecode t=j
	write "# Run ["_ledit_"]",!
	xecute ledit
	write "# Run [zwrite t]",!
	zwrite t
	write "# Run [zyencode o=t]",!
	zyencode o=t
	write "# Run [zwrite o]",!
	zwrite o
	write "# Run [zydecode ^t=j]",!
	zydecode ^t=j
	write "# Run ["_gedit_"]",!
	xecute gedit
	write "# Run [zwrite ^t]",!
	zwrite ^t
	write "# Run [kill o zyencode o=^t]",!
	kill o
	zyencode o=^t
	write "# Run [zwrite o]",!
	zwrite o

	quit

encodeError(set) ; Set nodes in the local variable x with the M code in set and show that ZYENCODE of x and of ^x after MERGE issues an error and stores nothing.
	new o,x
	write "# Run [kill ^x]",!
	kill ^x
	write "# Run ["_set_"]",!
	xecute set
	write "# Run [zyencode o=x]",!
	zyencode o=x
	write "# Run [write $data(o)]",!
	write $data(o),!
	write "# Run [merge ^x=x]",!
	merge ^x=x
	write "# Run [zyencode o=^x]",!
	zyencode o=^x
	write "# Run [write $data(o)]",!
	write $data(o),!

	quit

encodeNodes(set) ; Set nodes in the local variable x with the M code in set and ZYENCODE x, and ^x after MERGE.
	new o,x
	write "# Run [kill ^x]",!
	kill ^x
	write "# Run ["_set_"]",!
	xecute set
	write "# Run [zyencode o=x]",!
	zyencode o=x
	write "# Run [zwrite o]",!
	zwrite o
	write "# Run [merge ^x=x]",!
	merge ^x=x
	write "# Run [kill o zyencode o=^x]",!
	kill o
	zyencode o=^x
	write "# Run [zwrite o]",!
	zwrite o

	quit
