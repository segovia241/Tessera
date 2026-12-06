#!/usr/bin/env python3
"""Copies item icons that Black 2 / White 2 does not have from La Base de Sky (Pokémon Essentials'
Graphics/Items, credit: La Base de Sky and the Essentials team) into the template's item icons, named
by the item's id. The pictures are not scaled: the drawing is centred on a 48x48 canvas
(Sky's is 50x48), a multiple of 8, and keeps its size (larger than B2W2's 32x32
icons).

    python3 tools/pokebw2/import_sky_item_icons.py [--sky DIR] [ids...]

Without ids it copies every entry of ICONS. Then open Godot once so it imports them.
"""
import argparse
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
DEST = ROOT / "templates/pokebw2/assets/bw2/items"
SKY = Path.home() / "Documents/GitHub/LA BASE DE SKY/Graphics/Items"
CANVAS = 48
## Item id in Tessera: Sky's file name.
ICONS = {
    "expcandyxs": "EXPCANDYXS",
    "expcandys": "EXPCANDYS",
    "expcandym": "EXPCANDYM",
    "expcandyl": "EXPCANDYL",
    "expcandyxl": "EXPCANDYXL",
}


def cut(picture: Image.Image) -> Image.Image:
    """The picture on a CANVAS x CANVAS canvas, its drawing centred, never scaled."""
    box = picture.getbbox() or (0, 0, picture.width, picture.height)
    width = box[2] - box[0]
    height = box[3] - box[1]
    if width > CANVAS or height > CANVAS:
        raise SystemExit(f"drawing {width}x{height} does not fit {CANVAS}x{CANVAS}")
    out = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    x = (CANVAS - width) // 2
    y = (CANVAS - height) // 2
    out.paste(picture.crop(box), (x, y))
    return out


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--sky", type=Path, default=SKY)
    parser.add_argument("ids", nargs="*")
    args = parser.parse_args()
    ids = args.ids or list(ICONS)
    for item_id in ids:
        source = args.sky / (ICONS[item_id] + ".png")
        picture = Image.open(source).convert("RGBA")
        cut(picture).save(DEST / (item_id + ".png"))
        print(f"{item_id}: {source.name} -> {DEST.relative_to(ROOT) / (item_id + '.png')}")


if __name__ == "__main__":
    main()
