"""Imports Black 2 / White 2's C-Gear and its menus' graphics for Kuronia's connection screen.

    python3 -I tools/pokebw2/import_cgear_art.py [--from <pokebw2>] [--reference <folder>]

The C-Gear (src/ov079/c_gear_sw.c, archive res/graphics/c_gear, ARCID_C_GEAR), as the boy's C-Gear
with every panel and the skin in colour scheme 0 (blue), the save's defaults (c_gear_savedata.c):

- CGearSw_LoadBG: characters 08 and palette 04 (the girl's 05) for four backgrounds; screen 12 on BG 7
  (the dark ground and the rings' glow), screen 11 on BG 6 (`rings.png`: the five rings, one per
  panel, and the bar in the middle; screen 10 is the same without the bar, while the beacons are off)
  and screen 09 on BG 4 (the corners outside the big circle). The ground and the corners are only
  256x192: Kuronia's 640x360 ones (`wide_backdrop.png`, `wide_frame.png`) were drawn with PixelMath
  in their colours, line widths and ring spacing (`Kuronia Resources/cgear/wide_backdrop.pxm.json`). Palette
  bank 0 takes the skin colours (07.pal), banks 1 and 2 the panels' (06.pal, CGearSw_LoadPanelColors).
- CGearSw_LoadObjRes / sActorData: objects of characters 16, cells 17 and animations 18 in palette 14,
  with the panels' colours: the GEAR title (`title_gear.png`), the clock's plate for AM and PM
  (`clock_am.png`, `clock_pm.png`, the colon blinks: `*_blink.png`) and its digits (`clock_digits.png`,
  ten 8x8 cells side by side), the battery plate (`battery.png`), the power, help and customize buttons
  (`power.png`, `help.png`, `edit.png` and their `_pressed`), RADAR (`radar.png`, `radar_lit.png`), the
  row of beacon dots in the middle (`dots.png`), the markers' lamps (`lamp_<kind>.png`) and the rings
  that grow out of them while they are moved (`lamp_<kind>_ring.png`, `lamp_<kind>_ring_wide.png`).
- The markers (CGearSw_LoadSkinChars): characters 19 + gender * 5 + skin with cells 29; skin 0 is the
  round one (`marker_ir.png`, `marker_wireless.png`, `marker_online.png`).
- The wireless signal (src/gfl/wm_icon.c, res/graphics/wm_icon): characters 02, palette 01, four
  16x16 levels (`signal_0.png` to `signal_3.png`).

The C-Gear's menus (src/ov036/ircbattlemenu.c, IrcMenu_LoadGraphics and IrcMenu_LoadButtonResources,
res/graphics/gsync_menu): screen 09 on palette 02, the dark blue stripes, cut in a tile of its top
(`menu_stripes.png`) and its bottom glow (`menu_glow.png`, a strip to repeat across), and the
buttons, objects of characters 05, cells 07, palette 03 (each at rest and pressed, `_selected`):
`menu_return`, the hexagon plates `menu_plate_red`, `_blue`, `_orange`, `_green`, `_grey` (180x72), the
corner plates `menu_battle` (red), `menu_trade` (blue), `menu_corner_orange`, `menu_corner_green`, the
`menu_feeling` (orange) and `menu_friend_code` (green) plates, the long red bar `menu_bar` and the
circuit lines `menu_line_orange`, `menu_line_green`.

The skins (`skins/`): the C-Gear's colour schemes, six for each gender (06.pal, 07.pal, bank
scheme + gender * 6, CGearSw_LoadBG), which the game lets the player pick for each panel and for the
skin while customizing (CGearSw_TouchEdit, TOUCH_COLOR). Kuronia picks one scheme for the whole
background: the rings (`rings_<name>.png`) and Kuronia's wide ground (`backdrop_<name>.png`, the
rings' three colours of `wide_backdrop.png` swapped for the scheme's) in each scheme of `SKINS` (the
seven different ones: the girl's schemes repeat the boy's but her grey). Blue is `rings.png` and
`wide_backdrop.png`. The markers' shapes (characters 19 to 28, `skin` in the code) and downloaded
skins are not imported.

Written to addons/tessera_kuronia/art/cgear/. With --reference, the C-Gear's main screen as the game
lays it out (`cgear_reference.png`, 256x192, without the skin) is written to <folder>.
"""

