#!/usr/bin/env python3
"""Read a Black 2 / White 2 model map of NoomEngine as a tile layout, cell by cell.

    python3 tools/maps/extract_bw2_tile_layout.py <NoomEngine>/_templates/project_base <zone> <out.json>

For every cell of the zone it takes the ground under the cell's center from the map models (which
texture is drawn there), the level and the stairs from the game's terrain heights, the water and the
tall grass from the game's tile types, the trees from the forest layers of the models and the props
from the zone's list. tools/demo/make_bw2_tile_map.gd paints a GridMap map from the result.
docs/user/MAPS_3D.md describes what is kept and what is lost. Needs numpy.
"""
import json
import math
import struct
import sys
from pathlib import Path

import numpy as np

CELL = 16.0
CHUNK = 512.0
CHUNK_CELLS = 32
TREE = 32.0
NO_TYPE = 0xFFFFFFFF
CLASS_NONE = 0xFF
FLAG_COLLISION = 0x1
FLAG_WATER = 0x2
CLASS_TALL_GRASS = (0x4, 0x6)
TREE_LAYER = "ki03bx"
SKIPPED = ("ki0", "kisetu")
SHADOWS = "kage"
CLIFFS = ("gake", "dansa", "yama")
GROUND = {
    "grass01ax": "grass", "ue_grass00": "grass", "ue_grass01": "grass", "t02_ki_sita": "grass",
    "C12_tile": "tiles", "C12_tile02": "tile_gray", "C12_tile02_b": "tile_gray", "C12_tile03": "tile_light",
    "C12_tile04": "tile_light", "C12_tile05": "tile_plaza", "C12_tile06": "tile_smooth", "C12_tile06_b": "tile_smooth",
    "C12_tile07": "tile_dark", "C12_tile07_b": "tile_dark", "c12_step": "tile_gray", "kaidan01a": "tile_gray",
    "michi01a": "path", "michi01b": "path", "michi_hage": "path", "michi_hage02": "path", "michi_hibi": "path",
    "michi_isi": "path", "michi02b": "stone_path", "ike01": "pond", "michi03b": "trail", "hana01_1": "flowers",
    "C12_kadan01": "flowers", "yamagrs01": "mountain", "out65_zimen1": "dirt", "C12_saien01": "dirt",
    "C12_saien02": "dirt", "C12_saien03": "dirt", "C12_saien04": "dirt", "C12_saien05": "dirt",
}
RAMPS = {"tiles": "tile_stairs", "tile_gray": "tile_stairs", "tile_light": "tile_stairs", "tile_plaza": "tile_stairs",
    "tile_smooth": "tile_stairs", "tile_dark": "tile_stairs", "path": "path_slope", "grass": "grass_slope"}
STAIRS = {"c12_step": "tile_stairs", "kaidan01a": "stairs"}
PASSABLE_PROPS = ("c12_sky", "c12_cloud01", "out_dust01")
DIRS = {"up": (0, -1), "down": (0, 1), "left": (-1, 0), "right": (1, 0)}
COMPONENTS = {5120: ("b", 1), 5121: ("B", 1), 5122: ("h", 2), 5123: ("H", 2), 5125: ("I", 4), 5126: ("f", 4)}
WIDTHS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def read_glb(path):
    data = path.read_bytes()
    length = struct.unpack("<I", data[12:16])[0]
    doc = json.loads(data[20:20 + length])
    blob = data[20 + length + 8:]

    def accessor(index):
        acc = doc["accessors"][index]
        view = doc["bufferViews"][acc["bufferView"]]
        code, size = COMPONENTS[acc["componentType"]]
        width = WIDTHS[acc["type"]]
        start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
        stride = view.get("byteStride", 0) or size * width
        raw = np.frombuffer(blob, dtype=np.uint8, count=stride * (acc["count"] - 1) + size * width, offset=start)
        rows = np.arange(acc["count"])[:, None] * stride + np.arange(size * width)[None, :]
        out = raw[rows].copy().view(np.dtype("<" + code)).reshape(acc["count"], width).astype(np.float64)
        if acc.get("normalized"):
            out /= {5121: 255.0, 5123: 65535.0}.get(acc["componentType"], 1.0)
        return out

    surfaces = []
    for mesh in doc["meshes"]:
        for part in mesh["primitives"]:
            name = doc["materials"][part["material"]].get("name", "")
            position = accessor(part["attributes"]["POSITION"])
            index = accessor(part["indices"]).astype(int).reshape(-1, 3)
            uv = accessor(part["attributes"]["TEXCOORD_0"])[index] if "TEXCOORD_0" in part["attributes"] else None
            surfaces.append((name, position[index], uv))
    return surfaces


