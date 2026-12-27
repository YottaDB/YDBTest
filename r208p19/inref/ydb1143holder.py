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
# gdb script of the first process (the holder). The process reads ^y(5). When its search of the root block R of ^y is about
# to build the search index slot of R from the cache record that holds R, the script writes the offset of that cache record
# to holder.at, and holds the process there until reader.py writes go.holder (after the second process has read another
# block into that cache record, and then R again, and is between the copy of the block header and the decryption of the
# block body). The script first clears the stamp of the slot of R, so that the search builds the slot.
import gdb, os, time
R = int(os.environ["ydb1143_R"])
D = os.getcwd()
def ev(s): return gdb.parse_and_eval(s)
def slot(): return "((blk_sidx_hdr *)(cs_addrs->search_idx_base + (%d & cs_addrs->search_idx_slotmask) * cs_addrs->search_idx_size))" % R
class Unstamp(gdb.Breakpoint):
	def stop(self):
		if int(ev("pStat->blk_num")) != R: return False
		gdb.execute("set var %s->tn = 0" % slot())
		print("holder: cleared the stamp of the slot of block %d" % R)
		self.enabled = False
		return False
class Build(gdb.Breakpoint):
	def stop(self):
		if int(ev("blk")) != R: return False
		cr = ev("cr")
		rel = int(ev("(long)((char *)cr - (char *)cs_addrs->mlkctl)"))
		print("holder: at the build of the slot of block %d: cache record offset 0x%x cycle %d" % (R, rel, int(cr['cycle'])))
		open(D + "/holder.at", "w").write("%d\n" % rel)
		t0 = time.time()
		while (not os.path.exists(D + "/go.holder")) and (time.time() - t0 < 120): time.sleep(0.2)
		print("holder: released: cache record cycle %d blk %d" % (int(cr['cycle']), int(cr['blk'])))
		self.enabled = False
		return False
gdb.execute("set pagination off")
gdb.execute("set breakpoint pending on")
Unstamp("gvcst_search_blk")
Build("gvcst_blk_sidx_build")
gdb.execute("run")