import struct
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "addons/tessera_kuronia/art/cgear"
GENDER = 0
SCHEME = 0
SKIN = 0
PANELS = 5
OBJ_SIZES = {(0, 0): (8, 8), (0, 1): (16, 16), (0, 2): (32, 32), (0, 3): (64, 64), (1, 0): (16, 8),
    (1, 1): (32, 8), (1, 2): (32, 16), (1, 3): (64, 32), (2, 0): (8, 16), (2, 1): (8, 32),
    (2, 2): (16, 32), (2, 3): (32, 64)}
# name: cell of 17.ncer
CGEAR_CELLS = {
    "title_gear": 1, "clock_am": 48, "clock_am_blink": 49, "clock_pm": 50, "clock_pm_blink": 51,
    "battery": 37, "power": 22, "help": 23, "edit": 24, "power_pressed": 25, "help_pressed": 26,
    "edit_pressed": 27, "radar": 29, "radar_lit": 28, "dots": 52,
    "lamp_ir": 53, "lamp_ir_ring": 54, "lamp_ir_ring_wide": 55,
    "lamp_wireless": 56, "lamp_wireless_ring": 57, "lamp_wireless_ring_wide": 58,
    "lamp_online": 59, "lamp_online_ring": 60, "lamp_online_ring_wide": 61,
}
DIGIT_CELLS = range(38, 48)
# Each digit is one 8x8 object placed by its top left corner (CGearSw_AddActors: x 33, 39, 48, 54 and
# y 18, the clock's plate centred at 48, 22).
DIGIT_SIDE = 8
# name: cell of 29.ncer (the markers, sMarkerActions: infrared, Xtransceiver / wireless, Game Sync / online)
MARKER_CELLS = {"marker_ir": 1, "marker_wireless": 2, "marker_online": 3}
# name: (cell at rest, cell pressed) of gsync_menu 07.ncer
MENU_CELLS = {
    "menu_return": (0, 1), "menu_trade": (2, 3), "menu_battle": (4, 5), "menu_feeling": (6, 7),
    "menu_friend_code": (8, 9), "menu_corner_orange": (22, 23), "menu_corner_green": (24, 25),
    "menu_plate_grey": (28, 29), "menu_bar": (35, 36), "menu_plate_red": (38, 39),
    "menu_plate_blue": (40, 41), "menu_plate_orange": (42, 43), "menu_plate_green": (44, 45),
}
# The first row of the menu backdrop's glow; above it the stripes are all the same.
MENU_GLOW_TOP = 136
MENU_SINGLE = {"menu_line_orange": 37, "menu_line_green": 46}
# The actors' places on the 256x192 screen (sActorData, CGearSw_AddActors), for the reference.
REFERENCE_ACTORS = [("clock_am", 48, 22), ("battery", 208, 22), ("title_gear", 128, 10), ("power", 200, 180),
    ("help", 215, 163), ("edit", 228, 144), ("radar", 35, 160), ("dots", 128, 96),
    ("lamp_ir", 68, 60), ("lamp_wireless", 128, 164), ("lamp_online", 188, 60)]
# name: (gender, scheme) of the skins; blue is the default pictures.
SKINS = [("green", 0, 1), ("orange", 0, 2), ("purple", 0, 3), ("pink", 0, 4), ("grey", 0, 5), ("mauve", 1, 5)]
REFERENCE_MARKERS = [("marker_ir", 68, 60), ("marker_wireless", 128, 164), ("marker_online", 188, 60)]


def read_palette(path: Path) -> list:
    values = path.read_text().split()
    count = int(values[2])
    numbers = [int(v) for v in values[3:3 + count * 3]]
    return [tuple(numbers[i * 3:i * 3 + 3]) for i in range(count)]


