"""Builds Pokédex art from pokebw2's Pokédex graphics archive (res/graphics/pokedex_gra, ARCID_POKEDEX_GRA).

    python3 -I tools/pokebw2/import_pokedex_art.py <pokebw2> [--reference <folder>]

What Black 2 / White 2 draws (src/ov299/pokedex_list_main.c, PokedexListMain_LoadGraphics and the frame
list's rows; src/ov296/pokedex_info.c, the entry page; src/ov302/pokedex_common.c, PokedexCommon_ScrollBGs):

- the list's background (grid.png, chevrons.png), BG 3 of the touch screen (screen 064, characters 058, palette 049) and BG 7 of the
  top screen (065 and 071, characters 059, palette 051): a red grid of 8x8 cells and a band of grey
  chevrons, moved one pixel to the left every 4 frames (15 pixels a second);
- the list's rows, 192x24 (screens 068 caught, 069 seen, 070 not seen; characters 060, palette 049 bank 1),
  seven at a time at x 64, one under the other; the cursor's row takes palette 049 bank 2 (and 3, it
  pulses): a dark plate slanted on the right, a yellow hexagon, a Poké Ball or an empty circle;
- the entry page (screens 032 and 041, characters 026, palette 009): a grey band with ruler ticks behind
  the Pokémon, a red hexagon, a white window for the name, a footprint box, tabs with yellow stripes.

Written to addons/tessera_pokebw2/art/bw2/pokedex/ as the game's colours (grid.png, row_*.png,
row_*_selected.png, ball.png, tab.png, ruler.png, chevrons.png), and to addons/tessera_kuronia/art/pokedex/ in Kuronia's colours
(the same names): the mix of both styles that Kuronia's Pokédex and DexNav use. With --reference, the
game's screens laid out as the game does (without the text and the Pokémon, which are drawn at run
time) are written to <folder>: list_top.png, list_bottom.png, entry.png, at 1:1.
"""
import struct
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT_BW2 = ROOT / "addons/tessera_pokebw2/art/bw2/pokedex"
OUT_KURONIA = ROOT / "addons/tessera_kuronia/art/pokedex"

ROW_SCREENS = {"caught": 68, "seen": 69, "unknown": 70}
ROW_CHARS = 60
LIST_PALETTE = 49
ROW_BANK = 1
CURSOR_BANK = 2

## Kuronia's colours for the row's palette bank (PALETTE.md): index -> colour. 1 and 2 are the plate and
## its edge, 5 to 7 the hexagon; the rest (greys, the Poké Ball's red) stay the game's.
KURONIA_ROW = {1: (26, 35, 42), 2: (53, 64, 75), 5: (11, 105, 157), 6: (34, 167, 253), 7: (140, 210, 255)}
KURONIA_CURSOR = {1: (44, 67, 88), 2: (34, 167, 253), 5: (34, 167, 253), 6: (140, 210, 255), 7: (242, 245, 248),
                  8: (11, 105, 157), 9: (34, 167, 253)}
## The caught row's Poké Ball (its ring and what it holds), cut out round: ball.png, 16x16.
BALL_BOX = (72, 4, 88, 20)
BALL_CENTRE = (7.5, 7.5)
BALL_RADIUS = 6.6
KURONIA_GRID = {(189, 32, 16): (242, 245, 248), (131, 24, 8): (218, 228, 238)}
## The band of chevrons (screen 064, rows 16 to 85, repeating every 64 pixels): chevrons.png, 64x70.
CHEVRON_BOX = (0, 16, 64, 86)
KURONIA_CHEVRON = {(106, 74, 8): (11, 105, 157), (230, 156, 0): (34, 167, 253), (65, 65, 65): (226, 234, 242),
                   (57, 57, 57): (214, 225, 236), (74, 74, 74): (198, 213, 228)}
KURONIA_TAB = {(16, 16, 16): (11, 16, 20), (24, 24, 24): (11, 16, 20), (255, 238, 24): (34, 167, 253),
               (156, 131, 24): (11, 105, 157)}
KURONIA_RULER = (74, 94, 115)


def read_palette(path: Path) -> list:
    values = path.read_text().split()
    count = int(values[2])
    numbers = [int(v) for v in values[3:3 + count * 3]]
    return [tuple(numbers[i * 3:i * 3 + 3]) for i in range(count)]


