"""Shoots a B2W2 battle place (its field, the background, and its stage, the platforms) in the emulator and
lays it flat for Tessera.

python3 place_capture.py rom BASE_ROM OUT_ROM --type T --field F --stage S [--pokebw2 PATH]
    Copies BASE_ROM (the test ROM: Pikachu with Thunderbolt against a wild Pokemon, see README.md) with every
    background type made type T with field F and stage S on every terrain (`BtlvEffectBgData`, file 0 of
    `a/1/5/1`; T gives the light, the season is left out), the field's and the stage's animations taken out
    (files 1 and 2: the sea's waves would change between the views and leave seams; each is shot at its
    animation's rest), and Thunderbolt's animation (member 85 of `a/0/6/5`)
    replaced by a capture script: the Pokemon are hidden and the camera turns, from the default camera's place, to
    a grid of views; in each it shows the field alone, then nothing (a black mark), then the stage alone. The
    script needs more room than Thunderbolt's, so it is written over Techno Blast's (member 546) and member 85 is
    pointed there. The views are written to OUT_ROM.views.json.

python3 place_capture.py build FRAMES_DIR VIEWS_JSON OUT_PREFIX
    From every frame of the move (play.py ... OUT_DIR/f, top screen), finds each view's black mark and takes the
    field-only frame before it and the stage-only frame after it, reprojects them onto the default camera's
    picture plane (the camera only turns, so this is exact) and writes:
    - OUT_PREFIX_backdrop.png: the field over the battle camera's whole area, 640x340 DS pixels drawn at x2
      (1280x680: centred on the screen, `TBattleBackdrop` needs that much to cover its `area`, 1280x640 from
      (-320, -120));
    - OUT_PREFIX_stage.png, OUT_PREFIX_base0.png (near) and _base1.png (far), as pano_stage.py does, printing
      the platforms' centres for `<set>_bases.json`.
    Tessera's stage pixels from DS pixels: x 64 + 2 ds, y 2 (ds - 4).
"""
import glob
import json
import math
import os
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ndsfs  # noqa: E402

P = (6.7, 6.7, 17.3)
TARGET = (0.0, 10649 / 4096, 0.0)
TAN = 921 / 3991
ASP = 1.35
FY = 96 / TAN
FX = 128 / (TAN * ASP)
COLUMNS = (-240, -80, 80, 240)
ROWS = (-110, 0, 105)
FIELD_FRAMES, BLACK_FRAMES, STAGE_FRAMES, SETTLE = 12, 8, 12, 10
THUNDERBOLT, ROOMY = 85, 546


def sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def norm(a):
    length = math.sqrt(dot(a, a))
    return (a[0] / length, a[1] / length, a[2] / length)


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def basis(target):
    forward = norm(sub(target, P))
    right = norm(cross(forward, (0, 1, 0)))
    return forward, right, cross(right, forward)


def views():
    """The default view, then the grid: (u, v) of each view's centre on the default picture plane, DS pixels
    from the screen's centre, v down."""
    return [(0, 0)] + [(u, v) for v in ROWS for u in COLUMNS]


def target_of(u, v):
    f0, r0, u0 = basis(TARGET)
    d = norm(tuple(f0[i] + u / FX * r0[i] - v / FY * u0[i] for i in range(3)))
    distance = math.sqrt(dot(sub(TARGET, P), sub(TARGET, P)))
    return tuple(P[i] + d[i] * distance for i in range(3))


def script():
    lines = ['#include "asm/btlv_effvm.inc"', '', '    ScriptHeader 1', '    ScriptVariant Capture', '',
             'Capture:', '    McssSetMode EFFVM_ALL, 1', '    McssSetValue EFFVM_ALL, 1', '    WaitFrames 20']
    meta = []
    current = tuple(round(c * 4096) for c in TARGET)
    for u, v in views():
        target = tuple(round(c * 4096) for c in target_of(u, v))
        delta = sub(target, current)
        current = target
        meta.append([[u, v], [c / 4096 for c in target]])
        lines += ['    CameraMove 2, 0, 0, 0, %d, %d, %d, 2, 0, 0' % delta,
                  '    WaitFrames %d' % SETTLE,
                  '    SetVanish 0, 1', '    WaitFrames %d' % FIELD_FRAMES,
                  '    SetVanish 1, 1', '    WaitFrames %d' % BLACK_FRAMES,
                  '    SetVanish 0, 0', '    WaitFrames %d' % STAGE_FRAMES,
                  '    SetVanish 1, 0']
    home = tuple(round(c * 4096) for c in TARGET)
    lines += ['    CameraMove 2, 0, 0, 0, %d, %d, %d, 2, 0, 0' % sub(home, current), '    WaitFrames 10',
              '    McssSetMode EFFVM_ALL, 0', '    McssSetValue EFFVM_ALL, 0', '    End', '    .balign 4', '']
    return '\n'.join(lines), meta


def assemble(source, pokebw2):
    includes = ''
    for line in open(os.path.join(pokebw2, 'build.ninja')):
        if line.startswith('as_includes = '):
            includes = line[len('as_includes = '):].split()
            break
    with tempfile.TemporaryDirectory() as work:
        s, o, b = (os.path.join(work, 'capture' + ext) for ext in ('.s', '.o', '.bin'))
        open(s, 'w').write(source)
        subprocess.run(['clang', '--target=armv5te-none-eabi', '-x', 'assembler-with-cpp', '-c'] + includes
                       + ['-DBLACK2', '-o', o, s], cwd=pokebw2, check=True)
        subprocess.run(['llvm-objcopy', '-O', 'binary', o, b], check=True)
        return open(b, 'rb').read()


