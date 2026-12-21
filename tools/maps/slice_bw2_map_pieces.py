#!/usr/bin/env python3
"""Cut a Black 2 / White 2 model map of NoomEngine into GridMap pieces, one cell at a time.

    python3 tools/maps/slice_bw2_map_pieces.py <NoomEngine>/_templates/project_base <layout.json> <out.json>

<layout.json> is the zone's layout from extract_bw2_tile_layout.py. Every triangle of the zone's map
models is cut along the cell grid. What a cell holds becomes two pieces: its ground (what lies on the
game's terrain there) and what stands on it (fences, lamps, tree parts, cliff faces). Pieces that are
equal, wherever they are, are one piece. tools/demo/make_bw2_piece_map.gd makes the library and the map.
docs/user/MAPS_3D.md describes the result. Needs numpy.
"""
import hashlib
import json
import struct
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from extract_bw2_tile_layout import CELL, read_glb

GL_CLAMP = 33071
GL_MIRROR = 33648
NOT_GROUND = ("ki0", "kisetu")
SHADOWS = "kage"
GROUND_REACH = 2.5
RAMP_REACH = 9.0
MIN_AREA = 1e-4
FLOOR = 0.95
TAGS = {"pond": "water", "tall_grass": "tall_grass"}


def textures(path):
    data = path.read_bytes()
    doc = json.loads(data[20:20 + struct.unpack("<I", data[12:16])[0]])
    out = {}
    for material in doc["materials"]:
        index = material.get("pbrMetallicRoughness", {}).get("baseColorTexture", {}).get("index")
        digest = ""
        if index is not None:
            image = (path.parent / doc["images"][doc["textures"][index]["source"]]["uri"]).resolve()
            digest = hashlib.md5(image.read_bytes()).hexdigest()[:12] if image.exists() else ""
        out[material.get("name", "")] = digest
    return out


def clip(polygon, axis, limit, keep_above):
    out = []
    for i in range(len(polygon)):
        a, b = polygon[i], polygon[(i + 1) % len(polygon)]
        inside_a = a[axis] >= limit if keep_above else a[axis] <= limit
        inside_b = b[axis] >= limit if keep_above else b[axis] <= limit
        if inside_a:
            out.append(a)
        if inside_a != inside_b:
            t = (limit - a[axis]) / (b[axis] - a[axis])
            out.append(a + t * (b - a))
    return out


def cut(triangle, column, row):
    polygon = [triangle[0], triangle[1], triangle[2]]
    for axis, limit, above in ((0, column * CELL, True), (0, (column + 1) * CELL, False), (2, row * CELL, True), (2, (row + 1) * CELL, False)):
        polygon = clip(polygon, axis, limit, above)
        if len(polygon) < 3:
            return []
    out = []
    for i in range(1, len(polygon) - 1):
        piece = np.array([polygon[0], polygon[i], polygon[i + 1]])
        if np.linalg.norm(np.cross(piece[1, :3] - piece[0, :3], piece[2, :3] - piece[0, :3])) > MIN_AREA:
            out.append(piece)
    return out


def plane_basis(normal):
    axis = np.array([1.0, 0.0, 0.0]) if abs(normal[1]) > 0.9 else np.array([0.0, 1.0, 0.0])
    first = np.cross(normal, axis)
    first /= np.linalg.norm(first)
    return first, np.cross(normal, first)


def hull(points):
    order = sorted(range(len(points)), key=lambda i: (round(points[i][0], 6), round(points[i][1], 6)))
    def half(indices):
        out = []
        for i in indices:
            while len(out) >= 2:
                a, b = points[out[-2]], points[out[-1]]
                if (b[0] - a[0]) * (points[i][1] - a[1]) - (b[1] - a[1]) * (points[i][0] - a[0]) > 1e-9:
                    break
                out.pop()
            out.append(i)
        return out
    lower = half(order)
    upper = half(order[::-1])
    return lower[:-1] + upper[:-1]


