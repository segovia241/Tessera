"""Builds the battle HUD's art from pokebw2's battle view archive (ARCID_BTLV, res/graphics/btlv).

python3 tools/pokebw2/import_battle_ui.py [path to pokebw2]

Writes addons/tessera_pokebw2/battle/scene/art/bw2/:
- command_<fight|bag|party|run>_<normal|lit|pressed|disabled>.png: the lower screen's command plates
  (btlv_input.c). BAG, POKEMON and RUN are one plate of 358.png's tiles laid out by 361.nscr in
  colour banks 2, 3 and 4 of Black 2's palette 360.pal (BTLV_INPUT_BG_PALETTE_FILE); here the plate
  is made symmetric (BAG's arrow end, mirrored for the left one), 112x48, and its label band is left empty
  (tile 0x141), so the game writes the label in the player's language. FIGHT takes the reds of
  bank 0 (the FIGHT! plate of 372.nscr). `lit` is the plate under the cursor, `pressed` while held,
  `disabled` greyed.
- hpbox_foe.png, hpbox_player.png: the HP boxes of the upper screen (btlv_gauge.c): the name plate
  (435.png by 436.ncer for the foe; for the player the compact plate B2W2 gives it in triple and
  rotation battles, 438.png by 439.ncer, as btlv_gauge.c loads it for the player's side in single and double battles,
  with its EXP bar; Black 2's palette 431.pal)
  with its empty HP bar (447.png by 448.ncer at plate + (0, 7) for the foe, (8, 7) for the player, and the player's EXP bar, 453.png by 454.ncer at (8, 21)),
  cropped to what is drawn. In the crop the HP bar's fill (6 tiles, 48 dots) starts at (38, 6) on
  the foe's and (48, 6) on the player's; `BtlvGauge_SetPos` places them.
- hp_digits.png: the gauge's HP number glyphs, 8x8 each, in the order 0123456789/ (434.png's tiles
  41 to 50 and the slash of the HP number actor's 456.png, its fourth tile).
- move_<type>_<normal|lit|pressed|disabled>.png and move_none_*.png: the move buttons of the lower
  screen: the first button of 372.nscr (its 512x512 map, the 128x48 plate at (256, 224) in colour
  bank 9, 128x48) with the move type's palette in that bank (MOVE_TYPE_TILE_PALETTES, 464.pal to 480.pal;
  463.pal for an empty slot, as `BtlvInput_DrawMoveButtons` loads them). Gen 5 has no Fairy type:
  its plate takes Psychic's palette turned pink.
- hp_gauge.png: the HP gauge alone (the "HP" letters and the bar's frame), for lists of Pokémon.
- move_screen.png: the move screen's red and grey backdrop without its plates, 320x180 (the menu
  draws it at x2 over the whole screen).
- message_band.png: a column of the battle's message window (btlv_scu.c: BG1 at tile (1, 19), 30x4, framed by
  BmpWin_MakeFrameScreen with 356.png's tiles 1 and 6 in 357.pal, filled with colour 12), 8x48 from the top of its
  frame (y 144) to the bottom: two lines of greys at the top and bottom of a black band. The DS adds 7/16 of the
  screen under it (G2 blend 31, 7), so the colours are written with an alpha of 9/16 for a premultiplied blend.
- ability_player.png, ability_foe.png: the ability pop-ups of the upper screen (btlv_scu.c's
  BtlvScuAbilityWin): 483.png's tiles laid out by 485.nscr (the player's side, 144x32 at (0, 112))
  and 486.nscr (the foe's, 136x32 at (120, 48)) in colour banks 1 and 2 of 484.pal. The game writes
  the Pokémon's name at (8, 7) and its ability ending at x 132, y 18.
- stat_window.png: the frame of the window that shows a Pokémon's stats as it grows a level (btlv_scu.c's
  statWin: BG3 at tile (21, 37), 10x12, framed by BmpWin_MakeFrameScreen with 491.png's eight tiles in colour
  bank 3 of 484.pal and filled with colour 12), as a 24x24 nine-patch with 8-dot margins. The game writes the
  six lines 16 dots apart in colour 1 with colour 9 as their shadow.
- gender_male.png, gender_female.png: the gauge's gender marks, 8x10 (each an 8x16 sprite of 434.png's
  tiles 28-29 and 30-31, whose mark fills its bottom ten rows).
- hp_fill_<green|yellow|red>.png, exp_fill.png: the full 8-dot tiles the gauge copies into the bars
  (434.png tiles 8, 17, 26 and 40), repeated across the bar by the game.
- ball_gauge_balls.png: the balls of a side's party gauge at a trainer battle's start (btlv_b_gauge.c),
  the 25 first cells of 461.ncer (459.png in 460.pal), 16x16 each in a row: 0 to 7 a Pokémon that can
  fight, 8 to 15 one with a status, 16 to 23 a fainted one (each a roll, played by 462.nanr at 4 frames a
  cell, forward on the player's side and backward on the foe's; the first cell once it stops), 24 an empty
  place.
- ball_gauge_frame_foe.png, ball_gauge_frame_player.png: the gauge's bar (cells 25 and 26), 192 wide; the
  actor's point is at (112, 2) of the foe's and (64, 2) of the player's.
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


## The OBJ size of each shape and size pair of an OAM entry.
OBJ_SIZES = {(0, 0): (8, 8), (0, 1): (16, 16), (0, 2): (32, 32), (0, 3): (64, 64), (1, 0): (16, 8),
    (1, 1): (32, 8), (1, 2): (32, 16), (1, 3): (64, 32), (2, 0): (8, 16), (2, 1): (8, 32),
    (2, 2): (16, 32), (2, 3): (32, 64)}
GAUGE_PALETTE = "431.pal"
GAUGE_TILES = "434.png"
GAUGE_FILLS = {"hp_fill_green": 8, "hp_fill_yellow": 17, "hp_fill_red": 26, "exp_fill": 40}
FOE_PLATE = ("435.png", "436.ncer")
PLAYER_PLATE = ("438.png", "439.ncer")
HP_NUMBER_TILES = "456.png"
FIRST_DIGIT_TILE = 41
HP_BAR = ("447.png", "448.ncer")
EXP_BAR = ("453.png", "454.ncer")


def read_cells(path: Path) -> tuple:
    """The cells of an NCER (each a list of OAM dicts) and its tile boundary in bytes."""
    data = path.read_bytes()
    block = data.find(b"KBEC")
    count, attributes, cell_offset, mapping = struct.unpack_from("<HHII", data, block + 8)
    start = block + 8 + cell_offset
    cell_size = 16 if attributes & 1 else 8
    oam_start = start + count * cell_size
    cells = []
    for i in range(count):
        oam_count, _attr, oam_offset = struct.unpack_from("<HHI", data, start + i * cell_size)
        oams = []
        for j in range(oam_count):
            a0, a1, a2 = struct.unpack_from("<HHH", data, oam_start + oam_offset + j * 6)
            y = a0 & 0xFF
            x = a1 & 0x1FF
            w, h = OBJ_SIZES[((a0 >> 14) & 3, (a1 >> 14) & 3)]
            oams.append({"x": x - 512 if x > 255 else x, "y": y - 256 if y > 127 else y, "w": w, "h": h,
                "tile": a2 & 0x3FF, "bank": (a2 >> 12) & 0xF, "flip_h": bool(a1 & 0x1000), "flip_v": bool(a1 & 0x2000)})
        cells.append(oams)
    return cells, 32 << (mapping & 0xF)


def draw_cell(out: Image.Image, origin: tuple, cell: list, tiles: Image.Image, palette: list, boundary: int) -> None:
    src = tiles.load()
    dst = out.load()
    per_row = tiles.width // 8
    for oam in reversed(cell):
        first = oam["tile"] * (boundary // 32)
        columns = oam["w"] // 8
        for ty in range(oam["h"] // 8):
            for tx in range(columns):
                tile = first + ty * columns + tx
                sx, sy = (tile % per_row) * 8, (tile // per_row) * 8
                for yy in range(8):
                    for xx in range(8):
                        index = src[sx + xx, sy + yy]
                        if not index:
                            continue
                        px, py = tx * 8 + xx, ty * 8 + yy
                        if oam["flip_h"]:
                            px = oam["w"] - 1 - px
                        if oam["flip_v"]:
                            py = oam["h"] - 1 - py
                        dst[origin[0] + oam["x"] + px, origin[1] + oam["y"] + py] = palette[oam["bank"] * 16 + index] + (255,)


def hp_box(btlv: Path, palette: list, plate: tuple, bars: list) -> Image.Image:
    canvas = Image.new("RGBA", (200, 80), (0, 0, 0, 0))
    origin = (100, 30)
    for index, ((png, ncer), offset) in enumerate([(plate, (0, 0))] + bars):
        cells, boundary = read_cells(btlv / ncer)
        draw_cell(canvas, (origin[0] + offset[0], origin[1] + offset[1]), cells[0], Image.open(btlv / png), palette, boundary)
        if index == 0:
            box = canvas.getbbox()
            strip_plate_marks(canvas)
    drawn = canvas.getbbox()
    return canvas.crop((min(box[0], drawn[0]), min(box[1], drawn[1]), max(box[2], drawn[2]), max(box[3], drawn[3])))


def hp_gauge(btlv: Path, palette: list) -> Image.Image:
    """The HP gauge alone, without a plate: the "HP" letters and the bar's frame (menus that list
    Pokémon draw it under each name)."""
    canvas = Image.new("RGBA", (200, 80), (0, 0, 0, 0))
    cells, boundary = read_cells(btlv / HP_BAR[1])
    draw_cell(canvas, (100, 30), cells[0], Image.open(btlv / HP_BAR[0]), palette, boundary)
    return canvas.crop(canvas.getbbox())


BODY_ROW_PIXELS = 40


def strip_plate_marks(plate: Image.Image) -> None:
    """Clears the drawn "Lv" mark: what stands in the right half above the plate's body (its first
    row with more than BODY_ROW_PIXELS pixels). The level and its caption are written as text, so a
    game can say "Lv." or "Nv.". The "HP" letters stay as the game drew them, with their top
    outline, which rises over the body in the left half."""
    pixels = plate.load()
    for y in range(plate.height):
        if sum(1 for x in range(plate.width) if pixels[x, y][3]) > BODY_ROW_PIXELS:
            break
        box = plate.getbbox()
        middle = (box[0] + box[2]) // 2
        for x in range(middle, plate.width):
            pixels[x, y] = (0, 0, 0, 0)


def gauge_tile(btlv: Path, palette: list, tile: int) -> Image.Image:
    tiles = Image.open(btlv / GAUGE_TILES)
    src = tiles.load()
    out = Image.new("RGBA", (8, 8), (0, 0, 0, 0))
    dst = out.load()
    sx, sy = (tile % (tiles.width // 8)) * 8, (tile // (tiles.width // 8)) * 8
    for yy in range(8):
        for xx in range(8):
            index = src[sx + xx, sy + yy]
            if index:
                dst[xx, yy] = palette[index] + (255,)
    return out


GENDER_MARK_TOP = 6


def gender_mark(btlv: Path, palette: list, top_tile: int) -> Image.Image:
    """The 8x16 gender sprite starting at `top_tile`, cropped to the rows the mark fills."""
    sprite = Image.new("RGBA", (8, 16), (0, 0, 0, 0))
    sprite.paste(gauge_tile(btlv, palette, top_tile), (0, 0))
    sprite.paste(gauge_tile(btlv, palette, top_tile + 1), (0, 8))
    return sprite.crop((0, GENDER_MARK_TOP, 8, 16))


MOVE_SCREEN = "372.nscr"
MOVE_PLATE = (256, 224, 128, 48)
## The plate's tile columns kept: all of them, B2W2's 128x48 plate as it is.
MOVE_COLUMNS = tuple(range(16))
MOVE_BANK = 9
MOVE_EMPTY_PALETTE = 463
## MOVE_TYPE_TILE_PALETTES (btlv_input.c) by Gen 5's type order.
MOVE_PALETTES = {"normal": 464, "fighting": 470, "flying": 473, "poison": 471, "ground": 472, "rock": 476,
    "bug": 475, "ghost": 477, "steel": 479, "fire": 465, "water": 466, "grass": 468, "electric": 467,
    "psychic": 469, "ice": 478, "dragon": 474, "dark": 480}


def screen_region(screen: tuple, width: int, tiles: Image.Image, colors: list, region: tuple) -> Image.Image:
    """Draws `region` (x, y, w, h) of a screen map `width` pixels wide (512-wide maps are stored as
    256x256 blocks)."""
    rx, ry, rw, rh = region
    out = Image.new("RGBA", (rw, rh), (0, 0, 0, 0))
    blocks_per_row = max(1, width // 256)
    for i, entry in enumerate(screen):
        block, j = divmod(i, 1024)
        x = (block % blocks_per_row) * 256 + (j % 32) * 8
        y = (block // blocks_per_row) * 256 + (j // 32) * 8
        if rx <= x < rx + rw and ry <= y < ry + rh and entry & 0x3FF:
            bank = entry >> 12
            draw_tile(out, tiles, x - rx, y - ry, entry, colors[bank * 16:bank * 16 + 16])
    return out


MOVE_BACKDROP = (256, 192, 256, 192)
MOVE_BACKDROP_BANKS = (0, 1)
BACKDROP_SIZE = (320, 180)


def move_backdrop(screen: tuple, tiles: Image.Image, colors: list) -> Image.Image:
    """The move screen's backdrop (the frame of the map with the four plate places, without the
    plates: only the banks of the red and grey halves over the screen's backdrop colour), fitted to
    half the game's screen: its edge columns repeated to 320 wide and 6 rows cut off the top and the
    bottom, so drawn at x2 it covers 640x360 with square pixels."""
    rx, ry, rw, rh = MOVE_BACKDROP
    frame = Image.new("RGBA", (rw, rh), colors[0] + (255,))
    for i, entry in enumerate(screen):
        block, j = divmod(i, 1024)
        x = (block % 2) * 256 + (j % 32) * 8
        y = (block // 2) * 256 + (j // 32) * 8
        bank = entry >> 12
        if rx <= x < rx + rw and ry <= y < ry + rh and entry & 0x3FF and bank in MOVE_BACKDROP_BANKS:
            draw_tile(frame, tiles, x - rx, y - ry, entry, colors[bank * 16:bank * 16 + 16])
    width, height = BACKDROP_SIZE
    side = (width - rw) // 2
    top = (rh - height) // 2
    out = Image.new("RGBA", BACKDROP_SIZE, (0, 0, 0, 0))
    out.paste(frame.crop((0, top, rw, top + height)), (side, 0))
    left = out.crop((side, 0, side + 1, height))
    right = out.crop((side + rw - 1, 0, side + rw, height))
    for x in range(side):
        out.paste(left, (x, 0))
        out.paste(right, (side + rw + x, 0))
    return out


def narrow(image: Image.Image, columns: tuple) -> Image.Image:
    """The tile columns `columns` of `image`, side by side."""
    out = Image.new("RGBA", (len(columns) * 8, image.height), (0, 0, 0, 0))
    for i, column in enumerate(columns):
        out.paste(image.crop((column * 8, 0, column * 8 + 8, image.height)), (i * 8, 0))
    return out


def fairy_palette(psychic: list) -> list:
    """Psychic's colours turned pink; its greys (the plate's mesh and band) stay."""
    pink = []
    for r, g, b in psychic:
        if max(r, g, b) - min(r, g, b) < 24:
            pink.append((r, g, b))
        else:
            pink.append((min(255, r + 20), min(255, int(g * 0.6 + 40)), min(255, int(b * 0.8 + 60))))
    return pink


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


def message_band(btlv: Path) -> Image.Image:
    tiles = Image.open(btlv / "356.png").load()
    colors = read_palette(btlv / "357.pal")[:16]
    alpha = round(255 * 9 / 16)
    out = Image.new("RGBA", (8, 48), (0, 0, 0, 0))
    dst = out.load()
    rows = [(1, y) for y in range(8)] + [None] * 32 + [(6, y) for y in range(8)]
    for y, row in enumerate(rows):
        for x in range(8):
            index = 12 if row is None else tiles[row[0] * 8 + x, row[1]]
            if index:
                dst[x, y] = colors[index] + (alpha,)
    return out


def stat_window(btlv: Path) -> Image.Image:
    tiles = Image.open(btlv / "491.png").load()
    colors = read_palette(btlv / "484.pal")[48:64]
    out = Image.new("RGBA", (24, 24), colors[12] + (255,))
    dst = out.load()
    places = [(0, 0), (1, 0), (2, 0), (0, 1), (2, 1), (0, 2), (1, 2), (2, 2)]
    for tile, place in enumerate(places):
        for y in range(8):
            for x in range(8):
                index = tiles[tile * 8 + x, y]
                dst[place[0] * 8 + x, place[1] * 8 + y] = colors[index] + (255,) if index else (0, 0, 0, 0)
    return out


def ability_plate(btlv: Path, screen_file: str, bank: int, region: tuple) -> Image.Image:
    """An ability pop-up: `region` (x, y, width, height in tiles) of its screen."""
    tiles = Image.open(btlv / "483.png")
    colors = read_palette(btlv / "484.pal")[bank * 16:bank * 16 + 16]
    screen = read_screen(btlv / screen_file)
    out = Image.new("RGBA", (region[2] * 8, region[3] * 8), (0, 0, 0, 0))
    for row in range(region[3]):
        for column in range(region[2]):
            entry = screen[(region[1] + row) * 32 + region[0] + column]
            if entry & 0x3FF:
                draw_tile(out, tiles, column * 8, row * 8, entry, colors)
    return out


def cell_image(btlv: Path, cells: list, index: int, palette: list, boundary: int) -> tuple:
    """Cell `index` of the ball gauge drawn on its own, and where the actor's point is in it."""
    cell = cells[index]
    left = min(oam["x"] for oam in cell)
    top = min(oam["y"] for oam in cell)
    right = max(oam["x"] + oam["w"] for oam in cell)
    bottom = max(oam["y"] + oam["h"] for oam in cell)
    out = Image.new("RGBA", (right - left, bottom - top), (0, 0, 0, 0))
    draw_cell(out, (-left, -top), cell, Image.open(btlv / "459.png"), palette, boundary)
    return out, (-left, -top)


