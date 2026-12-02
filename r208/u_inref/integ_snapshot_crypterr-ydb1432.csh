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

echo "# Test that an online MUPIP INTEG that gets an error while starting the snapshot of a region leaves neither the"
echo "# shared memory nor the shadow file of the snapshot behind, and does not leave KILLs inhibited. The error used here"
echo "# is CRYPTOPFAILED, which MUPIP INTEG gets when it cannot encrypt a dirty block that it flushes."

# Do not use V6 DB mode as encryption fails when enabled by older V6 releases. See
# https://gitlab.com/YottaDB/DB/YDBTest/-/merge_requests/1682#note_1521848301 for more information.
setenv gtm_test_use_V6_DBs 0
# Turn on encryption
setenv test_encryption ENCRYPT
source $gtm_tst/com/set_encrypt_env.csh $tst_general_dir $tst_ver $tst_image $tst_src >>! $tst_general_dir/set_encrypt_env.log
setenv acc_meth BG		# MM and encryption is not supported
# The shadow file of the snapshot goes to the directory of the database file unless this env var says otherwise
source $gtm_tst/com/unset_ydb_env_var.csh ydb_snaptmpdir gtm_snaptmpdir

echo "# Create encrypted database"
$gtm_tst/com/dbcreate.csh mumps

echo "# Set the flush timer to 1 hour, so that updates stay in dirty global buffers until MUPIP INTEG flushes them"
$DSE change -fileheader -flush_time=1:0:0:0 >& dse_change_flush_time.out

echo "# Start a background process that updates the database and then waits with the database open"
($gtm_exe/mumps -run %XCMD 'for i=1:1:1000 set ^x(i)=$justify(i,200)  open "bkgrnd_pid.txt":newversion  use "bkgrnd_pid.txt"  write $job,!  close "bkgrnd_pid.txt"  for  quit:$get(^stop)  hang 0.1' >& bkgrnd.out &) >& /dev/null
@ waited = 0
while (! -e bkgrnd_pid.txt)
	if (300 <= $waited) then
		echo "TEST-E-TIMEOUT : The background process did not finish its updates in 300 seconds"
		exit 1
	endif
	sleep 1
	@ waited++
end
sleep 1	# Let the background process close bkgrnd_pid.txt after writing it
set bkgrndpid = `cat bkgrnd_pid.txt`

echo "# Run an online MUPIP INTEG with ydb_crypt_config set to a value that is too long, so that MUPIP INTEG cannot get"
echo "# the encryption key of the database and gets a CRYPTOPFAILED error when it flushes the dirty global buffers"
echo "# while starting the snapshot. White box test case 407 (WBTEST_YDB_ENCR_ENV_TOOLONG) avoids an assert that a"
echo "# Debug build makes when it encrypts without having initialized encryption."
set maxstr = `$gtm_exe/mumps -run %XCMD 'set $zpiece(x,"0",32768)="" write x,!'`
# The output goes to a .outx file and not a .out file, as the CRYPTOPFAILED error in the output is expected (the check
# below looks for that error), and the test framework would report the error if it were in a .out file.
env ydb_crypt_config="$maxstr" gtm_white_box_test_case_enable=1 gtm_white_box_test_case_number=407 \
	sh -c "echo "'$$'" > integ_pid.txt; exec $gtm_exe/mupip integ -online -region DEFAULT" >& integ.outx
set integpid = `cat integ_pid.txt`

echo "# Verify that MUPIP INTEG got the CRYPTOPFAILED error"
if (`$grep -c "YDB-E-CRYPTOPFAILED" integ.outx`) then
	echo "PASS : MUPIP INTEG got the CRYPTOPFAILED error"
else
	echo "FAIL : MUPIP INTEG did not get the CRYPTOPFAILED error. See integ.outx"
endif

echo "# Verify that no shadow file of the snapshot is left"
set nshadow = `ls -1 | $grep -c "_snapshot_DEFAULT_"`
if (0 == $nshadow) then
	echo "PASS : No shadow file of the snapshot is left"
else
	echo "FAIL : $nshadow shadow file(s) of the snapshot left:"
	ls -1 | $grep "_snapshot_DEFAULT_"
endif

echo "# Verify that no shared memory segment that MUPIP INTEG created is left"
set nshm = `ipcs -m -p | $tst_awk -v pid=$integpid '($3 == pid) {n++} END {print n+0}'`
if (0 == $nshm) then
	echo "PASS : No shared memory segment that MUPIP INTEG created is left"
else
	echo "FAIL : $nshm shared memory segment(s) that MUPIP INTEG created left:"
	ipcs -m -p | $tst_awk -v pid=$integpid '($3 == pid)'
endif

echo "# Verify that no process inhibits KILLs"
$DSE dump -fileheader -all >& dse_dump_fileheader.out
set ninhibit = `$tst_awk '/Process\(es\) inhibiting KILLs/ {for (i = 1; i <= NF; i++) if ("KILLs" == $i) print $(i+1)}' dse_dump_fileheader.out`
if ("0" == "$ninhibit") then
	echo "PASS : No process inhibits KILLs"
else
	echo "FAIL : [$ninhibit] process(es) inhibit KILLs. See dse_dump_fileheader.out"
endif

echo "# Stop the background process"
$gtm_exe/mumps -run %XCMD 'set ^stop=1'
$gtm_tst/com/wait_for_proc_to_die.csh $bkgrndpid 300 >& wait_for_bkgrnd_to_die.out
if ($status) then
	echo "TEST-E-TIMEOUT : The background process (pid $bkgrndpid) did not exit. See wait_for_bkgrnd_to_die.out"
endif

$gtm_tst/com/dbcheck.csh
