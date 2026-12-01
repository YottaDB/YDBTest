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
# Called once at the end of a distributed run (-distributed option) by the script that com/submit.awk generates.
# Logs a NOTRUN_<file>_<host> line for every test of this instance that some other instance ran
# (or that no instance picked), in the same files and format that com/write_logs.csh uses for a NOTRUN test.
#
# $1 : list of the tests of this instance, one "<testname> <test>" pair per line, in submission order
# $2 : list of the tests this instance ran, one testname per line
# $3 : control file (on the controller) that records which host picked each test

set distlist = "$1"
set distran = "$2"
set controlfile = "$3"

set short_host = "$HOST:r:r:r:r"
set format = "%Y.%m.%d.%H.%M.%S.%Z"
set timestamp = `date +"$format"`
set distpicked = ${TMP_FILE_PREFIX}_distpicked
set distnotrun = ${TMP_FILE_PREFIX}_distnotrun

$test_distributed_srvr "cat $controlfile" >&! $distpicked
touch $distran

# Output one "<testname> <test> NOTRUN_<file>_<status>" line per test, where <status> is "_<host>_" for a test
# that <host> picked first, and "__" for a test that no instance picked.
set notrun_prog = 'FILENAME == ARGV[1] {if (!($1 in who)) who[$1] = $3; next} FILENAME == ARGV[2] {ran[$1] = 1; next} !($1 in ran) {print $1, $2, prefix "_" who[$1] "_"}'
$tst_awk -v prefix="NOTRUN_${test_distributed:t}_" "$notrun_prog" $distpicked $distran $distlist >&! $distnotrun

if (! -z $distnotrun) then
	# Same awk arguments as com/write_logs.csh
	set awk_args = "-v isset_gtm_trace_gbl_name=$?gtm_trace_gbl_name"
	if ($?gtm_autorelink_keeprtn) then
		set keeprtn_bool = `$gtm_exe/mumps -run check^randbool $gtm_autorelink_keeprtn`
	else
		set keeprtn_bool = 'undef'
	endif
	set awk_args = "$awk_args -v keeprtn_bool=$keeprtn_bool"
	$tst_awk '{printf "00:00:00:00\t%s  %s\n", $1, $3}' $distnotrun | $tst_awk -f $gtm_tst/com/log_report.awk $awk_args >>! $tst_dir/$gtm_tst_out/report.txt
	# The tests.out line has the test name and the first number of the testname (e.g. "basic_0" for "basic_0_1")
	set log_lines = ${TMP_FILE_PREFIX}_distnotrun_log_lines
	set line_prog = '{num = $1; if (match($1, "^" $2 "_[0-9]*")) num = substr($1, RSTART, RLENGTH); print ts "," host "," user "," ver "," image "," num "," src "," $3}'
	$tst_awk -v ts="$timestamp" -v host="$short_host" -v user="$USER" -v ver="$tst_ver" -v image="$tst_image" -v src="$tst_src" "$line_prog" $distnotrun >&! $log_lines.base
	$tst_awk -f $gtm_tst/com/log_line.awk -e '{print ""}' $log_lines.base | $tst_awk -v lfe="$LFE" '{print $0 "," lfe}' >&! $log_lines
	if (! $?test_dont_log_tests_out) cat $log_lines >>! $tst_dir/$gtm_tst_out/tests.out
	set testresults = $ggdata/tests/testresults/testresults.csv_$short_host
	if ($?testresults_log) then
		if (-w $testresults) cat $log_lines >>! $testresults
	endif
	rm -f $log_lines $log_lines.base
endif
rm -f $distpicked $distnotrun