def make_rom(args):
    base, out = args[0], args[1]
    opt = {args[i]: args[i + 1] for i in range(2, len(args) - 1, 2)}
    kind, field, stage = int(opt['--type']), int(opt['--field']), int(opt['--stage'])
    pokebw2 = opt.get('--pokebw2', os.path.expanduser('~/Documents/GitHub/pokebw2'))
    rom = bytearray(open(base, 'rb').read())
    start, _ = ndsfs.find_file(rom, 'a/1/5/1')
    a, b = ndsfs.narc_members(rom, start)[0]
    assert (b - a) % 44 == 0
    light = rom[a + kind * 44]
    for record in range(a, b, 44):
        rom[record] = light
        rom[record + 1] = 0
        for i in range(20):
            rom[record + 2 + i] = field
            rom[record + 22 + i] = stage
    for file, size, index in ((1, 0x40, field), (2, 0x42, stage)):
        a, _ = ndsfs.narc_members(rom, start)[file]
        record = a + size * index + (size - 0x40)
        for offset in range(0x10, 0x40):
            rom[record + offset] = 0xFF
    source, meta = script()
    data = assemble(source, pokebw2)
    start, _ = ndsfs.find_file(rom, 'a/0/6/5')
    members = ndsfs.narc_members(rom, start)
    a, b = members[ROOMY]
    assert len(data) <= b - a, (len(data), b - a)
    rom[a:a + len(data)] = data
    rom[a + len(data):b] = bytes(b - a - len(data))
    btaf = start + int.from_bytes(rom[start + 12:start + 14], 'little')
    entry = btaf + 12 + ROOMY * 8
    rom[btaf + 12 + THUNDERBOLT * 8:btaf + 20 + THUNDERBOLT * 8] = rom[entry:entry + 8]
    open(out, 'wb').write(rom)
    json.dump(meta, open(out + '.views.json', 'w'))
    print(out, 'script', len(data), 'bytes,', len(meta), 'views, light', light)


def is_black(path):
    from PIL import Image
    histogram = Image.open(path).convert('L').histogram()
    return sum(histogram[:6]) / (256 * 192) > 0.995


def build(args):
    from PIL import Image
    frames_dir, views_json, prefix = args
    files = sorted(glob.glob(os.path.join(frames_dir, 'f_*.png')))
    meta = json.load(open(views_json))
    marks = []
    start = None
    for i, path in enumerate(files):
        if is_black(path):
            if start is None:
                start = i
        else:
            if start is not None and i - start >= BLACK_FRAMES // 2:
                marks.append((start, i - start))
            start = None
    print('black marks (frame, length):', [(os.path.basename(files[s]), n) for s, n in marks])
    assert len(marks) == len(meta), (len(marks), len(meta))
    field_views, stage_views = [], []
    for (_, target), (s, _) in zip(meta, marks):
        b = basis(tuple(target))
        field_views.append((b, Image.open(files[s - FIELD_FRAMES // 2]).convert('RGB').crop((0, 0, 256, 192)).load()))
        stage_views.append((b, Image.open(files[s + BLACK_FRAMES + STAGE_FRAMES // 2]).convert('RGB')
                            .crop((0, 0, 256, 192)).load()))
    f0, r0, u0 = basis(TARGET)

    def sample(views_list, u, v, keep_black):
        d = tuple(f0[i] + u / FX * r0[i] - v / FY * u0[i] for i in range(3))
        best = None
        for (f, r, up), px in views_list:
            z = dot(d, f)
            if z <= 0:
                continue
            x = dot(d, r) / z * FX + 128
            y = -dot(d, up) / z * FY + 96
            if 0.5 <= x < 255.5 and 0.5 <= y < 191.5:
                edge = min(x, 255 - x, y, 191 - y)
                color = px[int(x), int(y)]
                if not keep_black and color == (0, 0, 0):
                    continue
                if best is None or edge > best[0]:
                    best = (edge, color)
        return None if best is None else best[1]

    backdrop = Image.new('RGB', (640, 340))
    bp = backdrop.load()
    missing = 0
    for y in range(340):
        for x in range(640):
            color = sample(field_views, x - 320 + 0.5, y - 172 + 0.5, True)
            if color is None:
                missing += 1
                color = (0, 0, 0)
            bp[x, y] = color
    backdrop.resize((1280, 680), Image.NEAREST).save(prefix + '_backdrop.png')
    print('backdrop', prefix + '_backdrop.png', 'pixels no view saw:', missing)
    width, height = 640, 400
    out = Image.new('RGBA', (width, height), (0, 0, 0, 0))
    so = out.load()
    for y in range(height):
        v = y - 152 + 0.5
        for x in range(width):
            color = sample(stage_views, x - 320 + 0.5, v, False)
            if color is not None:
                so[x, y] = color + (255,)
    out.save(prefix + '_stage.png')
    for name, (y0, y1) in (('base1', (100, 185)), ('base0', (185, height))):
        pts = [(x, y) for y in range(y0, y1) for x in range(width) if so[x, y][3]]
        box = (min(p[0] for p in pts), min(p[1] for p in pts), max(p[0] for p in pts) + 1, max(p[1] for p in pts) + 1)
        im = out.crop(box)
        im.resize((im.width * 2, im.height * 2), Image.NEAREST).save('%s_%s.png' % (prefix, name))
        print(name, 'size', (im.width * 2, im.height * 2), 'centre', (box[0] + box[2] - 320, box[1] + box[3] - 120))


if __name__ == '__main__':
    {'rom': make_rom, 'build': build}[sys.argv[1]](sys.argv[2:])
