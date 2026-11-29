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
if (`realpath $statsdir` != `realpath .`) then
	echo "# $statsdir is not the current directory, so no statistics database file is run down"	>>! $outfile
else
	set nonomatch
	foreach file ($statsdir/*.gst)
		if (-e $file) then
			echo "# $MUPIP rundown -file $file"		>>! $outfile
			$MUPIP rundown -file $file			>&! rundown_statsdb_file.outx
			cat rundown_statsdb_file.outx			>>! $outfile
			# MUUSERECOV, and with it MUNOTALLSEC, is expected for a journaled database file that is not yet
			# recovered. Print any other error or warning, so that the test framework finds it in the output of
			# the subtest.
			$grep -q MUUSERECOV rundown_statsdb_file.outx
			if ($status) then
				$grep -E -- "-[EW]-" rundown_statsdb_file.outx
			else
				$grep -E -- "-[EW]-" rundown_statsdb_file.outx | $grep -vE "MUUSERECOV|MUNOTALLSEC"
			endif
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
