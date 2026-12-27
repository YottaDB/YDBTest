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
# gdb script of the second process (the reader). The process reads ^x(5) and then ^y(5). The script waits until
# holder.py is at the build of the slot of block R (the root of ^y), and then makes each allocation of a cache record for
# block Y (the root of ^x) and block R take the cache record that the holder is building the slot from. So the read of Y
# moves that cache record to Y, and the read of R moves the cache record back to R. In the read of R, the script stops
# the process when dsk_read() decrypts the body of the block into that cache record, which is after dsk_read() has copied
# the header of R into the buffer, so that the buffer has the header of R and the body of Y. There the script lets the
# holder build the slot, waits 5 seconds, and reports the slot of R before the read goes on.
import gdb, os, time
R = int(os.environ["ydb1143_R"]); Y = int(os.environ["ydb1143_Y"])
D = os.getcwd()
def ev(s): return gdb.parse_and_eval(s)
t0 = time.time()
while (not os.path.exists(D + "/holder.at")) and (time.time() - t0 < 120): time.sleep(0.2)
CREL = int(open(D + "/holder.at").read())
CR = "((cache_rec *)((char *)cs_addrs->mlkctl + %d))" % CREL
STATE = {}
print("reader: the holder is at cache record offset 0x%x" % CREL)
class Getn(gdb.Breakpoint):
	def stop(self):
		b = int(ev("block"))
		if b not in (R, Y): return False
		print("reader: db_csh_getn(%d): the cache record of the holder has block %d" % (b, int(ev(CR + "->blk"))))
		gdb.execute("set var cs_addrs->nl->cur_lru_cache_rec_off = %d - sizeof(cache_rec)" % CREL)
		gdb.execute("set var %s->refer = 0" % CR)
		if b == R: STATE['r_getn'] = True
		return False
class MidRead(gdb.Breakpoint):
	def stop(self):
		if not STATE.get('r_getn'): return False
		caller = gdb.selected_frame().older()
		if (caller is None) or ("dsk_read" != caller.name()): return False
		caller.select()
		if int(ev("(long)buff")) != int(ev("(long)((char *)cs_addrs->mlkctl + %s->buffaddr)" % CR)): return False
		print("reader: decrypting block %d into the cache record of the holder" % R)
		open(D + "/go.holder", "w").write("x\n")
		time.sleep(5)
		sl = "((blk_sidx_hdr *)(cs_addrs->search_idx_base + (%d & cs_addrs->search_idx_slotmask) * cs_addrs->search_idx_size))" % R
		print("reader: slot of block %d after the build of the holder: tn 0x%x" % (R, int(ev(sl + "->tn"))))
		self.enabled = False
		return False
gdb.execute("set pagination off")
gdb.execute("set breakpoint pending on")
Getn("db_csh_getn")
MidRead("gtmcrypt_encrypt_decrypt")
gdb.execute("run")
