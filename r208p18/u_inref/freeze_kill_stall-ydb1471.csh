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
echo '# [YDB#1471] Test KILL does not wait after a MUPIP FREEZE -ONLINE that fails because of a journal file error          #'
echo '# The directory of the journal file is not writable, so the freeze cannot switch to a new journal file and fails. The #'
echo '# process that does the KILL has the database open before the freeze, so the shared memory stays during the test.     #'
echo "#---------------------------------------------------------------------------------------------------------------------#"
echo
# A MUPIP FREEZE -ONLINE needs the BG access method
source $gtm_tst/com/gtm_test_setbgaccess.csh
source $gtm_tst/com/gtm_test_setbeforeimage.csh
echo "# Create a database"
$gtm_tst/com/dbcreate.csh mumps
echo
echo '# Turn journaling on with the journal file in directory [jnldir]'
mkdir jnldir
$gtm_dist/mupip set -journal=enable,on,before,file=jnldir/mumps.mjl -region DEFAULT >& jnl_on.out
if ($status) then
	echo "TEST-E-FAIL, mupip set -journal failed. See jnl_on.out"
endif
echo '# Command : $gtm_dist/mumps -run ydb1471'
$gtm_dist/mumps -run ydb1471
chmod 755 jnldir
# The freeze is expected to fail with these errors
$gtm_tst/com/check_error_exist.csh freeze.out JNLEXTEND MUNOFINISH ENO13 JNLCRESTATUS >& check_freeze.outx
if ($status) then
	echo "FAIL: the freeze did not fail as expected. See check_freeze.outx"
endif
echo
$gtm_tst/com/dbcheck.csh
