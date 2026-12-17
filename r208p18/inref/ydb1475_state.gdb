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
# Called by r208/u_inref/naked_wrong_node-ydb1475.csh. Writes the value of gv_namenaked_state at each call of
# op_gvnamenaked() (0 is NAMENAKED_LEGAL, 1 is NAMENAKED_ININTERRUPT and 2 is NAMENAKED_UNKNOWNREFERENCE).
set breakpoint pending on
break op_gvnamenaked
commands
silent
printf "NAMENAKED_STATE %d\n", gv_namenaked_state
continue
end
run
quit
