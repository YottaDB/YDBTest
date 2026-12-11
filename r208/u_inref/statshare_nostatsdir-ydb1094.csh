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
echo "#----------------------------------------------------------------------------------------------------#"
echo '# [YDB#1094] VIEW "STATSHARE" after a reference to ^%YGS, when the statistics database cannot be     #'
echo '# created, turns off statistics for the region and no longer leaves ^%YGS mapped to a region that is #'
echo '# not open                                                                                           #'
echo "#----------------------------------------------------------------------------------------------------#"
echo
echo '# gtm_statsdir names a directory that does not exist, so the statistics database of region DEFAULT'
echo '# cannot be created. A reference to ^%YGS then turns off statistics for the region and maps ^%YGS to'
echo '# region DEFAULT. Without the fix, a later VIEW "STATSHARE" mapped ^%YGS to the statistics database'
echo '# region before trying to open that region, and left ^%YGS mapped to that region when the open failed.'
echo '# The next reference to ^%YGS, inside VIEW "STATSHARE" or after it, then used a region that was not'
echo '# open. With the fix, VIEW "STATSHARE" opens the statistics database region first, and leaves ^%YGS'
echo '# mapped to region DEFAULT when the open fails.'
echo '# Each stage runs in a new process with statistics sharing off at process startup (gtm_statshare'
echo '# not set), and prints PASS or FAIL for each check.'
echo

# Each stage sets the statistics environment itself
# Both gtm_statsdir and ydb_statsdir are set below, as ydb_statsdir takes precedence, and GT.M uses only gtm_statsdir
unsetenv gtm_statshare ydb_statshare gtm_statsdir ydb_statsdir
$gtm_tst/com/dbcreate.csh mumps >&! dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
cp $gtm_tst/$tst/inref/ydb1094.m .
mkdir statsdir_exists

foreach stage (1 2 3 4)
	switch ($stage)
	case 1:
		set statsdir = $PWD/statsdir_missing
		set label = ygsviewygs
		set args = "0 0"
		echo '# Stage 1 : gtm_statsdir names a directory that does not exist. $DATA(^%YGS), VIEW "STATSHARE",'
		echo '#           then $DATA(^%YGS). Expect statistics to stay off for region DEFAULT, and $DATA(^%YGS)'
		echo '#           to be 0.'
		echo '# Before the fix : a Debug build failed an assert (lclReg->open) in gv_bind_name.c inside the VIEW'
		echo '#                  "STATSHARE". In a Release build, $VIEW("STATSHARE","DEFAULT") was 1, so the'
		echo '#                  first PASS line below was a FAIL line, and the process was killed by a signal 11'
		echo '#                  (SIG-11) at the second $DATA(^%YGS).'
		breaksw
	case 2:
		set statsdir = $PWD/statsdir_missing
		set label = ygsviewx
		set args = "0"
		echo '# Stage 2 : gtm_statsdir names a directory that does not exist. $DATA(^%YGS), VIEW "STATSHARE",'
		echo '#           then SET ^x=1 and $DATA(^x). Expect statistics to stay off for region DEFAULT, and'
		echo '#           the update of ^x to work.'
		echo '# Before the fix : a Debug build failed an assert (lclReg->open) in gv_bind_name.c inside the VIEW'
		echo '#                  "STATSHARE". In a Release build, $VIEW("STATSHARE","DEFAULT") was 1, so the'
		echo '#                  first PASS line below was a FAIL line.'
		breaksw
	case 3:
		set statsdir = $PWD/statsdir_missing
		set label = viewygs
		set args = "0 0"
		echo '# Stage 3 : gtm_statsdir names a directory that does not exist. VIEW "STATSHARE", then'
		echo '#           $DATA(^%YGS), with no reference to ^%YGS before the VIEW "STATSHARE". Expect'
		echo '#           statistics to be off for region DEFAULT, and $DATA(^%YGS) to be 0.'
		echo '# Before the fix : this stage passed, with the output below.'
		breaksw
	case 4:
		set statsdir = $PWD/statsdir_exists
		set label = ygsviewygs
		set args = "1 10"
		echo '# Stage 4 : gtm_statsdir names a directory that exists. $DATA(^%YGS), VIEW "STATSHARE", then'
		echo '#           $DATA(^%YGS). Expect statistics to be on for region DEFAULT, and $DATA(^%YGS) to be'
		echo '#           10, as the VIEW "STATSHARE" adds the record of this process to ^%YGS.'
		echo '# Before the fix : this stage passed, with the output below.'
		breaksw
	endsw
	setenv gtm_statsdir $statsdir
	setenv ydb_statsdir $statsdir
	echo '# Command : $gtm_exe/mumps -run '"$label^ydb1094 $args"', with gtm_statsdir set to '"$statsdir:t"
	$gtm_exe/mumps -run $label^ydb1094 $args
	echo
end
unsetenv gtm_statsdir ydb_statsdir
$gtm_tst/com/dbcheck.csh >&! dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