def compose(tiles: Image.Image, screen: Path, palette: list) -> Image.Image:
    """A 256x192 background screen (the top of a 256x256 screen file)."""
    source = tiles.load()
    per_row = tiles.width // 8
    data = screen.read_bytes()
    width = struct.unpack_from("<H", data, 0x18)[0]
    size = struct.unpack_from("<I", data, 0x20)[0]
    entries = struct.unpack_from("<%dH" % (size // 2), data, 0x24)
    out = Image.new("RGBA", (256, 192), (0, 0, 0, 0))
    target = out.load()
    columns = width // 8
    for i, entry in enumerate(entries):
        cx, cy = (i % columns) * 8, (i // columns) * 8
        if cy >= 192 or cx >= 256:
            continue
        tile = entry & 0x3FF
        bank = entry >> 12
        tx, ty = (tile % per_row) * 8, (tile // per_row) * 8
        if ty >= tiles.height:
            continue
        for y in range(8):
            for x in range(8):
                value = source[tx + x, ty + y] % 16
                if not value:
                    continue
                px = 7 - x if entry & 0x400 else x
                py = 7 - y if entry & 0x800 else y
                target[cx + px, cy + py] = palette[bank * 16 + value] + (255,)
    return out


def read_cells(path: Path) -> tuple:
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
            x = a1 & 0x1FF
            y = a0 & 0xFF
            w, h = OBJ_SIZES[((a0 >> 14) & 3, (a1 >> 14) & 3)]
            oams.append({"x": x - 512 if x > 255 else x, "y": y - 256 if y > 127 else y, "w": w, "h": h,
                "tile": a2 & 0x3FF, "bank": (a2 >> 12) & 0xF, "flip_h": bool(a1 & 0x1000), "flip_v": bool(a1 & 0x2000)})
        cells.append(oams)
    return cells, 32 << (mapping & 0xF)


def draw_cell(cell: list, tiles: Image.Image, palette: list, boundary: int) -> tuple:
    """The cell drawn on its own, cropped, and where its origin falls in the picture."""
    reach = 256
    canvas = Image.new("RGBA", (reach * 2, reach * 2), (0, 0, 0, 0))
    source = tiles.load()
    target = canvas.load()
    per_row = tiles.width // 8
    for oam in reversed(cell):
        first = oam["tile"] * (boundary // 32)
        columns = oam["w"] // 8
        for ty in range(oam["h"] // 8):
            for tx in range(columns):
                tile = first + ty * columns + tx
                sx, sy = (tile % per_row) * 8, (tile // per_row) * 8
                if sy >= tiles.height:
                    continue
                for yy in range(8):
                    for xx in range(8):
                        value = source[sx + xx, sy + yy] % 16
                        if not value:
                            continue
                        px, py = tx * 8 + xx, ty * 8 + yy
                        if oam["flip_h"]:
                            px = oam["w"] - 1 - px
                        if oam["flip_v"]:
                            py = oam["h"] - 1 - py
                        target[reach + oam["x"] + px, reach + oam["y"] + py] = palette[oam["bank"] * 16 + value] + (255,)
    box = canvas.getbbox()
    if box is None:
        return canvas.crop((0, 0, 1, 1)), (0, 0)
    return canvas.crop(box), (reach - box[0], reach - box[1])


def cgear_palettes(folder: Path, gender: int = GENDER, scheme: int = SCHEME) -> tuple:
    background = list(read_palette(folder / ("%02d.pal" % (4 + gender))))
    objects = list(read_palette(folder / ("%02d.pal" % (14 + gender))))
    panel = read_palette(folder / "06.pal")[(scheme + gender * 6) * 16:][:9]
    skin = read_palette(folder / "07.pal")[(scheme + gender * 6) * 16:][:16]
    background[0:16] = skin
    for index in range(PANELS):
        for k in range(3):
            background[16 + 1 + index * 3 + k] = panel[k]
            background[32 + 1 + index * 3 + k] = panel[k]
    for bank in (2, 3, 4):
        objects[bank * 16 + 1:bank * 16 + 4] = panel[3:6]
    objects[4:7] = panel[3:6]
    objects[16 + 4:16 + 7] = panel[6:9]
    objects[1:4] = panel[3:6]
    objects[16 + 1:16 + 4] = panel[6:9]
    return background, objects


def write_skins(folder: Path, tiles: Image.Image) -> None:
    skins = OUT / "skins"
    skins.mkdir(parents=True, exist_ok=True)
    default = read_palette(folder / "06.pal")[(SCHEME + GENDER * 6) * 16:][:3]
    wide = Image.open(OUT / "wide_backdrop.png").convert("RGBA")
    for name, gender, scheme in SKINS:
        background, _objects = cgear_palettes(folder, gender, scheme)
        compose(tiles, folder / "11.nscr", background).save(skins / ("rings_%s.png" % name))
        colours = read_palette(folder / "06.pal")[(scheme + gender * 6) * 16:][:3]
        swap = {old + (255,): new + (255,) for old, new in zip(default, colours)}
        ground = wide.copy()
        pixels = ground.load()
        for y in range(ground.height):
            for x in range(ground.width):
                pixels[x, y] = swap.get(pixels[x, y], pixels[x, y])
        ground.save(skins / ("backdrop_%s.png" % name))


def save(image: Image.Image, name: str, origins: dict, origin: tuple) -> None:
    image.save(OUT / (name + ".png"))
    origins[name] = origin


def main() -> None:
    args = sys.argv[1:]
    source = Path.home() / "Documents/GitHub/pokebw2"
    if "--from" in args:
        source = Path(args[args.index("--from") + 1])
    reference = Path(args[args.index("--reference") + 1]) if "--reference" in args else None
    graphics = source / "res/graphics"
    folder = graphics / "c_gear"
    OUT.mkdir(parents=True, exist_ok=True)
    origins = {}
    background, objects = cgear_palettes(folder)
    tiles = Image.open(folder / "08.png")
    layers = {name: compose(tiles, folder / screen, background) for name, screen in
        (("backdrop", "12.nscr"), ("rings", "11.nscr"), ("frame", "09.nscr"))}
    layers["rings"].save(OUT / "rings.png")
    write_skins(folder, tiles)
    cells, boundary = read_cells(folder / "17.ncer")
    characters = Image.open(folder / "16.png")
    pieces = {}
    for name, cell in CGEAR_CELLS.items():
        pieces[name] = draw_cell(cells[cell], characters, objects, boundary)
        save(pieces[name][0], name, origins, pieces[name][1])
    strip = Image.new("RGBA", (DIGIT_SIDE * 10, DIGIT_SIDE), (0, 0, 0, 0))
    for i, cell in enumerate(DIGIT_CELLS):
        digit, origin = draw_cell(cells[cell], characters, objects, boundary)
        strip.paste(digit, (i * DIGIT_SIDE - origin[0], -origin[1]))
    strip.save(OUT / "clock_digits.png")
    skin_cells, skin_boundary = read_cells(folder / "29.ncer")
    skin_characters = Image.open(folder / ("%02d.png" % (19 + GENDER * 5 + SKIN)))
    for name, cell in MARKER_CELLS.items():
        pieces[name] = draw_cell(skin_cells[cell], skin_characters, objects, skin_boundary)
        save(pieces[name][0], name, origins, pieces[name][1])
    icon_palette = read_palette(graphics / "wm_icon/01.pal")
    icons = Image.open(graphics / "wm_icon/02.png")
    icon_pixels = icons.load()
    for level in range(4):
        icon = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
        for part in range(4):
            tile = level * 4 + part
            for y in range(8):
                for x in range(8):
                    value = icon_pixels[tile * 8 + x, y] % 16
                    if value:
                        icon.putpixel(((part % 2) * 8 + x, (part // 2) * 8 + y), icon_palette[value] + (255,))
        icon.save(OUT / ("signal_%d.png" % level))
    menu = graphics / "gsync_menu"
    menu_backdrop = compose(Image.open(menu / "04.png"), menu / "09.nscr", read_palette(menu / "02.pal"))
    menu_backdrop.crop((0, 0, 8, 8)).save(OUT / "menu_stripes.png")
    menu_backdrop.crop((0, MENU_GLOW_TOP, 8, 192)).save(OUT / "menu_glow.png")
    menu_cells, menu_boundary = read_cells(menu / "07.ncer")
    menu_characters = Image.open(menu / "05.png")
    menu_palette = read_palette(menu / "03.pal")
    for name, (rest, pressed) in MENU_CELLS.items():
        image, origin = draw_cell(menu_cells[rest], menu_characters, menu_palette, menu_boundary)
        save(image, name, origins, origin)
        image, origin = draw_cell(menu_cells[pressed], menu_characters, menu_palette, menu_boundary)
        save(image, name + "_selected", origins, origin)
    for name, cell in MENU_SINGLE.items():
        image, origin = draw_cell(menu_cells[cell], menu_characters, menu_palette, menu_boundary)
        save(image, name, origins, origin)
    for name in sorted(origins):
        print(name, "origin", origins[name])
    if reference is not None:
        reference.mkdir(parents=True, exist_ok=True)
        screen = Image.new("RGBA", (256, 192), background[0] + (255,))
        for name in ("backdrop", "rings", "frame"):
            screen.alpha_composite(layers[name])
        for name, x, y in REFERENCE_ACTORS + REFERENCE_MARKERS:
            image, origin = pieces[name]
            screen.alpha_composite(image, (x - origin[0], y - origin[1]))
        screen.save(reference / "cgear_reference.png")


if __name__ == "__main__":
    main()
