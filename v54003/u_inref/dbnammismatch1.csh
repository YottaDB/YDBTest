#!/usr/local/bin/tcsh -f
#################################################################
#								#
# Copyright (c) 2011-2016 Fidelity National Information		#
# Services, Inc. and/or its subsidiaries. All rights reserved.	#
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
#
# dbnammismatch1:  Exercise DBNAMEMISMATCH error in mu_rndwn_file
#

@ section = 0
set echoline = "echo ---------------------------------------------------------------------------------------"

alias BEGIN "source $gtm_tst/com/BEGIN.csh"
alias END "source $gtm_tst/com/END.csh"

#TEST BEGINS#
BEGIN "Choose randomly between -reg OR -file qualifier"
	@ choice = `$gtm_exe/mumps -run rand 2`
END

BEGIN "create backup.dat and mumps.dat database"

$gtm_tst/com/dbcreate.csh backup 1
mv backup.dat backup.dat.orig
$gtm_tst/com/dbcreate.csh mumps 1
mv backup.dat.orig backup.dat
cp mumps.dat mumps.dat.tmp

END

BEGIN "access database mumps.dat and crash it"
# at this point, gtmgbldir points to mumps.gld
$GTM << GTM_EOF
	set ^x=1
	zsy "$gtm_dist/dse all -buff"
	zsy "$kill9 "_\$j
GTM_EOF
END

BEGIN  "move mumps database to backup to trigger DBNAMEMISMATCH error"
# Note the id of the access semaphore of mumps.dat, which the "kill -9" above left behind (see the end of this
# subtest)
set access_semid = `$MUPIP ftok mumps.dat |& $tst_awk -F '::' '/mumps.dat/ {split($2, a, " "); print a[1]}'`
echo "access_semid=$access_semid" >& access_semid.out
setenv gtmgbldir backup.gld
mv mumps.dat backup.dat
$GTM << GTM_EOF
	set ^x=1
GTM_EOF
END

BEGIN  "Do mupip rundown on backup.dat and then access it. Database access should be clean"
if ( $choice == 0 ) then
	echo 'mupip rundown -reg "*"'
	$MUPIP rundown -reg "*"
else
	echo 'mupip rundown -file backup.dat'
	$MUPIP rundown -file backup.dat
endif
$GTM << GTM_EOF
	write "set ^x=1"
	set ^x=1
	write "Clean database access"
GTM_EOF
END

BEGIN  "do mupip rundown on mumps.dat to remove leftover ipcs"
setenv gtmgbldir mumps.gld
cp mumps.dat.tmp mumps.dat
echo 'mupip rundown -reg "*"'
$MUPIP rundown -reg "*"
END

# Remove the access semaphore of the database file that the killed process had open (no output, so the reference
# file does not change, unless ipcrm reports an error other than "invalid id", which then fails the subtest).
# MUPIP RUNDOWN does not remove the access semaphore of a database file whose shared memory is not in sync with the
# file (DBNAMEMISMATCH, DBIDMISMATCH), as an argumentless MUPIP RUNDOWN removes such a semaphore later. This subtest
# does not run an argumentless MUPIP RUNDOWN (which would affect other tests running on the system), so remove the
# semaphore here. The id was noted from the file header before the file was renamed to backup.dat. The semaphore was
# created with IPC_PRIVATE and only that file header names the semaphore, so no other process uses the semaphore.
# Another test running at the same time can remove the semaphore first with an argumentless MUPIP RUNDOWN; ipcrm
# then reports an "invalid id" error, which is filtered out.
if (("" != "$access_semid") && ("-1" != "$access_semid")) then
	$gtm_tst/com/ipcrm -s $access_semid |& $grep -v "invalid id"
endif

$gtm_tst/com/dbcheck.csh
