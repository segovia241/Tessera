"""Writes which species can learn each field move in B2W2, from pokebw2's species data.

python3 tools/pokebw2/import_field_move_learners.py [pokebw2]

Tessera's learnsets follow the newest generation, where Cut, Rock Smash, Strength, Flash and Dive
are gone from most species. B2W2's own compatibility (res/pokemon/<species>/data.json: the HMs and
TMs in "by_tm", plus the move in "by_level", "by_tutor" or "egg_moves") is kept here so a field move
stays learnable as it was in B2W2. Writes addons/tessera_pokebw2/field/data/field_move_learners.json:
{move id: [species id, ...]}, species ids as Showdown writes them (the folder name in lowercase
letters and digits: nidoran_f is nidoranf).
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "addons/tessera_pokebw2/field/data/field_move_learners.json"
# move id: (machine in B2W2, move constant)
MOVES = {
    "cut": ("HM01", "MOVE_CUT"),
    "fly": ("HM02", "MOVE_FLY"),
    "surf": ("HM03", "MOVE_SURF"),
    "strength": ("HM04", "MOVE_STRENGTH"),
    "waterfall": ("HM05", "MOVE_WATERFALL"),
    "dive": ("HM06", "MOVE_DIVE"),
    "flash": ("TM70", "MOVE_FLASH"),
    "rocksmash": ("TM94", "MOVE_ROCK_SMASH"),
}


def species_id(name: str) -> str:
    return re.sub(r"[^a-z0-9]", "", name.lower().replace("♀", "f").replace("♂", "m"))


def main() -> None:
    pokebw2 = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT.parent / "pokebw2"
    learners = {move: [] for move in MOVES}
    for data_file in sorted((pokebw2 / "res/pokemon").glob("*/data.json")):
        data = json.loads(data_file.read_text())
        learnset = data.get("learnset")
        if not isinstance(learnset, dict) or not data.get("name"):
            continue
        species = species_id(data_file.parent.name)
        moves = {entry[1] for entry in learnset.get("by_level", [])}
        moves.update(learnset.get("by_tutor", []))
        moves.update(learnset.get("egg_moves", []))
        machines = set(learnset.get("by_tm", []))
        for move, (machine, constant) in MOVES.items():
            if machine in machines or constant in moves:
                if species not in learners[move]:
                    learners[move].append(species)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(learners, indent=1, sort_keys=True) + "\n")
    print("wrote", OUT, {move: len(names) for move, names in learners.items()})


if __name__ == "__main__":
    main()
