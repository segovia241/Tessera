#!/usr/bin/env python3
"""Make the layers of Kuronia's night title (art/title_night/) from the owner's pictures.

The owner's reference (objetivo.png) is the valley picture with the tree and the grass laid over
it. Each layer is written at 1664x936 (2.6 times the game's 640x360, about the size of the owner's
pictures, so they are not enlarged) and drawn by the scene over the whole screen, so every layer
lines up at (0, 0):

- sky_valley.png: the valley, the river and the city under a clear sky (bgsinnube.png), fitted to
  the width and cut to 16:9.
- falling_leaves.png: the owner's five loose leaves (Glowing Blue Leaf Sprite Sheet.png), each cut
  out with all of its faint glow (up to half way to the next leaf), centred in a square cell of
  FALLING_CELL pixels whose border fades to nothing, and laid in a row, for the leaves that fall
  from the tree. A glow cut short would show as a square edge around a small leaf.
- cloud_bank_a.png, cloud_bank_b.png: the two loose banks of clouds (nubes1.png, nubes3.png), cut
  to the cloud, that drift across the sky.
- trunk.png and leaves.png: the tree, from the owner's two pictures of one size (tronco.png: the
  trunk and branches; tonco_b.png: the branch with its leaves), scaled by TREE_SCALE from the top
  left corner so the leaves reach past the middle as in the reference and the grass hides the
  trunk's foot.
- leaves_sway.png: where the leaves may move (white) and where they stay (black): the lit leaves
  of tonco_b.png (brighter than SWAY_FROM), grown by SWAY_GROW and softened by SWAY_SOFT, so the
  branch under them stands still.
- grass.png: the grass and broad leaves, fitted to the width, on the bottom edge.

The title (the owner's reference "titulo objetivo.png") is three layers of the same size, cut to
LOGO_RECT of the owner's 2172x724 pictures, so the scene places them at one position:

- logo.png: "KURONIA VERSION", as the owner made it.
- logo_streak.png: the blue energy streak behind the right half, scaled by STREAK_SCALE and
  placed at STREAK_AT (the reference's size, then made bigger at the owner's request).
- logo_plate.png: a soft dark shade behind it all, from the shape of the owner's plate
  (bgtitle.png): its inside in PLATE_CORE, fading out towards its jagged edge (PLATE_CORE_BLUR),
  over a wider shadow (PLATE_SHADOW, PLATE_SHADOW_BLUR, PLATE_SHADOW_ALPHA), with no rim, so it
  melts into the sky. LOGO_RECT reaches past the pictures so the shadow is not cut.
- logo_ghost.png: the echo of the lettering up and to the left (GHOST_OFFSET): a light grey rim
  around a dark carbon fill, fading out to the right (GHOST_FADE, in x of the picture).

pokemon.png is the "Pokémon" lettering of the first title (art/title/pokemon_title.png), cut to its
picture and given a silver fill (white at the top to POKEMON_SILVER at the bottom of its letters) to
match KURONIA's metal; its black outline is kept.

The near opaque inside of the cut-out pictures (alpha 245 and over) is made fully opaque.

Usage: python3 make_title_night.py [folder with the owner's pictures]
"""
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageStat

SOURCE = Path.home() / "Documents/GitHub/Kuronia Resources/titlescreen-v2"
OUT = Path(__file__).resolve().parent.parent / "art" / "title_night"
SIZE = (1664, 936)
VALLEY = "bgsinnube.png"
FALLING = "Glowing Blue Leaf Sprite Sheet.png"
FALLING_CELL = 256
FALLING_GLOW = 4
CLOUD_BANKS = (("nubes1.png", "cloud_bank_a.png"), ("nubes3.png", "cloud_bank_b.png"))
GRASS = "Blue Grasses and Broad Leaves Foreground.png"
TRUNK = "tronco.png"
LEAVES = "tonco_b.png"
TREE_SCALE = 0.83
SWAY_FROM = 120
SWAY_GROW = 7
SWAY_SOFT = 5
OPAQUE_FROM = 245

LOGO = "KURONIA Version Logo.png"
STREAK = "Jagged Blue Energy Streak.png"
STREAK_CROP = (402, 87, 2079, 573)
STREAK_SCALE = (0.95, 1.1)
STREAK_AT = (560, 120)
GHOST_OFFSET = (-20, -17)
GHOST_RIM = 7
GHOST_RIM_COLOUR = (150, 154, 162)
GHOST_FILL = ((22, 24, 30), (34, 37, 44))
GHOST_CHECK = 8
GHOST_FADE = (900, 1500)
LOGO_RECT = (-150, -100, 2322, 824)
PLATE = "bgtitle.png"
PLATE_CORE = (3, 6, 22)
PLATE_CORE_BLUR = 40
PLATE_SHADOW = (2, 5, 18)
PLATE_SHADOW_BLUR = 70
PLATE_SHADOW_ALPHA = 0.6
POKEMON = Path(__file__).resolve().parent.parent / "art" / "title" / "pokemon_title.png"
POKEMON_SILVER = (176, 190, 212)


