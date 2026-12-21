#!/usr/bin/env python3
"""Bring NoomEngine's Black 2 / White 2 model maps into Tessera as TesseraMap3D scenes.

    python3 tools/maps/import_bw2_model_maps.py <NoomEngine>/_templates/project_base [zone ...]

Copies the map and prop models with their textures into templates/pokebw2/assets/bw2/campo and writes,
for each zone, a scene and its terrain in templates/pokebw2/maps. Run `godot --headless --path . --import`
afterwards. docs/user/MAPS_3D.md describes the result.
"""
import json
import shutil
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
ZONES = ["aspertia_city", "aspertia_gate", "route_19", "floccesy_town"]
SOURCE_ASSETS = "graphics/bw2_campo"
ASSETS = "templates/pokebw2/assets/bw2/campo"
ROOT = {"maps_dir": "templates/pokebw2/maps", "maps_res": "res://maps", "assets_res": "res://assets/bw2"}
RUNTIME = "res://addons/tessera_runtime"
CELL = 16.0
CHUNK = 512.0
CHUNK_CELLS = 32
NO_TYPE = 0xFFFFFFFF
CLASS_NONE = 0xFF
FLAG_COLLISION = 0x1
FLAG_WATER = 0x2
CLASS_TALL_GRASS = (0x4, 0x6)
BEHAVIOR_NORMAL = 0
BEHAVIOR_TALL_GRASS = 1
BEHAVIOR_WATER = 2
GL_REPEAT = 10497
OPPOSITE = {1: 2, 2: 1, 3: 4, 4: 3}
PLAYER_SHEET = "characters/nate.png"
PIXELS = 16


def number(value):
    text = "%.6g" % value
    return "0" if text == "-0" else text


def copy_assets(source):
    copied = 0
    for group in ("mapas", "props"):
        for path in sorted((source / SOURCE_ASSETS / group).rglob("*")):
            if not path.is_file() or path.suffix not in (".glb", ".png"):
                continue
            target = REPO / ASSETS / path.relative_to(source / SOURCE_ASSETS)
            if target.exists():
                continue
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(path, target)
            copied += 1
    return copied


def cell_terrain(chunk, planes, column, row):
    terrain = chunk["terreno"]
    index = column + terrain["ancho"] * row
    first = terrain["plano0"][index]
    second = terrain["plano1"][index]
    plane = first if second < 0 else second
    center = chunk["centro"]
    local_x = (column + 0.5) * CELL - CHUNK / 2.0
    local_z = (row + 0.5) * CELL - CHUNK / 2.0
    height = center[1]
    if plane >= 0:
        a, b, c, d = planes[plane]
        height += -(d + a * local_x + c * local_z) / b
    return height / CELL, terrain["tipo"][index]


