#!/usr/local/bin/tcsh -f
#################################################################
#								#
# Copyright (c) 2026 YottaDB LLC and/or its subsidiaries.	#
# All rights reserved.						#
#								#
#	This source code contains the intellectual property	#
#	of its copyright holder(s), and is made available	#
#	under a license.  If you do not know the terms of	#
#	the license, please stop and do not read further.	#
#								#
#################################################################

echo "#--------------------------------------------------------------------------------------------------------------------#"
echo '# [YDB#1448] SimpleAPI calls, ZYDECODE, and ZYENCODE in triggers, and ZYDECODE and ZYENCODE with the SimpleThreadAPI #'
echo "#--------------------------------------------------------------------------------------------------------------------#"
echo
echo '# ydb_decode_s() and ydb_encode_s(), which ZYDECODE and ZYENCODE called, did part of their work with ydb_data_s(),'
echo '# ydb_get_s(), ydb_node_next_s(), ydb_set_s(), ydb_subscript_next_s(), and ydb_subscript_previous_s(), which skipped'
echo '# their nesting checks for those calls. So a SimpleAPI call in a trigger that ydb_decode_s() or ZYDECODE fired ran'
echo '# nested instead of getting SIMPLEAPINEST, or the process died with a SIG-11, and a call in a trigger that ZYENCODE'
echo '# fired when it stored its JSON in a global was taken for one of its own. ZYDECODE and ZYENCODE also got'
echo '# SIMPLEAPINOTALLOWED in a process that uses the SimpleThreadAPI.'
echo '#'
echo '# A SET trigger on ^x, which ydb_set_s(), ydb_decode_s(), and ZYDECODE fire, and one on ^t, which ZYENCODE fires when it'
echo '# stores its JSON in ^t, run the label of ydb1448nest.m that ^act names. ydb1448main is a C program that uses the'
echo '# SimpleAPI, or the SimpleThreadAPI in its modes that end in st, and ydb1448xc.c has the external calls that the trigger'
echo '# code and the call-in cizyget make.'
echo

$gtm_tst/com/dbcreate.csh mumps >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
set inref = $gtm_tst/$tst/inref
$gt_cc_compiler $gtt_cc_shl_options -I$ydb_dist $inref/ydb1448xc.c
$gt_ld_shl_linker ${gt_ld_option_output}libydb1448xc${gt_ld_shl_suffix} $gt_ld_shl_options ydb1448xc.o $gt_ld_syslibs >& libydb1448xc.map
$gt_cc_compiler $gtt_cc_shl_options -I$ydb_dist $inref/ydb1448main.c
$gt_ld_linker $gt_ld_option_output ydb1448main $gt_ld_options_common ydb1448main.o $gt_ld_sysrtns $ci_ldpath$ydb_dist -L$ydb_dist $tst_ld_yottadb $gt_ld_syslibs >& ydb1448main.map
echo "$PWD/libydb1448xc${gt_ld_shl_suffix}" > ydb1448.xc
cat >> ydb1448.xc << EOF
nodenext: void nodenext()
get: void get()
decode: void decode()
encode: void encode()
nodenextst: void nodenextst()
getst: void getst()
EOF
setenv ydb_xc $PWD/ydb1448.xc
cat > ydb1448.ci << EOF
cizy: void cizy^ydb1448nest()
cizyget: void cizyget^ydb1448nest()
vars: void vars^ydb1448nest()
errors: void errors^ydb1448nest()
EOF
setenv ydb_ci $PWD/ydb1448.ci
$ydb_dist/yottadb -run trigger^ydb1448nest >& trigger.out

echo '# Stage 1 : SimpleAPI calls in a trigger that an M SET fires, and in one that ydb_set_s() fires'
echo '# Before the fix : the same results (this stage is a control)'
echo '# With the fix   : expect ydb_node_next_s() to run in the trigger that the M SET fires, and SIMPLEAPINEST from'
echo '#                  ydb_node_next_s() and ydb_get_s() in the trigger that ydb_set_s() fires'
echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do set^ydb1448nest("nodenext")'"'"
$ydb_dist/yottadb -run %XCMD 'do set^ydb1448nest("nodenext")'
foreach label (nodenext get)
	echo '# Command : ./ydb1448main set '$label
	./ydb1448main set $label
end
echo

echo '# Stage 2 : SimpleAPI calls in a trigger that ZYDECODE fires, and in one that ydb_decode_s() fires, for each of the 2'
echo '#           nodes they set, and ydb_decode_s() in a trigger that an M SET fires (a control)'
echo '# Before the fix : in both triggers, ydb_node_next_s() died with a SIG-11 and ydb_get_s() ran. ydb_decode_s() ran in the'
echo '#                  trigger that ZYDECODE fires, after which the process died with a SIG-11, and in the trigger that'
echo '#                  ydb_decode_s() fires, it got SIMPLEAPINEST naming itself as the call it nested in. Debug builds'
echo '#                  failed an assert in the ydb_node_next_s() and ydb_decode_s() cases, except the control.'
echo '# With the fix   : expect SIMPLEAPINEST from each call, naming ydb_set_s() as the call it nested in, and ZYDECODE or'
echo '#                  ydb_decode_s() to go on'
foreach label (nodenext get decode)
	echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do zydecode^ydb1448nest("'$label'")'"'"
	$ydb_dist/yottadb -run %XCMD 'do zydecode^ydb1448nest("'$label'")'
	echo '# Command : ./ydb1448main decode '$label
	./ydb1448main decode $label
