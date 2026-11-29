"""Widens pbs-unity's 16:9 battle backgrounds (320x180, one screen) to what the battle camera can show.

python3 tools/pokebw2/make_wide_backdrops.py [path to pbs-unity]

The camera pans and zooms over 1280x640 stage pixels round the 640x360 screen (`TBattleBackdrop.area`), so
a background needs 640x320 of its own pixels, drawn at x2 like the rest of the DS-sized art: the picture
keeps its place in the middle and grows 160 to each side (mirrored, so the bands go on without a seam),
60 up and 80 down (its edge rows repeated, fading to their mean colour). Writes
addons/tessera_pokebw2/battle/scene/backdrops/pbs_<name>.png, 1280x640, for `pbs_<name>.tscn`.
"""
import sys
from pathlib import Path

from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "addons/tessera_pokebw2/battle/scene/backdrops"
SOURCES = {"field": "Field.png", "bw2_grass": "BW2-Grass.png"}
SIDE, TOP, BOTTOM = 160, 60, 80
FADE_ROWS = 16


def widen(source: Image.Image) -> Image.Image:
    width, height = source.size
    wide = Image.new("RGB", (width + SIDE * 2, height + TOP + BOTTOM))
    mirrored = ImageOps.mirror(source)
    wide.paste(mirrored.crop((width - SIDE, 0, width, height)), (0, TOP))
    wide.paste(source, (SIDE, TOP))
    wide.paste(mirrored.crop((0, 0, SIDE, height)), (SIDE + width, TOP))
    extend(wide, TOP, -1, TOP)
    extend(wide, TOP + height - 1, 1, BOTTOM)
    return wide.resize((wide.width * 2, wide.height * 2), Image.NEAREST)


def extend(wide: Image.Image, edge: int, step: int, rows: int) -> None:
    """Repeats the row `edge` over `rows` rows up (step -1) or down, each nearer the row's mean colour: the
    differences along the row would otherwise go on as streaks."""
    pixels = wide.load()
    row = [pixels[x, edge] for x in range(wide.width)]
    mean = tuple(sum(color[i] for color in row) / len(row) for i in range(3))
    for n in range(1, rows + 1):
        weight = min(1.0, n / FADE_ROWS)
        for x in range(wide.width):
            pixels[x, edge + step * n] = tuple(round(row[x][i] + (mean[i] - row[x][i]) * weight) for i in range(3))


def main() -> None:
    pbs = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT.parent / "pbs-unity"
    for name, file in SOURCES.items():
        picture = widen(Image.open(pbs / "Assets/Graphics/Backgrounds" / file).convert("RGB"))
        picture.save(OUT / ("pbs_%s.png" % name))
        print("pbs_%s.png" % name, picture.size)


if __name__ == "__main__":
    main()
