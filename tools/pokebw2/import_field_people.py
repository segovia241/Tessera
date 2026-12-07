"""Makes character sheets of pokebw2's field people (res/field/actors/<name>/sprite.png) in Tessera's
layout (docs/user/CHARACTER_SHEETS.md): 32x32 frames, 3 columns (stand, step A, step B), rows down,
up, left, right.

python3 tools/pokebw2/import_field_people.py <out folder> <name> [<name> ...] [--pokebw2 PATH]

A pokebw2 person is a row of 7 frames: up stand, up step, down stand, down step, left stand, left
step A, left step B (the up and down steps are mirrored for the other foot, the right side is the
left mirrored, as the field's sprite controller draws them). People with more frames (a lady with a
parasol, a swimmer) are not handled, except the 12-frame row of the PWT's visiting champions (sprite
controller 3, Red's `375`: frame 3 stands facing down, 6 to 8 walk left, the others are blank or
unused): it has no up frames, so the up row repeats the down one. Names are the folders of res/field/actors (`fisherman`,
`preschooler_m`, `janitor`); generated/obj_codes.txt lists them with their object codes.
"""
import argparse
import sys
from pathlib import Path

from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parents[2]
FRAME = 32
FRAMES = 7


def frames_of(sprite: Image.Image) -> list:
    img = sprite.convert("RGBA")
    return [img.crop((i * FRAME, 0, (i + 1) * FRAME, FRAME)) for i in range(FRAMES)]


def sheet_of(sprite: Image.Image) -> Image.Image:
    f = frames_of(sprite)
    mirror = ImageOps.mirror
    rows = [[f[2], f[3], mirror(f[3])], [f[0], f[1], mirror(f[1])], [f[4], f[5], f[6]],
            [mirror(f[4]), mirror(f[5]), mirror(f[6])]]
    out = Image.new("RGBA", (FRAME * 3, FRAME * 4), (0, 0, 0, 0))
    for r, row in enumerate(rows):
        for c, frame in enumerate(row):
            out.alpha_composite(frame, (c * FRAME, r * FRAME))
    return out


def sheet_of_champion(sprite: Image.Image) -> Image.Image:
    img = sprite.convert("RGBA")
    f = [img.crop((i * FRAME, 0, (i + 1) * FRAME, FRAME)) for i in range(12)]
    mirror = ImageOps.mirror
    rows = [[f[3], f[3], f[3]], [f[3], f[3], f[3]], [f[6], f[7], f[8]], [mirror(f[6]), mirror(f[7]), mirror(f[8])]]
    out = Image.new("RGBA", (FRAME * 3, FRAME * 4), (0, 0, 0, 0))
    for r, row in enumerate(rows):
        for c, frame in enumerate(row):
            out.alpha_composite(frame, (c * FRAME, r * FRAME))
    return out


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("out")
    parser.add_argument("names", nargs="+")
    parser.add_argument("--pokebw2", default=str(ROOT.parent / "pokebw2"))
    args = parser.parse_args()
    actors = Path(args.pokebw2) / "res/field/actors"
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    for name in args.names:
        path = actors / name / "sprite.png"
        if not path.exists():
            print("missing", path)
            continue
        sprite = Image.open(path)
        if sprite.size == (FRAME * 12, FRAME):
            sheet_of_champion(sprite).save(out / (name + ".png"))
            print("made", out / (name + ".png"), "(12 frames, no up row)")
            continue
        if sprite.size != (FRAME * FRAMES, FRAME):
            print("skipped", name, sprite.size, "(not 7 frames)")
            continue
        sheet_of(sprite).save(out / (name + ".png"))
        print("made", out / (name + ".png"))


if __name__ == "__main__":
    sys.exit(main())
