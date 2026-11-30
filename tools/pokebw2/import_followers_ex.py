#!/usr/bin/env python3
"""Converts Pokémon Essentials' "Following Pokémon EX" overworld sprites into Tessera's overworld
sheets: addons/tessera_pokebw2/art/pokemon/overworld/<species id>/normal.png, shiny.png, female.png,
female_shiny.png. Their sheets are 4 by 4 frames (rows down, left, right, up; four walking frames);
Tessera's are 3 by 4 (idle, step, other step; rows down, up, left, right), at 1x (Essentials draws
them at 2x for its 32 px tiles; Tessera's tiles are 16 px as the DS). Files already there are
kept. Form sheets (NAME_1.png...) are left out: forms use their base species' sheet. Only B2W2's
species (national #1-649, read from the battle dex) are converted, so the module ships what the
game has.

    python3 tools/pokebw2/import_followers_ex.py "<Essentials>/Graphics/Characters" [--out DIR] [--only id ...]

`--out` writes there instead (the template's `templates/pokebw2/assets/pokemon/overworld`, which a
project reads as `res://assets/pokemon/overworld`); `--only` (Showdown ids) converts those species
only.
"""
import os
import re
import sys

from PIL import Image

ROWS = [0, 3, 1, 2]
COLUMNS = [0, 1, 3]
SPECIAL_IDS = {"NIDORANfE": "nidoranf", "NIDORANmA": "nidoranm"}
LAST_SPECIES = 649
DEX = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", "..", "addons", "tessera_pokebw2", "battle", "showdown", "dex_data", "species"))


def national_number(sid):
    path = os.path.join(DEX, sid + ".tres")
    if not os.path.exists(path):
        return 0
    found = re.search(r"^num = (-?\d+)", open(path, encoding="utf-8", errors="ignore").read(), re.M)
    return int(found.group(1)) if found else 0


def species_id(name):
    if name in SPECIAL_IDS:
        return SPECIAL_IDS[name]
    return re.sub(r"[^a-z0-9]", "", name.lower())


def halve(image):
    """The sheet at 1x: Essentials draws these sprites at twice the DS size (32 px tiles). Of the
    four ways to take every other pixel, the one that best rebuilds the image."""
    best = None
    best_score = None
    for ox in (0, 1):
        for oy in (0, 1):
            small = Image.new("RGBA", (image.width // 2, image.height // 2))
            source = image.load()
            target = small.load()
            for y in range(small.height):
                for x in range(small.width):
                    target[x, y] = source[min(image.width - 1, x * 2 + ox), min(image.height - 1, y * 2 + oy)]
            back = small.resize(image.size, Image.NEAREST)
            score = sum(1 for a, b in zip(list(back.getdata()), list(image.getdata())) if a != b)
            if best_score is None or score < best_score:
                best, best_score = small, score
    return best


def convert(source, target):
    image = halve(Image.open(source).convert("RGBA"))
    side = image.width // 4
    if image.height != side * 4:
        return False
    sheet = Image.new("RGBA", (side * 3, side * 4), (0, 0, 0, 0))
    for row_out, row_in in enumerate(ROWS):
        for column_out, column_in in enumerate(COLUMNS):
            frame = image.crop((column_in * side, row_in * side, (column_in + 1) * side, (row_in + 1) * side))
            sheet.paste(frame, (column_out * side, row_out * side))
    os.makedirs(os.path.dirname(target), exist_ok=True)
    sheet.save(target, optimize=True)
    return True


def main():
    args = sys.argv[1:]
    only = set()
    if "--only" in args:
        only = set(args[args.index("--only") + 1:])
        args = args[:args.index("--only")]
    out = os.path.join(os.path.dirname(__file__), "..", "..", "addons", "tessera_pokebw2", "art", "pokemon", "overworld")
    if "--out" in args:
        out = args[args.index("--out") + 1]
        args = args[:args.index("--out")] + args[args.index("--out") + 2:]
    root = args[0]
    made = 0
    kept = 0
    for folder, shiny in (("Followers", False), ("Followers shiny", True)):
        for file in sorted(os.listdir(os.path.join(root, folder))):
            match = re.fullmatch(r"([A-Za-z0-9]+?)(_female)?\.png", file)
            if match is None or file == "000.png":
                continue
            female = match.group(2) is not None
            name = ("female" if female else "normal") if not shiny else ("female_shiny" if female else "shiny")
            if not 1 <= national_number(species_id(match.group(1))) <= LAST_SPECIES:
                continue
            if only and species_id(match.group(1)) not in only:
                continue
            target = os.path.normpath(os.path.join(out, species_id(match.group(1)), name + ".png"))
            if os.path.exists(target):
                kept += 1
                continue
            if convert(os.path.join(root, folder, file), target):
                made += 1
    print("made %d sheets, kept %d" % (made, kept))


if __name__ == "__main__":
    main()
