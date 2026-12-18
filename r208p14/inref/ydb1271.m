;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;								;
; Copyright (c) 2026 YottaDB LLC and/or its subsidiaries.	;
; All rights reserved.						;
;								;
;	This source code contains the intellectual property	;
;	of its copyright holder(s), and is made available	;
;	under a license.  If you do not know the terms of	;
;	the license, please stop and do not read further.	;
;								;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; Helper M program used by r208p14/u_inref/gld_inode_reuse-ydb1271.csh
; a.gld names the database a.dat and b.gld the database b.dat. Each stage runs in a new process.
;
ydb1271	;
	quit
	;
stage1	; Load s1.gld (a copy of a.gld), copy b.gld over s1.gld, which keeps the inode of s1.gld, and rename s1.gld to
	; s1new.gld. Then SET $ZGBLDIR to s1new.gld, which must load s1new.gld and so use b.dat.
	new d,ino1,ino2
	set d=$zdirectory
	set $zgbldir=d_"s1.gld"
	do checkgvfile("s1.gld","a.dat")
	set ino1=$$ino(d_"s1.gld")
	write "# Command : cp b.gld s1.gld && mv s1.gld s1new.gld",!
	zsystem "cp b.gld s1.gld && mv s1.gld s1new.gld"
	set ino2=$$ino(d_"s1new.gld")
	write $select(ino1=ino2:"PASS",1:"FAIL")," : s1new.gld has the inode that s1.gld had",!
	set $zgbldir=d_"s1new.gld"
	do checkgvfile("s1new.gld","b.dat")
	write "# Command : SET ^x=1, then in a new process, SET $ZGBLDIR to s1new.gld and WRITE $DATA(^x)",!
	set ^x=1
	zsystem "$gtm_exe/mumps -run fresh^ydb1271 "_d_"s1new.gld"
	quit
	;
fresh	; A new process sets $ZGBLDIR to the global directory named in the command line and checks that ^x exists
	set $zgbldir=$zcmdline
	write $select(1=$data(^x):"PASS",1:"FAIL")," : the new process sees ^x ($DATA(^x) is ",$data(^x),", expected 1)",!
	quit
	;
stage2	; Load the global directory <name>.gld (a copy of a.gld), copy b.gld over <name>.gld, which keeps the inode of
	; <name>.gld, and SET $ZGBLDIR to <path>, another path to the same file. As <name>.gld still exists with the same
	; inode, the process must keep using the global directory that the process loaded, and so a.dat.
	new d,name,path,ino1,ino2
	set d=$zdirectory,name=$piece($zcmdline," ",1),path=$piece($zcmdline," ",2)
	set $zgbldir=d_name_".gld"
	do checkgvfile(name_".gld","a.dat")
	set ino1=$$ino(d_name_".gld")
	write "# Command : cp b.gld ",name,".gld",!
	zsystem "cp b.gld "_name_".gld"
	set ino2=$$ino(d_name_".gld")
	write $select(ino1=ino2:"PASS",1:"FAIL")," : ",name,".gld kept its inode",!
	set $zgbldir=d_path
	do checkgvfile(path,"a.dat")
	quit
	;
stage5	; Load <name>.gld (a copy of a.gld) and then <link>, a hard or symbolic link to <name>.gld, so that the process
	; loaded one global directory through two paths. Then remove <link> or <name>.gld, copy b.gld over the file that
	; is left, which keeps the inode, and SET $ZGBLDIR to a path that the process has not used before.
	; <kind> is "hard" or "soft", and <rm> is "link" (remove <link>) or "orig" (remove <name>.gld).
	new d,name,link,kind,rm,cmd,keep,path,expect,ino1,ino2
	set d=$zdirectory
	set name=$piece($zcmdline," ",1),link=$piece($zcmdline," ",2),kind=$piece($zcmdline," ",3),rm=$piece($zcmdline," ",4)
	set $zgbldir=d_name_".gld"
	do checkgvfile(name_".gld","a.dat")
	set $zgbldir=d_link
	do checkgvfile(link,"a.dat")
	set ino1=$$ino(d_name_".gld")
	; A path that the process loaded the global directory from still names the file, so expect a.dat. The only
	; exception is removing the file that a symbolic link names. Then no such path is left, and the rename gives the
	; new file the inode of the global directory that the process loaded, so expect the process to load the new file.
	if "link"=rm set keep=name_".gld",cmd="rm "_link_" && cp b.gld "_keep,path="./"_keep,expect="a.dat"
	else  if "hard"=kind set keep=link,cmd="rm "_name_".gld && cp b.gld "_keep,path="./"_keep,expect="a.dat"
	else  set keep=name_"new.gld",cmd="cp b.gld "_name_".gld && mv "_name_".gld "_keep,path=keep,expect="b.dat"
	write "# Command : ",cmd,!
	zsystem cmd
	set ino2=$$ino(d_keep)
	write $select(ino1=ino2:"PASS",1:"FAIL")," : ",keep,$select(keep=(name_".gld"):" kept its inode",1:" has the inode that "_name_".gld had"),!
	set $zgbldir=d_path
	do checkgvfile(path,expect)
	quit
	;
checkgvfile(gld,expect)	; Check that the database file of the DEFAULT region is <expect>, after SET $ZGBLDIR to <gld>
	new gvfile
	set gvfile=$view("GVFILE","DEFAULT"),gvfile=$piece(gvfile,"/",$length(gvfile,"/"))
	write $select(expect=gvfile:"PASS",1:"FAIL")," : after SET $ZGBLDIR to ",gld,", $VIEW(""GVFILE"",""DEFAULT"") is ",gvfile
	write " (expected ",expect,")",!
	quit
	;
ino(file)	; Return the inode number of <file>
	new p,x
	set p="stat"
	open p:(command="stat -c %i "_file:readonly)::"pipe"
	use p read x use $principal close p
	quit x
