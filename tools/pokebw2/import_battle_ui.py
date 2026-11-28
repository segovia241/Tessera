"""Builds the battle HUD's art from pokebw2's battle view archive (ARCID_BTLV, res/graphics/btlv).

python3 tools/pokebw2/import_battle_ui.py [path to pokebw2]

Writes addons/tessera_pokebw2/battle/scene/art/bw2/:
- command_<fight|bag|party|run>_<normal|lit|pressed|disabled>.png: the lower screen's command plates
  (btlv_input.c). BAG, POKEMON and RUN are one plate of 358.png's tiles laid out by 361.nscr in
  colour banks 2, 3 and 4 of Black 2's palette 360.pal (BTLV_INPUT_BG_PALETTE_FILE); here the plate
  is made symmetric (BAG's arrow end, mirrored for the left one) and its label band is left empty
  (tile 0x141), so the game writes the label in the player's language. FIGHT takes the reds of
  bank 0 (the FIGHT! plate of 372.nscr). `lit` is the plate under the cursor, `pressed` while held,
  `disabled` greyed.
"""
import struct
import sys
from pathlib import Path

from PIL import Image, ImageEnhance, ImageOps

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "addons/tessera_pokebw2/battle/scene/art/bw2"
BTLV = "res/graphics/btlv"
PALETTE = "360.pal"
TILES = "358.png"
COMMAND_SCREEN = "361.nscr"
## Rows of 361.nscr the BAG plate spans, its arrow end's columns and a plain middle column.
PLATE_ROWS = range(18, 24)
ARROW_COLUMNS = (7, 8, 9)
MIDDLE_COLUMN = 4
EMPTY_BAND_COLUMN = 1
## Middle columns between the two arrow ends: 8 makes a 112x48 plate.
MIDDLE_TILES = 8
FLIP_H = 0x400
FLIP_V = 0x800


def read_palette(path: Path) -> list:
    values = path.read_text().split()
    count = int(values[2])
    numbers = [int(v) for v in values[3:3 + count * 3]]
    return [tuple(numbers[i * 3:i * 3 + 3]) for i in range(count)]


def read_screen(path: Path) -> tuple:
    data = path.read_bytes()
    size = struct.unpack_from("<I", data, 0x20)[0]
    return struct.unpack_from("<%dH" % (size // 2), data, 0x24)


def draw_tile(out: Image.Image, tiles: Image.Image, x: int, y: int, entry: int, colors: list) -> None:
    tile = entry & 0x3FF
    per_row = tiles.width // 8
    tx = (tile % per_row) * 8
    ty = (tile // per_row) * 8
    src = tiles.load()
    dst = out.load()
    for yy in range(8):
        for xx in range(8):
            sx = 7 - xx if entry & FLIP_H else xx
            sy = 7 - yy if entry & FLIP_V else yy
            index = src[tx + sx, ty + sy]
            if index:
                dst[x + xx, y + yy] = colors[index] + (255,)


def plate(screen: tuple, tiles: Image.Image, colors: list) -> Image.Image:
    rows = list(PLATE_ROWS)
    width = (len(ARROW_COLUMNS) * 2 + MIDDLE_TILES) * 8
    out = Image.new("RGBA", (width, len(rows) * 8), (0, 0, 0, 0))
    band_rows = (2, 3)
    for i, row in enumerate(rows):
        right = [screen[row * 32 + c] for c in ARROW_COLUMNS]
        middle = screen[row * 32 + (EMPTY_BAND_COLUMN if i in band_rows else MIDDLE_COLUMN)]
        entries = [e ^ FLIP_H for e in reversed(right)] + [middle] * MIDDLE_TILES + right
        for j, entry in enumerate(entries):
            draw_tile(out, tiles, j * 8, i * 8, entry, colors)
    return out


def states(image: Image.Image) -> dict:
    alpha = image.getchannel("A")
    rgb = image.convert("RGB")
    lit = ImageEnhance.Brightness(rgb).enhance(1.3)
    pressed = ImageEnhance.Brightness(rgb).enhance(0.7)
    disabled = ImageEnhance.Brightness(ImageOps.grayscale(rgb).convert("RGB")).enhance(0.75)
    result = {"normal": image}
    for name, picture in (("lit", lit), ("pressed", pressed), ("disabled", disabled)):
        picture = picture.convert("RGBA")
        picture.putalpha(alpha)
        result[name] = picture
    return result


def main() -> None:
    pokebw2 = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT.parent / "pokebw2"
    btlv = pokebw2 / BTLV
    palette = read_palette(btlv / PALETTE)
    tiles = Image.open(btlv / TILES)
    screen = read_screen(btlv / COMMAND_SCREEN)
    bag = palette[32:48]
    fight = list(bag)
    fight[13] = palette[15]
    fight[14] = palette[12]
    fight[15] = palette[9]
    banks = {"fight": fight, "bag": bag, "party": palette[48:64], "run": palette[64:80]}
    OUT.mkdir(parents=True, exist_ok=True)
    for kind, colors in banks.items():
        for state, picture in states(plate(screen, tiles, colors)).items():
            picture.save(OUT / ("command_%s_%s.png" % (kind, state)))
    print("battle HUD art written to", OUT)


if __name__ == "__main__":
    main()
