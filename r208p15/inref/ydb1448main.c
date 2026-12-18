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

/* A SimpleAPI or SimpleThreadAPI application for the json_simpleapi_nest-ydb1448 subtest. The modes that end in "st" use
 * the SimpleThreadAPI and the others the SimpleAPI; only mixst uses both. argv[1] is the mode:
 *	set ACT, setst ACT		ydb_set_s() or ydb_set_st() of ^x("p"), whose trigger runs the label ACT of ydb1448nest.m
 *	decode ACT, decodest ACT	ydb_decode_s() or ydb_decode_st() into ^x, which fires that trigger for each of 2 nodes
 *	mixst				ydb_decode_st(), then ydb_get_s(), which a SimpleThreadAPI process cannot call
 *	ci ENTRY, cip ENTRY		ydb_ci() or ydb_cip() of the call-in ENTRY, then ydb_get_s()
 *	cist ENTRY, cipst ENTRY		ydb_ci_t() or ydb_cip_t() of the call-in ENTRY, then ydb_get_st()
 *	json, jsonst			ydb_decode_s() or ydb_decode_st() of JSON with every kind of value into l and ^h, then
 *					ydb_encode_s() or ydb_encode_st() of each, and of l after setting l("c")=1 and l("c","")=2,
 *					a node that JSON cannot hold (l("c","") needs ydb_lvnullsubs at its default, 1)
 *	errors, errorsst		errors in ydb_decode_s() and ydb_encode_s(), or their SimpleThreadAPI versions, each
 *					followed by ydb_get_s() or ydb_get_st()
 *	tprestart			ydb_decode_s() into ^x in ydb_tp_s(), whose trigger restarts the transaction once
 *	tpencode SUB, tpdecode SUB	in ydb_tp_s(), ydb_get_s() of ^b(SUB) and a change to that node by another process on the
 *					first try, then ydb_encode_s() of ^b or ydb_decode_s() into ^b, which find the block changed
 *					and restart the transaction from within the call
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "libyottadb.h"

/* The same JSON as $$jsontext^ydb1448nest: every kind of value, a "" key, and empty and nested objects and arrays */
#define JSONTEXT	"{\"int\":1,\"real\":1.5,\"long\":42.689803664099244,\"big\":1.5e50,\"negzero\":-0.0,"		\
			"\"t\":true,\"f\":false,\"n\":null,\"eo\":{},\"ea\":[],\"arr\":[1,[2,3],{\"x\":[]}],"		\
			"\"deep\":{\"e\":{\"f\":1}},\"v\":{\"\":5,\"b\":1},\"s\":\"text\"}"

static int		st, tries, first;
static ydb_buffer_t	errstr;
static char		errbuf[1024], json[1024], *mode, *arg;

/* Write what fn returned, with $ZSTATUS for the SimpleAPI or errstr for the SimpleThreadAPI if it is an error */
static void report(const char *fn, int status)
{
	char	zstatus[1024];

	if (YDB_OK == status)
		printf("%s returned 0\n", fn);
	else
	{
		if (st)
			snprintf(zstatus, sizeof(zstatus), "%.*s", (int)errstr.len_used, errstr.buf_addr);
		else
			ydb_zstatus(zstatus, sizeof(zstatus));
		printf("%s returned %d: %s\n", fn, status, zstatus);
		errstr.len_used = 0;	/* So that a later error that leaves errstr unchanged cannot show this one */
	}
	fflush(stdout);
}

/* set(), get(), decode(), encode(), and delete() call the SimpleAPI function, or if st the SimpleThreadAPI one */
static int set(const char *name, const char *sub, const char *val)
{
	ydb_buffer_t	var, subs, value;

	var.buf_addr = (char *)name;
	var.len_used = var.len_alloc = strlen(name);
	if (NULL != sub)
	{
		subs.buf_addr = (char *)sub;
		subs.len_used = subs.len_alloc = strlen(sub);
	}
	value.buf_addr = (char *)val;
	value.len_used = value.len_alloc = strlen(val);
	return st ? ydb_set_st(YDB_NOTTP, &errstr, &var, (NULL != sub), &subs, &value)
		: ydb_set_s(&var, (NULL != sub), &subs, &value);
}