def compose(folder: Path, chars: int, screen: int, palette: list, bank_override: dict = None,
            clear: bool = True) -> Image.Image:
    tiles = Image.open(folder / ("%03d.png" % chars))
    per_row = tiles.width // 8
    data = (folder / ("%03d.nscr" % screen)).read_bytes()
    width, height = struct.unpack_from("<HH", data, 0x18)
    size = struct.unpack_from("<I", data, 0x20)[0]
    entries = struct.unpack_from("<%dH" % (size // 2), data, 0x24)
    out = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    columns = width // 8
    for i, entry in enumerate(entries):
        tile = entry & 0x3FF
        bank = entry >> 12
        tx, ty = (tile % per_row) * 8, (tile // per_row) * 8
        if ty >= tiles.height:
            continue
        piece = tiles.crop((tx, ty, tx + 8, ty + 8))
        if entry & 0x400:
            piece = piece.transpose(Image.FLIP_LEFT_RIGHT)
        if entry & 0x800:
            piece = piece.transpose(Image.FLIP_TOP_BOTTOM)
        pixels = []
        for value in piece.get_flattened_data():
            if value == 0 and clear:
                pixels.append((0, 0, 0, 0))
            elif bank_override is not None and value in bank_override:
                pixels.append(bank_override[value] + (255,))
            else:
                pixels.append(palette[bank * 16 + value] + (255,))
        coloured = Image.new("RGBA", (8, 8))
        coloured.putdata(pixels)
        out.paste(coloured, ((i % columns) * 8, (i // columns) * 8))
    return out


def recolour(image: Image.Image, mapping: dict) -> Image.Image:
    out = image.copy()
    pixels = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = pixels[x, y]
            if a and (r, g, b) in mapping:
                pixels[x, y] = mapping[(r, g, b)] + (a,)
    return out


def bank_colours(palette: list, bank: int, changes: dict) -> dict:
    return {index: changes.get(index, palette[bank * 16 + index]) for index in range(1, 16)}


def main() -> None:
    args = sys.argv[1:]
    reference = Path(args[args.index("--reference") + 1]) if "--reference" in args else None
    folder = Path(args[0]) / "res/graphics/pokedex_gra"
    list_palette = read_palette(folder / ("%03d.pal" % LIST_PALETTE))
    OUT_BW2.mkdir(parents=True, exist_ok=True)
    OUT_KURONIA.mkdir(parents=True, exist_ok=True)
    cursor_bank = bank_colours(list_palette, CURSOR_BANK, {})
    for name, screen in ROW_SCREENS.items():
        compose(folder, ROW_CHARS, screen, list_palette).save(OUT_BW2 / ("row_%s.png" % name))
        compose(folder, ROW_CHARS, screen, list_palette, cursor_bank).save(OUT_BW2 / ("row_%s_selected.png" % name))
        compose(folder, ROW_CHARS, screen, list_palette, bank_colours(list_palette, ROW_BANK, KURONIA_ROW)).save(
            OUT_KURONIA / ("row_%s.png" % name))
        compose(folder, ROW_CHARS, screen, list_palette, bank_colours(list_palette, ROW_BANK, KURONIA_CURSOR)).save(
            OUT_KURONIA / ("row_%s_selected.png" % name))
    for out in (OUT_BW2, OUT_KURONIA):
        ball = Image.open(out / "row_caught.png").crop(BALL_BOX)
        for y in range(ball.height):
            for x in range(ball.width):
                if (x - BALL_CENTRE[0]) ** 2 + (y - BALL_CENTRE[1]) ** 2 > BALL_RADIUS ** 2:
                    ball.putpixel((x, y), (0, 0, 0, 0))
        ball.save(out / "ball.png")
    bottom = compose(folder, 58, 64, list_palette, clear=False)
    grid = bottom.crop((0, 96, 8, 104))
    grid.save(OUT_BW2 / "grid.png")
    recolour(grid, KURONIA_GRID).save(OUT_KURONIA / "grid.png")
    chevrons = bottom.crop(CHEVRON_BOX)
    chevrons.save(OUT_BW2 / "chevrons.png")
    recolour(chevrons, KURONIA_CHEVRON).save(OUT_KURONIA / "chevrons.png")
    info_palette = read_palette(folder / "009.pal")
    entry = Image.alpha_composite(compose(folder, 26, 32, info_palette, clear=False), compose(folder, 26, 41, info_palette))
    entry = entry.crop((0, 0, 256, 192))
    tab = entry.crop((126, 28, 175, 35))
    tab = Image.composite(tab, Image.new("RGBA", tab.size, (0, 0, 0, 0)), _dark_mask(tab))
    tab.save(OUT_BW2 / "tab.png")
    recolour(tab, KURONIA_TAB).save(OUT_KURONIA / "tab.png")
    ruler = entry.crop((8, 44, 16, 48))
    ruler.save(OUT_BW2 / "ruler.png")
    ticks = Image.new("RGBA", ruler.size, (0, 0, 0, 0))
    for y in range(ruler.height):
        for x in range(ruler.width):
            if ruler.getpixel((x, y))[:3] == (115, 115, 115):
                ticks.putpixel((x, y), KURONIA_RULER + (255,))
    ticks.save(OUT_KURONIA / "ruler.png")
    print("Pokédex art written to", OUT_BW2, "and", OUT_KURONIA)
    if reference is not None:
        reference.mkdir(parents=True, exist_ok=True)
        top_palette = read_palette(folder / "051.pal")
        top = Image.alpha_composite(compose(folder, 59, 65, top_palette, clear=False), compose(folder, 59, 71, top_palette))
        top.crop((0, 0, 256, 192)).save(reference / "list_top.png")
        screen = bottom.crop((0, 0, 256, 192))
        for i, name in enumerate(["caught", "seen", "caught", "unknown", "seen", "caught", "unknown"]):
            row = Image.open(OUT_BW2 / ("row_%s%s.png" % (name, "_selected" if i == 2 else "")))
            screen.alpha_composite(row, (64, i * 24))
        screen.save(reference / "list_bottom.png")
        entry.save(reference / "entry.png")
        print("reference screens written to", reference)


def _dark_mask(image: Image.Image) -> Image.Image:
    mask = Image.new("L", image.size, 0)
    for y in range(image.height):
        for x in range(image.width):
            r, g, b, a = image.getpixel((x, y))
            if (r, g, b) in KURONIA_TAB:
                mask.putpixel((x, y), 255)
    return mask


if __name__ == "__main__":
    main()
