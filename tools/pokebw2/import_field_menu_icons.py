"""Imports the icons of Black 2's field menu (the X menu on the touch screen) as 32x32 pictures.

python3 tools/pokebw2/import_field_menu_icons.py [--from <pokebw2>]

`FIELD_MENU_ICON_FILES` (src/ov036/field_menu.c) names each item's characters, cells and animations
in res/graphics/field_menu; the cells (`.ncer`) draw one 32x32 object: cell 0 the icon at rest (the
characters' first 32x32, in its palette bank), cells 1 to 4 the icon while the item is selected
(the characters' second 32x32, in the next bank). The banks are those of 02.pal, the menu's
palette (`ClActSys_LoadPlttRange(arc, 2, ...)`). Writes `<name>.png` and `<name>_selected.png` to
addons/tessera_pokebw2/art/bw2/ui/start_menu/icons/.
"""

import struct
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "addons/tessera_pokebw2/art/bw2/ui/start_menu/icons"
SIDE = 32
# name: (characters, cells) of FIELD_MENU_ICON_FILES, by item: Pokémon, Pokédex, Bag, Trainer Card,
# Save, Options, Return; then the girl's Bag and Pokédex, and Retire.
ICONS = {
    "pokemon": (0x09, 0x19),
    "pokedex": (0x0D, 0x1D),
    "bag": (0x07, 0x17),
    "trainer_card": (0x0C, 0x1C),
    "save": (0x0A, 0x1A),
    "options": (0x06, 0x16),
    "bag_girl": (0x08, 0x18),
    "pokedex_girl": (0x0E, 0x1E),
    "retire": (0x0B, 0x1B),
}


def read_palette(path: Path) -> list:
    values = path.read_text().split()
    count = int(values[2])
    numbers = [int(v) for v in values[3:3 + count * 3]]
    return [tuple(numbers[i * 3:i * 3 + 3]) for i in range(count)]


def cell_objects(path: Path) -> list:
    """(first tile, palette bank) of the one object of each cell."""
    data = path.read_bytes()
    at = data.find(b"KBEC")
    count, attributes, offset = struct.unpack_from("<HHI", data, at + 8)
    cells = at + 8 + offset
    entry = 16 if attributes & 1 else 8
    objects = cells + count * entry
    found = []
    for index in range(count):
        _count, _bounds, object_offset = struct.unpack_from("<HHI", data, cells + index * entry)
        _attr0, _attr1, attr2 = struct.unpack_from("<HHH", data, objects + object_offset)
        found.append((attr2 & 0x3FF, attr2 >> 12))
    return found


def draw(characters: Image.Image, tile: int, bank: int, colours: list) -> Image.Image:
    top = (tile // (characters.width // 8)) * 8
    source = characters.load()
    out = Image.new("RGBA", (SIDE, SIDE), (0, 0, 0, 0))
    target = out.load()
    for y in range(SIDE):
        for x in range(SIDE):
            index = source[x, top + y] % 16
            if index:
                target[x, y] = colours[bank * 16 + index] + (255,)
    return out


def main() -> None:
    args = sys.argv[1:]
    source = ROOT.parent / "pokebw2"
    if "--from" in args:
        source = Path(args[args.index("--from") + 1])
    folder = source / "res/graphics/field_menu"
    colours = read_palette(folder / "02.pal")
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (characters_file, cells_file) in ICONS.items():
        characters = Image.open(folder / ("%02d.png" % characters_file))
        objects = cell_objects(folder / ("%02d.ncer" % cells_file))
        rest_tile, rest_bank = objects[0]
        selected_tile, selected_bank = objects[1]
        draw(characters, rest_tile, rest_bank, colours).save(OUT / (name + ".png"))
        draw(characters, selected_tile, selected_bank, colours).save(OUT / (name + "_selected.png"))
        print(name, "rest bank", rest_bank, "selected bank", selected_bank)


if __name__ == "__main__":
    main()
