"""Builds the professor intro's art from pokebw2's extracted intro archive (res/graphics/intro).

python3 tools/pokebw2/import_intro_art.py [path to pokebw2]

Writes addons/tessera_pokebw2/art/intro/:
- background.png: the top screen's BG (04.nscr over 00's tiles, Black 2's palette 02).
- professor.png / professor.json: Professor Juniper's parts and her MCSS (the cells of
  professor.ncer, the cell animations of professor.nanr, the multi-cells of professor.nmcr and their
  animations, professor.nmar), drawn by TBw2McssSprite.
- cinccino.png: the Pokémon she shows, Pokémon Essentials' front sprite (B2W2's MCSS Pokémon art is
  not extracted).
"""
import json
import shutil
import struct
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "addons/tessera_pokebw2/art/intro"


def read_palette(path: Path) -> list:
    words = path.read_text().split()
    count = int(words[2])
    values = [int(v) for v in words[3:3 + count * 3]]
    return [tuple(values[i * 3:i * 3 + 3]) for i in range(count)]


def compose(src: Path, tiles_name: str, screen: str, palette: list) -> Image.Image:
    tiles = Image.open(src / tiles_name)
    data = (src / screen).read_bytes()
    width, height = struct.unpack_from("<HH", data, 0x18)
    size = struct.unpack_from("<I", data, 0x20)[0]
    entries = struct.unpack_from("<%dH" % (size // 2), data, 0x24)
    per_row = tiles.width // 8
    out = Image.new("RGB", (width, height))
    for i, entry in enumerate(entries):
        tile, bank = entry & 0x3FF, entry >> 12
        tx, ty = (tile % per_row) * 8, (tile // per_row) * 8
        if ty >= tiles.height:
            continue
        piece = tiles.crop((tx, ty, tx + 8, ty + 8))
        if entry & 0x400:
            piece = piece.transpose(Image.FLIP_LEFT_RIGHT)
        if entry & 0x800:
            piece = piece.transpose(Image.FLIP_TOP_BOTTOM)
        colored = Image.new("RGB", (8, 8))
        colored.putdata([palette[bank * 16 + p] for p in piece.get_flattened_data()])
        out.paste(colored, ((i % (width // 8)) * 8, (i // (width // 8)) * 8))
    return out.crop((0, 0, 256, 192))


def main() -> None:
    pokebw2 = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT.parent / "pokebw2"
    src = pokebw2 / "res/graphics/intro"
    sys.path.insert(0, str(pokebw2 / "tools/data"))
    import nitro_cells
    OUT.mkdir(parents=True, exist_ok=True)
    compose(src, "00.png", "04.nscr", read_palette(src / "02.pal")).save(OUT / "background.png")
    parts = Image.open(src / "professor.png")
    rgba = parts.convert("RGBA")
    rgba.putdata([(0, 0, 0, 0) if index == 0 else color for index, color in zip(parts.get_flattened_data(), rgba.get_flattened_data())])
    rgba.save(OUT / "professor.png")
    data = {}
    for name in ["ncer", "nanr", "nmcr", "nmar"]:
        data[name] = nitro_cells.read_nitro((src / ("professor." + name)).read_bytes())
    (OUT / "professor.json").write_text(json.dumps(data, separators=(",", ":")))
    essentials = ROOT.parent / "LA BASE DE SKY/Graphics/Pokemon/Front/CINCCINO.png"
    if essentials.exists():
        shutil.copy(essentials, OUT / "cinccino.png")
    print("written", OUT)


if __name__ == "__main__":
    main()