static int get(const char *name, const char *sub)
{
	ydb_buffer_t	var, subs, value;
	char		valbuf[256];

	var.buf_addr = (char *)name;
	var.len_used = var.len_alloc = strlen(name);
	subs.buf_addr = (char *)sub;
	subs.len_used = subs.len_alloc = strlen(sub);
	value.buf_addr = valbuf;
	value.len_alloc = sizeof(valbuf);
	value.len_used = 0;
	return st ? ydb_get_st(YDB_NOTTP, &errstr, &var, 1, &subs, &value) : ydb_get_s(&var, 1, &subs, &value);
}

static int decode(const char *name, const char *text)
{
	ydb_buffer_t	var;
	ydb_string_t	value;

	var.buf_addr = (char *)name;
	var.len_used = var.len_alloc = strlen(name);
	value.address = (char *)text;
	value.length = strlen(text);
	return st ? ydb_decode_st(YDB_NOTTP, &errstr, &var, 0, NULL, "JSON", &value)
		: ydb_decode_s(&var, 0, NULL, "JSON", &value);
}

static int encode(const char *name, int subs_used, ydb_buffer_t *subsarray)
{
	ydb_buffer_t	var;
	ydb_string_t	out = {0, NULL};
	int		status;

	var.buf_addr = (char *)name;
	var.len_used = var.len_alloc = strlen(name);
	status = st ? ydb_encode_st(YDB_NOTTP, &errstr, &var, subs_used, subsarray, "JSON", &out)
		: ydb_encode_s(&var, subs_used, subsarray, "JSON", &out);
	snprintf(json, sizeof(json), "%.*s", (int)out.length, (NULL == out.address) ? "" : out.address);
	free(out.address);
	return status;
}

/* Set l("c","")=2, which with l("c")=1 is a node that has both a value and a "" subscript, which JSON cannot hold */
static int set_c_null(void)
{
	ydb_buffer_t	var, subs[2], value;

	YDB_LITERAL_TO_BUFFER("l", &var);
	YDB_LITERAL_TO_BUFFER("c", &subs[0]);
	YDB_LITERAL_TO_BUFFER("", &subs[1]);
	YDB_LITERAL_TO_BUFFER("2", &value);
	return st ? ydb_set_st(YDB_NOTTP, &errstr, &var, 2, subs, &value) : ydb_set_s(&var, 2, subs, &value);
}

static int delete(const char *name)
{
	ydb_buffer_t	var;

	var.buf_addr = (char *)name;
	var.len_used = var.len_alloc = strlen(name);
	return st ? ydb_delete_st(YDB_NOTTP, &errstr, &var, 0, NULL, YDB_DEL_TREE) : ydb_delete_s(&var, 0, NULL, YDB_DEL_TREE);
}

/* Kill ^x, set ^n(1), which the trigger code reads, and set ^act to the label act of ydb1448nest.m for the trigger to run */
static void trigger_act(const char *act)
{
	char	label[64];

	delete("^x");
	set("^n", "1", "1");
	snprintf(label, sizeof(label), "%s^ydb1448nest", act);
	set("^act", NULL, label);
}

/* The ydb_tp_s() callback of the tprestart, tpencode, and tpdecode modes. first saves what the call returned on the first try,
 * which is YDB_TP_RESTART if the call restarts the transaction from within, as it should.
 */
static int tpfn(void *parm)
{
	char	cmd[256];
	int	status;

	tries++;
	if (0 == strcmp(mode, "tprestart"))
		status = decode("^x", "{\"p\":1,\"q\":2}");
	else
	{
		if (1 == tries)
		{
			if (YDB_OK != (status = get("^b", arg)))
				return status;
			snprintf(cmd, sizeof(cmd), "$ydb_dist/yottadb -run %%XCMD 'set ^b(%s)=$justify(-%s,100)'", arg, arg);
			if (0 != system(cmd))
				printf("FAIL : %s failed\n", cmd);
		}
		status = (0 == strcmp(mode, "tpencode")) ? encode("^b", 0, NULL) : decode("^b", "{\"1\":1}");
	}
	if (1 == tries)
		first = status;
	return status;
}

