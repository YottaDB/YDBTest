#!/usr/local/bin/tcsh -f
#################################################################
#								#
# Copyright (c) 2006-2016 Fidelity National Information		#
# Services, Inc. and/or its subsidiaries. All rights reserved.	#
#                                                               #
# Copyright (c) 2017-2026 YottaDB LLC and/or its subsidiaries.	#
# All rights reserved.						#
#								#
#	This source code contains the intellectual property	#
#	of its copyright holder(s), and is made available	#
#	under a license.  If you do not know the terms of	#
#	the license, please stop and do not read further.	#
#								#
#################################################################
#
# C9D08-002387 [Narayanan] VERMISMATCH error should be reported ahead of FILEIDGBLSEC,DBIDMISMATCH error
#
# -------------------------------------------------------------------------------------------------------
# Test that VERMISMATCH error is issued for shared memory created by a different version whether or not
# there are any processes (of the different version) actively accessing the shared memory.
# -------------------------------------------------------------------------------------------------------
#
# Randomly choose a prior version (to simulate a VERMISMATCH error). V6.2-001 is the oldest version that supports the
# MUPIP RUNDOWN -RELINKCTL that this subtest runs with the prior version after the subtest kills the child.
set prior_ver = `$gtm_tst/com/random_ver.csh -gte V62001`
if ("$prior_ver" =~ "*-E-*") then
	echo "No prior versions available: $prior_ver"
	exit -1
endif
source $gtm_tst/com/ydb_prior_ver_check.csh $prior_ver
source $gtm_tst/com/ydb_temporary_disable.csh
echo "$prior_ver" > priorver.txt
\rm -f rand.o	# rand.o created by current version might have incompatible object format for older version in dbcreate.csh below

echo "Randomly chosen prior version is : [$prior_ver]"
set linestr = "----------------------------------------------------------------------"
set newline = ""
echo $linestr
echo "# Switch to prior version"
source $gtm_tst/com/switch_gtm_version.csh $prior_ver $tst_image
echo "# Start a background job that accesses the db and randomly choose to kill it"
echo $newline
source $gtm_tst/com/set_crash_test.csh	# sets YDBTest and YDB-white-box env vars to indicate this is a crash test
					# Also signals job.m to write script to kill the jobbed off child
		# Note this needs to be done before the dbcreate.csh call in case of a -replic test so receiver side also
		# inherits this env var. But this is not a -replic test. Nevertheless, we do it before for consistency sake.

setenv gtm_test_use_V6_DBs 0	# Disable using V6 versions for dbcreate.csh calls as the random prior version could be V5 too.
$gtm_tst/com/dbcreate.csh mumps
\rm -f rand.o	# rand.o created by older version might have incompatible object format for newer version in case it is
		# accessed later in this script so be safe and delete it
setenv ydb_prompt 'GTM>' # to ensure deterministic prompt by random older version and current version
$GTM << GTM_EOF
	do oldverstart^c002387
GTM_EOF

echo $linestr
echo "# Check if jobbed off child has to be killed (written to the file killchild.choice)"
echo "# If yes, kill the child and wait for it to die"
echo $newline
set killchild = `cat killchild.choice`
if ($killchild == 1) then
	set crashfile = "gtm_test_crash_jobs.csh"	# file that job.m would have written for crashing jobbed off child
	set childpid = `$tst_awk '{print $NF;exit;}' $crashfile`
	source $crashfile
	$gtm_tst/com/wait_for_proc_to_die.csh $childpid -1
endif
\rm -f c002387.o	# c002387.o created by older version might have incompatible object format for newer version and is better removed

echo $linestr
echo "# Switch to current version"
source $gtm_tst/com/switch_gtm_version.csh $tst_ver $tst_image
if ("$test_encryption" == "ENCRYPT") then
	if (-f $gtm_dbkeys) then
		$gtm_dist/mumps -run CONVDBKEYS $gtm_dbkeys gtmcrypt.cfg
	else
		unsetenv gtm_passwd
		unsetenv gtmcrypt_config
	endif
endif
echo "# Start a foreground job that accesses the db using the new YottaDB version"
echo "# Starting YottaDB. Expect a VERMISMATCH error"
echo $newline
#Backup the prior version gld. Also upgrade the prior version gld to the new version gld. This is done because the encryption
#versions will have 106 as GDE label instead of 105. Not doing so will cause GDINVALID error instead of the expected VERMISMATCH error.
cp mumps.gld mumps_prior.gld
$GDE EXIT >&! gde_exit.log
$GTM << GTM_EOF
	do newver^c002387
GTM_EOF
echo $linestr
echo "# Starting LKE. Expect a VERMISMATCH error"
echo $newline
$LKE show -all
echo $linestr
echo "# Starting DSE. Expect a VERMISMATCH error"
echo $newline
$DSE crit -all >&! dse_crit_all.logx

set dbnoreg_not_found = 0
$grep "YDB-E-VERMISMATCH" dse_crit_all.logx
$grep "YDB-E-DBNOREGION" dse_crit_all.logx >& /dev/null
if ($status) set dbnoreg_not_found = 1

if ($dbnoreg_not_found) then
	echo "TEST-E-DSE Can not find DBNOREGION message."
	echo "Check dse_crit_all.logx"
endif
echo $linestr
echo "# Starting MUPIP BACKUP. Expect a VERMISMATCH error"
echo $newline
$MUPIP backup DEFAULT bakdir

echo $linestr
echo "# Switch back to prior version"
source $gtm_tst/com/switch_gtm_version.csh $prior_ver $tst_image
#Here we switch back to the prior version. So, lets make use of the back'ed up gld here.
cp mumps_prior.gld mumps.gld
echo "# Stop background job and cleanup shared memory"
echo $newline
\rm -f c002387.o	# c002387.o created by current version might have incompatible object format for older version
$GTM << GTM_EOF >&! gtm_output.out
	do oldverstop^c002387
GTM_EOF

echo $linestr
echo "# Check database integs clean"
echo $newline
$gtm_tst/com/dbcheck.csh

if ($killchild == 1) then
	# The killed child did not detach from the relinkctl and routine buffer shared memory of the autorelink-enabled
	# directories in $gtmroutines (if any), so no later process of the prior version removes them on exit. Remove them
	# with MUPIP RUNDOWN -RELINKCTL of the prior version, which is still the active version here.
	# The output goes to a .outx file and not a .out file, as the rundown refuses (RLNKCTLRNDWNFL) a directory of the
	# prior version that a process of another test has open at the same time. That is not an error, as the refused
	# rundown sets the count of attached processes to the processes still attached, so the last of them removes the
	# segment when it exits. Print any other error or warning, so that the test framework finds it in the output of
	# the subtest.
	$MUPIP rundown -relinkctl >& mupip_rundown_relinkctl.outx
	$grep -E -- "-[EW]-" mupip_rundown_relinkctl.outx | $grep -v RLNKCTLRNDWNFL
endif

# Clean up ftok semaphore which will be left around by $tst_ver from the VERMISMATCH errors above
source $gtm_tst/com/switch_gtm_version.csh $tst_ver $tst_image
$GDE EXIT >&! /dev/null
$MUPIP rundown -file mumps.dat >& mupip_rundown.out
