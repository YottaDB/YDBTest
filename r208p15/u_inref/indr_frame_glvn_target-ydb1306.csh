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
echo '#------------------------------------------------------------------------------------------------------#'
echo '# [YDB#1306] [YDB#1318] SET @, FOR @ and $ORDER(@) use the variable that the indirect reference names, #'
echo '# if a subscript in the indirect reference uses $GET(@), $ORDER(@) or $QUERY(@)                        #'
echo '#------------------------------------------------------------------------------------------------------#'
echo
echo '# SET @, FOR @, $ORDER(@) and similar save the name and subscripts of the indirect reference in a slot of the'
echo '# glvn pool. A $GET(@), $ORDER(@) or $QUERY(@) in a subscript of that reference takes another slot, inside the'
echo '# indirect frame that evaluates the reference. The first fix for YDB#1306 and YDB#1318 freed the saved name and'
echo '# subscripts of the outer reference at the end of that frame, so the next indirect reference replaced them, and'
echo '# the SET, FOR or $ORDER() used the wrong variable without an error. No release has this problem.'
echo '#'
echo '# In the stages below, "Before the fix" is a build that has that first fix only.'
echo '#'
echo '# Each stage runs in its own process.'
echo

cp $gtm_tst/$tst/inref/ydb1306target.m .

echo "# Create a database for the stage that uses global variables"
$gtm_tst/com/dbcreate.csh mumps
echo

echo '# Stage 1 : SET @ with $GET(@) in the subscript'
echo '#   set y="a(3)",z="b(5)",a(3)=2,b(5)=4'
echo '#   set @"x($get(@y))"=$get(@z)+1'
echo '# Command : $gtm_dist/mumps -run setget^ydb1306target'
echo '# Before the fix : the SET stored 5 into b(5), and x(2) was undefined'
echo '# With the fix   : expect x(2) to be 5 and b(5) to stay 4'
$gtm_dist/mumps -run setget^ydb1306target
echo

echo '# Stage 2 : SET @ with $ORDER(@) in the subscript'
echo '#   set y="a("""")",z="b(5)",a(3)=2,b(5)=4'
echo '#   set @"x($order(@y,1))"=$get(@z)+1'
echo '# Command : $gtm_dist/mumps -run setord^ydb1306target'
echo '# Before the fix : the SET stored 5 into b(5), and x(3) was undefined'
echo '# With the fix   : expect x(3) to be 5 and b(5) to stay 4'
$gtm_dist/mumps -run setord^ydb1306target
echo

echo '# Stage 3 : SET @ with $QUERY(@) in the subscript'
echo '#   set y="a("""")",z="b(5)",a(3)=2,b(5)=4,d=1'
echo '#   set @"x($query(@y,d))"=$get(@z)+1'
echo '# Command : $gtm_dist/mumps -run setqry^ydb1306target'
echo '# Before the fix : the SET stored 5 into b(5), and x("a(3)") was undefined'
echo '# With the fix   : expect x("a(3)") to be 5 and b(5) to stay 4'
$gtm_dist/mumps -run setqry^ydb1306target
echo

echo '# Stage 4 : FOR @ with $GET(@) in the subscript, and a loop body that sets another indirect target'
echo '#   set y="a(3)",z="b(5)",a(3)=2,b(5)=0,cnt=0'
echo '#   for @"x($get(@y))"=1:1:3 set cnt=cnt+1,@z=cnt*100 quit:cnt>10'
echo '# Command : $gtm_dist/mumps -run forget^ydb1306target'
echo '# Before the fix : b(5) became the control variable, so the loop ended after 1 iteration with x(2)=1'
echo '# With the fix   : expect 3 iterations, with x(2)=3 and b(5)=300 at the end'
$gtm_dist/mumps -run forget^ydb1306target
echo

echo '# Stage 5 : $ORDER(@) with $GET(@) in the subscript and in the second argument'
echo '#   set y="a(3)",z="d",a(3)=2,d=1,x(2)="",x(7)=""'
echo '#   set r=$order(@"x($get(@y))",$get(@z))'
echo '# Command : $gtm_dist/mumps -run ordget^ydb1306target'
echo '# Before the fix : $ORDER() returned an empty string'
echo '# With the fix   : expect 7, the subscript after 2'
$gtm_dist/mumps -run ordget^ydb1306target
echo

echo '# Stage 6 : SET @ with a target that a nested indirection names'
echo '#   set w="x($get(@y))",y="a(3)",z="b(5)",a(3)=2,b(5)=4'
echo '#   set @"@w"=$get(@z)+1'
echo '# Command : $gtm_dist/mumps -run nested^ydb1306target'
echo '# Before the fix : the SET stored 5 into b(5), and x(2) was undefined'
echo '# With the fix   : expect x(2) to be 5 and b(5) to stay 4'
$gtm_dist/mumps -run nested^ydb1306target
echo

echo '# Stage 7 : SET with two indirect targets'
echo '#   set y="a(3)",z="b(5)",a(3)=2,b(5)=4'
echo '#   set (@"x($get(@y))",@"q($get(@y),""k"")")=$get(@z)+1'
echo '# Command : $gtm_dist/mumps -run multi^ydb1306target'
echo '# Before the fix : the SET stored 5 into b(5), and x(2) and q(2,"k") were undefined'
echo '# With the fix   : expect x(2) and q(2,"k") to be 5 and b(5) to stay 4'
$gtm_dist/mumps -run multi^ydb1306target
echo

echo '# Stage 8 : SET @ with a right side that does garbage collections, and takes no slot'
echo '#   set y="a(3)",a(3)="sub"_$job'
echo '#   set @"x($get(@y))"=$$dogcol()'
echo '# Command : $gtm_dist/mumps -run gcol^ydb1306target'
echo '# Before the fix : the garbage collections did not keep the subscript of the target, so the SET did not set x("sub"_$JOB),'
echo '#                  or the process got a SIG-11'
echo '# With the fix   : expect x("sub"_$JOB) to be 7'
$gtm_dist/mumps -run gcol^ydb1306target
echo

echo '# Stage 9 : SET @ with $GET(@) in the subscript, with global variables'
echo '#   set y="^a(3)",z="^b(5)",^a(3)=2,^b(5)=4'
echo '#   set @"^x($get(@y))"=$get(@z)+1'
echo '# Command : $gtm_dist/mumps -run setgbl^ydb1306target'
echo '# Before the fix : the SET stored 5 into ^b(5), and ^x(2) was undefined'
echo '# With the fix   : expect ^x(2) to be 5 and ^b(5) to stay 4'
$gtm_dist/mumps -run setgbl^ydb1306target
echo

echo '# Stage 10 : MERGE @ with $GET(@) in the subscript'
echo '#   set y="a(3)",z="b(5)",a(3)=2,b(5)=4,b(5,1)="one"'
echo '#   merge @"x($get(@y))"=@z'
echo '# Command : $gtm_dist/mumps -run mrgget^ydb1306target'
echo '# Before the fix : the same result'
echo '# With the fix   : expect x(2) to be 4 and x(2,1) to be one, and b(5) to stay 4'
$gtm_dist/mumps -run mrgget^ydb1306target
echo

$gtm_tst/com/dbcheck.csh
echo "# Done"
