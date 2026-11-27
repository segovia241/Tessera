"""Builds the evolution scene's art from pokebw2's extracted evolution demo archive.

python3 tools/pokebw2/import_evolution_art.py [path to pokebw2]

Writes addons/tessera_pokebw2/art/evolution/: background.png (Pokémon Essentials' evolution
background, the one the scene shows), background_bw2.png (the main screen's BG: 05's tiles laid
out by 04.nscr with 03's palette, the top 256x192), the particle textures of 10/ and the glow
model's textures of 08/; the music and fanfare from Pokémon Essentials (no B2W2 audio is extracted).
"""
import shutil
import struct
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "addons/tessera_pokebw2/art/evolution"


def read_palette(path: Path) -> list:
    lines = path.read_text().split()
    count = int(lines[2])
    values = [int(v) for v in lines[3:3 + count * 3]]
    return [tuple(values[i * 3:i * 3 + 3]) for i in range(count)]


def compose(src: Path) -> Image.Image:
    palette = read_palette(src / "03.pal")
    tiles = Image.open(src / "05.png")
    tiles_per_row = tiles.width // 8
    data = (src / "04.nscr").read_bytes()
    width, height = struct.unpack_from("<HH", data, 0x18)
    size = struct.unpack_from("<I", data, 0x20)[0]
    entries = struct.unpack_from("<%dH" % (size // 2), data, 0x24)
    out = Image.new("RGB", (width, height))
    columns = width // 8
    for i, entry in enumerate(entries):
        tile = entry & 0x3FF
        flip_h = entry & 0x400
        flip_v = entry & 0x800
        bank = entry >> 12
        tx, ty = (tile % tiles_per_row) * 8, (tile // tiles_per_row) * 8
        if ty >= tiles.height:
            continue
        piece = tiles.crop((tx, ty, tx + 8, ty + 8))
        if flip_h:
            piece = piece.transpose(Image.FLIP_LEFT_RIGHT)
        if flip_v:
            piece = piece.transpose(Image.FLIP_TOP_BOTTOM)
        colored = Image.new("RGB", (8, 8))
        colored.putdata([palette[bank * 16 + p] for p in piece.get_flattened_data()])
        out.paste(colored, ((i % columns) * 8, (i // columns) * 8))
    return out.crop((0, 0, 256, 192))


def main() -> None:
    pokebw2 = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT.parent / "pokebw2"
    src = pokebw2 / "res/graphics/evolution_demo"
    OUT.mkdir(parents=True, exist_ok=True)
    compose(src).save(OUT / "background_bw2.png")
    for name in ["texture00", "texture01", "texture02", "texture03", "texture04"]:
        shutil.copy(src / "10" / (name + ".png"), OUT / ("particle_" + name[-2:] + ".png"))
    shutil.copy(src / "10/particles.json", OUT / "particles.json")
    for name in ["demo_sinka01", "demo_sinka03"]:
        shutil.copy(src / "08" / (name + ".png"), OUT / ("glow_" + name[-2:] + ".png"))
    essentials = ROOT.parent / "LA BASE DE SKY/Audio"
    if essentials.exists():
        shutil.copy(essentials / "BGM/Evolution.ogg", OUT / "evolution.ogg")
        shutil.copy(essentials / "ME/Evolution success.ogg", OUT / "evolution_success.ogg")
        shutil.copy(essentials.parent / "Graphics/UI/evolution_bg.png", OUT / "background.png")
    print("written", OUT)


if __name__ == "__main__":
    main()
