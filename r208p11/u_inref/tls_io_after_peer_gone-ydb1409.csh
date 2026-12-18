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

echo "#----------------------------------------------------------------------------------------------------#"
echo "# [YDB#1409] READ and WRITE on a TLS socket whose peer is gone keep returning an error, and do       #"
echo "# not terminate the process                                                                          #"
echo "#----------------------------------------------------------------------------------------------------#"
echo
echo "# In each stage, a TLS server reads one line from a TLS client, waits for the client to be gone, and"
echo "# then does 5 READs (after 3 WRITEs in stage 3). Each READ has to return an empty string, with"
echo '# $ZEOF=1 and $DEVICE="1,Connection reset by peer". Each WRITE has to return an error in $DEVICE.'
echo "#"
echo "# Without the fix, once a READ or WRITE has failed, the TLS plugin goes on calling OpenSSL for later"
echo "# READs and WRITEs on that connection. OpenSSL 3.0 and later then return an error that the plugin does"
echo "# not expect, and the plugin terminates the process with an assert failure, leaving a core file. A"
echo "# plugin built without asserts (make image=PRO) does not terminate the process, and the READs that"
echo '# the lines below say terminated the process return $DEVICE="1,Success" instead.'
echo

echo "# This subtest needs TLS, so set it up if the test system did not"
if ("TRUE" != "$gtm_test_tls") then
	setenv gtm_test_tls TRUE
	source $gtm_tst/com/set_tls_env.csh
endif
echo "# Create a database, which also creates the TLS configuration file gtmcrypt.cfg"
$gtm_tst/com/dbcreate.csh mumps >&! dbcreate.out
if ($status) then
	echo "# dbcreate.csh failed. Output follows."
	cat dbcreate.out
endif
if (! -e gtmcrypt.cfg) then
	echo "FAIL : gtmcrypt.cfg was not created"
endif

source $gtm_tst/com/portno_acquire.csh >>& portno.out	# sets the portno environment variable used by ydb1409.m
echo

echo "# Stage 1 : READs after the client got a kill -9 while data from the server was waiting to be read,"
echo "#           which resets the TCP connection without a TLS close_notify"
echo '# Command : $gtm_dist/mumps -run %XCMD '\''do server^ydb1409("rst")'\'
echo "# Before the fix : READ 3 terminated the process with an assert failure in ssl_error()"
echo "# With the fix   : expect all 5 READs to return the error"
$gtm_dist/mumps -run %XCMD 'do server^ydb1409("rst")'
echo

echo "# Stage 2 : READs after the client got a kill -9 with no data from the server waiting to be read,"
echo "#           which closes the TCP connection without a TLS close_notify"
echo '# Command : $gtm_dist/mumps -run %XCMD '\''do server^ydb1409("fin")'\'
echo "# Before the fix : READ 2 terminated the process with an assert failure in ssl_error()"
echo "# With the fix   : expect all 5 READs to return the error"
$gtm_dist/mumps -run %XCMD 'do server^ydb1409("fin")'
echo

echo "# Stage 3 : 3 WRITEs of 30000 bytes each and then READs, after the client got a kill -9 as in stage 1"
echo '# Command : $gtm_dist/mumps -run %XCMD '\''do server^ydb1409("write")'\'
echo "# Before the fix : the WRITEs returned an error and READ 1 terminated the process with an assert"
echo "#                  failure in ssl_error()"
echo "# With the fix   : expect all 3 WRITEs and all 5 READs to return an error"
$gtm_dist/mumps -run %XCMD 'do server^ydb1409("write")'
echo

echo "# Stage 4 : READs after the client did a CLOSE, which sends a TLS close_notify"
echo '# Command : $gtm_dist/mumps -run %XCMD '\''do server^ydb1409("close")'\'
echo "# Before the fix : the same result"
echo "# With the fix   : expect all 5 READs to return the error"
$gtm_dist/mumps -run %XCMD 'do server^ydb1409("close")'
echo

echo "# Check that no JOBbed client reported an error"
foreach file (peer_*.mje peer_*.mjo)
	if (! -z $file) then
		echo "FAIL : $file is not empty. Its contents follow."
		cat $file
	endif
end

# Each stage ends with a kill -9 of the JOBbed client, so the relinkctl files of the auto-relink directories still
# count the client and their shared memory would stay behind. Run them down (no output).
$MUPIP rundown -relinkctl >& mupip_rundown_rctl.outx

$gtm_tst/com/portno_release.csh
$gtm_tst/com/dbcheck.csh >&! dbcheck.out
if ($status) then
	echo "# dbcheck.csh failed. Output follows."
	cat dbcheck.out
endif
