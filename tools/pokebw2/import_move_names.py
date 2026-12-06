"""Writes the translated names of every move of the battle Dex from PokéAPI's data.

python3 tools/pokebw2/import_move_names.py [pokeapi csv folder]

Reads PokéAPI's `moves.csv` and `move_names.csv` (data/v2/csv of github.com/PokeAPI/pokeapi; given
folder, or downloaded into ~/.cache/tessera_tests/pokeapi_csv) and writes
addons/tessera_pokebw2/i18n/moves.csv: one key `MOVE_<ID>` per move of the battle Dex
(addons/tessera_pokebw2/battle/showdown/dex_data/moves, <ID> its Showdown id in capitals: MOVE_ROCKSMASH),
`en` the Dex's own name (what every screen showed so far), `es` PokéAPI's Spanish name. A move PokéAPI
does not have (Showdown's own, CAP moves, G-Max moves) keeps the English name in both. PokéAPI's identifier becomes
the Showdown id by dropping its hyphens (and the `--physical` / `--special` of Z-Moves), plus
`ALIASES`; Hidden Power of a type takes Hidden Power's name, as the games show it. `TPokemonText.move_name` reads the keys.
"""
import csv
import re
import sys
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DEX_MOVES = ROOT / "addons/tessera_pokebw2/battle/showdown/dex_data/moves"
OUT = ROOT / "addons/tessera_pokebw2/i18n/moves.csv"
CACHE = Path.home() / ".cache/tessera_tests/pokeapi_csv"
SOURCE = "https://raw.githubusercontent.com/PokeAPI/pokeapi/master/data/v2/csv/"
# PokéAPI language ids of the columns.
LANGUAGES = {"en": 9, "es": 7}
# PokéAPI identifier (hyphens dropped) -> Showdown id, where they differ (TPokeApi.MOVE_ALIASES).
ALIASES = {"vicegrip": "visegrip"}


def fetch(folder: Path, name: str) -> Path:
    path = folder / name
    if not path.exists():
        folder.mkdir(parents=True, exist_ok=True)
        request = urllib.request.Request(SOURCE + name, headers={"User-Agent": "tessera-tools"})
        with urllib.request.urlopen(request, timeout=60) as answer:
            path.write_bytes(answer.read())
    return path


def dex_moves() -> dict:
    moves = {}
    for path in sorted(DEX_MOVES.glob("*.tres")):
        text = path.read_text(encoding="utf-8")
        move_id = re.search(r'^id = &"([^"]+)"', text, re.M)
        name = re.search(r'^name = "((?:[^"\\]|\\.)*)"', text, re.M)
        if move_id and name:
            moves[move_id.group(1)] = name.group(1).replace('\\"', '"')
    return moves


def main() -> None:
    args = [a for a in sys.argv[1:] if a != "-v"]
    folder = Path(args[0]) if args else CACHE
    identifiers = {}
    with fetch(folder, "moves.csv").open(encoding="utf-8") as f:
        for row in csv.DictReader(f):
            identifier = re.sub(r"--(physical|special)$", "", row["identifier"])
            showdown = identifier.replace("-", "")
            identifiers[row["id"]] = ALIASES.get(showdown, showdown)
    names = {}
    with fetch(folder, "move_names.csv").open(encoding="utf-8") as f:
        for row in csv.DictReader(f):
            move_id = identifiers.get(row["move_id"])
            for column, language in LANGUAGES.items():
                if move_id and int(row["local_language_id"]) == language:
                    names.setdefault(move_id, {})[column] = row["name"].replace("\n", " ")
    moves = dex_moves()
    missing = []
    with OUT.open("w", encoding="utf-8", newline="") as f:
        writer = csv.writer(f, lineterminator="\n")
        writer.writerow(["keys", "en", "es"])
        for move_id, english in sorted(moves.items()):
            spanish = names.get(move_id, {}).get("es", "")
            if not spanish and move_id.startswith("hiddenpower"):
                spanish = names.get("hiddenpower", {}).get("es", "")
            if not spanish:
                missing.append(move_id)
                spanish = english
            writer.writerow(["MOVE_" + move_id.upper(), english, spanish])
    print("wrote", OUT, len(moves), "moves,", len(missing), "without a Spanish name:", " ".join(missing[:40]),
          "..." if len(missing) > 40 else "")
    if "-v" in sys.argv:
        print(" ".join(missing))


if __name__ == "__main__":
    main()