int main(int argc, char **argv)
{
	ci_name_descriptor	ci;
	ydb_buffer_t		subs[2];
	char			sub[16], val[128];
	int			i, status;

	if (2 > argc)
	{
		printf("FAIL : usage: ydb1448main mode [label, entry, or subscript]\n");
		return 1;
	}
	mode = argv[1];
	arg = (2 < argc) ? argv[2] : "";
	st = (2 < strlen(mode)) && (0 == strcmp(mode + strlen(mode) - 2, "st"));
	errstr.buf_addr = errbuf;
	errstr.len_alloc = sizeof(errbuf);
	errstr.len_used = 0;
	if ((0 == strcmp(mode, "set")) || (0 == strcmp(mode, "setst")))
	{
		trigger_act(arg);
		report(mode, set("^x", "p", "1"));
	} else if ((0 == strcmp(mode, "decode")) || (0 == strcmp(mode, "decodest")))
	{
		trigger_act(arg);
		report(mode, decode("^x", "{\"p\":1,\"q\":2}"));
	} else if (0 == strcmp(mode, "mixst"))
	{
		trigger_act("none");
		report("ydb_decode_st()", decode("^x", "{\"p\":1,\"q\":2}"));
		st = 0;
		report("ydb_get_s()", get("^n", "1"));
	} else if ((0 == strcmp(mode, "ci")) || (0 == strcmp(mode, "cip")) || (0 == strcmp(mode, "cist"))
			|| (0 == strcmp(mode, "cipst")))
	{
		set("^n", "1", "1");
		ci.rtn_name.address = arg;
		ci.rtn_name.length = strlen(arg);
		ci.handle = NULL;
		if (0 == strcmp(mode, "ci"))
			status = ydb_ci(arg);
		else if (0 == strcmp(mode, "cip"))
			status = ydb_cip(&ci);
		else if (0 == strcmp(mode, "cist"))
			status = ydb_ci_t(YDB_NOTTP, &errstr, arg);
		else
			status = ydb_cip_t(YDB_NOTTP, &errstr, &ci);
		report(mode, status);
		report(st ? "ydb_get_st()" : "ydb_get_s()", get("^n", "1"));
	} else if ((0 == strcmp(mode, "json")) || (0 == strcmp(mode, "jsonst")))
	{
		for (i = 0; 2 > i; i++)
		{
			delete(i ? "^h" : "l");
			report(i ? "decode into ^h" : "decode into l", decode(i ? "^h" : "l", JSONTEXT));
			status = encode(i ? "^h" : "l", 0, NULL);
			if (YDB_OK == status)
				printf("encode of %s returned 0: %s\n", i ? "^h" : "l", json);
			else
				report(i ? "encode of ^h" : "encode of l", status);
		}
		set("l", "c", "1");
		report("set of l(\"c\",\"\")", set_c_null());
		report("encode of l with both l(\"c\") and l(\"c\",\"\")", encode("l", 0, NULL));
	} else if ((0 == strcmp(mode, "errors")) || (0 == strcmp(mode, "errorsst")))
	{
		set("^n", "1", "1");
		report("decode of JSON that is not valid", decode("t", "{\"a\":"));
		report(st ? "ydb_get_st()" : "ydb_get_s()", get("^n", "1"));
		report("encode of an undefined local variable", encode("u", 0, NULL));
		report(st ? "ydb_get_st()" : "ydb_get_s()", get("^n", "1"));
		delete("^u");
		report("encode of an undefined global variable", encode("^u", 0, NULL));
		report(st ? "ydb_get_st()" : "ydb_get_s()", get("^n", "1"));
		YDB_LITERAL_TO_BUFFER("a", &subs[0]);
		YDB_LITERAL_TO_BUFFER("1", &subs[1]);
		report("encode of the undefined node ^u(\"a\",1)", encode("^u", 2, subs));
		report(st ? "ydb_get_st()" : "ydb_get_s()", get("^n", "1"));
	} else if ((0 == strcmp(mode, "tprestart")) || (0 == strcmp(mode, "tpencode")) || (0 == strcmp(mode, "tpdecode")))
	{
		if (0 == strcmp(mode, "tprestart"))
			trigger_act("restart");
		else
		{
			delete("^b");
			for (i = 1; 200 >= i; i++)
			{
				snprintf(sub, sizeof(sub), "%d", i);
				snprintf(val, sizeof(val), "%100d", i);
				set("^b", sub, val);
			}
		}
		status = ydb_tp_s(tpfn, NULL, "BATCH", 0, NULL);
		printf("ydb_tp_s() of %s returned %d after %d tries; on the first, the call returned %s\n", mode, status, tries,
			(YDB_TP_RESTART == first) ? "YDB_TP_RESTART" : "another status");
	} else
		printf("FAIL : unknown mode %s\n", mode);
	return 0;
}
