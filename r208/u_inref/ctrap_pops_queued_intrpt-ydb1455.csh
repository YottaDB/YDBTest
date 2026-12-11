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

echo "#---------------------------------------------------------------------------------------------------------------------#"
echo '# [YDB#1455] Test a CTRAP that pops a queued MUPIP INTRPT does not lose the MUPIP INTRPT or leave events stuck        #'
echo '# A process sets <CTRL-C> as a CTRAP character, a $ZINTERRUPT, and a $ZTIMEOUT that expires during a long ZCOMPILE    #'
echo '# (which does not act on events before it ends), so the ztimeout event waits for the next M line. During the          #'
echo '# ZCOMPILE, an expect script types <CTRL-C> and then sends a MUPIP INTRPT, so the ctrap event and the jobinterrupt    #'
echo '# event are queued behind the ztimeout event, the jobinterrupt event at the head of the queue. The $ZTIMEOUT vector   #'
echo '# then waits 3 seconds without a HANG and without anything that pops the event queue, and the expect script types a   #'
echo '# second <CTRL-C>, which pops the jobinterrupt event. A later MUPIP INTRPT goes to the process after the CTRAP error. #'
echo '#   Case 1 : no other event. Before the fix, the popped jobinterrupt event was lost, and $ZINTERRUPT ran only for     #'
echo '#            the later MUPIP INTRPT.                                                                                  #'
echo '#   Case 2 : the window is resized (with a SIGWINCH device parameter) before the first <CTRL-C>, so a sigwinch        #'
echo '#            event is queued ahead of the ctrap event. Before the fix, a Debug build failed an assert, and a Release  #'
echo '#            build acted on no event until the next HANG.                                                             #'
echo '# With the fix, $ZINTERRUPT runs in the $ZTIMEOUT vector for the first MUPIP INTRPT, and again for the later one.     #'
echo "#---------------------------------------------------------------------------------------------------------------------#"
echo

cp $gtm_tst/$tst/inref/ydb1455.m .
# A random gtmdbglvl that checks the storage chain on each malloc makes the ZCOMPILE of big.m many times slower, past the
# waits of the expect script, so turn storage checking off
unsetenv gtmdbglvl ydb_dbglvl
echo '# Create big.m, a routine of 200000 lines, for the ZCOMPILE that runs while the events arrive'
seq 1 200000 | $tst_awk '{printf "\tset x%d=%d+$length(\"abcdefghij\")*%d write:x%d<0 \"neg\",!\n",$1,$1,$1,$1}' > big.m
foreach case (1 2)
	echo
	echo "# Case $case : run [expect ctrap_pops_queued_intrpt-ydb1455.exp $case]"
	mkdir case$case
	cd case$case
	ln -s ../big.m big.m
	# Use .outx (not .out) file names so the test framework error scan does not pick up raw expect output
	(expect -d $gtm_tst/$tst/u_inref/ctrap_pops_queued_intrpt-ydb1455.exp $case > expect.outx) >& expect.dbg
	echo "# Case $case : expect no TEST-E-FAIL and no fatal error in the expect output"
	$grep -aE 'TEST-E-FAIL|-F-' expect.outx | sort -u
	echo "# Case $case : show result.txt, which the process writes at the end"
	cat result.txt
	echo "# Case $case : check that there is no fatal error file and no core file"
	set nonomatch
	set files = (YDB_FATAL_ERROR* GTM_FATAL_ERROR* core*)
	unset nonomatch
	if ("$files" == "YDB_FATAL_ERROR* GTM_FATAL_ERROR* core*") then
		echo "PASS"
	else
		echo "FAIL : found $files"
	endif
	rm -f big.o
	cd ..
end
rm -f big.m big.o
