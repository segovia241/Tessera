"""Builds the type set: cuts the type symbols out of the user's Pokémon Essentials base (LA BASE DE SKY)
and writes the resource that pairs every type with its sprite, icon and colour.

python3 tools/pokebw2/import_type_icons.py [path to LA BASE DE SKY]

Writes addons/tessera_pokebw2/art/sky/ui/type_icons/<type>.png: Graphics/UI/Battle/types_ico.png is a
column of 32x13 slanted symbols in PBS/types.txt's IconPosition order (QMARKS, "???", at 9), copied at
1:1. Then writes addons/tessera_pokebw2/types/type_set.tres (TTypeSet): one TTypeInfo per type with
its sprite (Black 2 / White 2's 32x12 badge, art/bw2/ui/summary/types/<type>.png; Fairy has none in
Gen 5), its icon (the symbol above) and its colour (TYPE_COLORS, the battle's type colours).
"""
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
MODULE = ROOT / "addons/tessera_pokebw2"
ICON_DIR = MODULE / "art/sky/ui/type_icons"
BADGE_DIR = MODULE / "art/bw2/ui/summary/types"
OUT = MODULE / "types/type_set.tres"
ICON_SHEET = "Graphics/UI/Battle/types_ico.png"
ICON_SIZE = (32, 13)
ICON_ORDER = ["Normal", "Fighting", "Flying", "Poison", "Ground", "Rock", "Bug", "Ghost", "Steel", "",
    "Fire", "Water", "Grass", "Electric", "Psychic", "Ice", "Dragon", "Dark", "Fairy"]
TYPE_COLORS = {
    "Bug": (0.57, 0.66, 0.16), "Dark": (0.36, 0.33, 0.38), "Dragon": (0.31, 0.4, 0.82),
    "Electric": (0.91, 0.75, 0.15), "Fairy": (0.86, 0.5, 0.78), "Fighting": (0.8, 0.33, 0.25),
    "Fire": (0.92, 0.47, 0.2), "Flying": (0.5, 0.61, 0.88), "Ghost": (0.43, 0.38, 0.65),
    "Grass": (0.38, 0.69, 0.33), "Ground": (0.78, 0.6, 0.33), "Ice": (0.36, 0.76, 0.82),
    "Normal": (0.6, 0.6, 0.55), "Poison": (0.62, 0.36, 0.7), "Psychic": (0.9, 0.38, 0.5),
    "Rock": (0.7, 0.64, 0.42), "Steel": (0.45, 0.6, 0.68), "Water": (0.3, 0.55, 0.88),
}


def res_path(path: Path) -> str:
    return "res://" + path.relative_to(ROOT).as_posix()


def main() -> None:
    sky = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT.parent / "LA BASE DE SKY"
    sheet = Image.open(sky / ICON_SHEET).convert("RGBA")
    ICON_DIR.mkdir(parents=True, exist_ok=True)
    for index, type_name in enumerate(ICON_ORDER):
        if type_name:
            top = index * ICON_SIZE[1]
            sheet.crop((0, top, ICON_SIZE[0], top + ICON_SIZE[1])).save(ICON_DIR / (type_name.lower() + ".png"))
    names = sorted(TYPE_COLORS)
    ext = ['[ext_resource type="Script" path="res://addons/tessera_pokebw2/types/t_type_set.gd" id="set"]',
        '[ext_resource type="Script" path="res://addons/tessera_pokebw2/types/t_type_info.gd" id="info"]']
    subs = []
    refs = []
    for name in names:
        key = name.lower()
        badge = BADGE_DIR / (key + ".png")
        if badge.is_file():
            ext.append('[ext_resource type="Texture2D" path="%s" id="sprite_%s"]' % (res_path(badge), key))
        ext.append('[ext_resource type="Texture2D" path="%s" id="icon_%s"]' % (res_path(ICON_DIR / (key + ".png")), key))
        r, g, b = TYPE_COLORS[name]
        lines = ['[sub_resource type="Resource" id="%s"]' % key, 'script = ExtResource("info")', 'id = "%s"' % name]
        if badge.is_file():
            lines.append('sprite = ExtResource("sprite_%s")' % key)
        lines.append('icon = ExtResource("icon_%s")' % key)
        lines.append("color = Color(%s, %s, %s, 1)" % (r, g, b))
        subs.append("\n".join(lines))
        refs.append('SubResource("%s")' % key)
    text = '[gd_resource type="Resource" script_class="TTypeSet" format=3]\n\n' + "\n".join(ext) + "\n\n"
    text += "\n\n".join(subs) + "\n\n[resource]\nscript = ExtResource(\"set\")\n"
    text += "types = Array[ExtResource(\"info\")]([%s])\n" % ", ".join(refs)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(text, encoding="utf-8")
    print("type set written to", OUT)


main()
