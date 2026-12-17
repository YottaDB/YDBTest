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
echo '# [YDB#1470] Test subscript indirection with a name of ";" does not change an unrelated string                        #'
echo '# Each stage creates a string that ends with ")" and then uses subscript indirection with the name shown. The         #'
echo '# indirection can get an error, as the name has no variable. The string should not change.                            #'
echo "#---------------------------------------------------------------------------------------------------------------------#"
echo
echo '# Command : $gtm_dist/mumps -run ydb1470'
$gtm_dist/mumps -run ydb1470
