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

/* A SimpleAPI application for the json_error_free-ydb1282 subtest. It opens libjansson.so, which YottaDB opens too and so shares,
 * and has Jansson allocate through functions that count the allocations it makes and those in use. Then, after one call of each
 * kind, which the counts leave out in case a first call allocates what later calls reuse, it makes 1,000 more of each kind, and
 * writes whether Jansson made allocations during them, which shows that the count works, and how many more are in use after them.
 * It also writes how many of the calls got the error, so that the subtest cannot pass if the calls stop failing:
 *	- ydb_encode_s() of a local variable with a value that is not valid UTF-8, which fails after building a Jansson tree
 *	- call-ins of zyenc^ydb1282err, which does the same with ZYENCODE, and counts its errors in ^errs
 */
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <dlfcn.h>
#include "libyottadb.h"

#define	CALLS	1000

typedef void	*(*json_malloc_t)(size_t);
typedef void	(*json_free_t)(void *);
typedef void	(*json_set_alloc_funcs_t)(json_malloc_t, json_free_t);

static long	made, in_use;

static void *count_malloc(size_t size)
{
	void	*ptr;

	ptr = malloc(size);
	if (NULL != ptr)
	{
		made++;
		in_use++;
	}
	return ptr;
}

static void count_free(void *ptr)
{
	if (NULL != ptr)
	{
		in_use--;
		free(ptr);
	}
}

/* Writes what the call named call returned, and $ZSTATUS, and exits */
static void fail(char *call, int status)
{
	char	zstatus[2048];

	ydb_zstatus(zstatus, sizeof(zstatus));
	printf("%s returned %d : %s\n", call, status, zstatus);
	exit(1);
}

/* Sets t(a,b,last) to value, where a is 200 copies of "a" and b is 300 copies of "b" */
static void set_node(char *last, char *value)
{
	ydb_buffer_t	varname, subsarray[3], val;
	char		a[200], b[300];
	int		status;

	memset(a, 'a', sizeof(a));
	memset(b, 'b', sizeof(b));
	YDB_LITERAL_TO_BUFFER("t", &varname);
	subsarray[0].buf_addr = a;
	subsarray[0].len_alloc = subsarray[0].len_used = sizeof(a);
	subsarray[1].buf_addr = b;
	subsarray[1].len_alloc = subsarray[1].len_used = sizeof(b);
	subsarray[2].buf_addr = last;
	subsarray[2].len_alloc = subsarray[2].len_used = strlen(last);
	val.buf_addr = value;
	val.len_alloc = val.len_used = strlen(value);
	status = ydb_set_s(&varname, 3, subsarray, &val);
	if (YDB_OK != status)
		fail("ydb_set_s()", status);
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

/* Calls the call-in zyenc^ydb1282err, which runs ZYENCODE, and exits if it fails */
static void zyencode(void)
{
	int	status;

	status = ydb_ci("zyenc");
	if (YDB_OK != status)
		fail("ydb_ci()", status);
}

int main(void)
{
	void			*handle;
	json_set_alloc_funcs_t	set_alloc_funcs;
	ydb_buffer_t		errs, sub, val;
	char			last[151], zstatus[2048], bad[2] = {(char)255, '\0'}, *error, *end, count[16], names[256];
	long			made_before, before;
	int			i, status, same;

	handle = dlopen("libjansson.so", RTLD_LAZY);
	if (NULL == handle)
	{
		printf("dlopen() of libjansson.so failed : %s\n", dlerror());
		return 1;
	}
	set_alloc_funcs = (json_set_alloc_funcs_t)dlsym(handle, "json_set_alloc_funcs");
	if (NULL == set_alloc_funcs)
	{
		printf("dlsym() of json_set_alloc_funcs failed : %s\n", dlerror());
		return 1;
	}
	set_alloc_funcs(count_malloc, count_free);
	memset(last, 'c', sizeof(last) - 1);
	last[sizeof(last) - 1] = '\0';
	set_node("ok", "1");
	set_node(last, bad);
	status = encode();
	if (YDB_OK == status)
		error = "no error";
	else
	{
		ydb_zstatus(zstatus, sizeof(zstatus));
		/* The name of the error, without its text, which repeats the long subscripts */
		error = strstr(zstatus, "%YDB-");
		if (NULL == error)
			error = zstatus;
		else if (NULL != (end = strchr(error, ',')))	/* Note assignment */
			*end = '\0';
	}
	printf("ydb_encode_s() of a local variable with a value that is not valid UTF-8 returned %d : %s\n", status, error);
	made_before = made;
	before = in_use;
	same = 0;
	for (i = 0; CALLS > i; i++)
		if (status == encode())
			same++;
	printf("During %d more such calls, of which %d returned %d, Jansson %s, and after them, %ld more are in use\n", CALLS,
		same, status, (made > made_before) ? "made allocations" : "made NO allocations", in_use - before);
	YDB_LITERAL_TO_BUFFER("^errs", &errs);
	ydb_delete_s(&errs, 0, NULL, YDB_DEL_TREE);
	zyencode();
	made_before = made;
	before = in_use;
	for (i = 0; CALLS > i; i++)
		zyencode();
	printf("During %d more call-ins that run ZYENCODE of the same tree, Jansson %s, and after them, %ld more are in use\n",
		CALLS, (made > made_before) ? "made allocations" : "made NO allocations", in_use - before);
	val.buf_addr = count;
	val.len_alloc = sizeof(count) - 1;
	status = ydb_get_s(&errs, 0, NULL, &val);
	if (YDB_ERR_GVUNDEF == status)
	{
		printf("None of the %d call-ins got an error\n", CALLS + 1);
		return 0;
	}
	if (YDB_OK != status)
		fail("ydb_get_s() of ^errs", status);
	count[val.len_used] = '\0';
	YDB_LITERAL_TO_BUFFER("1", &sub);
	val.buf_addr = names;
	val.len_alloc = sizeof(names) - 1;
	status = ydb_get_s(&errs, 1, &sub, &val);
	if (YDB_OK != status)
		fail("ydb_get_s() of ^errs(1)", status);
	names[val.len_used] = '\0';
	printf("%s of the %d call-ins got %s\n", count, CALLS + 1, names);
	return 0;
}
