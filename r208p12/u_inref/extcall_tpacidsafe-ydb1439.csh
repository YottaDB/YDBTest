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
echo '# [YDB#1439] Test the TPACIDSAFE keyword of an external call table entry                                              #'
echo '# Inside a transaction, the final retry of an external call releases crit before the call (TPNOTACID check), and      #'
echo '# once $TRESTART is greater than ydb_tpnotacidtries, the check raises TPNOTACID. An entry declared TPACIDSAFE         #'
echo '# skips the check, so the final retry keeps crit across the call and the transaction commits.                         #'
echo '# Each stage restarts a transaction with ydb_tpnotacidtries=4, calls an external routine in each try, and shows       #'
echo '# whether the process holds crit on DEFAULT after the call. The final retry starts at $TRESTART=3.                    #'
echo '#   1. an entry without TPACIDSAFE (no keyword, or SIGSAFE alone): crit is not held after the call, and the call      #'
echo '#      raises TPNOTACID after 5 restarts                                                                              #'
echo '#   2. an entry with TPACIDSAFE: crit is held after the call from $TRESTART=3 on, and the transaction commits at      #'
echo '#      $TRESTART=4 (the process stays in the final retry, where TRESTART is allowed only once)                        #'
echo '#   3. an entry with SIGSAFE and TPACIDSAFE, after a space following the colon: same as stage 2                       #'
echo '#   4. an entry with TPACIDSAFE whose routine updates ^y with ydb_set_s(): same as stage 2, and the update of the     #'
echo '#      final try is committed                                                                                         #'
echo '# Whether SIGSAFE is present in stages 1, 2 and 4, the order of the keywords and their case are chosen at random.     #'
echo "#---------------------------------------------------------------------------------------------------------------------#"
echo

# The TPNOTACID error reports the time limit and the number of restarts, so set the retry limit and keep the time limit
# at its default (2000 milliseconds)
unsetenv ydb_tpnotacidtime gtm_tpnotacidtime gtm_tpnotacidtries
setenv ydb_tpnotacidtries 4
cp $gtm_tst/$tst/inref/xcna1439.m .

echo "# Build the external routines and the external call table"
$gt_cc_compiler $gtt_cc_shl_options -I$gtm_tst/com -I$gtm_dist $gtm_tst/$tst/inref/xcna1439.c -o xcna1439.o
$gt_ld_shl_linker ${gt_ld_option_output}libxcna1439${gt_ld_shl_suffix} $gt_ld_shl_options xcna1439.o $gt_ld_syslibs
rm xcna1439.o	# Avoid interference with M routine compilations
setenv GTMXC_xcna1439 xcna1439.xc
echo "`pwd`/libxcna1439${gt_ld_shl_suffix}" > $GTMXC_xcna1439
$gtm_dist/mumps -run xctable^xcna1439 >> $GTMXC_xcna1439
echo "# The external call table (keywords chosen at random by xctable^xcna1439) :"
sed 1d $GTMXC_xcna1439
echo

echo "# Create the database"
$gtm_tst/com/dbcreate.csh mumps >& dbcreate.out
if ($status) then
	echo "TEST-E-DBCREATE, dbcreate.csh failed, see dbcreate.out"
	exit 1
endif
echo

foreach stage ("1 unsafe" "2 safe" "3 both" "4 safeset")
	set argv = ($stage)
	echo "# Stage $1 : entry $2"
	echo '# mumps -run %XCMD '"'"'do run^xcna1439("'$2'")'"'"
	$gtm_dist/mumps -run %XCMD 'do run^xcna1439("'$2'")'
	echo
end

$gtm_tst/com/dbcheck.csh >& dbcheck.out
if ($status) then
	echo "TEST-E-DBCHECK, dbcheck.csh failed, see dbcheck.out"
	exit 1
endif
echo "# dbcheck.csh passed"