def ball_gauge(btlv: Path) -> None:
    palette = read_palette(btlv / "460.pal")
    cells, boundary = read_cells(btlv / "461.ncer")
    balls = Image.new("RGBA", (16 * 25, 16), (0, 0, 0, 0))
    for index in range(25):
        balls.alpha_composite(cell_image(btlv, cells, index, palette, boundary)[0], (16 * index, 0))
    balls.save(OUT / "ball_gauge_balls.png")
    for index, side in ((25, "foe"), (26, "player")):
        image, point = cell_image(btlv, cells, index, palette, boundary)
        image.save(OUT / ("ball_gauge_frame_%s.png" % side))
        print("ball gauge frame", side, image.size, "point", point)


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
    move_screen = read_screen(btlv / MOVE_SCREEN)
    move_backdrop(move_screen, tiles, palette).save(OUT / "move_screen.png")
    move_palettes = {name: read_palette(btlv / ("%d.pal" % number))[:16] for name, number in MOVE_PALETTES.items()}
    move_palettes["fairy"] = fairy_palette(move_palettes["psychic"])
    move_palettes["none"] = read_palette(btlv / ("%d.pal" % MOVE_EMPTY_PALETTE))[:16]
    for kind, bank in move_palettes.items():
        colors = list(palette)
        colors[MOVE_BANK * 16:MOVE_BANK * 16 + 16] = bank
        plate_image = narrow(screen_region(move_screen, 512, tiles, colors, MOVE_PLATE), MOVE_COLUMNS)
        for state, picture in states(plate_image).items():
            picture.save(OUT / ("move_%s_%s.png" % (kind, state)))
    gauge_palette = read_palette(btlv / GAUGE_PALETTE)
    hp_gauge(btlv, gauge_palette).save(OUT / "hp_gauge.png")
    hp_box(btlv, gauge_palette, FOE_PLATE, [(HP_BAR, (0, 7))]).save(OUT / "hpbox_foe.png")
    hp_box(btlv, gauge_palette, PLAYER_PLATE, [(HP_BAR, (8, 7)), (EXP_BAR, (8, 21))]).save(OUT / "hpbox_player.png")
    digits = Image.new("RGBA", (88, 8), (0, 0, 0, 0))
    for d in range(10):
        digits.alpha_composite(gauge_tile(btlv, gauge_palette, FIRST_DIGIT_TILE + d), (d * 8, 0))
    numbers = Image.open(btlv / HP_NUMBER_TILES)
    src = numbers.load()
    slash = digits.load()
    for yy in range(8):
        for xx in range(8):
            index = src[24 + xx, yy]
            if index:
                slash[80 + xx, yy] = gauge_palette[index] + (255,)
    digits.save(OUT / "hp_digits.png")
    gender_mark(btlv, gauge_palette, 28).save(OUT / "gender_male.png")
    gender_mark(btlv, gauge_palette, 30).save(OUT / "gender_female.png")
    for name, tile in GAUGE_FILLS.items():
        gauge_tile(btlv, gauge_palette, tile).save(OUT / (name + ".png"))
    message_band(btlv).save(OUT / "message_band.png")
    ability_plate(btlv, "485.nscr", 1, (0, 14, 18, 4)).save(OUT / "ability_player.png")
    ability_plate(btlv, "486.nscr", 2, (15, 6, 17, 4)).save(OUT / "ability_foe.png")
    stat_window(btlv).save(OUT / "stat_window.png")
    ball_gauge(btlv)
    print("battle HUD art written to", OUT)


if __name__ == "__main__":
    main()
