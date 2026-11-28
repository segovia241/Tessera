#!/usr/bin/env python3
"""Copies Pokémon Essentials' cries (Audio/SE/Cries/NAME.ogg) into the Pokémon module:
addons/tessera_pokebw2/art/pokemon/cries/<species id>.ogg. Form cries (NAME_1.ogg...) are left out:
forms use their base species' cry. Only B2W2's species (national #1-649, read from the battle dex)
are copied, so the module ships what the game has. Files already there are kept.

    python3 tools/pokebw2/import_cries_ex.py "<Essentials>/Audio/SE/Cries"
"""
import os
import re
import shutil
import sys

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


def main():
    source = sys.argv[1]
    out = os.path.normpath(os.path.join(os.path.dirname(__file__), "..", "..", "addons", "tessera_pokebw2", "art", "pokemon", "cries"))
    os.makedirs(out, exist_ok=True)
    made = 0
    kept = 0
    for file in sorted(os.listdir(source)):
        match = re.fullmatch(r"([A-Za-z0-9]+)\.ogg", file)
        if match is None:
            continue
        sid = species_id(match.group(1))
        if not 1 <= national_number(sid) <= LAST_SPECIES:
            continue
        target = os.path.join(out, sid + ".ogg")
        if os.path.exists(target):
            kept += 1
            continue
        shutil.copyfile(os.path.join(source, file), target)
        made += 1
    print("made %d cries, kept %d" % (made, kept))


if __name__ == "__main__":
    main()
