#! /usr/local/bin/tcsh -f
#################################################################
#								#
#	Copyright 2013 Fidelity Information Services, Inc	#
#								#
# Copyright (c) 2024-2026 YottaDB LLC and/or its subsidiaries.	#
# All rights reserved.						#
#								#
#	This source code contains the intellectual property	#
#	of its copyright holder(s), and is made available	#
#	under a license.  If you do not know the terms of	#
#	the license, please stop and do not read further.	#
#								#
#################################################################
$switch_chset UTF-8
echo ENTERING SOCKET SOCDEVICE_LONG
setenv gtmgbldir mumps.gld
# test long strings
$gtm_tst/com/dbcreate.csh mumps 1 225 7800 8192
source $gtm_tst/com/portno_acquire.csh  >>& portno.out
$GTM << setupconfiguration
s ^config("hostname")="$tst_org_host"
s ^config("portno")=$portno
d ^socset
h
setupconfiguration
#
mkdir save ; cp *.dat save #BYPASSOK no need to use backup_dbjnl.csh
$GTM << GTM_EOF
d ^socdev("")
h
GTM_EOF
#
$gtm_tst/com/backup_dbjnl.csh save_def
source $gtm_tst/com/leftover_ipc_cleanup_if_needed.csh $0 # do rundown if needed before the saved database files are copied over
cp -f save/* .
$GTM << GTM_EOF
d ^socdev("UTF-8")
h
GTM_EOF
#
$gtm_tst/com/backup_dbjnl.csh save_UTF-8
source $gtm_tst/com/leftover_ipc_cleanup_if_needed.csh $0 # do rundown if needed before the saved database files are copied over
cp -f save/* .
$GTM << GTM_EOF
d ^socdev("UTF-16LE")
h
GTM_EOF
#
$gtm_tst/com/backup_dbjnl.csh save_UTF-16LE
source $gtm_tst/com/leftover_ipc_cleanup_if_needed.csh $0 # do rundown if needed before the saved database files are copied over
cp -f save/* .
$GTM << GTM_EOF
d ^socdev("UTF-16BE")
h
GTM_EOF
#
$gtm_tst/com/backup_dbjnl.csh save_UTF-16BE
source $gtm_tst/com/leftover_ipc_cleanup_if_needed.csh $0 # do rundown if needed before the saved database files are copied over
cp -f save/* .
$GTM << GTM_EOF
d ^socdev("UTF-16")
h
GTM_EOF
#
$gtm_tst/com/dbcheck.csh -extract mumps
$gtm_tst/com/portno_release.csh
echo LEAVING SOCKET SOCDEVICE_LONG