def build_terrain(info):
    chunks = {tuple(chunk["matriz"]): chunk for chunk in info["trozos"]}
    columns = [key[0] for key in chunks]
    rows = [key[1] for key in chunks]
    origin = (min(columns) * CHUNK_CELLS, min(rows) * CHUNK_CELLS)
    size = ((max(columns) - min(columns) + 1) * CHUNK_CELLS, (max(rows) - min(rows) + 1) * CHUNK_CELLS)
    heights, blocked, behaviors = [], [], []
    for z in range(origin[1], origin[1] + size[1]):
        for x in range(origin[0], origin[0] + size[0]):
            chunk = chunks.get((x // CHUNK_CELLS, z // CHUNK_CELLS))
            if chunk is None:
                heights.append(0.0)
                blocked.append(1)
                behaviors.append(BEHAVIOR_NORMAL)
                continue
            height, kind = cell_terrain(chunk, info["planos"], x % CHUNK_CELLS, z % CHUNK_CELLS)
            tile_class = kind & 0xFFFF
            flags = (kind >> 16) & 0xFFFF
            solid = kind == NO_TYPE or tile_class == CLASS_NONE or (flags & FLAG_COLLISION) != 0
            behavior = BEHAVIOR_NORMAL
            if kind != NO_TYPE and flags & FLAG_WATER:
                behavior = BEHAVIOR_WATER
            elif kind != NO_TYPE and tile_class in CLASS_TALL_GRASS:
                behavior = BEHAVIOR_TALL_GRASS
            heights.append(height)
            blocked.append(1 if solid else 0)
            behaviors.append(behavior)
    return {"origin": origin, "size": size, "heights": heights, "blocked": blocked, "behaviors": behaviors}


def asset_path(root, source_path):
    return root["assets_res"] + "/campo/" + source_path.split(SOURCE_ASSETS + "/", 1)[1]


def write_terrain(root, zone, info, terrain):
    wraps = {}
    for model, materials in info.get("repeticion", {}).items():
        kept = {name: modes for name, modes in materials.items() if modes != [GL_REPEAT, GL_REPEAT]}
        if kept:
            wraps[asset_path(root, model)] = kept
    lines = ['[gd_resource type="Resource" script_class="TModelTerrain3D" format=3]', "",
        '[ext_resource type="Script" path="%s/maps3d/t_model_terrain_3d.gd" id="1"]' % RUNTIME, "",
        "[resource]", 'script = ExtResource("1")',
        "area = Rect2i(%d, %d, %d, %d)" % (terrain["origin"] + terrain["size"]),
        "heights = PackedFloat32Array(%s)" % ", ".join(number(h) for h in terrain["heights"]),
        "blocked = PackedInt32Array(%s)" % ", ".join(str(b) for b in terrain["blocked"]),
        "behaviors = PackedInt32Array(%s)" % ", ".join(str(b) for b in terrain["behaviors"]),
        "wraps = %s" % json.dumps(wraps, indent="\t", sort_keys=True), ""]
    (REPO / root["maps_dir"] / (zone + "_terrain.tres")).write_text("\n".join(lines), encoding="utf-8")


def basis(rotation):
    x, y, z, w = rotation
    return [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w),
        2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w),
        2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]


def transform(position, rotation=(0.0, 0.0, 0.0, 1.0), scale=1.0):
    values = [value * scale for value in basis(rotation)] + list(position)
    return "Transform3D(%s)" % ", ".join(number(v) for v in values)


def node_name(zone):
    return "".join(part.capitalize() for part in zone.split("_"))


