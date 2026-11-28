"""Writes the PC box wallpapers from pokebw2's res/graphics/box2 (files 14-37 with palettes 38-61,
index 0 transparent): python3 tools/pokebw2/import_box_art.py [pokebw2]
-> addons/tessera_pokebw2/art/bw2/ui/box/wallpaper_00.png .. wallpaper_23.png (168x160: the name
strip on top, the box below).
"""
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]


def palette(path: Path) -> list:
    words = path.read_text().split()
    count = int(words[2])
    values = [int(v) for v in words[3:3 + count * 3]]
    return [tuple(values[i * 3:i * 3 + 3]) for i in range(count)]


def main() -> None:
    pokebw2 = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT.parent / "pokebw2"
    src = pokebw2 / "res/graphics/box2"
    out = ROOT / "addons/tessera_pokebw2/art/bw2/ui/box"
    out.mkdir(parents=True, exist_ok=True)
    for i in range(24):
        tiles = Image.open(src / ("%02d.png" % (14 + i)))
        colors = palette(src / ("%02d.pal" % (38 + i)))
        image = Image.new("RGBA", tiles.size)
        image.putdata([(0, 0, 0, 0) if q % 16 == 0 else colors[q % len(colors)] + (255,) for q in tiles.get_flattened_data()])
        image.save(out / ("wallpaper_%02d.png" % i))
    print("written", out)


if __name__ == "__main__":
    main()
