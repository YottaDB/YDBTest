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

/* Run with ydb_routines naming a directory that does not exist, so that each ydb_ci() fails with ZROSYNTAX when it loads
 * $ZROUTINES to find the routine. Call in twice, and then check that $ZUSEDSTOR grows by less than 1 byte per call over many
 * more such failed calls.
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

static void call_in(char *which)
{
	int	status;

	status = ydb_ci("ydb1445ci");
	if (YDB_ERR_ZROSYNTAX == status)
		printf("PASS : the %s ydb_ci() returned YDB_ERR_ZROSYNTAX\n", which);
	else
		printf("FAIL : the %s ydb_ci() returned %d, expected %d\n", which, status, YDB_ERR_ZROSYNTAX);
	fflush(stdout);
}

int main(void)
{
	long	before, growth;
	int	i;

	call_in("first");
	call_in("second");
	before = get_zusedstor();
	for (i = 0; i < NCALLS; i++)
		ydb_ci("ydb1445ci");
	growth = get_zusedstor() - before;
	if (NCALLS > growth)
		printf("PASS : $ZUSEDSTOR grew by less than %d bytes over %d more failed ydb_ci() calls\n", NCALLS, NCALLS);
	else
		printf("FAIL : $ZUSEDSTOR grew by %ld bytes over %d more failed ydb_ci() calls\n", growth, NCALLS);
	return 0;
}
