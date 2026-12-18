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
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <dlfcn.h>
#include <errno.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

/* LD_PRELOAD library: write() fails with ENOSPC (as on a full file system) for the temporary source files of
 * triggers, whose names are trgtmpXXXXXX with no extension. All other writes go to the real write().
 */
ssize_t write(int fd, const void *buf, size_t count)
{
	static ssize_t	(*real_write)(int, const void *, size_t);
	char		fdpath[64], path[4096], *base;
	ssize_t		len;

	if (NULL == real_write)
		real_write = (ssize_t (*)(int, const void *, size_t))dlsym(RTLD_NEXT, "write");
	snprintf(fdpath, sizeof(fdpath), "/proc/self/fd/%d", fd);
	len = readlink(fdpath, path, sizeof(path) - 1);
	if (0 < len)
	{
		path[len] = '\0';
		base = strrchr(path, '/');
		if ((NULL != base) && (0 == strncmp(base + 1, "trgtmp", 6)) && (NULL == strchr(base, '.')))
		{
			errno = ENOSPC;
			return -1;
		}
	}
	return real_write(fd, buf, count);
}
