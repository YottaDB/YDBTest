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

echo "#------------------------------------------------------------------------------------------------#"
echo "# [YDB#1463] A process sent a fatal signal inside gtm_free() while the process opens an encrypted #"
echo "# database does not leave the database needing MUPIP RUNDOWN                                     #"
echo "#------------------------------------------------------------------------------------------------#"
echo
echo "# A fatal signal that another process sends while a process opens a database file defers the exit until"
echo "# the database file is open, but the signal handler forks a core right away. If the signal arrived"
echo "# inside gtm_free(), the forked child got MEMORYRECURSIVE when the encryption plugin called gtm_free()"
echo "# to release the encryption keys before the core. The child then went through the condition handlers"
echo "# of the database open, which removed the database shared memory and semaphores of the parent. The"
echo "# parent terminated with KILLBYSIGUINFO, and the next process to open the database got REQRUNDOWN"
echo "# (REQRECOV if the database has before-image journaling)."
echo "#"
echo "# White box case WBTEST_SIGNAL_IN_GTM_FREE (425) makes the first gtm_free() call from the encryption"
echo "# plugin send SIGILL to the process. Without the fix, step 2 prints FAIL for ASSERT messages, and"
echo "# step 3 prints FAIL for REQRUNDOWN or REQRECOV."
echo

setenv gtm_test_use_V6_DBs 0
# White box case 425 is in gtm_free() of the YottaDB memory manager, so gtmdbglvl must not select the system free()
source $gtm_tst/com/set_gtmdbglvl_to_use_yottadb_malloc_free.csh
setenv test_encryption ENCRYPT
source $gtm_tst/com/set_encrypt_env.csh $tst_general_dir $tst_ver $tst_image $tst_src >>! $tst_general_dir/set_encrypt_env.log
setenv acc_meth BG		# MM and encryption is not supported
setenv gtm_test_spanreg 0

echo '# Step 1 : create an encrypted database and set ^x=1'
echo '# Command : $gtm_tst/com/dbcreate.csh mumps'
$gtm_tst/com/dbcreate.csh mumps >&! dbcreate.out
if (0 == $status) then
	echo "PASS : the encrypted database was created"
else
	echo "FAIL : dbcreate.csh failed - see dbcreate.out"
	cat dbcreate.out
endif
echo '# Command : $gtm_exe/mumps -run %XCMD '"'"'set ^x=1'"'"
$gtm_exe/mumps -run %XCMD 'set ^x=1' >&! set.out
if ((0 == $status) && (-z set.out)) then
	echo "PASS : ^x was set"
else
	echo "FAIL : the SET failed - see set.out"
	cat set.out
endif
echo

echo '# Step 2 : open the database with white box case 425 enabled'
echo '#          expect the process to be killed by the signal, with no other message'
echo '# Command : $gtm_exe/mumps -run %XCMD '"'"'write ^x,!'"'"
setenv gtm_white_box_test_case_enable 1
setenv gtm_white_box_test_case_number 425
$gtm_exe/mumps -run %XCMD 'write ^x,!' >&! wbox.outx
unsetenv gtm_white_box_test_case_enable
unsetenv gtm_white_box_test_case_number
$gtm_tst/com/check_error_exist.csh wbox.outx KILLBYSIGUINFO >& check_error_exist.logx
if ($status) then
	echo "FAIL : no %YDB-F-KILLBYSIGUINFO message. The process output follows."
	cat wbox.outx
else
	echo "PASS : %YDB-F-KILLBYSIGUINFO message seen"
endif
# The output holds the pid and uid, so only show the message mnemonics
$grep -oE 'YDB-[A-Z]-[A-Z0-9]+' wbox.outx | $grep -v KILLBYSIGUINFO >&! other_msgs.logx
if (-z other_msgs.logx) then
	echo "PASS : no other message"
else
	echo "FAIL : other messages seen:"
	sort -u other_msgs.logx
endif
ls -1 core* >& /dev/null
if ($status) then
	echo "FAIL : no core file"
else
	echo "PASS : core file found"
	foreach corename (core*)
		mv $corename hidden_expected_core_$corename
	end
endif
ls -1 YDB_FATAL_ERROR* >& /dev/null
if ($status) then
	echo "FAIL : no YDB_FATAL_ERROR file"
else
	echo "PASS : YDB_FATAL_ERROR file found"
	foreach fatalname (YDB_FATAL_ERROR*)
		mv $fatalname hidden_expected_$fatalname
	end
endif
echo

echo '# Step 3 : open the database again'
echo '#          expect ^x to be 1, with no REQRUNDOWN or REQRECOV error'
echo '# Command : $gtm_exe/mumps -run %XCMD '"'"'write ^x,!'"'"
$gtm_exe/mumps -run %XCMD 'write ^x,!' >&! reopen.outx
if ("1" == "`cat reopen.outx`") then
	echo "PASS : ^x is 1"
else
	echo "FAIL : expected 1. The output follows."
	cat reopen.outx
endif
echo

echo '# Step 4 : check the database'
$gtm_tst/com/dbcheck.csh >&! dbcheck.out
if (0 == $status) then
	echo "PASS : dbcheck.csh found no integrity errors"
else
	echo "FAIL : dbcheck.csh failed - see dbcheck.out"
	cat dbcheck.out
endif
echo
echo "# Done"