end
echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do set^ydb1448nest("decode")'"'"
$ydb_dist/yottadb -run %XCMD 'do set^ydb1448nest("decode")'
echo

echo '# Stage 3 : ZYDECODE in a trigger that ZYDECODE fires, ZYDECODE and ZYENCODE in one that ydb_decode_s() or ydb_set_s()'
echo '#           fires, and ZYENCODE in a trigger that an M SET fires (a control)'
echo '# Before the fix : the same result for ZYDECODE in a trigger that ZYDECODE fires. In the triggers that ydb_decode_s()'
echo '#                  and ydb_set_s() fire, the command ran, and so did the ydb_get_s() after ZYDECODE, though Debug builds'
echo '#                  failed an assert in the triggers that ydb_decode_s() fires.'
echo '# With the fix   : expect BADZYENZYDENEST for ZYDECODE in a trigger that ZYDECODE fires, ZYENCODE to run in a trigger'
echo '#                  that an M SET fires, and ZYDECODEINCOMPL or ZYENCODEINCOMPL with SIMPLEAPINEST for a command in a'
echo '#                  trigger that ydb_decode_s() or ydb_set_s() fires, and in the one that ydb_set_s() fires,'
echo '#                  SIMPLEAPINEST from ydb_get_s() after ZYDECODE'
echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do zydecode^ydb1448nest("zydecodey")'"'"
$ydb_dist/yottadb -run %XCMD 'do zydecode^ydb1448nest("zydecodey")'
foreach args ("decode zydecodey" "decode zyencodel" "set zydecodeget" "set zyencodel")
	echo "# Command : ./ydb1448main $args"
	./ydb1448main $args
end
echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do set^ydb1448nest("zyencodel")'"'"
$ydb_dist/yottadb -run %XCMD 'do set^ydb1448nest("zyencodel")'
echo

echo '# Stage 4 : SimpleThreadAPI calls in a trigger that ydb_set_st() or ydb_decode_st() fires, ZYDECODE in a trigger that'
echo '#           ydb_set_st() fires, ydb_get_s() after ydb_decode_st() (a control), ZYDECODE and ZYENCODE in M code that'
echo '#           ydb_ci(), ydb_cip(), ydb_ci_t(), and ydb_cip_t() call, and ZYDECODE, then an external call that calls'
echo '#           ydb_get_st(), in M code that ydb_ci_t() and ydb_cip_t() call'
echo '# Before the fix : ydb_node_next_st() in a trigger that ydb_decode_st() fires died with a SIG-11, or failed an assert in'
echo '#                  Debug builds, and ydb_get_st() there ran. ZYDECODE in a trigger that ydb_set_st() fires got'
echo '#                  SIMPLEAPINOTALLOWED in place of SIMPLEAPINEST, or failed an assert in Debug builds, and ZYDECODE in M'
echo '#                  code that ydb_ci_t() or ydb_cip_t() called got SIMPLEAPINOTALLOWED.'
echo '# With the fix   : expect SIMPLEAPINEST from each call in a trigger, ZYDECODEINCOMPL with SIMPLEAPINEST from ZYDECODE in'
echo '#                  a trigger that ydb_set_st() fires, SIMPLEAPINOTALLOWED from ydb_get_s() in a SimpleThreadAPI process,'
echo '#                  and ZYDECODE and ZYENCODE, and the ydb_get_s() or ydb_get_st() after each call-in, to work'
foreach args ("setst nodenextst" "decodest nodenextst" "setst getst" "decodest getst" "setst zydecodey" "mixst" \
		"ci cizy" "cip cizy" "cist cizy" "cipst cizy" "cist cizyget" "cipst cizyget")
	echo "# Command : ./ydb1448main $args"
	./ydb1448main $args
end
echo

echo '# Stage 5 : $QUERY() and SimpleAPI calls in a trigger that ZYENCODE fires when it stores its JSON in ^t'
echo '# Before the fix : $QUERY(^n) got LVUNDEF, or failed an assert in Debug builds, and ydb_encode_s() died with a SIG-11'
echo '# With the fix   : expect $QUERY() of a global variable and of a local variable to work, and both ydb_get_s() and'
echo '#                  ydb_encode_s() to run in the trigger'
foreach label (query get encode)
	echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do zyencode^ydb1448nest("'$label'")'"'"
	$ydb_dist/yottadb -run %XCMD 'do zyencode^ydb1448nest("'$label'")'
