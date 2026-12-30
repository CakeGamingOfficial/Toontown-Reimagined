"""Makes the Toontorial's Meshy models ready for the game.

    python tools/build_meshy_props.py <folder with the models as Meshy gave them>

Writes assets/interiors/toontorial/props: each model one unit tall and standing on the floor, with
soft edges, the light painted in like the rest of the town, and a smaller picture beside it. The
houses and the tree also get pictures in other colors. tools/build_tutorial_town.py says where they go.
"""
import colorsys
import io
import json
import math
import os
import struct
import sys

from PIL import Image

from build_tunnels import SUN, unit

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "interiors", "toontorial", "props")
SIZE = {"shop_b": 1024, "shop_d": 1024, "cart": 1024, "pieomatic": 1024}
SOFT = {"tree": 75, "fountain": 45, "seltzer": 60}
LIGHT = unit((SUN[0], SUN[2], -SUN[1]))


def unpack(path):
    with open(path, "rb") as f:
        blob = f.read()
    size = struct.unpack("<I", blob[12:16])[0]
    tree, data = json.loads(blob[20:20 + size].decode()), blob[28 + size:]

    def pull(i):
        a = tree["accessors"][i]
        v = tree["bufferViews"][a["bufferView"]]
        kind = {5126: "f", 5125: "I", 5123: "H"}[a["componentType"]]
        n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        flat = struct.unpack_from("<%d%s" % (a["count"] * n, kind), data, v.get("byteOffset", 0) + a.get("byteOffset", 0))
        return flat if n == 1 else [flat[k:k + n] for k in range(0, len(flat), n)]

    part = tree["meshes"][0]["primitives"][0]
    view = tree["bufferViews"][tree["images"][0]["bufferView"]]
    at = view.get("byteOffset", 0)
    picture = Image.open(io.BytesIO(data[at:at + view["byteLength"]])).convert("RGB")
    return pull(part["attributes"]["POSITION"]), pull(part["attributes"]["TEXCOORD_0"]), pull(part["indices"]), picture


