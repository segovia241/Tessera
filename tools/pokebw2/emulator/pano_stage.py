"""pano_stage.py FRAMES_DIR OUT_PREFIX: builds the two platforms of a B2W2 stage from the capture of
work/capture_pano.s (eight camera views, each with the field hidden for a while): the stage-only frames are
reprojected onto the default camera's plane and each platform is cut out at x2 as OUT_PREFIX_base0.png (near)
and _base1.png (far). Prints each one's centre in Tessera's stage pixels (field mapping: x 64 + 2 ds, y 2 (ds - 4))."""
import sys, json, math, glob, os
from PIL import Image
frames, prefix = sys.argv[1], sys.argv[2]
fs = sorted(glob.glob(frames + '/f_*.png'))
HERE = os.path.dirname(os.path.abspath(__file__))
VIEWS = os.path.join(HERE, 'pano_views.json')
meta = json.load(open(VIEWS if os.path.exists(VIEWS) else os.path.join(HERE, 'work/pano_views.json')))
runs = []; start = None
for i, f in enumerate(fs):
    h = Image.open(f).convert('L').histogram()
    if sum(h[:8]) / (256 * 192) > 0.3:
        if start is None: start = i
    else:
        if start is not None and i - start >= 4: runs.append((start, i - 1))
        start = None
assert len(runs) == len(meta), (len(runs), len(meta))
P = (6.7, 6.7, 17.3); TAN = 921 / 3991; ASP = 1.35; FY = 96 / TAN; FX = 128 / (TAN * ASP)
sub = lambda a, b: (a[0] - b[0], a[1] - b[1], a[2] - b[2]); dot = lambda a, b: a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
def norm(a):
    l = math.sqrt(dot(a, a)); return (a[0] / l, a[1] / l, a[2] / l)
cross = lambda a, b: (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def basis(t):
    f = norm(sub(t, P)); r = norm(cross(f, (0, 1, 0))); return f, r, cross(r, f)
views = [(basis(t), Image.open(fs[(a + b) // 2]).convert('RGB').load()) for (name, t), (a, b) in zip(meta, runs)]
f0, r0, u0 = views[0][0]
W, H = 640, 400
out = Image.new('RGBA', (W, H), (0, 0, 0, 0)); so = out.load()
for Y in range(H):
    v = (Y * 2 - 120) / 2 + 4 - 96 + 0.5
    for X in range(W):
        u = ((X * 2 - 320) - 320) / 2 + 0.5
        d = tuple(f0[i] + u / FX * r0[i] - v / FY * u0[i] for i in range(3))
        best = None
        for (f, r, up), px in views:
            z = dot(d, f)
            if z <= 0: continue
            x = dot(d, r) / z * FX + 128; y = -dot(d, up) / z * FY + 96
            if 0.5 <= x < 255.5 and 0.5 <= y < 191.5:
                e = min(x, 255 - x, y, 191 - y)
                if best is None or e > best[0]: best = (e, px[int(x), int(y)])
        if best is not None and best[1] != (0, 0, 0): so[X, Y] = best[1] + (255,)
out.save(prefix + '_stage.png')
for name, (y0, y1) in (('base1', (100, 185)), ('base0', (185, H))):
    pts = [(X, Y) for Y in range(y0, y1) for X in range(W) if so[X, Y][3]]
    box = (min(p[0] for p in pts), min(p[1] for p in pts), max(p[0] for p in pts) + 1, max(p[1] for p in pts) + 1)
    im = out.crop(box); im.resize((im.width * 2, im.height * 2), Image.NEAREST).save('%s_%s.png' % (prefix, name))
    print(name, 'size', (im.width * 2, im.height * 2), 'centre', (box[0] + box[2] - 320, box[1] + box[3] - 120))
