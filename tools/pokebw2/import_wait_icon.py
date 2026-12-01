"""Builds the wait icon from pokebw2's extracted time icon (res/graphics/time_icon/00.png).

python3 tools/pokebw2/import_wait_icon.py [path to pokebw2]

The icon (src/system/time_icon.c, `WaitIcon`) is 8 frames of 16x16, one above the other: a rounded
square in the colour of the text with the text's shadow round it, and a hand in the window's colour
that goes round. pokebw2 draws it into the corner of a message window with that window's palette
(index 1 the text, 2 its shadow, 15 the window's fill; 0 is not drawn), so the colours here are
the field message window's (`TBw2MessageStyle`: dark gray 96,96,96, light gray 208,208,200, fill
248,248,248).

Writes addons/tessera_pokebw2/art/bw2/ui/common/wait_icon.png (16x128, transparent where index 0).
"""
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "addons/tessera_pokebw2/art/bw2/ui/common/wait_icon.png"
COLOURS = {
    1: (96, 96, 96, 255),
    2: (208, 208, 200, 255),
    15: (248, 248, 248, 255),
}


def main() -> None:
    pokebw2 = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT.parent / "pokebw2"
    source = Image.open(pokebw2 / "res/graphics/time_icon/00.png")
    out = Image.new("RGBA", source.size)
    out.putdata([COLOURS.get(index, (0, 0, 0, 0)) for index in source.get_flattened_data()])
    OUT.parent.mkdir(parents=True, exist_ok=True)
    out.save(OUT)
    print("wrote %s (%dx%d)" % (OUT.relative_to(ROOT), out.width, out.height))


if __name__ == "__main__":
    main()