def barycentric(triangle, x, z):
    x0, z0, x1, z1, x2, z2 = triangle[0, 0], triangle[0, 2], triangle[1, 0], triangle[1, 2], triangle[2, 0], triangle[2, 2]
    den = (z1 - z2) * (x0 - x2) + (x2 - x1) * (z0 - z2)
    if abs(den) < 1e-9:
        return None
    u = ((z1 - z2) * (x - x2) + (x2 - x1) * (z - z2)) / den
    v = ((z2 - z0) * (x - x2) + (x0 - x2) * (z - z2)) / den
    w = 1.0 - u - v
    return (u, v, w) if min(u, v, w) >= -1e-6 else None


def chunk_cells(info, chunk, surfaces):
    flat = []
    for name, triangles, _uv in surfaces:
        if name.startswith(SKIPPED) or SHADOWS in name:
            continue
        normal = np.cross(triangles[:, 1] - triangles[:, 0], triangles[:, 2] - triangles[:, 0])
        up = normal[:, 1] / (np.linalg.norm(normal, axis=1) + 1e-9)
        flat += [(name, triangle) for triangle, y in zip(triangles, up) if y > 0.5]
    terrain = chunk["terreno"]
    out = {}
    for row in range(CHUNK_CELLS):
        for column in range(CHUNK_CELLS):
            index = column + CHUNK_CELLS * row
            x = (column + 0.5) * CELL - CHUNK / 2.0
            z = (row + 0.5) * CELL - CHUNK / 2.0
            second = terrain["plano1"][index]
            plane = terrain["plano0"][index] if second < 0 else second
            height = chunk["centro"][1]
            if plane >= 0:
                a, b, c, d = info["planos"][plane]
                height += -(d + a * x + c * z) / b
            seen = None
            top = None
            for name, triangle in flat:
                weights = barycentric(triangle, x, z)
                if weights is None:
                    continue
                y = weights[0] * triangle[0, 1] + weights[1] * triangle[1, 1] + weights[2] * triangle[2, 1]
                if abs(y - height) < 10.0 and (seen is None or y > seen[1]):
                    seen = (name, y)
                if (name in GROUND or name.startswith(CLIFFS)) and (top is None or y > top[1]):
                    top = (name, y)
            kind = terrain["tipo"][index]
            cell = (chunk["matriz"][0] * CHUNK_CELLS + column, chunk["matriz"][1] * CHUNK_CELLS + row)
            entry = {"height": height / CELL, "kind": kind, "material": seen[0] if seen else "", "drawn": False}
            if top is not None and blocked(entry) and not (kind != NO_TYPE and (kind >> 16) & FLAG_WATER):
                entry = {"height": top[1] / CELL, "kind": kind, "material": top[0], "drawn": True}
            out[cell] = entry
    return out


def chunk_trees(chunk, surfaces):
    trees = set()
    for name, triangles, uvs in surfaces:
        if name != TREE_LAYER or uvs is None:
            continue
        for triangle, uv in zip(triangles, uvs):
            edges = np.array([[uv[1, 0] - uv[0, 0], uv[2, 0] - uv[0, 0]], [uv[1, 1] - uv[0, 1], uv[2, 1] - uv[0, 1]]])
            if abs(np.linalg.det(edges)) < 1e-9:
                continue
            inverse = np.linalg.inv(edges)
            for i in range(math.floor(uv[:, 0].min()) - 1, math.ceil(uv[:, 0].max()) + 1):
                for j in range(math.floor(uv[:, 1].min()) - 1, math.ceil(uv[:, 1].max()) + 1):
                    s, t = inverse @ np.array([i + 0.5 - uv[0, 0], j + 0.5 - uv[0, 1]])
                    if s < -1e-6 or t < -1e-6 or s + t > 1.0 + 1e-6:
                        continue
                    point = triangle[0] + s * (triangle[1] - triangle[0]) + t * (triangle[2] - triangle[0])
                    trees.add((round((point[0] + chunk["centro"][0]) / CELL, 2), round((point[2] + chunk["centro"][2]) / CELL, 2)))
    return trees