def fit_width(picture: Image.Image, width: int) -> Image.Image:
    height = round(picture.height * width / picture.width)
    return picture.resize((width, height), Image.LANCZOS)


def solid(picture: Image.Image) -> Image.Image:
    alpha = picture.getchannel("A").point(lambda v: 255 if v >= OPAQUE_FROM else v)
    picture.putalpha(alpha)
    return picture


def main() -> None:
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else SOURCE
    OUT.mkdir(parents=True, exist_ok=True)

    valley = fit_width(Image.open(source / VALLEY).convert("RGB"), SIZE[0])
    top = (valley.height - SIZE[1]) // 2
    valley.crop((0, top, SIZE[0], top + SIZE[1])).save(OUT / "sky_valley.png")

    leaves = Image.open(source / LEAVES).convert("RGBA")
    sway = leaves.convert("RGB").convert("L").point(lambda v: 255 if v > SWAY_FROM else 0)
    sway = ImageChops.multiply(sway, leaves.getchannel("A"))
    sway = sway.filter(ImageFilter.MaxFilter(SWAY_GROW * 2 + 1)).filter(ImageFilter.GaussianBlur(SWAY_SOFT))
    for picture, name in ((Image.open(source / TRUNK).convert("RGBA"), "trunk.png"), (leaves, "leaves.png"), (sway.convert("RGBA"), "leaves_sway.png")):
        part = solid(picture.resize((round(picture.width * TREE_SCALE), round(picture.height * TREE_SCALE)), Image.LANCZOS))
        layer = Image.new("RGBA", SIZE, (0, 0, 0, 255 if name == "leaves_sway.png" else 0))
        layer.alpha_composite(part, (0, 0))
        layer.convert("L").save(OUT / name) if name == "leaves_sway.png" else layer.save(OUT / name)

    grass = solid(fit_width(Image.open(source / GRASS).convert("RGBA"), SIZE[0]))
    layer = Image.new("RGBA", SIZE, (0, 0, 0, 0))
    layer.alpha_composite(grass, (0, SIZE[1] - grass.height))
    layer.save(OUT / "grass.png")
    for picture, name in CLOUD_BANKS:
        bank = Image.open(source / picture).convert("RGBA")
        bank.crop(bank.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()).save(OUT / name)
    make_falling_leaves(source)
    make_logo(source)
    make_pokemon()
    print("written to", OUT)


