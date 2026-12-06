"""Imports Black 2 / White 2's "?" Pokémon, pokebw2's res/pokemon/none (the species slot 0 the games
draw for a Pokémon they have no picture of), as the module's unknown species art:

- front.png and back.png: front_single.png and back_single.png (96x96, palette index 0 clear).

The menu icon is not imported: none/icon.png uses the shared icon palette 0 (poke_icon.c,
sPokeIconPalettes[0]; res/pokemon/shared/icon_palettes.pal), which draws it as a yellow disc with a
pink "?". The owner asked for it in the front sprite's colours, so icon.png (64x32, two equal frames
in a row as Tessera's icons) was drawn with PixelMath: a white disc, a grey "?" and a dark outline.

Written to addons/tessera_pokebw2/art/bw2/pokemon/unknown/. The sprite provider
(`TBattleSpriteProvider.unknown_front`, `unknown_back`, `unknown_icon`) shows them for a species
with no art of its own, and the Pokédex and the DexNav for a species never seen.

    python3 -I tools/pokebw2/import_unknown_species.py <pokebw2>
"""
import os
import sys

from PIL import Image


def clear_index_zero(path):
    source = Image.open(path)
    pixels = source.load()
    colours = source.convert("RGBA")
    out = colours.load()
    for y in range(source.height):
        for x in range(source.width):
            if pixels[x, y] == 0:
                out[x, y] = (0, 0, 0, 0)
    return colours


def main():
    bw2 = sys.argv[1]
    tessera = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    source = os.path.join(bw2, "res/pokemon/none")
    target = os.path.join(tessera, "addons/tessera_pokebw2/art/bw2/pokemon/unknown")
    os.makedirs(target, exist_ok=True)
    clear_index_zero(os.path.join(source, "front_single.png")).save(os.path.join(target, "front.png"))
    clear_index_zero(os.path.join(source, "back_single.png")).save(os.path.join(target, "back.png"))
    print("unknown species: front and back written to", target)


if __name__ == "__main__":
    main()
