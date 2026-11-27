"""Writes the Poké Marts' stock from pokebw2's res/field/shops/shops.json.

python3 tools/pokebw2/import_marts.py [path to pokebw2]

addons/tessera_pokebw2/items/data/marts.json: "badge_marts" (the Poké Mart's lists by stage, as
`BADGE_SHOP_DAT_IDS` picks them from the badge count) and "marts" (the other shops' lists, by their
script id minus 6), each a list of Tessera item ids (ITEM_PARLYZ_HEAL -> parlyzheal).
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def item_id(name: str) -> str:
    return name.removeprefix("ITEM_").lower().replace("_", "")


def main() -> None:
    pokebw2 = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT.parent / "pokebw2"
    shops = json.loads((pokebw2 / "res/field/shops/shops.json").read_text())
    out = {"badge_marts": [[item_id(i) for i in lst] for lst in shops["badge_marts"]],
           "marts": [[item_id(i) for i in lst] for lst in shops["marts"]]}
    dest = ROOT / "addons/tessera_pokebw2/items/data/marts.json"
    dest.write_text(json.dumps(out, indent=1) + "\n")
    print("written", dest)


if __name__ == "__main__":
    main()
