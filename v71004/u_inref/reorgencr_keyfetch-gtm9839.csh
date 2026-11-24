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
cat << CAT_EOF | sed 's/^/# /;'
********************************************************************************************
GTM-9839 - Test the following release note
********************************************************************************************

Release note (from http://tinco.pair.com/bhaskar/gtm/doc/articles/GTM_V7.1-004_Release_Notes.html#GTM-DE197637839)

GT.M processes properly load the encryption keys when started at the same time as a REORG -ENCRYPT process. Previously, GT.M processes that started at the same time as a REORG -ENCRYPT, could fail to acquire the new key, and would exit with a CRYPTOPFAILED error. This was only seen in development and not reported by a customer. (GTM-9839)

CAT_EOF
echo

echo '# A process that is not the first to open a database fetches its encryption key handles after it has released the'
echo '# ftok semaphore, from the live database file header. Before V7.1-004, if MUPIP REORG -ENCRYPT finished while'
echo '# the process was between its test for "a new key is in use" and its fetch of the handle of the new key, the'
echo '# process fetched a key for a hash that MUPIP REORG -ENCRYPT had just zeroed and failed with CRYPTKEYFETCHFAILED.'
echo '# This subtest uses gdb to produce that order of events :'
echo '#   1. MUPIP REORG -ENCRYPT is stopped when it is done with the blocks and is about to change the file header.'
echo '#   2. A process that reads ^x(1000) is stopped at its second key fetch (the fetch for the new key).'
echo '#   3. MUPIP REORG -ENCRYPT is continued until it has changed the file header (the new key is the only key and'
echo '#      the hash of the second key is zeroed) but has not yet incremented the cycle that tells other processes'
echo '#      about the change, and is stopped there.'
echo '#   4. The process is continued. Expect the process to read the right value of ^x(1000).'
echo '#   5. MUPIP REORG -ENCRYPT is continued and finishes.'
echo

echo '# Create an encrypted database and set 2000 nodes'
$gtm_tst/com/dbcreate.csh mumps >& dbcreate.out
if ($status) then
	echo "TEST-E-DBCREATE, dbcreate.csh failed. Output of dbcreate.out follows"
	cat dbcreate.out
endif
$gtm_dist/mumps -run load^gtm9839
echo '# Create a second key, add the second key to the encryption configuration file and mark the database as encryptable'
setenv gtm_encrypt_notty "--no-permission-warning"
$gtm_tst_ver_gtmcrypt_dir/gen_sym_key.sh 0 mumps_dat_key2 >& gen_sym_key.out
unsetenv gtm_encrypt_notty
cat > gtmcrypt_both.cfg << CAT_EOF
database: {
	keys: (
		{ dat: "$PWD/mumps.dat"; key: "$PWD/mumps_dat_key"; },
		{ dat: "$PWD/mumps.dat"; key: "$PWD/mumps_dat_key2"; }
	);
};
CAT_EOF
setenv gtmcrypt_config $PWD/gtmcrypt_both.cfg
$MUPIP set -encryptable -region DEFAULT >& encryptable.out
if ($status) then
	echo "TEST-E-ENCRYPTABLE, MUPIP SET -ENCRYPTABLE failed. Output of encryptable.out follows"
	cat encryptable.out
endif

# A script that waits for up to $2 tenths of a second for the file $1 to exist. gdb runs it with its "shell" command.
cat > waitforfile.csh << CAT_EOF
#!/usr/local/bin/tcsh -f
@ i = 0
while ((! -e \$1) && (\$i < \$2))
	sleep 0.1
	@ i++
end
CAT_EOF
chmod +x waitforfile.csh

# get_ftok_semaphore() is first called when MUPIP REORG -ENCRYPT is done with the blocks (step 1). The watchpoint
# triggers when MUPIP REORG -ENCRYPT clears its handle of the second key, which is after the file header changes and
# just before the increment of the cycle (step 3). MUPIP REORG -ENCRYPT holds crit there, so the wait for the process
# of step 4 is limited to 15 seconds in case that process needs crit to go on.
cat > reorg.gdb << CAT_EOF
set pagination off
set breakpoint pending on
set startup-with-shell off
handle SIGALRM SIGUSR1 SIGCHLD nostop noprint pass
break get_ftok_semaphore
run reorg -encrypt=$PWD/mumps_dat_key2 -region DEFAULT
watch -location csa->encr_key_handle2
shell touch reorg_step1.txt
shell ./waitforfile.csh reader_step2.txt 3000
continue
shell touch reorg_step3.txt
shell ./waitforfile.csh reader_step4.txt 150
delete
continue
CAT_EOF
# The first key fetch of the process is for the first key and the second is for the new key (step 2)
cat > reader.gdb << CAT_EOF
set pagination off
set breakpoint pending on
set startup-with-shell off
handle SIGALRM SIGUSR1 SIGCHLD nostop noprint pass
break gtmcrypt_init_db_cipher_context_by_hash
ignore 1 1
run -run reader^gtm9839 reader1.out
shell touch reader_step2.txt
shell ./waitforfile.csh reorg_step3.txt 3000
continue
CAT_EOF

echo '# Start [mupip reorg -encrypt] under gdb in the background and wait for step 1'
((gdb -nx -q -batch -x reorg.gdb $gtm_exe/mupip >& reorg_gdb.outx ; touch reorg_done.txt) &) >& /dev/null
./waitforfile.csh reorg_step1.txt 3000
if (-e reorg_step1.txt) then
	echo "MUPIP REORG -ENCRYPT is stopped before it changes the file header : PASS"
else
	echo "MUPIP REORG -ENCRYPT is stopped before it changes the file header : FAIL (see reorg_gdb.outx)"
endif
echo '# Run [mumps -run reader^gtm9839 reader1.out] under gdb (steps 2 to 4)'
gdb -nx -q -batch -x reader.gdb $gtm_exe/mumps >& reader_gdb.outx
# In case the process did not stop in gdb, let MUPIP REORG -ENCRYPT go on
touch reader_step2.txt reader_step4.txt
if (-e reorg_step3.txt) then
	echo "MUPIP REORG -ENCRYPT was stopped after it changed the file header : PASS"
else
	echo "MUPIP REORG -ENCRYPT was stopped after it changed the file header : FAIL (see reorg_gdb.outx)"
endif
echo '# Output of the process (reader1.out) and any error of the process. Expect the right value of ^x(1000) and no error.'
cat reader1.out
$grep -E -- '-[EFW]-' reader_gdb.outx
echo '# Wait for MUPIP REORG -ENCRYPT to finish (step 5) and check that it said so'
./waitforfile.csh reorg_done.txt 3000
if (`$grep -c 'MUPIP REORG ENCRYPT finished' reorg_gdb.outx`) then
	echo "MUPIP REORG -ENCRYPT finished : PASS"
else
	echo "MUPIP REORG -ENCRYPT finished : FAIL (see reorg_gdb.outx)"
endif
echo '# Run [mumps -run reader^gtm9839 reader2.out] once more, now with only the new key in use'
$gtm_dist/mumps -run reader^gtm9839 reader2.out
cat reader2.out
echo

echo '# Check database integrity'
$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "TEST-E-DBCHECK, dbcheck.csh failed. Output of dbcheck.out follows"
	cat dbcheck.out
endif
