/****************************************************************
 *								*
 * Copyright (c) 2026 YottaDB LLC and/or its subsidiaries.	*
 * All rights reserved.						*
 *								*
 *	This source code contains the intellectual property	*
 *	of its copyright holder(s), and is made available	*
 *	under a license.  If you do not know the terms of	*
 *	the license, please stop and do not read further.	*
 *								*
 ****************************************************************/

/* External routines for the r208/extcall_tpnotacidsafe-ydb1439 subtest */

#include <stdio.h>
#include "libyottadb.h"

/* Returns its argument. Does nothing that can block. */
ydb_long_t ret_arg(int count, ydb_long_t n)
{
	return n;
}

/* Sets ^y(n)=n with the Simple API and returns the status of ydb_set_s() */
ydb_long_t set_y(int count, ydb_long_t n)
{
	ydb_buffer_t	varname, sub, value;
	char		buf[32];
	int		len;

	YDB_LITERAL_TO_BUFFER("^y", &varname);
	len = snprintf(buf, sizeof(buf), "%ld", (long)n);
	sub.buf_addr = buf;
	sub.len_alloc = sub.len_used = len;
	value = sub;
	return ydb_set_s(&varname, 1, &sub, &value);
}
