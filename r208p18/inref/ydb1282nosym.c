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

/* A shared library for the jansson_dlerror-ydb1282 subtest, which names it libjansson.so. It has none of the functions of Jansson,
 * so dlsym() fails for the first one that YottaDB looks for.
 */
int ydb1282nosym(void)
{
	return 0;
}
