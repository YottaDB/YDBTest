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
#################################################################
# Reads the "Rec:" lines of a DSE DUMP -BLOCK of block "blk" (hexadecimal, less than 0x100), and prints a DSE OVERWRITE
# command for each record that changes the block number in the record (its last 8 bytes) to "blk".
function hex(s,	i, n) {
	n = 0
	s = tolower(s)
	for (i = 1; i <= length(s); i++)
		n = n * 16 + index("0123456789abcdef", substr(s, i, 1)) - 1
	return n
}
/^Rec:/ {
	for (i = 1; i <= NF; i++) {
		if ("Off" == $i)
			off = hex($(i + 1))
		if ("Size" == $i)
			size = hex($(i + 1))
	}
	printf "overwrite -block=%s -offset=%x -data=\"\\%02x\"\n", blk, off + size - 8, hex(blk)
}
