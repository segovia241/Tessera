"""Makes Tessera character sheets of pokeemerald's still objects for the Pokémon template's maps.

python3 tools/pokebw2/import_emerald_objects.py [pokeemerald]

An object that never walks (a cuttable tree, a moving box) is one frame of its
graphics/object_events/pics/ picture; Tessera's sheet has 3 frames by 4 facings
(CHARACTER_SHEETS.md), so that frame is put in all 12 places. Palette index 0 is transparent, as
on the GBA. Writes templates/pokebw2/assets/emerald/objects/<name>.png; Godot imports it.
An object that breaks (`STRIPS`: the cuttable tree, the breakable rock) also gets its whole picture as
<name>_break.png beside it, the frames Emerald plays when Cut or Rock Smash clears it
(sAnim_TreeCut, sAnim_RockBreak), which TBw2Obstacles plays before it goes away.
"""
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "templates/pokebw2/assets/emerald/objects"
# name: (picture under graphics/object_events/pics, frame width, frame height, frame index)
OBJECTS = {
    "cuttable_tree": ("misc/cuttable_tree.png", 16, 16, 0),
    "breakable_rock": ("misc/breakable_rock.png", 16, 16, 0),
    "pushable_boulder": ("misc/pushable_boulder.png", 16, 16, 0),
}
# name: picture whose frames, side by side, are written as <name>_break.png
STRIPS = {
    "cuttable_tree": "misc/cuttable_tree.png",
    "breakable_rock": "misc/breakable_rock.png",
}
COLUMNS = 3
ROWS = 4


def frame(picture: Path, width: int, height: int, index: int) -> Image.Image:
    source = Image.open(picture)
    transparent = 0 if source.mode == "P" else None
    rgba = source.convert("RGBA")
    if transparent is not None:
        indices = source.load()
        pixels = rgba.load()
        for y in range(source.height):
            for x in range(source.width):
                if indices[x, y] == transparent:
                    pixels[x, y] = (0, 0, 0, 0)
    per_row = max(source.width // width, 1)
    left = (index % per_row) * width
    top = (index // per_row) * height
    return rgba.crop((left, top, left + width, top + height))


def main() -> None:
    emerald = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT.parent / "pokeemerald"
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (picture, width, height, index) in OBJECTS.items():
        still = frame(emerald / "graphics/object_events/pics" / picture, width, height, index)
        sheet = Image.new("RGBA", (width * COLUMNS, height * ROWS), (0, 0, 0, 0))
        for row in range(ROWS):
            for column in range(COLUMNS):
                sheet.paste(still, (column * width, row * height))
        sheet.save(OUT / (name + ".png"))
        print("wrote", name)
    for name, picture in STRIPS.items():
        source = Image.open(emerald / "graphics/object_events/pics" / picture)
        strip = frame(emerald / "graphics/object_events/pics" / picture, source.width, source.height, 0)
        strip.save(OUT / (name + "_break.png"))
        print("wrote", name + "_break")


if __name__ == "__main__":
    main()
