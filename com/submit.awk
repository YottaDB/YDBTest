#################################################################
#								#
# Copyright 2002, 2014 Fidelity Information Services, Inc	#
#								#
# Copyright (c) 2018-2026 YottaDB LLC and/or its subsidiaries.	#
# All rights reserved.						#
#								#
#	This source code contains the intellectual property	#
#	of its copyright holder(s), and is made available	#
#	under a license.  If you do not know the terms of	#
#	the license, please stop and do not read further.	#
#								#
#################################################################
BEGIN {
	print "#####################################"
	print "umask 002"
	print "set stat = 0"
	print "set short_host = $HOST:r:r:r:r"
	print "if ($?test_no_background && ($tst_stdout == 0)) echo The rough results:"
	print "if ($?test_no_background && ($tst_stdout == 0)) echo If there are other errors after the end of the test, these results might be wrong."
	# Setting $SHELL to /usr/local/bin/tcsh because tcsh is the only supported shell for the test system and it needs to be the default/login shell
	# or else tests that use ZSYSTEM might fail
	# e.g., "basic" test fails, when $SHELL is not set correctly, because of the command `ZSYSTEM "echo tracing fifo2 "_$job_" >>&! dbx_c_stack_trace_fifo2.trace"`
	# which in turn fails because the bash shell(default shell) encounters >>&! which is tcsh syntax
	print "setenv SHELL /usr/local/bin/tcsh"
	gtm_tst_out = ENVIRON["gtm_tst_out"]
	distributed = ("test_distributed" in ENVIRON)
	if (distributed)
	{	# A distributed run asks the controller for the next test to run and jumps to the block of that test.
		# The controller picks from the list of tests of this instance (one per line, in submission order).
		# Each test block ends with a jump back to dist_next. When no test is left, the run jumps to dist_done.
		distlist = ENVIRON["run_all"] "_distlist"
		printf "" > distlist
		print "set controlfile = ${test_distributed}.picked"
		print "set distlist = ${test_distributed}.list_${short_host}_$$"
		# An instance that is killed leaves its list on the controller. Remove the lists of this host
		# whose instance (the process id at the end of the list name) no longer exists.
		print "set dist_stale = ()"
		print "foreach dist_old (`$test_distributed_srvr \"ls ${test_distributed}.list_${short_host}_*\" |& $tst_awk '/[.]list_/'`)"
		print "	set dist_oldpid = `echo $dist_old | $tst_awk -F_ '{print $NF}'`"
		print "	ps -p $dist_oldpid >& /dev/null"
		print "	if ($status) set dist_stale = ($dist_stale $dist_old)"
		print "end"
		print "if ($#dist_stale) $test_distributed_srvr \"rm -f $dist_stale\""
		print "$tst_awk '{print $1}' " distlist " | $test_distributed_srvr \"cat >! $distlist\""
		print "dist_next:"
		print "set dist_tries = 0"
		print "dist_retry:"
		print "set dist_pick = (`$test_distributed_srvr \"$gtm_tst/com/distributed_test_pick.csh picknext $distlist $controlfile $short_host $gtm_tst\"` none none)"
		print "if (\"NONE\" == \"$dist_pick[1]\") goto dist_done"
		print "if (\"NEXT\" != \"$dist_pick[1]\") then"
		print "	# The pick did not happen (for example the ssh to the controller failed). Retry for up to 5 minutes."
		print "	@ dist_tries++"
		print "	if (60 < $dist_tries) then"
		print "		echo `date` TEST-E-DISTRIBUTED, could not pick the next test from the controller, will not run anymore tests"
		print "		goto dist_done"
		print "	endif"
		print "	sleep 5"
		print "	goto dist_retry"
		print "endif"
		print "echo $dist_pick[2] >>! ${run_all}_distran"
		print "goto dist_$dist_pick[2]"
	}
      }
