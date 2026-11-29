"""Minimal NDS file system and NARC access: find a file by path, list a NARC's members."""
import struct


def u32(b, o):
    return struct.unpack_from('<I', b, o)[0]


def find_file(rom, path):
    """The (start, end) of the ROM file at `path` (like 'a/0/5/6')."""
    fnt, fat = u32(rom, 0x40), u32(rom, 0x48)
    parts = path.split('/')
    directory = 0xF000
    for depth, name in enumerate(parts):
        entry = fnt + (directory & 0xFFF) * 8
        sub_off, first_id = u32(rom, entry), struct.unpack_from('<H', rom, entry + 4)[0]
        pos, file_id, found = fnt + sub_off, first_id, None
        while True:
            length = rom[pos]
            if length == 0:
                break
            is_dir, n = length & 0x80, length & 0x7F
            label = rom[pos + 1:pos + 1 + n].decode('ascii')
            pos += 1 + n
            if is_dir:
                child = struct.unpack_from('<H', rom, pos)[0]
                pos += 2
                if label == name:
                    found = ('d', child)
                    break
            else:
                if label == name:
                    found = ('f', file_id)
                    break
                file_id += 1
        if found is None:
            raise KeyError(path)
        if found[0] == 'd':
            directory = found[1]
        else:
            return u32(rom, fat + found[1] * 8), u32(rom, fat + found[1] * 8 + 4)
    raise KeyError(path)


def narc_members(rom, start):
    """[(absolute start, absolute end)] of each member of the NARC at `start`."""
    header_size = struct.unpack_from('<H', rom, start + 12)[0]
    btaf = start + header_size
    count = struct.unpack_from('<H', rom, btaf + 8)[0]
    table = [(u32(rom, btaf + 12 + i * 8), u32(rom, btaf + 16 + i * 8)) for i in range(count)]
    btnf = btaf + u32(rom, btaf + 4)
    gmif = btnf + u32(rom, btnf + 4)
    base = gmif + 8
    return [(base + s, base + e) for s, e in table]
