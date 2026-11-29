"""Builds the battle's colourable plate template from Black 2 / White 2's return button (the options
screen's art/bw2/ui/options/button_return.png, a 70x24 plate with pointed ends and a return arrow).

python3 tools/pokebw2/make_battle_plates.py

Writes addons/tessera_pokebw2/battle/scene/art/plate/:
- plate_fill.png: the plate's inside in white (the arrow taken out), tinted per button with
  self_modulate (a move's type colour, a command's colour).
- plate_frame.png: the plate's three-tone frame as drawn, with a clear inside.
- plate_selected.png: the whole plate in the tones of the game's selected return button
  (button_return_selected.png, the arrow taken out), drawn over the fill for the button that has
  focus.
- return_icon.png: the return arrow alone, the Back button's only mark.
All at 1:1; the ends (8 columns each side) stay fixed and the middle columns repeat when a button is
wider (NinePatchRect / StyleBoxTexture margins of 8).
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "addons/tessera_pokebw2/art/bw2/ui/options/button_return.png"
SELECTED_SOURCE = ROOT / "addons/tessera_pokebw2/art/bw2/ui/options/button_return_selected.png"
OUT = ROOT / "addons/tessera_pokebw2/battle/scene/art/plate"
FILL = (57, 57, 82)
FRAME = {(33, 33, 41), (156, 156, 173), (115, 115, 132)}
ARROW = {(49, 99, 247), (57, 82, 165)}
SELECTED_FILL = (8, 90, 140, 255)
SELECTED_ARROW = {(57, 140, 247), (24, 107, 173)}


def main() -> None:
    source = Image.open(SOURCE).convert("RGBA")
    pixels = source.load()
    size = source.size
    fill = Image.new("RGBA", size, (0, 0, 0, 0))
    frame = Image.new("RGBA", size, (0, 0, 0, 0))
    selected = Image.open(SELECTED_SOURCE).convert("RGBA")
    lit = selected.load()
    arrow = Image.new("RGBA", size, (0, 0, 0, 0))
    for y in range(size[1]):
        for x in range(size[0]):
            colour = pixels[x, y]
            rgb = colour[:3]
            if lit[x, y][:3] in SELECTED_ARROW:
                lit[x, y] = SELECTED_FILL
            if colour[3] == 0:
                continue
            if rgb == FILL or rgb in ARROW:
                fill.putpixel((x, y), (255, 255, 255, 255))
            if rgb in ARROW:
                arrow.putpixel((x, y), colour)
            if rgb in FRAME:
                frame.putpixel((x, y), colour)
    OUT.mkdir(parents=True, exist_ok=True)
    fill.save(OUT / "plate_fill.png")
    frame.save(OUT / "plate_frame.png")
    selected.save(OUT / "plate_selected.png")
    arrow.crop(arrow.getbbox()).save(OUT / "return_icon.png")
    print("battle plates written to", OUT)


main()
