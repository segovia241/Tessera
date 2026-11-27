"""Imports per-species extras for the species graphics editor and a future Pokédex.

- Footprints: pokebw2's res/pokemon/<species>/footprint.png (16x32 DS tiles, palette index 4 is the
  print) become 16x16 black prints on transparent: the band of rows 16-23 (toes) on top of rows 0-7
  (heel), as the Pokédex draws its two 16x8 cells. Written to
  templates/pokebw2/assets/bw2/pokemon/footprints/<id>.png.
- Pokédex data: the official B2W2 entries (category, description; English and Spanish), height (m)
  and weight (kg) from pokebw2's data.json; colour and body shape names, and Spanish texts for the
  species after Gen 5, from NoomEngine's data/pokedex/entries.json. Written to one file,
  templates/pokebw2/data/pokedex/entries.json ({<id>: entry}).

    python3 -I tools/pokebw2/import_species_extras.py <pokebw2> <NoomEngine>
"""
import json
import os
import re
import sys

from PIL import Image

PRINT_INDEX = 4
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
            if pixels[x, 16 + y] == PRINT_INDEX:
                target[x, y] = (0, 0, 0, 255)
            if pixels[x, y] == PRINT_INDEX:
                target[x, 8 + y] = (0, 0, 0, 255)
    return out


def main():
    bw2, noom, tessera = sys.argv[1], sys.argv[2], os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    prints_dir = os.path.join(tessera, "templates/pokebw2/assets/bw2/pokemon/footprints")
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
        if not species_id or species_id in done:
            continue
        done.add(species_id)
        foot = os.path.join(root, folder, "footprint.png")
        if os.path.isfile(foot):
            footprint(foot).save(os.path.join(prints_dir, species_id + ".png"))
            prints += 1
        for form, form_id in FORM_FOOTPRINTS.get(species_id, []):
            form_foot = os.path.join(root, folder, "form_%d" % form, "footprint.png")
            if os.path.isfile(form_foot):
                footprint(form_foot).save(os.path.join(prints_dir, form_id + ".png"))
                prints += 1
        languages = data.get("pokedex", {}).get("languages", {})
        extra = noom_entries.get(species_id, {})
        entry = {
            "category": {lang: languages.get(lang, {}).get("category", "") for lang in ("en", "es")},
            "text": {lang: languages.get(lang, {}).get("entry", "").replace("\n", " ") for lang in ("en", "es")},
            "height": data.get("height", 0) / 10.0,
            "weight": data.get("weight", 0) / 10.0,
            "color": extra.get("color", data.get("color", "").replace("COLOR_", "").title()),
            "shape": extra.get("shape", ""),
        }
        entries[species_id] = entry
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
    print("footprints %d, B2W2 entries %d, later species %d" % (prints, len(done), later))


main()