def merge(triangles):
    groups = {}
    for triangle in triangles:
        normal = np.cross(triangle[1, :3] - triangle[0, :3], triangle[2, :3] - triangle[0, :3])
        area = np.linalg.norm(normal)
        normal = normal / area
        first, second = plane_basis(np.round(normal, 3) / np.linalg.norm(np.round(normal, 3)))
        flat = np.array([[v[:3] @ first, v[:3] @ second] for v in triangle])
        edges = np.array([flat[1] - flat[0], flat[2] - flat[0]])
        if abs(np.linalg.det(edges)) < 1e-12:
            continue
        slope = np.linalg.solve(edges, np.array([triangle[1, 3:5] - triangle[0, 3:5], triangle[2, 3:5] - triangle[0, 3:5]]))
        origin = triangle[0, 3:5] - flat[0] @ slope
        key = (tuple(np.round(normal, 2)), round(float(triangle[0, :3] @ normal), 2), tuple(np.round(slope.ravel(), 3)), tuple(np.round(origin, 2)))
        groups.setdefault(key, []).append((triangle, flat, area / 2.0))
    out = []
    for key, members in groups.items():
        points = np.concatenate([m[1] for m in members])
        vertices = np.concatenate([m[0] for m in members])
        ring = hull(points.tolist())
        total = sum(m[2] for m in members)
        covered = 0.5 * abs(sum(points[ring[i]][0] * points[ring[(i + 1) % len(ring)]][1]
            - points[ring[(i + 1) % len(ring)]][0] * points[ring[i]][1] for i in range(len(ring))))
        if len(members) < 2 or len(ring) < 3 or abs(covered - total) > 1e-3 * max(total, 1.0):
            out += [m[0] for m in members]
            continue
        start = min(range(len(ring)), key=lambda i: tuple(np.round(vertices[ring[i]], 3)))
        ring = ring[start:] + ring[:start]
        turn = np.cross(vertices[ring[1], :3] - vertices[ring[0], :3], vertices[ring[2], :3] - vertices[ring[0], :3]) @ np.array(key[0])
        if turn < 0:
            ring = [ring[0]] + ring[:0:-1]
        for i in range(1, len(ring) - 1):
            out.append(np.array([vertices[ring[0]], vertices[ring[i]], vertices[ring[i + 1]]]))
    return out


def shift_uv(triangles, wraps):
    uv = np.concatenate([t[:, 3:5] for t in triangles])
    for axis in (0, 1):
        low = np.floor(uv[:, axis].min() + 1e-6)
        if wraps[axis] == GL_CLAMP:
            low = 0.0
        elif wraps[axis] == GL_MIRROR:
            low = 2.0 * np.floor(low / 2.0)
        for t in triangles:
            t[:, 3 + axis] -= low


