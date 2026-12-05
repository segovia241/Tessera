"""Makes the pause menu's tinted pattern from the owner's grey picture.

python3 addons/tessera_kuronia/tools/make_pause_background.py

The picture (`Kuronia Resources/pause-menu/fondo_formas.webp`) is grey shapes on a transparent
background. Each grey becomes a white shape as opaque as it was dark (times its own opacity), so
over the menu's white background it looks the same, and the menu's tint (`TBw2GenderTint`, the
player's colour) colours the shapes only: a shape drawn black comes out in the tint, the white
stays white. Written at the picture's size to `art/start_menu/pattern.png`.
"""

from pathlib import Path

from PIL import Image, ImageChops, ImageOps

ROOT = Path(__file__).resolve().parents[1]
SOURCE = Path.home() / "Documents/GitHub/Kuronia Resources/pause-menu/fondo_formas.webp"
OUT = ROOT / "art/start_menu/pattern.png"


def main() -> None:
    picture = Image.open(SOURCE).convert("RGBA")
    darkness = ImageOps.invert(picture.convert("RGB").convert("L"))
    pattern = Image.new("RGBA", picture.size, (255, 255, 255, 0))
    pattern.putalpha(ImageChops.multiply(darkness, picture.getchannel("A")))
    pattern.save(OUT, optimize=True)
    print(OUT, pattern.size)


if __name__ == "__main__":
    main()
