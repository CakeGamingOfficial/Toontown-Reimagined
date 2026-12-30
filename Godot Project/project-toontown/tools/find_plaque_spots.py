"""Finds a clear piece of wall for the rescue plaques in every farm shop room.

    blender --background --python tools/find_plaque_spots.py

Run it again after the farm shop rooms are rebuilt. The ordinary shops do not need it: their rooms
come with a trophy_origin. Writes assets/interiors/plaque/spots.json, zone to
[x, y, z, turn in degrees, plaques in a row, size]. scenes/interiors/rescue_plaque.gd reads it.
"""
import glob
import json
import math
import os
import re
import struct

import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOMS = os.path.join(ROOT, "assets", "interiors", "farm_shops")
STEP = .5
LOW, HIGH = 2.6, 12.0
# How many hang side by side, how wide and tall that is, and how large. The best comes first.
SHAPES = ((4, 10.0, 3.7, 1.0), (2, 5.0, 7.4, 1.0), (4, 7.5, 2.8, .75), (2, 3.75, 5.6, .75), (4, 6.0, 2.3, .6), (2, 3.0, 4.6, .6))


def read(path):
    with open(path, "rb") as f:
        blob = f.read()
    size = struct.unpack("<I", blob[12:16])[0]
    tree, data = json.loads(blob[20:20 + size]), blob[28 + size:]
    kinds, wide = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}, {"SCALAR": 1, "VEC3": 3}

    def pull(i):
        a = tree["accessors"][i]
        v = tree["bufferViews"][a["bufferView"]]
        kind = np.dtype(kinds[a["componentType"]])
        n = wide[a["type"]]
        at = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        assert v.get("byteStride", kind.itemsize * n) == kind.itemsize * n
        return np.frombuffer(data, kind, a["count"] * n, at).reshape(-1, n)

    points, faces, base = [], [], 0
    for node in tree["nodes"]:
        assert not any(k in node for k in ("rotation", "scale", "matrix", "translation")), path
        if "mesh" not in node:
            continue
        for part in tree["meshes"][node["mesh"]]["primitives"]:
            p = pull(part["attributes"]["POSITION"])
            points.append(p)
            faces.append(pull(part["indices"]).reshape(-1, 3).astype(np.int64) + base)
            base += len(p)
    return BVHTree.FromPolygons(np.concatenate(points).tolist(), np.concatenate(faces).tolist())


def spot(tree, corners, sign):
    middle = np.array([0.0, -12.0])
    walls = []
    for a, b in zip(corners, corners[1:] + corners[:1]):
        a, b = np.array(a[:2], float), np.array(b[:2], float)
        long = float(np.linalg.norm(b - a))
        if long < 3 or (a[1] > 2.5 and b[1] > 2.5):       # the wall with the door
            continue
        along = (b - a) / long
        face = np.array([-along[1], along[0]])
        if face @ (middle - (a + b) / 2) < 0:
            face = -face
        cols, rows = int(long / STEP), int((HIGH - LOW) / STEP) + 1
        deep = np.full((rows, cols), np.nan)
        for r in range(rows):
            for c in range(cols):
                p = a + along * (c + .5) * STEP
                q = p + face * 6.0
                hit = tree.ray_cast(Vector((q[0], LOW + r * STEP, q[1])), Vector((-face[0], 0, -face[1])), 12.0)
                if hit[0] is not None:
                    deep[r, c] = 6.0 - hit[3]
        # The shop's own name is on a board in the middle of the back wall.
        if sign and abs(face[1]) > .7:
            for r in range(rows):
                for c in range(cols):
                    p = a + along * (c + .5) * STEP
                    if abs(p[0]) < sign["w"] / 2 + 1.2 and abs(LOW + r * STEP - sign["y"]) < sign["h"] / 2 + .9:
                        deep[r, c] = np.nan
        walls.append((a, along, face, deep, long))
    for row, wide, tall, size, rough in [q + (.3,) for q in SHAPES] + [q + (.8,) for q in SHAPES]:
        w, h = math.ceil(wide / STEP) + 1, math.ceil(tall / STEP) + 1
        best = None
        for a, along, face, deep, long in walls:
            for r in range(deep.shape[0] - h + 1):
                for c in range(deep.shape[1] - w + 1):
                    bit = deep[r:r + h, c:c + w]
                    if np.isnan(bit).any() or bit.max() - bit.min() > rough:
                        continue
                    y = LOW + (r + (h - 1) / 2) * STEP
                    p = a + along * (c + w / 2) * STEP + face * (bit.max() + .02)
                    # At eye height, on a side wall, not far from the shopkeeper.
                    cost = abs(y - 6.2) * 1.2 + abs(p[1] + 12) * .25 + (bit.max() - bit.min()) * 4 + (4 if abs(face[1]) > .7 else 0) + max(bit.max(), 0)
                    if best is None or cost < best[0]:
                        best = (cost, p, y, face)
        if best:
            _, p, y, face = best
            return [round(float(p[0]), 3), round(y, 3), round(float(p[1]), 3), round(math.degrees(math.atan2(face[0], face[1])), 2), row, size]
    return None


def main():
    with open(os.path.join(ROOMS, "farm_shops.json")) as f:
        table = json.load(f)
    found, counts = {}, {}
    for path in sorted(glob.glob(os.path.join(ROOMS, "farm_shop_*.glb"))):
        zone = re.search(r"(\d+)\.glb$", path).group(1)
        at = spot(read(path), table[zone].get("walls") or [[-11, 4], [-11, -28], [11, -28], [11, 4]], table[zone].get("sign"))
        kind = at and tuple(at[4:])
        counts[kind] = counts.get(kind, 0) + 1
        if at:
            found[zone] = at
        else:
            print("NO WALL", zone)
    with open(os.path.join(ROOT, "assets", "interiors", "plaque", "spots.json"), "w") as out:
        out.write("{\n" + ",\n".join('"%s": %s' % (z, json.dumps(v)) for z, v in found.items()) + "\n}\n")
    print("SPOTS", len(found), counts)


main()