end
echo

echo '# Stage 6 : ZYENCODE and ZYDECODE with each kind of source and target, in M and in M code that ydb_ci_t() calls, and'
echo '#           ZYDECODE, ZYENCODE, ydb_decode_s(), ydb_encode_s(), and their SimpleThreadAPI versions with every kind of'
echo '#           JSON value, and with a node that JSON cannot hold'
echo '# Before the fix : the same results, except that ZYENCODE in M code that ydb_ci_t() called got SIMPLEAPINOTALLOWED'
echo '# With the fix   : expect the same results from M and from ydb_ci_t(), JANSSONENCODEERROR for the node that JSON cannot'
echo '#                  hold, and each kind of JSON value to come back as it was decoded'
echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do vars^ydb1448nest'"'"
$ydb_dist/yottadb -run %XCMD 'do vars^ydb1448nest'
echo '# Command : ./ydb1448main cist vars'
./ydb1448main cist vars
echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do json^ydb1448nest'"'"
$ydb_dist/yottadb -run %XCMD 'do json^ydb1448nest'
foreach mode (json jsonst)
	echo '# Command : env ydb_lvnullsubs=1 ./ydb1448main '$mode
	env ydb_lvnullsubs=1 ./ydb1448main $mode
end
echo

echo '# Stage 7 : errors in ZYDECODE, ZYENCODE, ydb_decode_s(), ydb_encode_s(), and their SimpleThreadAPI versions, in M, and'
echo '#           in M code that ydb_ci() and ydb_ci_t() call, each followed by the same command, ydb_get_s(), or ydb_get_st()'
echo '# Before the fix : the same results, except that in M code that ydb_ci_t() called, ZYDECODE got SIMPLEAPINOTALLOWED in'
echo '#                  place of JANSSONINVALIDJSON, and the call-in stopped, and LVUNDEF and GVUNDEF from ydb_encode_s()'
echo '#                  and ydb_encode_st() named no variable'
echo '# With the fix   : expect each error, with LVUNDEF and GVUNDEF naming the variable or node, then what follows it to work'
echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do errors^ydb1448nest'"'"
$ydb_dist/yottadb -run %XCMD 'do errors^ydb1448nest'
foreach args ("ci errors" "cist errors" "errors" "errorsst")
	echo "# Command : ./ydb1448main $args"
	./ydb1448main $args
end
echo

echo '# Stage 8 : TP restarts: ZYDECODE and ZYENCODE in a transaction whose trigger restarts it, ydb_decode_s() in ydb_tp_s()'
echo '#           whose trigger restarts it, and ZYENCODE, ZYDECODE, ydb_encode_s(), and ydb_decode_s() in a transaction that'
echo '#           restarts because another process changed a block that the transaction had read'
echo '# Before the fix : ZYDECODE in a transaction whose trigger restarted it restarted it twice, or failed an assert in Debug'
echo '#                  builds, and the other cases had the same results'
echo '# With the fix   : expect each transaction to restart once ($TRESTART=1, or 2 tries of ydb_tp_s()), from within the'
echo '#                  command or call, which does not finish on the first try'
foreach cmd (zydecode zyencode)
	echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do tprestart^ydb1448nest("'$cmd'")'"'"
	$ydb_dist/yottadb -run %XCMD 'do tprestart^ydb1448nest("'$cmd'")'
end
echo '# Command : ./ydb1448main tprestart'
./ydb1448main tprestart
foreach args ('"zyencode",0' '"zyencode",1' '"zydecode",0')
	echo '# Command : $ydb_dist/yottadb -run %XCMD '"'"'do blkmod^ydb1448nest('$args')'"'"
	$ydb_dist/yottadb -run %XCMD 'do blkmod^ydb1448nest('$args')'
end
foreach args ("tpencode 1" "tpencode 200" "tpdecode 1")
	echo "# Command : ./ydb1448main $args"
	./ydb1448main $args
end
echo

echo '# Stage 9 : ZYENCODE of a local and a global variable with a "" subscript, with GT.M null collation, where ZYENCODE'
echo '#           calls ydb_subscript_previous_s() to tell an array from an object'
echo '# Before the fix : the same results'
echo '# With the fix   : expect the JSON in collation order, and $QUERY() of the "" node to give the first node'
echo '# Command : $gtm_tst/com/dbcreate.csh mumps 1 -null_subscripts=TRUE -nostdnull (in gtmcoll)'
mkdir gtmcoll
cd gtmcoll
$gtm_tst/com/dbcreate.csh mumps 1 -null_subscripts=TRUE -nostdnull >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
echo '# Command : env ydb_lct_stdnull=0 $ydb_dist/yottadb -run nullcoll^ydb1448nest'
env ydb_lct_stdnull=0 $ydb_dist/yottadb -run nullcoll^ydb1448nest
$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed in gtmcoll. Output follows."
	cat dbcheck.out
endif
cd ..

$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
