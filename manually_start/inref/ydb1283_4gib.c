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

/* ydb_decode_s() must issue PARAMINVALID for a JSON string or object key of 4 GiB or more, which no M value or
 * subscript can hold, and store nothing. This program decodes a JSON array with one string and then a JSON object
 * with one key, each 4 GiB + 5 bytes long, into the variable named by its first argument, n or ^n, and shows what
 * the variable holds after each. A global has a smaller subscript buffer than a local. An optional second argument
 * gives another length in bytes.
 */

#include "libyottadb.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define LENGTH	(((size_t)4 << 30) + 5)	/* 4 GiB + 5 bytes, which is 5 if truncated to 32 bits */

/* Decode the JSON text open, then length bytes of 'a', then close, into the variable name and show what it holds */
static void decode(char *name, char *what, char *open, size_t length, char *close)
{
	ydb_buffer_t	var, sub, value;
	ydb_string_t	json;
	char		errbuf[YDB_MAX_ERRORMSG], subbuf[64], valbuf[64], *text;
	size_t		openlen, closelen;
	int		status, subs_used;

	openlen = strlen(open);
	closelen = strlen(close);
	json.length = openlen + length + closelen;
	text = malloc(json.length);
	if (NULL == text)
	{
		printf("FAIL : malloc() of %zu bytes failed\n", json.length);
		return;
	}
	memcpy(text, open, openlen);
	memset(text + openlen, 'a', length);
	memcpy(text + openlen + length, close, closelen);
	json.address = text;
	var.buf_addr = name;
	var.len_used = var.len_alloc = strlen(name);
	printf("# ydb_decode_s() of %s from a JSON %s of %zu bytes\n", name, what, length);
	status = ydb_decode_s(&var, 0, NULL, "JSON", &json);
	free(text);
	if (YDB_OK == status)
		printf("ydb_decode_s() returned YDB_OK\n");
	else
	{
		ydb_zstatus(errbuf, sizeof(errbuf));
		printf("ydb_decode_s() returned %d : %s\n", status, errbuf);
	}
	sub.buf_addr = subbuf;
	sub.len_alloc = sizeof(subbuf);
	subs_used = 1;
	status = ydb_node_next_s(&var, 0, NULL, &subs_used, &sub);
	if (YDB_ERR_NODEEND == status)
		printf("PASS : %s has no nodes\n", name);
	else if (YDB_OK == status)
	{
		value.buf_addr = valbuf;
		value.len_alloc = sizeof(valbuf);
		status = ydb_get_s(&var, 1, &sub, &value);
		printf("FAIL : %s has the node %s(\"%.*s\"), with a value of length %u\n", name, name,
			(int)sub.len_used, sub.buf_addr, (YDB_OK == status) ? value.len_used : 0);
	}
	else
	{
		ydb_zstatus(errbuf, sizeof(errbuf));
		printf("FAIL : ydb_node_next_s() of %s returned %d : %s\n", name, status, errbuf);
	}
	ydb_delete_s(&var, 0, NULL, YDB_DEL_TREE);
}

int main(int argc, char *argv[])
{
	size_t	length;

	if ((2 > argc) || (3 < argc))
	{
		printf("FAIL : usage: %s <variable name> [<length in bytes>]\n", argv[0]);
		return 1;
	}
	length = (3 == argc) ? strtoull(argv[2], NULL, 10) : LENGTH;
	decode(argv[1], "string", "[\"", length, "\"]");
	decode(argv[1], "object key", "{\"", length, "\": 1}");
	return 0;
}