def blocked(cell):
    kind = cell["kind"]
    return kind == NO_TYPE or (kind & 0xFFFF) == CLASS_NONE or ((kind >> 16) & FLAG_COLLISION) != 0


def ground_key(cell):
    kind = cell["kind"]
    if kind != NO_TYPE and (kind >> 16) & FLAG_WATER:
        return "pond"
    if kind != NO_TYPE and (kind & 0xFFFF) in CLASS_TALL_GRASS:
        return "tall_grass"
    return GROUND.get(cell["material"], "grass")


def main():
    if len(sys.argv) < 4:
        sys.exit(__doc__)
    source = Path(sys.argv[1]).resolve()
    zone = sys.argv[2]
    info = json.loads((source / "data/mapas3d" / (zone + ".json")).read_text(encoding="utf-8"))
    cells = {}
    trees = set()
    for chunk in info["trozos"]:
        surfaces = read_glb(source / chunk["modelo"].replace("res://", ""))
        cells.update(chunk_cells(info, chunk, surfaces))
        trees |= chunk_trees(chunk, surfaces)
    layout = {"zone": zone, "arrival": info["llegada"], "sky": info["fondo"], "cells": [], "ramps": [], "trees": [], "props": []}
    unknown = {}
    halves = 0
    for cell, data in sorted(cells.items()):
        steps = round(data["height"] * 2.0)
        level = max(steps // 2 - 1, 0)
        key = ground_key(data)
        if data["material"] and data["material"] not in GROUND and key == "grass":
            unknown[data["material"]] = unknown.get(data["material"], 0) + 1
        if steps % 2 == 1 and data["height"] >= 1.0:
            halves += 1
            for name, (dx, dz) in DIRS.items():
                ahead = cells.get((cell[0] + dx, cell[1] + dz))
                behind = cells.get((cell[0] - dx, cell[1] - dz))
                if ahead and behind and ahead["height"] > data["height"] + 0.2 and behind["height"] < data["height"] - 0.2 \
                        and not blocked(data):
                    ramp = STAIRS.get(data["material"], RAMPS.get(key, "stairs"))
                    layout["ramps"].append([cell[0], cell[1], ramp, name])
                    break
        layout["cells"].append([cell[0], cell[1], key, level, 1 if blocked(data) else 0, round(data["height"], 4)])
    off_grid = 0
    for x, z in sorted(trees):
        if abs(x - round(x)) > 0.01 or abs(z - round(z)) > 0.01:
            off_grid += 1
        layout["trees"].append([round(x) - 1, round(z) - 1])
    for prop in info["props"]:
        x, z = prop["posicion"][0] / CELL, prop["posicion"][2] / CELL
        cell = [math.floor(x), math.floor(z)]
        turn = round(math.degrees(2.0 * math.atan2(prop["rotacion"][1], prop["rotacion"][3])) / 90.0) % 4
        layout["props"].append({"name": prop["nombre"], "model": prop["modelo"].split("/props/", 1)[1], "cell": cell,
            "offset": [round((x - cell[0] - 0.5) * CELL, 3), round((z - cell[1] - 0.5) * CELL, 3)],
            "height": prop["posicion"][1] / CELL, "turn": turn, "passable": prop["nombre"] in PASSABLE_PROPS})
    Path(sys.argv[3]).write_text(json.dumps(layout), encoding="utf-8")
    kinds = {}
    for entry in layout["cells"]:
        kinds[entry[2]] = kinds.get(entry[2], 0) + 1
    print("%s: %d cells %s" % (zone, len(layout["cells"]), dict(sorted(kinds.items(), key=lambda kv: -kv[1]))))
    print("levels: %s" % sorted({entry[3] for entry in layout["cells"]}))
    print("blocked cells whose level comes from the models, not from the game's terrain: %d" % sum(1 for c in cells.values() if c["drawn"]))
    print("ramp textures: %s" % {m: sum(1 for r in layout["ramps"] if cells[(r[0], r[1])]["material"] == m) for m in {cells[(r[0], r[1])]["material"] for r in layout["ramps"]}})
    print("half-height cells: %d, of which ramps: %d" % (halves, len(layout["ramps"])))
    print("trees: %d (%d not on the cell grid), props: %d" % (len(layout["trees"]), off_grid, len(layout["props"])))
    print("textures with no tile, drawn as grass: %s" % dict(sorted(unknown.items(), key=lambda kv: -kv[1])))


if __name__ == "__main__":
    main()