$1 !~ /#/ {testname = $2 "_" $1
 if (distributed)
 {
	print testname, $2 > distlist
	print "dist_" testname ":"
 }
 print "unsetenv test_replic"
 print "unsetenv test_gtm_gtcm_one"
 print "setenv tst "  $2
 print "setenv testname " testname
 print "setenv tst_general_dir $tst_dir/" gtm_tst_out "/" testname
 print "setenv tst_working_dir $tst_dir/" gtm_tst_out "/" testname "/tmp"
 print "setenv tst_num " tst_num++
# The below will be able to check only primary test output directory.
# check_space.csh relies on cleanup.csh for various locations (replic, multi-host etc) but cleanup.csh wouldn't be created at this point in time
# It's a preventive measure to exit from continuing further if primary output area is full (say /testarea1)
 print "$gtm_tst/com/check_space.csh submit >&! ${TMP_FILE_PREFIX}_call_check_space.out"
 print "if ($status) then"
 print "   echo `date` TEST-E-SPACE, will not run anymore tests due to lack of space in primary testarea"
 print "   exit 50"
 print "endif"
 # -p enables that two directories are created at the same time, test and test/tmp
 if ("HOST_HP-UX_IA64" == osmachtype)
 {
	 print "$mkdir $tst_general_dir"
	 print "$mkdir $tst_working_dir"
 } else  print "\\mkdir -p $tst_working_dir"
 print "\\chmod g+w $tst_working_dir"
 print "cd $tst_working_dir"
 replic=0
 gtcm=0
 unnice=0
 # Using 'nice' on z/OS requires onerous setup on the mainframe side of the z/OS world, skip it.
 if ("OS/390" == ENVIRON["HOSTOS"]) unnice=1
 for (i=3; i<=NF; i++)
   { option=process($i,"correct")
     printf "setenv "
     printf process(option,"option_name") " "
     print option
     if (option ~ /^REPL/)	replic=1	#plain vanilla replication
     if (option ~ /^MULTISITE/)	replic=2	#multisite replication
     if (option ~ /^GT[^C]?CM/)	gtcm=1
     if (option ~ /^UNNI/)	unnice=1
    }

 if (replic)
  { print "setenv test_replic 1"
    if (2 == replic) print "setenv test_replic MULTISITE"
  }
 if (gtcm)
     print "setenv test_gtm_gtcm_one"

 if (!unnice) printf "nice +" ENVIRON["gtm_test_nice_level"]
 if (ENVIRON["tst_stdout"] > 0)
    printf " $tst_tcsh $gtm_tst/com/submit_test.csh |& tee $tst_general_dir/$tst.log"
 else
    printf " $tst_tcsh $gtm_tst/com/submit_test.csh >& $tst_general_dir/$tst.log"
 if (ENVIRON["test_want_concurrency"]=="yes") printf " &"
 printf "\n"
 print "set teststat = $status"
 print "if ($?test_distributed) then"
 print "	if ($teststat == 0) then"
 print"			set log_line_stat = PASSED"
 print "	else"
 print"			set log_line_stat = FAILED"
 print "	endif"
 print "	set donefile = ${test_distributed}.done"
 print "	# Note down in the file that this test is done"
 print "	$test_distributed_srvr \"$gtm_tst/com/distributed_test_pick.csh donetest $testname $short_host $log_line_stat $donefile $gtm_tst\""
 print "endif"
 print "if ($teststat != 0 ) set stat = $teststat"
 print "if ($?test_no_background) then"
 print "  set res=PASSED"
 print "  if ($teststat != 0 ) set res=FAILED"
 print "  echo `date` $res $tst"
 print "endif"
 print "cd $tst_dir/" gtm_tst_out
 if (distributed) print "goto dist_next"
}
END {
	if (distributed)
	{
		close(distlist)
		print "dist_done:"
		print "$gtm_tst/com/distributed_test_notrun.csh " distlist " ${run_all}_distran $controlfile"
	}
}
