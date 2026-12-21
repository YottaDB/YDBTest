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

/* A SimpleAPI application for the json_error_free-ydb1282 subtest, run with white-box case 427, which makes
 * system_realloc() fail. "ydb1282heap enc" makes ydb_encode_s() calls of a local variable with a 10,000-byte value, and
 * "ydb1282heap dec" makes call-ins of zydec^ydb1282err, which runs a ZYDECODE of JSON in 2 chunks, from and into each
 * kind of variable. After one call of each kind, which the counts leave out in case a first call allocates what later
 * calls reuse, it makes 1,000 more of each kind, and writes whether the heap in use grew by less than 1 byte per call. It
 * also writes how many of the calls got an error, and the names of the errors, so that the subtest cannot pass if the
 * calls stop failing. The heap in use comes from the first of these that the process has, which it looks up when it runs,
 * so that it needs none of them to build or start:
 *	- __sanitizer_get_current_allocated_bytes(), in an ASAN build, whose allocator glibc does not see
 *	- mallinfo2(), from glibc 2.33 on
 *	- mallinfo(), from older glibc versions, whose counts are int
 * The memory from glibc is what it has given out, in its heap and in chunks it maps on their own.
 */
#ifndef _GNU_SOURCE
#define _GNU_SOURCE	/* for RTLD_DEFAULT */
#endif
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <dlfcn.h>
#include "libyottadb.h"

#define	CALLS	1000

/* The structures that mallinfo2() and mallinfo() return, declared here, as malloc.h declares no mallinfo2() before glibc
 * 2.33, and marks mallinfo() deprecated from then on
 */
typedef struct
{
	size_t	arena, ordblks, smblks, hblks, hblkhd, usmblks, fsmblks, uordblks, fordblks, keepcost;
} info2_t;
typedef struct
{
	int	arena, ordblks, smblks, hblks, hblkhd, usmblks, fsmblks, uordblks, fordblks, keepcost;
} info_t;

static size_t	(*asan_bytes)(void);
static info2_t	(*info2)(void);
static info_t	(*info)(void);

/* Writes what the call named call returned, and $ZSTATUS, and exits */
static void fail(char *call, int status)
{
	char	zstatus[2048];

	ydb_zstatus(zstatus, sizeof(zstatus));
	printf("%s returned %d : %s\n", call, status, zstatus);
	exit(1);
}

/* The bytes of the heap in use */
static long in_use(void)
{
	info2_t	m2;
	info_t	m;

	if (NULL != asan_bytes)
		return (long)asan_bytes();
	if (NULL != info2)
	{
		m2 = info2();
		return (long)(m2.uordblks + m2.hblkhd);
	}
	m = info();
	return (long)m.uordblks + (long)m.hblkhd;
}

/* Writes how much the heap in use grew over CALLS calls, which the caller reads before it writes anything, as the first
 * write to stdout allocates its buffer
 */
static void grew(long growth)
{
	if (CALLS > growth)
		printf("grew by less than %d bytes\n", CALLS);
	else
		printf("grew by %ld bytes\n", growth);
}

/* Calls ydb_encode_s() of t, and returns what it returned, after freeing the JSON if it succeeded */
static int encode(void)
{
	ydb_buffer_t	varname;
	ydb_string_t	json;
	int		status;

	YDB_LITERAL_TO_BUFFER("t", &varname);
	json.address = NULL;
	status = ydb_encode_s(&varname, 0, NULL, "JSON", &json);
	if (YDB_OK == status)
		free(json.address);
	return status;
}

/* Calls the call-in zydec^ydb1282err for the variables that n names, and exits if it fails */
static void zydecode(char *n)
{
	ydb_string_t	arg;
	int		status;

	arg.address = n;
	arg.length = strlen(n);
	status = ydb_ci("zydec", &arg);
	if (YDB_OK != status)
		fail("ydb_ci()", status);
}

/* Sets buf, a buffer of size bytes, to ^errs if sub is NULL, or else to ^errs(sub), and returns it, or returns NULL if
 * the node is undefined
 */