def write_scene(root, zone, info, terrain, zones):
    models = []
    for entry in info["trozos"] + info["props"]:
        if entry["modelo"] not in models:
            models.append(entry["modelo"])
    out = ["[gd_scene format=3]", "",
        '[ext_resource type="Script" path="%s/nodes/tessera_map_3d.gd" id="map"]' % RUNTIME,
        '[ext_resource type="Resource" path="%s/%s_terrain.tres" id="terrain"]' % (root["maps_res"], zone),
        '[ext_resource type="Script" path="%s/nodes/tessera_player.gd" id="player"]' % RUNTIME,
        '[ext_resource type="Texture2D" path="%s/%s" id="sheet"]' % (root["assets_res"], PLAYER_SHEET),
        '[ext_resource type="Script" path="%s/nodes/tessera_warp.gd" id="warp"]' % RUNTIME,
        '[ext_resource type="Script" path="%s/nodes/tessera_network.gd" id="network"]' % RUNTIME]
    for index, model in enumerate(models):
        out.append('[ext_resource type="PackedScene" path="%s" id="m%d"]' % (asset_path(root, model), index))
    out += ["", '[sub_resource type="Environment" id="env"]', "background_mode = 1",
        "background_color = Color(%s, 1)" % ", ".join(number(c) for c in info["fondo"]), "",
        '[node name="%s" type="Node2D"]' % node_name(zone), 'script = ExtResource("map")',
        'terrain = ExtResource("terrain")', "",
        '[node name="Models" type="Node3D" parent="."]',
        "transform = %s" % transform([0.0, 0.0, 0.0], scale=1.0 / CELL), "",
        '[node name="Chunks" type="Node3D" parent="Models"]', ""]
    for chunk in info["trozos"]:
        out += ['[node name="%s" parent="Models/Chunks" instance=ExtResource("m%d")]' % (chunk["nombre"], models.index(chunk["modelo"])),
            "transform = %s" % transform(chunk["centro"]), ""]
    out += ['[node name="Props" type="Node3D" parent="Models"]', ""]
    for index, prop in enumerate(info["props"]):
        out += ['[node name="%s_%02d" parent="Models/Props" instance=ExtResource("m%d")]' % (prop["nombre"], index, models.index(prop["modelo"])),
            "transform = %s" % transform(prop["posicion"], prop["rotacion"]), ""]
    start = info["llegada"]
    out += ['[node name="Environment" type="WorldEnvironment" parent="."]', 'environment = SubResource("env")', "",
        '[node name="Player" type="Node2D" parent="."]',
        "position = Vector2(%d, %d)" % (start[0] * PIXELS + PIXELS // 2, start[1] * PIXELS + PIXELS),
        'script = ExtResource("player")', 'sheet = ExtResource("sheet")', "",
        '[node name="Network" type="Node" parent="."]', "process_physics_priority = -1", 'script = ExtResource("network")',
        "shared_maps = PackedStringArray(%s)" % ", ".join('"%s/%s.tscn"' % (root["maps_res"], other) for other in zones), "",
        '[node name="Warps" type="Node2D" parent="."]', ""]
    for index, warp in enumerate(info.get("warps", [])):
        cell = warp["casilla"]
        out += ['[node name="Warp%d" type="Node2D" parent="Warps"]' % index,
            "position = Vector2(%d, %d)" % (cell[0] * PIXELS + PIXELS // 2, cell[1] * PIXELS + PIXELS // 2),
            'script = ExtResource("warp")']
        if warp["zona"] in zones:
            out += ['target_map = "%s/%s.tscn"' % (root["maps_res"], warp["zona"]),
                'target_warp = &"Warp%d"' % warp["warp"]]
        out += ["size = Vector2i(%d, %d)" % (warp["ancho"], warp["alto"]),
            "arrival_facing = %d" % OPPOSITE.get(warp["direccion"], 0), ""]
    (REPO / root["maps_dir"] / (zone + ".tscn")).write_text("\n".join(out), encoding="utf-8")


def open_warps(info, terrain, zones):
    opened = 0
    for warp in info.get("warps", []):
        if warp["zona"] not in zones:
            continue
        for dz in range(warp["alto"]):
            for dx in range(warp["ancho"]):
                column = warp["casilla"][0] + dx - terrain["origin"][0]
                row = warp["casilla"][1] + dz - terrain["origin"][1]
                index = column + terrain["size"][0] * row
                if terrain["blocked"][index]:
                    terrain["blocked"][index] = 0
                    opened += 1
    return opened


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    source = Path(sys.argv[1]).resolve()
    zones = sys.argv[2:] or ZONES
    print("assets copied: %d" % copy_assets(source))
    for zone in zones:
        info = json.loads((source / "data/mapas3d" / (zone + ".json")).read_text(encoding="utf-8"))
        terrain = build_terrain(info)
        opened = open_warps(info, terrain, zones)
        write_terrain(ROOT, zone, info, terrain)
        write_scene(ROOT, zone, info, terrain, zones)
        free = terrain["blocked"].count(0)
        print("%s: %d x %d cells at %s, %d walkable, %d chunks, %d props, %d warps (%d warp cells opened)" % (
            zone, terrain["size"][0], terrain["size"][1], terrain["origin"], free, len(info["trozos"]),
            len(info["props"]), len(info.get("warps", [])), opened))


if __name__ == "__main__":
    main()
