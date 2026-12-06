#!/usr/bin/env python3
"""Drops the flat contours of TrueType glyphs: contours with no area, which should draw nothing.

Godot rasterizes a flat contour (points on one line, or a single point) as a stray pixel. Fixed so
far (2026-12-06):
- `addons/tessera_pokebw2/fonts/power_clear_bold.ttf` `space`: one contour of three points on the
  line y = -318, a dot under every space of a bold label (the New Game rules screen).
- `addons/tessera_pokebw2/fonts/power_green.ttf` `OE` (Œ) and `uni2779` (❹): a one-point contour
  each, besides their real outline.

Only the flat contours go; the glyph's other contours and its advance width stay. A glyph whose
contours all go becomes empty. `--scan` lists the glyphs that have flat contours and changes nothing.
Note that a glyph whose contours add up to no area is not flat: `uni25B3` (△) of power_green has
contours wound both ways that cancel out in the sum but all draw.

Needs fontTools (`pip install fonttools`).

    python3 tools/fonts/clear_glyph.py --scan addons/tessera_pokebw2/fonts/power_green.ttf
    python3 tools/fonts/clear_glyph.py addons/tessera_pokebw2/fonts/power_green.ttf OE uni2779
"""
import argparse
import sys

from fontTools.ttLib import TTFont
from fontTools.ttLib.tables._g_l_y_f import Glyph, GlyphCoordinates


def contour_area(points: list) -> float:
    total: float = 0.0
    for i in range(len(points)):
        x1, y1 = points[i]
        x2, y2 = points[(i + 1) % len(points)]
        total += x1 * y2 - x2 * y1
    return total / 2.0


def flat_contours(glyf, name: str) -> list:
    glyph = glyf[name]
    if glyph.isComposite() or glyph.numberOfContours <= 0:
        return []
    coordinates, ends, _flags = glyph.getCoordinates(glyf)
    flat: list = []
    start: int = 0
    for index, end in enumerate(ends):
        if abs(contour_area(list(coordinates[start:end + 1]))) < 1:
            flat.append(index)
        start = end + 1
    return flat


def drop_contours(glyf, name: str, drop: list) -> None:
    glyph = glyf[name]
    coordinates, ends, flags = glyph.getCoordinates(glyf)
    kept_points: list = []
    kept_flags: list = []
    kept_ends: list = []
    start: int = 0
    for index, end in enumerate(ends):
        if index not in drop:
            kept_points.extend(coordinates[start:end + 1])
            kept_flags.extend(flags[start:end + 1])
            kept_ends.append(len(kept_points) - 1)
        start = end + 1
    if not kept_ends:
        empty = Glyph()
        empty.numberOfContours = 0
        glyf[name] = empty
        return
    glyph.coordinates = GlyphCoordinates(kept_points)
    glyph.flags = bytearray(kept_flags)
    glyph.endPtsOfContours = kept_ends
    glyph.numberOfContours = len(kept_ends)
    glyph.recalcBounds(glyf)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("font")
    parser.add_argument("glyphs", nargs="*", help="glyph names to fix, e.g. space")
    parser.add_argument("--scan", action="store_true", help="only list the glyphs with flat contours")
    args = parser.parse_args()
    font = TTFont(args.font)
    glyf = font["glyf"]
    if args.scan:
        for name in glyf.keys():
            flat = flat_contours(glyf, name)
            if flat:
                print(f"{name}: flat contours {flat} of {glyf[name].numberOfContours}")
        return 0
    changed: int = 0
    for name in args.glyphs:
        if name not in glyf:
            print(f"{name}: not in the font", file=sys.stderr)
            continue
        flat = flat_contours(glyf, name)
        if not flat:
            print(f"{name}: no flat contours, left")
            continue
        drop_contours(glyf, name, flat)
        changed += 1
        print(f"{name}: flat contours {flat} removed, advance kept ({font['hmtx'][name][0]})")
    if changed:
        font.save(args.font)
    return 0


if __name__ == "__main__":
    sys.exit(main())
