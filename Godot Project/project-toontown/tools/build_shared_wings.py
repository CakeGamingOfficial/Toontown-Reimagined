"""Lifts each department's wing out of the two-department towers.

A shared Cog building is one middle with a wing for each department joined to its
sides. Every pair has the same middle, so whatever a tower has that the others do not is
its wings. Each wing is saved by itself, standing on the ground with its middle at zero, and
street_buildings.gd sets it on top of a pair to make a three-department building.

    python tools/build_shared_wings.py
"""
import json
import struct
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent / "assets/buildings/multi"
NAMES = ["sellbot", "cashbot", "lawbot", "bossbot", "protobot"]  # Left to right, as the towers are named.
SIZES = {5121: ("B", 1), 5123: ("H", 2), 5125: ("I", 4), 5126: ("f", 4)}
PARTS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def read(path):
    raw = path.read_bytes()
    size = struct.unpack("<I", raw[12:16])[0]
    return json.loads(raw[20:20 + size]), raw[28 + size:]


def rows(tree, data, index):
    at = tree["accessors"][index]
    view = tree["bufferViews"][at["bufferView"]]
    kind, size = SIZES[at["componentType"]]
    many = PARTS[at["type"]]
    step = view.get("byteStride", size * many)
    start = view.get("byteOffset", 0) + at.get("byteOffset", 0)
    return [struct.unpack_from("<%d%s" % (many, kind), data, start + step * i) for i in range(at["count"])]


def triangles(path):
    """Every triangle of the front, as (material name, corners). A corner holds every attribute."""
    tree, data = read(path)
    front = next(n for n in tree["nodes"] if n.get("name") == "Facade")
    found = []
    for part in tree["meshes"][front["mesh"]]["primitives"]:
        names = sorted(part["attributes"])
        lists = {n: rows(tree, data, part["attributes"][n]) for n in names}
        order = [r[0] for r in rows(tree, data, part["indices"])]
        for i in range(0, len(order), 3):
            found.append((part["material"], [{n: lists[n][k] for n in names} for k in order[i:i + 3]]))
    return tree, data, found


def mark(tree, triangle):
    material, corners = triangle
    return (tree["materials"][material]["name"], tuple(sorted(tuple(round(v, 3) for v in c["POSITION"]) for c in corners)))


def save(path, tree, data, wing):
    middle = (min(c["POSITION"][0] for _, t in wing for c in t) + max(c["POSITION"][0] for _, t in wing for c in t)) / 2
    floor = min(c["POSITION"][1] for _, t in wing for c in t)
    blob = bytearray()
    out = {"asset": {"version": "2.0", "generator": "build_shared_wings.py"}, "scene": 0, "scenes": [{"nodes": [0]}],
           "nodes": [{"name": "Wing", "mesh": 0}], "meshes": [{"name": "Wing", "primitives": []}],
           "materials": [], "accessors": [], "bufferViews": []}

    def keep(chunk):
        while len(blob) % 4:
            blob.append(0)
        out["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(chunk)})
        blob.extend(chunk)
        return len(out["bufferViews"]) - 1

    pictures = {}

    def picture(info):
        source = tree["textures"][info["index"]]["source"]
        if source not in pictures:
            image = tree["images"][source]
            view = tree["bufferViews"][image["bufferView"]]
            start = view.get("byteOffset", 0)
            out.setdefault("images", []).append({"name": image.get("name", ""), "mimeType": image["mimeType"], "bufferView": keep(data[start:start + view["byteLength"]])})
            made = {"source": len(out["images"]) - 1}
            if "sampler" in tree["textures"][info["index"]]:
                out.setdefault("samplers", []).append(tree["samplers"][tree["textures"][info["index"]]["sampler"]])
                made["sampler"] = len(out["samplers"]) - 1
            out.setdefault("textures", []).append(made)
            pictures[source] = len(out["textures"]) - 1
        return {**info, "index": pictures[source]}

    for old in sorted({m for m, _ in wing}):
        paint = json.loads(json.dumps(tree["materials"][old]))
        base = paint.get("pbrMetallicRoughness", {})
        for holder, key in ((base, "baseColorTexture"), (base, "metallicRoughnessTexture"), (paint, "normalTexture"), (paint, "emissiveTexture")):
            if key in holder:
                holder[key] = picture(holder[key])
        out["materials"].append(paint)
        seen, corners, order = {}, [], []
        for _, three in (t for t in wing if t[0] == old):
            for corner in three:
                moved = dict(corner)
                x, y, z = corner["POSITION"]
                moved["POSITION"] = (x - middle, y - floor, z)
                key = tuple(sorted(moved.items()))
                if key not in seen:
                    seen[key] = len(corners)
                    corners.append(moved)
                order.append(seen[key])
        where = {}
        for name in corners[0]:
            many = len(corners[0][name])
            view = keep(struct.pack("<%df" % (many * len(corners)), *(v for c in corners for v in c[name])))
            made = {"bufferView": view, "componentType": 5126, "count": len(corners), "type": {1: "SCALAR", 2: "VEC2", 3: "VEC3", 4: "VEC4"}[many]}
            if name == "POSITION":
                made["min"] = [min(c[name][k] for c in corners) for k in range(3)]
                made["max"] = [max(c[name][k] for c in corners) for k in range(3)]
            out["accessors"].append(made)
            where[name] = len(out["accessors"]) - 1
        out["accessors"].append({"bufferView": keep(struct.pack("<%dI" % len(order), *order)), "componentType": 5125, "count": len(order), "type": "SCALAR"})
        out["meshes"][0]["primitives"].append({"attributes": where, "indices": len(out["accessors"]) - 1, "material": len(out["materials"]) - 1})
    while len(blob) % 4:
        blob.append(0)
    out["buffers"] = [{"byteLength": len(blob)}]
    if tree.get("extensionsUsed"):
        out["extensionsUsed"] = tree["extensionsUsed"]
    text = json.dumps(out, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    box = [round(max(c["POSITION"][k] for _, t in wing for c in t) - min(c["POSITION"][k] for _, t in wing for c in t), 2) for k in range(3)]
    print(path.name, len(wing), "triangles", "size", box, "z", round(min(c["POSITION"][2] for _, t in wing for c in t), 2), round(max(c["POSITION"][2] for _, t in wing for c in t), 2), [m["name"] for m in out["materials"]], len(path.read_bytes()))


def main():
    towers = {}
    for i, left in enumerate(NAMES):
        for right in NAMES[i + 1:]:
            towers[left, right] = triangles(HERE / f"modular-{left}-{right}.glb")
    marks = {pair: {mark(t[0], tri) for tri in t[2]} for pair, t in towers.items()}
    middle = set.intersection(*marks.values())
    print("shared middle", len(middle))
    for name in NAMES:
        # The Sellbots are always on the left and the Protobots on the right.
        pair = next(p for p in towers if name in p)
        tree, data, all_of = towers[pair]
        side = -1 if pair[0] == name else 1
        wing = [t for t in all_of if mark(tree, t) not in middle and sum(c["POSITION"][0] for c in t[1]) * side > 0]
        save(HERE / f"wing-{name}.glb", tree, data, wing)


if __name__ == "__main__":
    main()
