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
GTM-10071 - Test the following release note
********************************************************************************************

Release note (from http://tinco.pair.com/bhaskar/gtm/doc/articles/GTM_V7.1-004_Release_Notes.html#GTM-DE1959410071)

GT.M avoids unnecessary delays when one process waits for another process to complete the read from secondary storage of a block in which it is interested. Previously, such cases could result in slowdowns in processing; for example, when the replication update process repeatedly waits for reads initiated by reader helpers. (GTM-10071)

CAT_EOF
echo

echo '# A process that needs a block that another process is reading from the database file waits for that read.'
echo '# Before V7.1-004 the waiting process slept with clock_nanosleep() for 1, 2, 3 ... 10 milliseconds and then'
echo '# 10 milliseconds each time, so it could notice the end of the read up to 10 milliseconds late. With V7.1-004'
echo '# the waiting process waits on a condition variable in shared memory (a futex wait of at most 1 millisecond)'
echo '# that the reading process signals when the read is done.'
echo '# This subtest holds one process in gdb inside dsk_read() of the first block that the process reads, so that'
echo '# the global buffer stays "read in progress", has a second process read the same block under strace, and'
echo '# after 3 seconds lets the first process finish the read. It then checks the system calls of the second'
echo '# process.'
echo

# The wait is for a global buffer, so the subtest needs BG (MM reads from a memory map)
source $gtm_tst/com/gtm_test_setbgaccess.csh
$gtm_tst/com/dbcreate.csh mumps 1 >& dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif

echo '# Set 20000 nodes, then run down the database so that the next process reads every block from the database file'
$gtm_dist/mumps -run init^gtm10071
$MUPIP rundown -region DEFAULT >& rundown.out

# The waiting process, started by gdb (from inside the reading process) once the reading process is in dsk_read()
cat > waiter.csh << CAT_EOF
#!/usr/local/bin/tcsh -f
(strace -f -tt -T -e trace=clock_nanosleep,nanosleep,futex -o waiter.strace \$gtm_dist/mumps -run read^gtm10071 waiter.out >& waiter.log ; touch waiter.done) &
CAT_EOF
printf 'set pagination off\nset breakpoint pending on\nhandle SIGALRM SIGUSR1 SIGCHLD nostop noprint pass\n' > reader.gdb
printf 'break dsk_read\nrun -run read^gtm10071 reader.out\nshell tcsh -f waiter.csh\nshell sleep 3\ndelete\ncontinue\n' >> reader.gdb

echo '# Run the reading process under gdb; it starts the waiting process while it is stopped in dsk_read()'
gdb -nx -q -batch -x reader.gdb $gtm_dist/mumps >& reader_gdb.outx
# Wait for the waiting process to finish (it waits at most for the 3 seconds that the reading process is held)
set n = 0
while ((! -e waiter.done) && (600 > $n))
	sleep 0.1
	@ n++
end
echo '# Value of ^x(15000) that the reading process read'
cat reader.out
echo '# Value of ^x(15000) that the waiting process read'
cat waiter.out
echo '# Check the system calls of the waiting process'
$gtm_dist/mumps -run %XCMD 'do check^gtm10071("waiter.strace")' >& check.out
grep -v GTM_TEST_DEBUGINFO check.out
grep GTM_TEST_DEBUGINFO check.out >& debuginfo.txt

$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
