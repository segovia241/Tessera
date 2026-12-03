#!/usr/bin/env python3
"""Make art/title/title_bridge.png: the shape that fills the space between "Pokémon" and KURONIA
on Kuronia's title, so the two titles' border reads as one piece.

Both pictures are placed as the title scene places them (TITLES below, at twice the screen's
size), joined, closed (grown then shrunk, which fills the gaps narrower than CLOSE_PIXELS) and
kept only in the band between the two titles. Run it again after changing a title's picture,
scale or position, and copy the printed position into the BorderBridge and BridgeOutline nodes.
Positions are LogoGroup's, before the group's own scale.

Usage: python3 make_title_bridge.py   (from anywhere; needs Pillow)
"""
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ART = Path(__file__).resolve().parent.parent / "art" / "title"
SCALE = 2
SCREEN = (640, 360)
# picture, scale in the scene, top-left corner in LogoGroup, border grown around it (in LogoGroup px)
TITLES = [
    ("pokemon_title.png", 0.23, (136.0, -83.0), 2),
    ("kuronia_lettering.png", 0.21, (320.0 - 2172 * 0.21 / 2, 176.0 - 724 * 0.21 / 2), 3),
]
CLOSE_PIXELS = 60
BAND = (56, 150)
# How round the shape's corners are, in screen pixels.
ROUND_PIXELS = 6


def place(name: str, scale: float, corner: tuple, grow: int) -> Image.Image:
    alpha = Image.open(ART / name).getchannel("A")
    size = (round(alpha.width * scale * SCALE), round(alpha.height * scale * SCALE))
    alpha = alpha.resize(size, Image.LANCZOS)
    mask = Image.new("L", (SCREEN[0] * SCALE, SCREEN[1] * SCALE), 0)
    mask.paste(alpha, (round(corner[0] * SCALE), round(corner[1] * SCALE)))
    mask = mask.point(lambda v: 255 if v > 100 else 0)
    return mask.filter(ImageFilter.MaxFilter(grow * SCALE * 2 + 1))


def main() -> None:
    joined = None
    for title in TITLES:
        mask = place(*title)
        joined = mask if joined is None else ImageChops.lighter(joined, mask)
    full = joined.size
    small = joined.resize((full[0] // 4, full[1] // 4), Image.BOX).point(lambda v: 255 if v > 60 else 0)
    kernel = CLOSE_PIXELS * SCALE // 4 | 1
    closed = small.filter(ImageFilter.MaxFilter(kernel)).filter(ImageFilter.MinFilter(kernel))
    closed = closed.resize(full, Image.BILINEAR)
    band = Image.new("L", full, 0)
    ImageDraw.Draw(band).rectangle((0, BAND[0] * SCALE, full[0], BAND[1] * SCALE), fill=255)
    band = band.filter(ImageFilter.GaussianBlur(6 * SCALE))
    shape = ImageChops.multiply(closed, band).point(lambda v: 255 if v > 128 else 0)
    shape = shape.filter(ImageFilter.GaussianBlur(ROUND_PIXELS * SCALE)).point(lambda v: 255 if v > 140 else 0)
    shape = shape.filter(ImageFilter.GaussianBlur(1.0))
    box = shape.getbbox()
    picture = Image.new("RGBA", (box[2] - box[0], box[3] - box[1]), (255, 255, 255, 0))
    picture.putalpha(shape.crop(box))
    picture.save(ART / "title_bridge.png")
    print("title_bridge.png", picture.size, "position", (box[0] / SCALE, box[1] / SCALE), "scale", 1 / SCALE)


if __name__ == "__main__":
    main()