def make_falling_leaves(source: Path) -> None:
    sheet = Image.open(source / FALLING).convert("RGBA")
    alpha = sheet.getchannel("A").point(lambda v: 255 if v > 24 else 0)
    columns = [alpha.crop((x, 0, x + 1, sheet.height)).getbbox() is not None for x in range(sheet.width)]
    spans = []
    start = None
    for x, filled in enumerate(columns + [False]):
        if filled and start is None:
            start = x
        elif not filled and start is not None:
            spans.append((start, x))
            start = None
    atlas = Image.new("RGBA", (FALLING_CELL * len(spans), FALLING_CELL), (0, 0, 0, 0))
    for index, (left, right) in enumerate(spans):
        reach_left = 0 if index == 0 else (spans[index - 1][1] + left) // 2
        reach_right = sheet.width if index == len(spans) - 1 else (right + spans[index + 1][0]) // 2
        glow = sheet.getchannel("A").crop((reach_left, 0, reach_right, sheet.height)).point(lambda v: 255 if v > FALLING_GLOW else 0).getbbox()
        leaf = sheet.crop((reach_left + glow[0], glow[1], reach_left + glow[2], glow[3]))
        side = max(leaf.size) + 24
        cell = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        cell.alpha_composite(leaf, ((side - leaf.width) // 2, (side - leaf.height) // 2))
        cell.putalpha(ImageChops.multiply(cell.getchannel("A"), edge_fade(side, 12)))
        atlas.alpha_composite(cell.resize((FALLING_CELL, FALLING_CELL), Image.LANCZOS), (index * FALLING_CELL, 0))
    atlas = bleed(atlas)
    atlas.save(OUT / "falling_leaves.png")


def edge_fade(side: int, pixels: int) -> Image.Image:
    fade = Image.new("L", (side, side), 0)
    draw = ImageDraw.Draw(fade)
    for step in range(pixels):
        draw.rectangle((step, step, side - 1 - step, side - 1 - step), fill=round(255 * (step + 1) / pixels))
    return fade


def bleed(picture: Image.Image) -> Image.Image:
    alpha = picture.getchannel("A")
    solid = alpha.point(lambda v: 255 if v > 128 else 0)
    colour = Image.new("RGB", picture.size, (0, 0, 0))
    colour.paste(picture.convert("RGB"), mask=solid)
    out = colour.copy()
    filled = solid.copy()
    for radius in (3, 10, 40):
        spread = colour.filter(ImageFilter.GaussianBlur(radius)).load()
        weight = solid.filter(ImageFilter.GaussianBlur(radius)).load()
        pixels = out.load()
        done = filled.load()
        for y in range(picture.height):
            for x in range(picture.width):
                w = weight[x, y]
                if done[x, y] == 0 and w > 2:
                    r, g, b = spread[x, y]
                    pixels[x, y] = (min(255, r * 255 // w), min(255, g * 255 // w), min(255, b * 255 // w))
                    done[x, y] = 255
    average = tuple(int(v) for v in ImageStat.Stat(picture.convert("RGB"), solid).mean)
    out.paste(average, mask=filled.point(lambda v: 255 - v))
    result = out.convert("RGBA")
    result.putalpha(alpha)
    return result


def make_pokemon() -> None:
    picture = Image.open(POKEMON).convert("RGBA")
    picture = picture.crop(picture.getchannel("A").getbbox())
    top, bottom = picture.height * 0.1, picture.height * 0.9
    out = picture.copy()
    pixels = out.load()
    for y in range(picture.height):
        t = min(1.0, max(0.0, (y - top) / (bottom - top)))
        silver = tuple(round(255 + (c - 255) * t) for c in POKEMON_SILVER)
        for x in range(picture.width):
            r, g, b, a = pixels[x, y]
            light = (r + g + b) / 765
            if a and light > 0.5:
                k = (light - 0.5) / 0.5
                pixels[x, y] = tuple(round(c * k * (l / 255) + (1 - k) * v) for c, l, v in zip(silver, (r, g, b), (r, g, b))) + (a,)
    out.save(OUT / "pokemon.png")


def make_plate(source: Path) -> Image.Image:
    plate = Image.open(source / PLATE).convert("RGBA")
    pad = PLATE_SHADOW_BLUR * 3
    alpha = Image.new("L", (plate.width + pad * 2, plate.height + pad * 2), 0)
    alpha.paste(plate.getchannel("A"), (pad, pad))
    shade = Image.new("RGBA", alpha.size, PLATE_SHADOW + (0,))
    shade.putalpha(alpha.filter(ImageFilter.GaussianBlur(PLATE_SHADOW_BLUR)).point(lambda v: int(v * PLATE_SHADOW_ALPHA)))
    inner = alpha.filter(ImageFilter.MinFilter(9)).filter(ImageFilter.GaussianBlur(PLATE_CORE_BLUR))
    core = Image.new("RGBA", alpha.size, PLATE_CORE + (0,))
    core.putalpha(ImageChops.multiply(inner, alpha))
    shade.alpha_composite(core)
    return shade.crop((LOGO_RECT[0] + pad, LOGO_RECT[1] + pad, LOGO_RECT[2] + pad, LOGO_RECT[3] + pad))


def make_logo(source: Path) -> None:
    logo = Image.open(source / LOGO).convert("RGBA")
    logo.crop(LOGO_RECT).save(OUT / "logo.png")
    make_plate(source).save(OUT / "logo_plate.png")

    streak = Image.open(source / STREAK).convert("RGBA").crop(STREAK_CROP)
    size = (round(streak.width * STREAK_SCALE[0]), round(streak.height * STREAK_SCALE[1]))
    layer = Image.new("RGBA", logo.size, (0, 0, 0, 0))
    layer.alpha_composite(streak.resize(size, Image.LANCZOS), STREAK_AT)
    layer.crop(LOGO_RECT).save(OUT / "logo_streak.png")

    alpha = logo.getchannel("A")
    rim = alpha.filter(ImageFilter.MaxFilter(GHOST_RIM * 2 + 1))
    fill = Image.new("RGBA", logo.size, GHOST_FILL[0])
    draw = ImageDraw.Draw(fill)
    for y in range(0, logo.height, GHOST_CHECK):
        for x in range((y // GHOST_CHECK % 2) * GHOST_CHECK, logo.width, GHOST_CHECK * 2):
            draw.rectangle((x, y, x + GHOST_CHECK - 1, y + GHOST_CHECK - 1), fill=GHOST_FILL[1])
    ghost = Image.new("RGBA", logo.size, GHOST_RIM_COLOUR + (0,))
    ghost.putalpha(rim)
    fill.putalpha(alpha)
    ghost.alpha_composite(fill)
    fade = Image.linear_gradient("L").rotate(90, expand=True).transpose(Image.FLIP_LEFT_RIGHT)
    fade = fade.resize((GHOST_FADE[1] - GHOST_FADE[0], logo.height))
    mask = Image.new("L", logo.size, 0)
    mask.paste(255, (0, 0, GHOST_FADE[0], logo.height))
    mask.paste(ImageChops.invert(fade), (GHOST_FADE[0], 0))
    ghost.putalpha(ImageChops.multiply(ghost.getchannel("A"), mask))
    layer = Image.new("RGBA", logo.size, (0, 0, 0, 0))
    layer.alpha_composite(ghost, (max(0, GHOST_OFFSET[0]), max(0, GHOST_OFFSET[1])), (max(0, -GHOST_OFFSET[0]), max(0, -GHOST_OFFSET[1])))
    layer.crop(LOGO_RECT).save(OUT / "logo_ghost.png")


if __name__ == "__main__":
    main()
