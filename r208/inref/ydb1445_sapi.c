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

/* SET $ZROUTINES with ydb_set_s() to a directory that does not exist, which fails with ZROSYNTAX, twice, and then to a valid
 * value. Then check that $ZUSEDSTOR grows by less than 1 byte per call over many more such failed calls.
 */
#include <stdio.h>
#include <stdlib.h>
#include "libyottadb.h"

#define	NCALLS	10000

static long get_zusedstor(void)
{
	ydb_buffer_t	isv, value;
	char		buf[64];
	int		status;

	YDB_LITERAL_TO_BUFFER("$ZUSEDSTOR", &isv);
	value.buf_addr = buf;
	value.len_alloc = sizeof(buf) - 1;
	value.len_used = 0;
	status = ydb_get_s(&isv, 0, NULL, &value);
	if (YDB_OK != status)
	{
		printf("FAIL : ydb_get_s() of $ZUSEDSTOR returned %d\n", status);
		exit(1);
	}
	buf[value.len_used] = '\0';
	return atol(buf);
}

static void set_zroutines(char *zro, int expect, char *which)
{
	ydb_buffer_t	zroutines, value;
	int		status;

	YDB_LITERAL_TO_BUFFER("$ZROUTINES", &zroutines);
	YDB_STRING_TO_BUFFER(zro, &value);
	status = ydb_set_s(&zroutines, 0, NULL, &value);
	if (expect == status)
		printf("PASS : the %s ydb_set_s() of $ZROUTINES to %s returned %s\n", which, zro,
			(YDB_OK == expect) ? "YDB_OK" : "YDB_ERR_ZROSYNTAX");
	else
		printf("FAIL : the %s ydb_set_s() of $ZROUTINES to %s returned %d, expected %d\n", which, zro, status, expect);
	fflush(stdout);
}

int main(void)
{
	ydb_buffer_t	zroutines, value;
	long		before, growth;
	int		i;

	set_zroutines("/nonexistent", YDB_ERR_ZROSYNTAX, "first");
	set_zroutines("/nonexistent", YDB_ERR_ZROSYNTAX, "second");
	set_zroutines(".", YDB_OK, "third");
	YDB_LITERAL_TO_BUFFER("$ZROUTINES", &zroutines);
	YDB_LITERAL_TO_BUFFER("/nonexistent", &value);
	before = get_zusedstor();
	for (i = 0; i < NCALLS; i++)
		ydb_set_s(&zroutines, 0, NULL, &value);
	growth = get_zusedstor() - before;
	if (NCALLS > growth)
		printf("PASS : $ZUSEDSTOR grew by less than %d bytes over %d more failed ydb_set_s() calls\n", NCALLS, NCALLS);
	else
		printf("FAIL : $ZUSEDSTOR grew by %ld bytes over %d more failed ydb_set_s() calls\n", growth, NCALLS);
	return 0;
}
