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

/* Check that a process that uses the SimpleAPI still gets a TP timeout ($ZMAXTPTIME) after a SIGUSR1 (MUPIP INTRPT).
 * The argument is "none" (no SIGUSR1), "lock" (the SIGUSR1 arrives while ydb_lock_incr_s() waits for ^x, which another
 * process holds) or "tp" (the SIGUSR1 arrives in the transaction, and the TP timeout expires before the next SimpleAPI
 * call). Two transactions run after that.
 */

#include "libyottadb.h"

#include <signal.h>
#include <stdio.h>
#include <string.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#define	MAX_TP_SECONDS	30	/* end the transaction after this time if there is no TP timeout */

static ydb_buffer_t	lcl, one;
static int		signal_in_tp;

static double now(void)
{
	struct timespec	ts;

	clock_gettime(CLOCK_MONOTONIC, &ts);
	return ts.tv_sec + (ts.tv_nsec / 1e9);
}

/* ydb_tp_s() callback: call ydb_set_s() until it returns an error, or for MAX_TP_SECONDS */
static int tp_callback(void *parm)
{
	double	start;
	int	status;

	start = now();
	if (signal_in_tp)
	{	/* The 1 second TP timeout expires during the loop below, which has no SimpleAPI call */
		signal_in_tp = 0;
		kill(getpid(), SIGUSR1);
		while (1.5 > (now() - start))
			;
	}
	do
	{
		status = ydb_set_s(&lcl, 0, NULL, &one);
		if (YDB_OK != status)
			return status;
		usleep(1000);
	} while (MAX_TP_SECONDS > (now() - start));
	return YDB_OK;
}

int main(int argc, char *argv[])
{
	char		value[16];
	int		i, status;
	pid_t		child, parent;
	ydb_buffer_t	gblx, result, zinintr, zmaxtptime;

	if (2 != argc)
	{
		printf("FAIL : usage: %s none|lock|tp\n", argv[0]);
		return 1;
	}
	YDB_LITERAL_TO_BUFFER("lcl", &lcl);
	YDB_LITERAL_TO_BUFFER("1", &one);
	YDB_LITERAL_TO_BUFFER("^x", &gblx);
	YDB_LITERAL_TO_BUFFER("$ZMAXTPTIME", &zmaxtptime);
	YDB_LITERAL_TO_BUFFER("$ZININTERRUPT", &zinintr);
	signal_in_tp = !strcmp(argv[1], "tp");
	child = 0;
	if (!strcmp(argv[1], "lock"))
	{	/* fork() before the first SimpleAPI call, so that the child never uses YottaDB */
		parent = getpid();
		child = fork();
		if (0 > child)
		{
			printf("FAIL : fork() failed\n");
			return 1;
		}
		if (0 == child)
		{
			sleep(1);
			if (parent == getppid())
				kill(parent, SIGUSR1);
			_exit(0);
		}
	}
	status = ydb_set_s(&zmaxtptime, 0, NULL, &one);
	if (YDB_OK != status)
	{
		printf("FAIL : ydb_set_s() of $ZMAXTPTIME returned %d\n", status);
		return 1;
	}
	if (child)
	{
		status = ydb_lock_incr_s(3000000000ULL, &gblx, 0, NULL);
		printf("%s : ydb_lock_incr_s() of ^x returned %s\n", (YDB_LOCK_TIMEOUT == status) ? "PASS" : "FAIL",
			(YDB_LOCK_TIMEOUT == status) ? "YDB_LOCK_TIMEOUT" : "another status");
		waitpid(child, NULL, 0);
	}
	for (i = 1; 2 >= i; i++)
	{
		status = ydb_tp_s(tp_callback, NULL, "", 0, NULL);
		if (YDB_ERR_TPTIMEOUT == status)
			printf("PASS : transaction %d returned YDB_ERR_TPTIMEOUT\n", i);
		else if (YDB_OK == status)
			printf("FAIL : transaction %d committed after %d seconds\n", i, MAX_TP_SECONDS);
		else
			printf("FAIL : transaction %d returned %d\n", i, status);
	}
	result.buf_addr = value;
	result.len_alloc = sizeof(value) - 1;
	result.len_used = 0;
	status = ydb_get_s(&zinintr, 0, NULL, &result);
	value[(YDB_OK == status) ? result.len_used : 0] = '\0';
	printf("%s : $ZININTERRUPT is %s\n", strcmp(value, "0") ? "FAIL" : "PASS", value);
	return 0;
}