def main():
    if len(sys.argv) < 4:
        sys.exit(__doc__)
    source = Path(sys.argv[1]).resolve()
    layout = json.loads(Path(sys.argv[2]).read_text(encoding="utf-8"))
    info = json.loads((source / "data/mapas3d" / (layout["zone"] + ".json")).read_text(encoding="utf-8"))
    cells = {(c[0], c[1]): {"key": c[2], "level": c[3], "blocked": c[4], "height": c[5]} for c in layout["cells"]}
    ramps = {(r[0], r[1]) for r in layout["ramps"]}
    found = {}
    for chunk in info["trozos"]:
        path = source / chunk["modelo"].replace("res://", "")
        model = chunk["modelo"].split("/bw2_campo/", 1)[1]
        digests = textures(path)
        wraps = info.get("repeticion", {}).get(chunk["modelo"], {})
        center = np.array(chunk["centro"])
        for name, triangles, uvs in read_glb(path):
            if uvs is None:
                uvs = np.zeros((len(triangles), 3, 2))
            for triangle, uv in zip(triangles, uvs):
                whole = np.hstack([triangle + center, uv])
                low = np.floor(whole[:, [0, 2]].min(axis=0) / CELL).astype(int)
                high = np.ceil(whole[:, [0, 2]].max(axis=0) / CELL).astype(int)
                for column in range(low[0], max(high[0], low[0] + 1)):
                    for row in range(low[1], max(high[1], low[1] + 1)):
                        for piece in cut(whole, column, row):
                            surface = (digests.get(name, ""), name, model, tuple(wraps.get(name, [10497, 10497])))
                            found.setdefault((column, row), {}).setdefault(surface, []).append(piece)
    pieces = []
    index_of = {}
    placed = []
    uses = []
    marked = 0
    for (column, row), surfaces in sorted(found.items()):
        cell = cells.get((column, row))
        ramp = (column, row) in ramps
        if cell is None:
            flat = [t[:, 1].mean() for (digest, name, _m, _w), ts in surfaces.items() for t in ts
                if not name.startswith(NOT_GROUND) and SHADOWS not in name and abs(np.ptp(t[:, 1])) < 0.5]
            height = (min(flat) / CELL) if flat else 1.0
            cell = {"key": "", "level": max(int(round(height)) - 1, 0), "blocked": 1, "height": height}
        base = cell["height"] * CELL
        ground_y = cell["level"] + (1 if ramp else 0)
        layers = {"ground": {}, "above": {}}
        for surface, triangles in surfaces.items():
            name = surface[1]
            for triangle in triangles:
                normal = np.cross(triangle[1, :3] - triangle[0, :3], triangle[2, :3] - triangle[0, :3])
                up = normal[1] / (np.linalg.norm(normal) + 1e-9)
                near = np.abs(triangle[:, 1] - base).max() <= (RAMP_REACH if ramp else GROUND_REACH)
                ground = up > 0.5 and near and not name.startswith(NOT_GROUND) and SHADOWS not in name
                layers["ground" if ground else "above"].setdefault(surface, []).append(triangle.copy())
        walkable = (column, row) in cells and not cell["blocked"] and cell["key"] != "pond" and not ramp
        if walkable:
            top = max((t[:, 1].max() for ts in layers["ground"].values() for t in ts), default=None)
            if top is None or top < (ground_y + FLOOR) * CELL:
                for surface, triangles in layers["ground"].items():
                    layers["above"].setdefault(surface, []).extend(triangles)
                layers["ground"] = {}
                placed.append([column, ground_y, row, -1])
                marked += 1
        for layer, at in (("ground", ground_y), ("above", ground_y + 1)):
            if not layers[layer]:
                continue
            parts = []
            for surface in sorted(layers[layer]):
                triangles = merge(layers[layer][surface])
                if not triangles:
                    continue
                for t in triangles:
                    t[:, 0] = t[:, 0] / CELL - (column + 0.5)
                    t[:, 1] = t[:, 1] / CELL - at
                    t[:, 2] = t[:, 2] / CELL - (row + 0.5)
                shift_uv(triangles, surface[3])
                rows = sorted(tuple(np.round(t, 3).ravel().tolist()) for t in triangles)
                parts.append((surface[0], surface[1], surface[3], tuple(rows), surface[2]))
            tags = []
            if layer == "ground":
                if ramp:
                    tags.append("ramp")
                if cell["key"] in TAGS:
                    tags.append(TAGS[cell["key"]])
            key = hashlib.md5(repr((layer, tags, [(p[0], p[2], p[3]) for p in parts])).encode()).hexdigest()
            if key not in index_of:
                index_of[key] = len(pieces)
                uses.append(0)
                pieces.append({"layer": layer, "tags": tags, "surfaces": [{"model": p[4], "material": p[1],
                    "vertices": [v for row in p[3] for i in range(3) for v in row[i * 5:i * 5 + 3]],
                    "uvs": [v for row in p[3] for i in range(3) for v in row[i * 5 + 3:i * 5 + 5]]} for p in parts]})
            uses[index_of[key]] += 1
            placed.append([column, at, row, index_of[key]])
    out = {"zone": layout["zone"], "sky": layout["sky"], "arrival": layout["arrival"], "props": layout["props"],
        "pieces": pieces, "placed": placed, "cells": [[c[0], c[1], c[4]] for c in layout["cells"]]}
    Path(sys.argv[3]).write_text(json.dumps(out, separators=(",", ":")), encoding="utf-8")
    for layer in ("ground", "above"):
        ids = [i for i, p in enumerate(pieces) if p["layer"] == layer]
        counts = sorted((uses[i] for i in ids), reverse=True)
        print("%s: %d cells, %d different pieces, %d used once, the 10 most used cover %d cells" % (
            layer, sum(counts), len(ids), sum(1 for c in counts if c == 1), sum(counts[:10])))
    print("walkable cells whose drawn ground is not at the game's height, given an unseen floor: %d" % marked)
    print("cells with geometry: %d (%d outside the game's cells), triangles: %d" % (
        len(found), sum(1 for c in found if c not in cells), sum(len(s["vertices"]) // 9 for p in pieces for s in p["surfaces"])))


if __name__ == "__main__":
    main()
