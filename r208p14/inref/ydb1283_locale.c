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

/* ydb_decode_s() and ydb_encode_s() must read and write JSON numbers the same way whatever locale the program sets, and
 * so must ZYDECODE and ZYENCODE, which call them. This program sets LC_NUMERIC to the locale named by its second
 * argument, which uses a decimal comma, from the directory named by its first. It decodes JSON numbers into the
 * variable named by its third argument and encodes that variable back to JSON, then sets M numbers in the variable
 * named by its fourth argument and encodes that one. Each can be a local or a global variable. Then it calls in to
 * ydb1283.m, which does the same with ZYDECODE and ZYENCODE.
 */

#include "libyottadb.h"

#include <locale.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define JSON_IN	"[1.5, 0.1, 42.689803664099244, 1.5e50, -0.0, 1e3]"

/* Print the JSON that ydb_encode_s() writes for the variable named by name */
static void encode(char *name)
{
	ydb_buffer_t	var;
	ydb_string_t	json = {0};
	char		errbuf[YDB_MAX_ERRORMSG];
	int		status;

	var.buf_addr = name;
	var.len_used = var.len_alloc = strlen(name);
	printf("# ydb_encode_s() of %s\n", name);
	status = ydb_encode_s(&var, 0, NULL, "JSON", &json);
	if (YDB_OK != status)
	{
		ydb_zstatus(errbuf, sizeof(errbuf));
		printf("FAIL : ydb_encode_s() of %s returned %d : %s\n", name, status, errbuf);
		return;
	}
	printf("%.*s\n", (int)json.length, json.address);
	free(json.address);	/* ydb_encode_s() allocates json.address on the heap */
}

/* Print the JSON that the call-in to label returned in out, given the status ydb_ci() returned */
static void print_callin(char *label, int status, ydb_string_t *out)
{
	char	errbuf[YDB_MAX_ERRORMSG];

	if (YDB_OK != status)
	{
		ydb_zstatus(errbuf, sizeof(errbuf));
		printf("FAIL : ydb_ci() of %s returned %d : %s\n", label, status, errbuf);
		return;
	}
	printf("%.*s\n", (int)out->length, out->address);
}

int main(int argc, char *argv[])
{
	ydb_buffer_t	var, sub, value;
	ydb_string_t	json, out;
	char		errbuf[YDB_MAX_ERRORMSG], outbuf[256], subbuf[2];
	char		*numbers[] = {"1.5", ".1", "42.689803664099244", "100000000000000000000"};
	int		i, status;

	if (5 != argc)
	{
		printf("FAIL : usage: %s <locale directory> <locale> <variable to decode into> <variable for M numbers>\n",
			argv[0]);
		return 1;
	}
	status = ydb_init();
	if (YDB_OK != status)
	{
		ydb_zstatus(errbuf, sizeof(errbuf));
		printf("FAIL : ydb_init() returned %d : %s\n", status, errbuf);
		return 1;
	}
	/* Set the locale after ydb_init(), so that nothing YottaDB does as it starts can change it before the JSON
	 * functions run, as in a program that sets its locale at any time. Set LOCPATH here too, not in the environment,
	 * since glibc doesn't read the locale archive while LOCPATH is set, and the archive may hold the UTF-8 locale that
	 * ydb_init() sets LC_CTYPE to in UTF-8 mode.
	 */
	if (0 != setenv("LOCPATH", argv[1], 1))
	{
		printf("FAIL : setenv() of LOCPATH to %s failed\n", argv[1]);
		return 1;
	}
	if (NULL == setlocale(LC_NUMERIC, argv[2]))
	{
		printf("FAIL : setlocale(LC_NUMERIC) of %s failed\n", argv[2]);
		return 1;
	}
	printf("# The decimal point of the locale is \"%s\"\n", localeconv()->decimal_point);

	printf("# ydb_decode_s() of %s from %s\n", argv[3], JSON_IN);
	var.buf_addr = argv[3];
	var.len_used = var.len_alloc = strlen(argv[3]);
	json.address = JSON_IN;
	json.length = strlen(JSON_IN);
	status = ydb_decode_s(&var, 0, NULL, "JSON", &json);
	if (YDB_OK != status)
	{
		ydb_zstatus(errbuf, sizeof(errbuf));
		printf("FAIL : ydb_decode_s() of %s returned %d : %s\n", argv[3], status, errbuf);
	}
	encode(argv[3]);

	printf("# ydb_set_s() of %s(0) to %s(3) to the M numbers 1.5, .1, 42.689803664099244, and "
		"100000000000000000000\n", argv[4], argv[4]);
	var.buf_addr = argv[4];
	var.len_used = var.len_alloc = strlen(argv[4]);
	sub.buf_addr = subbuf;
	sub.len_alloc = sizeof(subbuf);
	for (i = 0; i < 4; i++)
	{
		sub.len_used = snprintf(subbuf, sizeof(subbuf), "%d", i);
		value.buf_addr = numbers[i];
		value.len_used = value.len_alloc = strlen(numbers[i]);
		status = ydb_set_s(&var, 1, &sub, &value);
		if (YDB_OK != status)
		{
			ydb_zstatus(errbuf, sizeof(errbuf));
			printf("FAIL : ydb_set_s() of %s(%d) returned %d : %s\n", argv[4], i, status, errbuf);
		}
	}
	encode(argv[4]);

	printf("# ydb_ci() of decode^ydb1283, which does ZYDECODE of %s from the same JSON, then ZYENCODE of %s\n", argv[3],
		argv[3]);
	out.address = outbuf;
	out.length = sizeof(outbuf);
	status = ydb_ci("ydb1283decode", &out, JSON_IN, argv[3]);
	print_callin("decode^ydb1283", status, &out);
	printf("# ydb_ci() of numbers^ydb1283, which sets %s(0) to %s(3) to the same M numbers, then does ZYENCODE of %s\n",
		argv[4], argv[4], argv[4]);
	out.length = sizeof(outbuf);
	status = ydb_ci("ydb1283numbers", &out, argv[4]);
	print_callin("numbers^ydb1283", status, &out);
	return 0;
}
