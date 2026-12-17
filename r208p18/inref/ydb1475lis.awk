#################################################################
#								#
# Copyright (c) 2026 YottaDB LLC and/or its subsidiaries.	#
# All rights reserved.						#
#								#
#	This source code contains the intellectual property	#
#	of its copyright holder(s), and is made available	#
#	under a license.  If you do not know the terms of	#
#	the license, please stop and do not read further.	#
#								#
# Called by r208/u_inref/naked_wrong_node-ydb1475.csh as "awk -v c=<case> -f ydb1475lis.awk ydb1475.lis".
# Writes the number of OC_GVNAMENAKED opcodes in the lines of label <case> of the "mumps -machine" listing of ydb1475.m.
# A source line of the listing starts with at most 5 spaces, the line number, 3 spaces and the source text. A source
# line whose text starts with a letter or % starts a label. An opcode line starts with more spaces and ends with the
# opcode name after a semicolon.
/;OC_GVNAMENAKED *$/ {
	if (lab == c)
		n++
	next
}
/^ {0,5}[0-9]+   [A-Za-z%]/ {
	lab = $0
	sub(/^ *[0-9]+   /, "", lab)
	sub(/[\t ;(].*/, "", lab)
}
END {
	print n + 0
}