def soften(points, index, limit):
    """One normal for each corner, shared with the faces around it that turn less than the limit."""
    keys = [tuple(round(v, 4) for v in p) for p in points]
    faces, around = [], {}
    for t in range(0, len(index), 3):
        a, b, c = (points[i] for i in index[t:t + 3])
        u, v = [b[k] - a[k] for k in range(3)], [c[k] - a[k] for k in range(3)]
        n = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
        long = math.sqrt(sum(q * q for q in n)) or 1e-9
        faces.append((n, tuple(q / long for q in n)))
        for i in index[t:t + 3]:
            around.setdefault(keys[i], []).append(len(faces) - 1)
    near, out = math.cos(math.radians(limit)), []
    for t, i in enumerate(index):
        mine, total = faces[t // 3][1], [0.0, 0.0, 0.0]
        for f in around[keys[i]]:
            big, n = faces[f]
            if sum(n[k] * mine[k] for k in range(3)) >= near:
                total = [total[k] + big[k] for k in range(3)]
        out.append(unit(total) if any(total) else (0, 1, 0))
    return out


def save(name, points, uvs, index, limit):
    low, high = [min(p[k] for p in points) for k in range(3)], [max(p[k] for p in points) for k in range(3)]
    tall = high[1] - low[1]
    middle = ((low[0] + high[0]) / 2, low[1], (low[2] + high[2]) / 2)
    normals = soften(points, index, limit)
    seen, verts, order = {}, [], []
    for i, n in zip(index, normals):
        p = tuple(round((points[i][k] - middle[k]) / tall, 5) for k in range(3))
        key = (p, tuple(round(v, 2) for v in n), tuple(round(v, 5) for v in uvs[i]))
        if key not in seen:
            seen[key] = len(verts)
            shade = .86 + .20 * sum(a * b for a, b in zip(n, LIGHT))
            shade *= .90 + .10 * min(p[1] * 6, 1)          # darker where it meets the ground
            verts.append((p, n, key[2], min(int(shade * 255), 255)))
        order.append(seen[key])
    blob, views, access = b"", [], []

    def put(data, count, kind, comp, extra=None, target=34962):
        nonlocal blob
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data), "target": target})
        access.append(dict({"bufferView": len(views) - 1, "componentType": comp, "count": count, "type": kind}, **(extra or {})))
        blob += data + b"\0" * (-len(data) % 4)
        return len(access) - 1

    spots, n = [v[0] for v in verts], len(verts)
    attrs = {"POSITION": put(b"".join(struct.pack("<3f", *p) for p in spots), n, "VEC3", 5126, {"min": [min(p[k] for p in spots) for k in range(3)], "max": [max(p[k] for p in spots) for k in range(3)]}),
             "NORMAL": put(b"".join(struct.pack("<3f", *v[1]) for v in verts), n, "VEC3", 5126),
             "TEXCOORD_0": put(b"".join(struct.pack("<2f", *v[2]) for v in verts), n, "VEC2", 5126),
             "COLOR_0": put(b"".join(struct.pack("<4B", v[3], v[3], v[3], 255) for v in verts), n, "VEC4", 5121, {"normalized": True})}
    ids = put(b"".join(struct.pack("<I", i) for i in order), len(order), "SCALAR", 5125, None, 34963)
    tree = {"asset": {"version": "2.0", "generator": "build_meshy_props.py"}, "extensionsUsed": ["KHR_materials_unlit"], "scene": 0, "scenes": [{"nodes": [0]}],
            "nodes": [{"name": name, "mesh": 0}], "meshes": [{"name": name, "primitives": [{"attributes": attrs, "indices": ids, "material": 0}]}],
            "materials": [{"name": name, "doubleSided": True, "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 1.0, "baseColorTexture": {"index": 0}}, "extensions": {"KHR_materials_unlit": {}}}],
            "textures": [{"source": 0, "sampler": 0}], "images": [{"uri": name + ".jpg"}], "samplers": [{"wrapS": 10497, "wrapT": 10497, "magFilter": 9729, "minFilter": 9987}],
            "accessors": access, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    text = json.dumps(tree, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(os.path.join(OUT, name + ".glb"), "wb") as out:
        out.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(blob)) + struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(blob), 0x004E4942) + blob)
    print("%-10s %5d triangles  %.2f wide  %.2f deep" % (name, len(order) // 3, (high[0] - low[0]) / tall, (high[2] - low[2]) / tall))


def each(picture, change):
    """Runs change on every different color once."""
    known, done = {}, []
    for c in picture.getdata():
        if c not in known:
            known[c] = change(*c)
        done.append(known[c])
    out = Image.new("RGB", picture.size)
    out.putdata(done)
    return out


GLASS = 140        # window glass has the roof's hue, but it is brighter


def turn(pairs):
    """Moves ranges of hue, in degrees: (from, to, turn, strength, brightness)."""
    def change(r, g, b):
        h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
        for low, high, by, strong, bright in pairs:
            if s > .22 and low <= h * 360 <= high and not (low == GLASS and v > .72):
                h, s, v = (h + by / 360) % 1, min(s * strong, 1), min(v * bright, 1)
                break
        return tuple(int(q * 255) for q in colorsys.hsv_to_rgb(h, s, v))
    return change


def no_words(r, g, b):
    """Meshy wrote nonsense on the bottle, in a darker blue than the glass."""
    return (72, 218, 240) if r < 85 and 125 < g < 213 and 150 < b < 236 and b > g else (r, g, b)


COLORS = {
    "shop_d": {"blue": [(35, 62, 165, .62, 1.0), (GLASS, 190, 190, .85, 1.1)], "pink": [(35, 62, 298, .52, 1.0), (GLASS, 190, 80, .9, 1.05)]},
    "shop_b": {"pink": [(185, 230, 130, .55, 1.12), (255, 300, -95, .9, .95)], "mint": [(185, 230, -55, .55, 1.05), (255, 300, 95, .95, 1.05)]},
    "tree": {"pink": [(45, 130, 262, .42, 1.12)], "gold": [(45, 130, -22, .92, 1.05)], "green": [(45, 75, 38, .85, .94)]},
}


def main():
    os.makedirs(OUT, exist_ok=True)
    for file in sorted(os.listdir(sys.argv[1])):
        name = os.path.splitext(file)[0]
        points, uvs, index, picture = unpack(os.path.join(sys.argv[1], file))
        save(name, points, uvs, index, SOFT.get(name, 35))
        wide = SIZE.get(name, 512)
        if name == "seltzer":
            picture = each(picture, no_words)
        picture = picture.resize((wide, wide), Image.LANCZOS)
        picture.save(os.path.join(OUT, name + ".jpg"), quality=93)
        for color, pairs in COLORS.get(name, {}).items():
            each(picture, turn(pairs)).save(os.path.join(OUT, "%s_%s.jpg" % (name, color)), quality=93)


if __name__ == "__main__":
    main()
