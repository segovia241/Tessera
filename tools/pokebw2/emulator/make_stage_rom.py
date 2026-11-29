"""make_stage_rom.py SRC DST STAGE: copies SRC with every background type's stage set to STAGE."""
import sys
sys.path.insert(0, '.')
import ndsfs
src, dst, stage = sys.argv[1], sys.argv[2], int(sys.argv[3])
rom = bytearray(open(src, 'rb').read())
s, e = ndsfs.find_file(rom, 'a/1/5/1'); a, b = ndsfs.narc_members(rom, s)[0]
assert (b - a) % 44 == 0
for rec in range(a, b, 44):
    for i in range(20):
        rom[rec + 22 + i] = stage
open(dst, 'wb').write(rom); print('types', (b - a) // 44)
