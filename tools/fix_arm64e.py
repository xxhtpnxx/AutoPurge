#!/usr/bin/env python3
# Danh dau slice arm64e la "new ABI" (cpusubtype 0x80000002) de iOS 14+ nap duoc.
import struct, sys
NEW = 0x80000002
p = sys.argv[1]
b = bytearray(open(p, 'rb').read())
def fix_macho(off):
    magic = struct.unpack_from('<I', b, off)[0]
    if magic != 0xfeedfacf: return
    ct, st = struct.unpack_from('<iI', b, off + 4)
    if ct == 0x0100000c and (st & 0xff) == 2:
        struct.pack_into('<I', b, off + 8, NEW)
magic = struct.unpack_from('>I', b, 0)[0]
if magic == 0xcafebabe:
    n = struct.unpack_from('>I', b, 4)[0]
    for i in range(n):
        e = 8 + i * 20
        ct, st, off = struct.unpack_from('>iII', b, e)
        if ct == 0x0100000c and (st & 0xff) == 2:
            struct.pack_into('>I', b, e + 4, NEW)
        fix_macho(off)
else:
    fix_macho(0)
open(p, 'wb').write(b)
print('fixed', p)
