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

echo "#-----------------------------------------------------------------------------------------------------------------------#"
echo '# Test the object file of a routine carries the timeout literal of a command without a timeout                          #'
echo '# A READ, LOCK, OPEN, JOB, ZALLOCATE or ZDEALLOCATE without a timeout compiles a literal for "no timeout"               #'
echo '# (literal_notimeout in sr_port/mtables.c), whose string is a constant of YottaDB, outside the stringpool of the        #'
echo '# compile. The object file has the text of each literal whose string is in that stringpool, and an offset into that     #'
echo '# text for each literal. The number of the literal is 922337.203, and the compile makes one literal of the timeout      #'
echo '# literal and a literal of the routine with an equal number (up to the fourth literal of a Debug build, or the 32nd of  #'
echo '# a Release build), or with an equal string (from then on).                                                             #'
echo '# The subtest compiles a routine for each of those commands, one with a READ without a timeout among 40 other literals  #'
echo '# and then the literal "685477580922337203", and one with an OPEN without a timeout and then the literal 922337.203,    #'
echo '# with -dynamic_literals and with -nodynamic_literals, checks that the object file has the string of the timeout        #'
echo '# literal (922337.203) once, and runs the routine, which checks the strings and numbers of those two literals.          #'
echo '# Before the fix : the object file does not have the string of the timeout literal, and the literal has an offset that  #'
echo '#                  points outside the text of the literals (a stringpool garbage collection during the command could    #'
echo '#                  then fail an assert in stp_gcol_src.h in a Debug build). The string of the timeout literal is        #'
echo '#                  685477580922337203, so the literal 922337.203 gets a string of 18 bytes at that offset (a WRITE of   #'
echo '#                  the literal fails with ENO14 or writes arbitrary bytes in a Release build), and the literal          #'
echo '#                  "685477580922337203" gets the number 922337.203                                                      #'
echo '# With the fix   : the object file has the string 922337.203 once, each routine runs, and the two literals have their   #'
echo '#                  own strings and numbers                                                                              #'
echo "#-----------------------------------------------------------------------------------------------------------------------#"
echo
# The subtest chooses the literal qualifier of each compile, so no qualifiers from the environment
unsetenv gtmcompile ydb_compile
echo "unsetenv gtmcompile ydb_compile"	>> settings.csh
$gtm_tst/com/dbcreate.csh mumps >&! dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
echo '# Command : $gtm_dist/mumps -run gen^notimeoutlit'
$gtm_dist/mumps -run gen^notimeoutlit
foreach qual (-dynamic_literals -nodynamic_literals)
	foreach rtn (nrread nrlock nropen nrjob nrzalloc nrzdealloc nrmanylit nrmerge)
		echo
		rm -f $rtn.o
		echo "# Command : "'$gtm_dist/mumps'" $qual $rtn.m"
		$gtm_dist/mumps $qual $rtn.m
		set count = `$grep -a -c -F 922337.203 $rtn.o`
		if (1 == $count) then
			echo "PASS : $rtn.o has the string of the timeout literal once"
		else
			echo "FAIL : $rtn.o has the string of the timeout literal $count times, not once"
		endif
		echo "# Command : "'$gtm_dist/mumps'" -run $rtn"
		$gtm_dist/mumps -run $rtn
	end
end
$gtm_tst/com/dbcheck.csh >&! dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
