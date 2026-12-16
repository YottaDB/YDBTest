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

/* External calls that ydb1448nest.m makes from trigger code and from the call-in cizyget. Each makes one SimpleAPI or
 * SimpleThreadAPI call and writes what it returned.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "libyottadb.h"

void nodenext(int argc);
void get(int argc);
void decode(int argc);
void encode(int argc);
void nodenextst(int argc);
void getst(int argc);

static void report(const char *fn, int status)
{
	char	zstatus[512];

	if (YDB_OK == status)
		printf("%s returned 0\n", fn);
	else
	{
		ydb_zstatus(zstatus, sizeof(zstatus));
		printf("%s returned %d: %s\n", fn, status, zstatus);
	}
	fflush(stdout);
}

void nodenext(int argc)
{
	ydb_buffer_t	varname, sub;
	char		subbuf[64];
	int		subs_used = 1;

	YDB_LITERAL_TO_BUFFER("^n", &varname);
	sub.buf_addr = subbuf;
	sub.len_alloc = sizeof(subbuf);
	sub.len_used = 0;
	report("ydb_node_next_s()", ydb_node_next_s(&varname, 0, NULL, &subs_used, &sub));
}

void get(int argc)
{
	ydb_buffer_t	varname, sub, value;
	char		valbuf[64];

	YDB_LITERAL_TO_BUFFER("^n", &varname);
	YDB_LITERAL_TO_BUFFER("1", &sub);
	value.buf_addr = valbuf;
	value.len_alloc = sizeof(valbuf);
	value.len_used = 0;
	report("ydb_get_s()", ydb_get_s(&varname, 1, &sub, &value));
}

void decode(int argc)
{
	ydb_buffer_t	varname;
	ydb_string_t	json;
	char		text[] = "{\"k\":1}";

	YDB_LITERAL_TO_BUFFER("^w", &varname);
	json.address = text;
	json.length = strlen(text);
	report("ydb_decode_s()", ydb_decode_s(&varname, 0, NULL, "JSON", &json));
}

void encode(int argc)
{
	ydb_buffer_t	varname;
	ydb_string_t	json = {0, NULL};
	int		status;

	YDB_LITERAL_TO_BUFFER("^n", &varname);
	status = ydb_encode_s(&varname, 0, NULL, "JSON", &json);
	if (YDB_OK == status)
	{
		printf("ydb_encode_s() returned 0: %.*s\n", (int)json.length, json.address);
		fflush(stdout);
	} else
		report("ydb_encode_s()", status);
	free(json.address);
}

void nodenextst(int argc)
{
	ydb_buffer_t	varname, sub;
	char		subbuf[64];
	int		subs_used = 1;

	YDB_LITERAL_TO_BUFFER("^n", &varname);
	sub.buf_addr = subbuf;
	sub.len_alloc = sizeof(subbuf);
	sub.len_used = 0;
	report("ydb_node_next_st()", ydb_node_next_st(YDB_NOTTP, NULL, &varname, 0, NULL, &subs_used, &sub));
}

void getst(int argc)
{
	ydb_buffer_t	varname, sub, value;
	char		valbuf[64];

	YDB_LITERAL_TO_BUFFER("^n", &varname);
	YDB_LITERAL_TO_BUFFER("1", &sub);
	value.buf_addr = valbuf;
	value.len_alloc = sizeof(valbuf);
	value.len_used = 0;
	report("ydb_get_st()", ydb_get_st(YDB_NOTTP, NULL, &varname, 1, &sub, &value));
}
