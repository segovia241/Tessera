"""Makes the character sheets of Kuronia's field obstacles from its tile sheet.

python3 addons/tessera_kuronia/tools/make_field_obstacles.py

The rocks come from `Kuronia Resources/tilesets/last/rocks.png` (16 px tiles), the brown stone:
the cracked small rock (column 1, row 5) is the rock Rock Smash breaks, the whole small rock beside
it (column 0, row 5) the boulder Strength pushes; both fill one cell. A Tessera character sheet has 3 frames by 4 facings of 32 x 32
(CHARACTER_SHEETS.md): the picture is put at the bottom centre of a frame, the same in all 12. Colours
and size are not touched. Written to `art/field/<name>.png`; the template points the game at them
(`tessera/field/obstacle_sheets/<kind>`). The tile sheet has no tree that fits one cell, so the tree
Cut cuts down stays the Pokémon template's.
"""

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
TILES = Path.home() / "Documents/GitHub/Kuronia Resources/tilesets/last/rocks.png"
OUT = ROOT / "art/field"
TILE = 16
FRAME = 32
# name: (column, row, width in tiles, height in tiles)
OBSTACLES = {
    "rock_smash_rock": (1, 5, 1, 1),
    "strength_boulder": (0, 5, 1, 1),
}


def main() -> None:
    tiles = Image.open(TILES).convert("RGBA")
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (column, row, width, height) in OBSTACLES.items():
        picture = tiles.crop((column * TILE, row * TILE, (column + width) * TILE, (row + height) * TILE))
        sheet = Image.new("RGBA", (FRAME * 3, FRAME * 4), (0, 0, 0, 0))
        for facing in range(4):
            for step in range(3):
                x = step * FRAME + (FRAME - picture.width) // 2
                y = facing * FRAME + FRAME - picture.height
                sheet.alpha_composite(picture, (x, y))
        sheet.save(OUT / (name + ".png"))
        print(OUT / (name + ".png"), sheet.size)


if __name__ == "__main__":
    main()
