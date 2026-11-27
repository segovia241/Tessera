#!/usr/bin/env python3
"""Copies Pokémon Essentials' cries (Audio/SE/Cries/NAME.ogg) into the Pokémon module:
addons/tessera_pokebw2/art/pokemon/cries/<species id>.ogg. Form cries (NAME_1.ogg...) are left out:
forms use their base species' cry. Files already there are kept.

    python3 tools/pokebw2/import_cries_ex.py "<Essentials>/Audio/SE/Cries"
"""
import os
import re
import shutil
import sys

SPECIAL_IDS = {"NIDORANfE": "nidoranf", "NIDORANmA": "nidoranm"}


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
        target = os.path.join(out, species_id(match.group(1)) + ".ogg")
        if os.path.exists(target):
            kept += 1
            continue
        shutil.copyfile(os.path.join(source, file), target)
        made += 1
    print("made %d cries, kept %d" % (made, kept))


if __name__ == "__main__":
    main()
