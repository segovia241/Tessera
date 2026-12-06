"""Makes Tessera character sheets of B2W2's field obstacles from pokebw2's actor sprites.

python3 tools/pokebw2/import_field_obstacles.py [pokebw2]

An obstacle is one 32x32 frame of res/field/actors/<code>/sprite.png (palette index 0 transparent,
field_actor_data.py); Tessera's sheet has 3 frames by 4 facings (CHARACTER_SHEETS.md), so the frame
is put in all 12 places. Writes templates/pokebw2/assets/bw2/characters/<name>.png; Godot imports it.
The Strength boulder of B2W2 is a 3D model (OBJ_CODE_MODEL_BIGROCK) and Rock Smash has no rock in
B2W2: those come from Emerald (import_emerald_objects.py).
"""
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "templates/pokebw2/assets/bw2/characters"
# name: (actor directory under res/field/actors, what it is)
OBSTACLES = {
    "cut_tree": ("108", "the tree Cut cuts down (OBJ_CODE_108, hm_event.c HM_EVENT_CUT)"),
}
FRAME = 32
COLUMNS = 3
ROWS = 4


def still(picture: Path) -> Image.Image:
    source = Image.open(picture)
    rgba = source.convert("RGBA")
    if source.mode == "P":
        indices = source.load()
        pixels = rgba.load()
        for y in range(source.height):
            for x in range(source.width):
                if indices[x, y] == 0:
                    pixels[x, y] = (0, 0, 0, 0)
    return rgba.crop((0, 0, FRAME, FRAME))


def main() -> None:
    pokebw2 = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT.parent / "pokebw2"
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (code, what) in OBSTACLES.items():
        frame = still(pokebw2 / "res/field/actors" / code / "sprite.png")
        sheet = Image.new("RGBA", (FRAME * COLUMNS, FRAME * ROWS), (0, 0, 0, 0))
        for row in range(ROWS):
            for column in range(COLUMNS):
                sheet.paste(frame, (column * FRAME, row * FRAME))
        sheet.save(OUT / (name + ".png"))
        print("wrote", name, "-", what)


if __name__ == "__main__":
    main()