static char *get_errs(char *sub, char *buf, int size)
{
	ydb_buffer_t	errs, subs, val;
	int		status;

	YDB_LITERAL_TO_BUFFER("^errs", &errs);
	if (NULL != sub)
	{
		subs.buf_addr = sub;
		subs.len_alloc = subs.len_used = strlen(sub);
	}
	val.buf_addr = buf;
	val.len_alloc = size - 1;
	status = ydb_get_s(&errs, (NULL == sub) ? 0 : 1, &subs, &val);
	if (YDB_ERR_GVUNDEF == status)
		return NULL;
	if (YDB_OK != status)
		fail("ydb_get_s() of ^errs", status);
	buf[val.len_used] = '\0';
	return buf;
}

int main(int argc, char *argv[])
{
	ydb_buffer_t	varname, sub, val;
	char		value[10000], zstatus[2048], *error, *end, count[16], names[256], *what[] = {"ll", "lg", "gl", "gg"};
	char		*kind[] = {"a local", "a global"};
	long		before, growth;
	int		i, j, status, same;

	if ((2 != argc) || ((0 != strcmp(argv[1], "enc")) && (0 != strcmp(argv[1], "dec"))))
	{
		fprintf(stderr, "Usage: %s enc|dec\n", argv[0]);
		return 1;
	}
	asan_bytes = (size_t (*)(void))dlsym(RTLD_DEFAULT, "__sanitizer_get_current_allocated_bytes");
	info2 = (info2_t (*)(void))dlsym(RTLD_DEFAULT, "mallinfo2");
	info = (info_t (*)(void))dlsym(RTLD_DEFAULT, "mallinfo");
	if ((NULL == asan_bytes) && (NULL == info2) && (NULL == info))
	{
		printf("Found none of __sanitizer_get_current_allocated_bytes(), mallinfo2(), and mallinfo()\n");
		return 1;
	}
	if (0 == strcmp(argv[1], "enc"))
	{
		memset(value, 'v', sizeof(value));
		YDB_LITERAL_TO_BUFFER("t", &varname);
		YDB_LITERAL_TO_BUFFER("1", &sub);
		val.buf_addr = value;
		val.len_alloc = val.len_used = sizeof(value);
		status = ydb_set_s(&varname, 1, &sub, &val);
		if (YDB_OK != status)
			fail("ydb_set_s()", status);
		status = encode();
		if (YDB_OK == status)
			error = "no error";
		else
		{
			ydb_zstatus(zstatus, sizeof(zstatus));
			error = strstr(zstatus, "%YDB-");	/* The name of the error, without its text */
			if (NULL == error)
				error = zstatus;
			else if (NULL != (end = strchr(error, ',')))	/* Note assignment */
				*end = '\0';
		}
		printf("ydb_encode_s() of a local variable with a 10000-byte value returned %d : %s\n", status, error);
		before = in_use();
		same = 0;
		for (i = 0; CALLS > i; i++)
			if (status == encode())
				same++;
		growth = in_use() - before;
		printf("During %d more such calls, of which %d returned %d, the heap in use ", CALLS, same, status);
		grew(growth);
		return 0;
	}
	YDB_LITERAL_TO_BUFFER("^errs", &varname);
	for (i = 0; 4 > i; i++)
	{
		status = ydb_delete_s(&varname, 0, NULL, YDB_DEL_TREE);
		if (YDB_OK != status)
			fail("ydb_delete_s() of ^errs", status);
		zydecode(what[i]);
		before = in_use();
		for (j = 0; CALLS > j; j++)
			zydecode(what[i]);
		growth = in_use() - before;
		printf("ZYDECODE from %s variable into %s variable : ", kind['g' == what[i][0]], kind['g' == what[i][1]]);
		if (NULL == get_errs(NULL, count, sizeof(count)))
			printf("none of the %d call-ins got an error", CALLS + 1);
		else
		{
			error = get_errs("1", names, sizeof(names));
			printf("%s of the %d call-ins got %s", count, CALLS + 1, (NULL == error) ? "errors with no names" : error);
		}
		printf(", and during the last %d, the heap in use ", CALLS);
		grew(growth);
	}
	return 0;
}
