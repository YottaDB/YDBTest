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

/* A SimpleAPI application for the json_buffers-ydb1282 subtest. "ydb1282dec NSUBS LEN [JSON]" calls ydb_decode_s() to decode
 * JSON, or {"k":1} if there is no third argument, into ^d with NSUBS subscripts: NSUBS - 1 subscripts of 1, and a last one of
 * LEN copies of "x", whose buffer is LEN bytes long. It writes what ydb_decode_s() returned, and $ZSTATUS if that is an error,
 * without the GVIS message that follows a GVSUBOFLOW and repeats the long subscript.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "libyottadb.h"

#define	MAX_LEN		(YDB_MAX_STR + 1)	/* One more than the longest string, for a subscript that is too long */

int main(int argc, char *argv[])
{
	ydb_buffer_t	varname, subsarray[YDB_MAX_SUBS];
	ydb_string_t	value;
	char		*last, *gvis, zstatus[2048];
	int		nsubs, len, i, status;

	if ((3 > argc) || (4 < argc))
	{
		fprintf(stderr, "Usage: %s NSUBS LEN [JSON]\n", argv[0]);
		return 1;
	}
	nsubs = atoi(argv[1]);
	len = atoi(argv[2]);
	if ((1 > nsubs) || (YDB_MAX_SUBS < nsubs) || (0 > len) || (MAX_LEN < len))
	{
		fprintf(stderr, "NSUBS must be from 1 to %d, and LEN from 0 to %d\n", YDB_MAX_SUBS, MAX_LEN);
		return 1;
	}
	YDB_LITERAL_TO_BUFFER("^d", &varname);
	for (i = 0; (nsubs - 1) > i; i++)
		YDB_LITERAL_TO_BUFFER("1", &subsarray[i]);
	last = malloc((0 < len) ? len : 1);
	if (NULL == last)
	{
		fprintf(stderr, "malloc() of %d bytes failed\n", len);
		return 1;
	}
	memset(last, 'x', len);
	subsarray[nsubs - 1].buf_addr = last;
	subsarray[nsubs - 1].len_alloc = subsarray[nsubs - 1].len_used = len;
	value.address = (4 == argc) ? argv[3] : "{\"k\":1}";
	value.length = strlen(value.address);
	status = ydb_decode_s(&varname, nsubs, subsarray, "JSON", &value);
	printf("ydb_decode_s() of %s into ^d with %d subscript%s, the last %d bytes long, returned %d\n",
		value.address, nsubs, (1 == nsubs) ? "" : "s", len, status);
	if (YDB_OK != status)
	{
		/* Only the long subscript in a GVIS message can make $ZSTATUS longer than zstatus, so the INVSTRLEN that
		 * ydb_zstatus() returns for one cut short is ignored, as the GVIS message is dropped below
		 */
		ydb_zstatus(zstatus, sizeof(zstatus));
		gvis = strstr(zstatus, ",%YDB-I-GVIS");
		if (NULL != gvis)
			*gvis = '\0';
		printf("$ZSTATUS : %s\n", zstatus);
	}
	free(last);
	return 0;
}
