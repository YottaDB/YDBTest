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
echo '# [YDB#1477] Test the update process stops with an UPDTRIGFAIL error, and applies nothing, when it receives a trigger  #'
echo '# definition change from an originating instance running r2.06 or an older release that it cannot apply              #'
echo '# Before the fix, a definition that did not parse failed an assert (GTMASSERT2) in trigger_parse.c, and a definition  #'
echo '# rejected after parsing either failed an assert in updproc.c on the next transaction or, in a TP transaction with   #'
echo '# other updates, was silently left out while the other updates were applied.                                       #'
echo "#---------------------------------------------------------------------------------------------------------------------#"
echo

# Replication between two versions : the settings that do not work with a prior version
source $gtm_tst/com/disable_settings_msr_priorver.csh
setenv gtm_test_jnl NON_SETJNL
setenv gtm_test_fake_enospc 0
unsetenv gtm_custom_errors
# A large increment of the semaphore counters makes the update process and receiver server startup fail with ERANGE
unsetenv gtm_db_counter_sem_incr
unsetenv gtm_statshare ydb_statshare
echo "setenv gtm_test_jnl NON_SETJNL"				>> settings.csh
echo "setenv gtm_test_fake_enospc 0"				>> settings.csh
echo "unsetenv gtm_custom_errors"				>> settings.csh
echo "unsetenv gtm_db_counter_sem_incr"			>> settings.csh
echo "unsetenv gtm_statshare ydb_statshare"			>> settings.csh

# A YottaDB release from r2.00 to r2.06. These accept both trigger definitions below, which later releases reject.
if ($?gtm_test_replay) then
	set prior_ver = $ydb1477_priorver
else if ($?gtm_force_prior_ver) then
	set prior_ver = $gtm_force_prior_ver
	echo "setenv ydb1477_priorver $prior_ver"		>> settings.csh
else
	set vers = (`ls $gtm_root | $grep -E '^V[0-9]{5}_R20[0246]$'`)
	if (0 == $#vers) then
		echo "FAIL : no YottaDB release from r2.00 to r2.06 in $gtm_root"
		exit 1
	endif
	set idx = `$gtm_tst/com/genrandnumbers.csh 1 1 $#vers`
	set prior_ver = $vers[$idx]
	echo "setenv ydb1477_priorver $prior_ver"		>> settings.csh
endif
echo "$prior_ver" > priorver.txt
source $gtm_tst/com/ydb_prior_ver_check.csh $prior_ver

source $gtm_tst/com/portno_acquire.csh >>& portno.out
set port1 = $portno
source $gtm_tst/com/portno_acquire.csh >>& portno.out
set port2 = $portno

echo '# Stage 1 : the originating instance (r2.06 or older) adds a trigger whose subscript has two values next to each'
echo '#           other, which the replicating instance (this release) rejects when it parses the definition'
echo '# Command : $ztrigger("item","+^x1(1""a"") -commands=S -xecute=""set y=1"""), then set ^last=1'
echo '# Before the fix : the update process failed an assert (GTMASSERT2) in trigger_parse.c and created a core file'
echo '# With the fix   : the update process writes "Invalid subscript" and stops with an UPDTRIGFAIL error'
$gtm_tst/$tst/u_inref/updproc_trigfail_pair-ydb1477.csh stage1 $prior_ver $tst_ver 0 parse "Invalid subscript" $port1
echo

echo '# Stage 2 : in one TP transaction, the originating instance (r2.06 or older) sets ^z and adds a trigger whose'
echo '#           subscript is a string of 1030 bytes, which the replicating instance (this release) rejects after it'
echo '#           parses the definition, as the subscript does not fit in a key'
echo '# Command : tstart () set ^z=1 write $ztrigger("item","+^a(""xxx...xxx"") -commands=S -xecute=""set y=1""") tcommit,'
echo '#           then set ^last=1'
echo '# Before the fix : the update process applied ^z and ^last, without the trigger'
echo '# With the fix   : the update process writes "Subscript too long to fit in a key" and stops with an UPDTRIGFAIL error'
$gtm_tst/$tst/u_inref/updproc_trigfail_pair-ydb1477.csh stage2 $prior_ver $tst_ver 0 tpsubs	\
	"Subscript too long to fit in a key" $port2
echo

$gtm_tst/com/portno_release.csh
