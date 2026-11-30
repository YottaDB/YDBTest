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
#
# Removes the shared memory segments that a subtest leaves behind when the subtest kills (or crashes) a process.
#
# A killed process does not run down the statistics database files (*.gst in $ydb_statsdir or $gtm_statsdir, which
# the test system sets to the subtest directory) and the relinkctl files (one per auto-relink directory in
# $gtmroutines) that the process had open.
# MUPIP RUNDOWN -REGION and dbcheck.csh do not run those down either. So a subtest that kills a process calls this
# script after the last process of the subtest that uses the database is gone.
#
# The output goes to a .outx file, as some errors and warnings there are expected but not always present, so the test
# framework must not check that file. The script checks the output of each rundown instead (see below).
#
set outfile = "rundown_statsdb_relinkctl.outx"
echo "# `date` : rundown of statistics database files"		>>! $outfile
set statsdir = "."
if ($?ydb_statsdir) then
	set statsdir = "$ydb_statsdir"
else if ($?gtm_statsdir) then
	set statsdir = "$gtm_statsdir"
endif
# Run down the statistics database files only if they are in the current directory. In a directory that other tests
# share (for example /tmp), *.gst also matches statistics database files of other tests, which may still be in use.
set curdir = "$PWD"
set curdir_real = `realpath .`
if (`realpath $statsdir` != "$curdir_real") then
	echo "# $statsdir is not the current directory, so no statistics database file is run down"	>>! $outfile
else
	set nonomatch
	foreach file ($statsdir/*.gst)
		if (-e $file) then
			echo "# $MUPIP rundown -file $file"		>>! $outfile
			$MUPIP rundown -file $file			>&! rundown_statsdb_file.outx
			cat rundown_statsdb_file.outx			>>! $outfile
			# These are expected, each with MUNOTALLSEC :
			# - MUUSERECOV for a journaled database file that is not yet recovered
			# - MUUSERLBK for a replication-enabled database file that is not yet rolled back
			# - "File already open by another process" for a statistics database file that a live process still
			#   has open (for example a process of the other side of a replication test on the same host, whose
			#   statistics database files are in this directory too); the last process to close the file runs
			#   it down
			# This is expected on its own:
			# - CRYPTKEYFETCHFAILED for an encrypted database file in another directory (for example a database file of
			#   the other side of a replication test on the same host). The rundown of a statistics database file also
			#   runs down its database file, which needs the encryption key, and the encryption configuration of this
			#   directory has no key for that database file. The rundown still removes the shared memory and the
			#   semaphore of the statistics database file.
			# Print any other error or warning, so that the test framework finds it in the output of the subtest.
			$grep -qE "MUUSERECOV|MUUSERLBK|File already open by another process" rundown_statsdb_file.outx
			if ($status) then
				set expected = '^$'
			else
				set expected = "MUUSERECOV|MUUSERLBK|MUNOTALLSEC"
			endif
			$grep -E -- "-[EW]-" rundown_statsdb_file.outx | $grep -vE "$expected"				\
				| $tst_awk -v d1="$curdir/" -v d2="$curdir_real/" '{if (/CRYPTKEYFETCHFAILED/ && (0 == index($0, "file " d1)) && (0 == index($0, "file " d2))) next; print}'
		endif
	end
	unset nonomatch
endif
echo "# `date` : $MUPIP rundown -relinkctl"			>>! $outfile
$MUPIP rundown -relinkctl					>&! rundown_relinkctl.outx
cat rundown_relinkctl.outx					>>! $outfile
# RLNKCTLRNDWNFL is expected for an auto-relink directory that a process of another test has open. Print any other
# error or warning, so that the test framework finds it in the output of the subtest.
$grep -E -- "-[EW]-" rundown_relinkctl.outx | $grep -v RLNKCTLRNDWNFL
exit 0
