"""Imports per-species extras for the species graphics editor and a future Pokédex.

- Footprints: pokebw2's res/pokemon/<species>/footprint.png (16x32 DS tiles, palette indices 1 and 4
  are the print) become 16x16 black prints on transparent: the band of rows 16-23 (toes) on top of rows 0-7
  (heel), as the Pokédex draws its two 16x8 cells. Written to
  templates/pokebw2/assets/bw2/pokemon/footprints/<id>.png.
- Menu icons: pokebw2's res/pokemon/<species>/icon.png (two 32x32 frames stacked, palette index 0
  clear) become Tessera's format, the two frames in a row at 1:1 (64x32), in
  templates/pokebw2/assets/bw2/pokemon/icons/<id>.png; icons already there are kept.
- Pokédex data: the official B2W2 entries (category, description; English and Spanish), height (m)
  and weight (kg) from pokebw2's data.json (Unova's species keep their English entry in "pokedex"
  itself, not under "languages"); colour and body shape names, and the Spanish texts pokebw2 lacks
  (Unova's species, the species after Gen 5), from NoomEngine's data/pokedex/entries.json. Written to one file,
  templates/pokebw2/data/pokedex/entries.json ({<id>: entry}).

    python3 -I tools/pokebw2/import_species_extras.py <pokebw2> <NoomEngine> [--only id ...] [--dex-only]

`--only` (Showdown ids, "poochyena") makes the footprints and icons of those species only and leaves
the Pokédex file as it is: the template ships the art of the species it uses, not all 649.
`--dex-only` writes the Pokédex file only, leaving the footprints and icons as they are.
"""
import json
import os
import re
import sys

from PIL import Image

## The print's palette indices: black in res/pokemon/shared/footprint_palette.pal (401 species draw it with 4,
## 99 with 1).
PRINT_INDICES = (1, 4)
## The forms with a footprint of their own (pokebw2's FORM_FOOTPRINTS): form number -> Showdown id.
FORM_FOOTPRINTS = {"giratina": [(1, "giratinaorigin")], "shaymin": [(1, "shayminsky")],
                   "kyurem": [(1, "kyuremwhite"), (2, "kyuremblack")]}


def to_id(name):
    return re.sub(r"[^a-z0-9]", "", name.lower().replace("♀", "f").replace("♂", "m"))


def footprint(path):
    source = Image.open(path)
    pixels = source.load()
    out = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    target = out.load()
    for y in range(8):
        for x in range(16):
            if pixels[x, 16 + y] in PRINT_INDICES:
                target[x, y] = (0, 0, 0, 255)
            if pixels[x, y] in PRINT_INDICES:
                target[x, 8 + y] = (0, 0, 0, 255)
    return out


def icon(path):
    source = Image.open(path)
    pixels = source.load()
    colours = source.convert("RGBA").load()
    row = Image.new("RGBA", (64, 32), (0, 0, 0, 0))
    for y in range(source.height):
        for x in range(source.width):
            if pixels[x, y] != 0:
                row.putpixel((x + (32 if y >= 32 else 0), y % 32), colours[x, y])
    return row


def main():
    args = sys.argv[1:]
    only = set()
    dex_only = "--dex-only" in args
    args = [a for a in args if a != "--dex-only"]
    if "--only" in args:
        only = set(args[args.index("--only") + 1:])
        args = args[:args.index("--only")]
    bw2, noom, tessera = args[0], args[1], os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    prints_dir = os.path.join(tessera, "templates/pokebw2/assets/bw2/pokemon/footprints")
    icons_dir = os.path.join(tessera, "templates/pokebw2/assets/bw2/pokemon/icons")
    icons = 0
    dex_dir = os.path.join(tessera, "templates/pokebw2/data/pokedex")
    os.makedirs(prints_dir, exist_ok=True)
    os.makedirs(dex_dir, exist_ok=True)
    noom_entries = json.load(open(os.path.join(noom, "_templates/project_base/data/pokedex/entries.json"), encoding="utf-8"))
    done = set()
    entries = {}
    prints = 0
    root = os.path.join(bw2, "res/pokemon")
    for folder in sorted(os.listdir(root)):
        data_path = os.path.join(root, folder, "data.json")
        if not os.path.isfile(data_path):
            continue
        data = json.load(open(data_path, encoding="utf-8"))
        name = data.get("name", "")
        species_id = to_id(name)
        if not species_id or species_id in done or (only and species_id not in only):
            continue
        done.add(species_id)
        foot = os.path.join(root, folder, "footprint.png")
        if os.path.isfile(foot) and not dex_only:
            footprint(foot).save(os.path.join(prints_dir, species_id + ".png"))
            prints += 1
        for form, form_id in FORM_FOOTPRINTS.get(species_id, []):
            form_foot = os.path.join(root, folder, "form_%d" % form, "footprint.png")
            if os.path.isfile(form_foot) and not dex_only:
                footprint(form_foot).save(os.path.join(prints_dir, form_id + ".png"))
                prints += 1
        icon_file = os.path.join(root, folder, "icon.png")
        icon_target = os.path.join(icons_dir, species_id + ".png")
        if os.path.isfile(icon_file) and not os.path.isfile(icon_target) and not dex_only:
            icon(icon_file).save(icon_target)
            icons += 1
        dex = data.get("pokedex", {})
        languages = dex.get("languages", {})
        extra = noom_entries.get(species_id, {})
        category = {lang: languages.get(lang, {}).get("category", "") for lang in ("en", "es")}
        text = {lang: languages.get(lang, {}).get("entry", "").replace("\n", " ") for lang in ("en", "es")}
        if not category["en"]:
            category["en"] = dex.get("category", "")
        if not text["en"]:
            text["en"] = dex.get("entry", "").replace("\n", " ")
        if not category["es"] and extra.get("category"):
            category["es"] = "Pokémon " + extra["category"]
        if not text["es"]:
            text["es"] = extra.get("text", "")
        entry = {
            "category": category,
            "text": text,
            "height": data.get("height", 0) / 10.0,
            "weight": data.get("weight", 0) / 10.0,
            "color": extra.get("color", data.get("color", "").replace("COLOR_", "").title()),
            "shape": extra.get("shape", ""),
        }
        entries[species_id] = entry
    if only:
        print("footprints %d, icons %d (only %s; Pokédex left as it is)" % (prints, icons, ", ".join(sorted(only))))
        return
    later = 0
    for species_id, extra in noom_entries.items():
        if species_id in done:
            continue
        entry = {
            "category": {"en": "", "es": "Pokémon " + extra.get("category", "") if extra.get("category") else ""},
            "text": {"en": "", "es": extra.get("text", "")},
            "height": extra.get("height", 0.0),
            "weight": extra.get("weight", 0.0),
            "color": extra.get("color", ""),
            "shape": extra.get("shape", ""),
        }
        entries[species_id] = entry
        later += 1
    json.dump(entries, open(os.path.join(dex_dir, "entries.json"), "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
    print("footprints %d, icons %d, B2W2 entries %d, later species %d" % (prints, icons, len(done), later))


main()
