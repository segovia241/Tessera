"""Copies the battle backgrounds of the user's Pokémon Essentials base (LA BASE DE SKY) into the module.

python3 tools/pokebw2/import_battlebacks.py [path to LA BASE DE SKY]

Writes addons/tessera_pokebw2/battle/scene/art/battlebacks/<set>_bg.png, <set>_base0.png (the
player's platform) and <set>_base1.png (the foe's) for every set of Graphics/Battlebacks (field,
grass, forest, cave1, water, city, indoor1... and their _eve and _night versions); some sets are
only platforms (grass, sand, ice) or only a background (city_eve), as in Essentials, where the
backdrop and the bases are picked apart. The platforms
are copied as they are. A background is 512x288; the battle camera roams a 1280x640 stage
(TBattleCamera.bounds, from -320,-120), so it is drawn at 1:1 with its top-left corner at stage
(64, 0) and the rest of the stage is filled by repeating its edge rows and columns (its bands of sky
and ground run on), never by scaling it.
"""
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "addons/tessera_pokebw2/battle/scene/art/battlebacks"
STAGE_SIZE = (1280, 640)
## Where the 512x288 background's top-left corner lands in the padded picture.
PLACE = (384, 120)
PARTS = ("bg", "base0", "base1")


def pad(image: Image.Image) -> Image.Image:
    image = image.convert("RGBA")
    w, h = image.size
    x0, y0 = PLACE
    out = Image.new("RGBA", STAGE_SIZE, (0, 0, 0, 0))
    out.paste(image, (x0, y0))
    left = image.crop((0, 0, 1, h)).resize((x0, h), Image.NEAREST)
    right = image.crop((w - 1, 0, w, h)).resize((STAGE_SIZE[0] - x0 - w, h), Image.NEAREST)
    out.paste(left, (0, y0))
    out.paste(right, (x0 + w, y0))
    top = out.crop((0, y0, STAGE_SIZE[0], y0 + 1)).resize((STAGE_SIZE[0], y0), Image.NEAREST)
    bottom = out.crop((0, y0 + h - 1, STAGE_SIZE[0], y0 + h)).resize((STAGE_SIZE[0], STAGE_SIZE[1] - y0 - h), Image.NEAREST)
    out.paste(top, (0, 0))
    out.paste(bottom, (0, y0 + h))
    return out


def main() -> None:
    base = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT.parent / "LA BASE DE SKY"
    source = base / "Graphics/Battlebacks"
    OUT.mkdir(parents=True, exist_ok=True)
    sets = sorted({p.name.rsplit("_", 1)[0] for p in source.glob("*.png") if p.name.rsplit("_", 1)[-1][:-4] in PARTS})
    for name in sets:
        background = source / ("%s_bg.png" % name)
        if background.exists():
            pad(Image.open(background)).save(OUT / background.name, optimize=True)
        for part in PARTS[1:]:
            path = source / ("%s_%s.png" % (name, part))
            if path.exists():
                Image.open(path).convert("RGBA").save(OUT / path.name, optimize=True)
    print(len(sets), "battle backgrounds written to", OUT)


if __name__ == "__main__":
    main()
