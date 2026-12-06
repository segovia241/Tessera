#!/usr/bin/env python3
"""Copy the owner's Sword / Shield menu icons into Kuronia's icon folder, renamed for Tessera.

Usage: import_swsh_icons.py <folder of poke_icon_*.png> [output folder]
(output: addons/tessera_kuronia/art/pokemon/icons/).

The owner's files (Kuronia Resources, "Sprites de Pokemon Espada y Escudo Iconos 1x") are named
`poke_icon_<dex>_<form><sex>_<colour>[_g].png`:

- <dex>: the National number, four digits (0000 is the Egg, left out);
- <form>: two digits, 00 the base form; the others are in FORMS (regional forms, Pikachu's caps);
- <sex>: `m` male, `f` female (a species drawn twice), `s` the same for both, `n` genderless;
- <colour>: `n`, the normal colours (no shiny icons are in the folder);
- `_g`: Gigantamax.

They are written as `<Showdown id>.png`, `<id>_female.png` for a female drawn apart and `<id>gmax.png`,
the names `TSpeciesSheets.icon_path` looks for. Each icon is one still frame of 72x56, drawn at its
own size (`TBattleSpriteProvider.icon_frames` 0 tells it from Black 2's two-frame icons by shape).
The pixels are not scaled; the one 72x72 file (Bulbasaur) is cut to 72x56 by dropping 8 empty rows
at the top and the bottom, so its feet stand where the others' do. A file such as
`poke_icon_0112_00f_n (1).png` is a copy and is skipped.
"""

import json
import os
import re
import sys

from PIL import Image

NAME = re.compile(r"^poke_icon_(\d{4})_(\d{2})([msfn])_n(_g)?\.png$")
SIZE = (72, 56)
NATIONAL = "addons/tessera_pokebw2/pokedex/national.json"
FORMS = {
    (25, 1): "pikachuoriginal", (25, 2): "pikachuhoenn", (25, 3): "pikachusinnoh",
    (25, 4): "pikachuunova", (25, 5): "pikachukalos", (25, 6): "pikachualola",
    (25, 7): "pikachupartner", (25, 9): "pikachuworld",
    (26, 1): "raichualola", (27, 1): "sandshrewalola", (28, 1): "sandslashalola",
    (37, 1): "vulpixalola", (38, 1): "ninetalesalola", (50, 1): "diglettalola",
    (51, 1): "dugtrioalola", (52, 1): "meowthalola", (52, 2): "meowthgalar",
    (53, 1): "persianalola", (77, 1): "ponytagalar", (78, 1): "rapidashgalar",
    (79, 1): "slowpokegalar", (80, 2): "slowbrogalar", (83, 1): "farfetchdgalar",
    (103, 1): "exeggutoralola", (105, 1): "marowakalola", (110, 1): "weezinggalar",
    (122, 1): "mrmimegalar", (222, 1): "corsolagalar",
}


def main() -> None:
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    source = sys.argv[1]
    tessera = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
    output = sys.argv[2] if len(sys.argv) > 2 else os.path.join(tessera, "addons/tessera_kuronia/art/pokemon/icons")
    with open(os.path.join(tessera, NATIONAL), encoding="utf-8") as handle:
        ids = {int(row[0]): str(row[1]) for row in json.load(handle)}
    os.makedirs(output, exist_ok=True)
    written = {}
    skipped = []
    for file in sorted(os.listdir(source)):
        match = NAME.match(file)
        if match is None:
            skipped.append(file)
            continue
        dex, form, sex, gmax = int(match.group(1)), int(match.group(2)), match.group(3), match.group(4)
        if dex == 0 or dex not in ids:
            skipped.append(file)
            continue
        if form == 0:
            base = ids[dex]
        elif (dex, form) in FORMS:
            base = FORMS[(dex, form)]
        else:
            skipped.append(file)
            continue
        if gmax:
            if sex == "f":
                continue
            name = base + "gmax"
        else:
            name = base + ("_female" if sex == "f" else "")
        picture = Image.open(os.path.join(source, file)).convert("RGBA")
        if picture.size == (72, 72):
            picture = picture.crop((0, 8, 72, 64))
        if picture.size != SIZE:
            skipped.append(file)
            continue
        picture.save(os.path.join(output, name + ".png"))
        written[name] = file
    print(f"{len(written)} icons written to {output}")
    for file in skipped:
        print("skipped", file)


if __name__ == "__main__":
    main()
