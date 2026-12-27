"""Builds the street and playground tunnels.

    python tools/build_tunnels.py

Writes assets/tunnels/*.glb and the pictures they share. A tunnel's front is
in the style of the place it stands in. Its arch, the two ornaments and the far
half of the shaft are in the style of the place it leads to.

There are three kinds, and each fits the hole the original left:
  gate   a playground's way out to a street
  back   a street's way back to its playground
  link   a street's way to another neighborhood

Here x is right, y is into the wall and z is up. The mouth is 19 wide and stands
at y = 0. scenes/places/tunnel_gates.gd puts them in place.
"""
import json
import math
import os
import random
import struct
import zlib

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "tunnels")
HALF = 9.5        # half the width of the mouth
SPRING = 10.0     # where the arch starts to curve
RISE = 2.4
TURN = 10.0       # how far in the shaft goes before it turns
DEEP = 14.9 / 19.0 # the turn is a little flatter than round
WIDE = 20.0       # half the width of the front
SUN = (-0.36, -0.62, 0.70)

# How deep the front is, and where the shaft ends.
KINDS = {"gate": (25.0, 19.6), "back": (20.0, 19.6), "link": (6.0, 19.6)}
PAIRS = {
    "gate": [("tt", "dg"), ("tt", "mm"), ("tt", "dd"), ("dd", "tt"), ("dd", "dg"), ("dd", "br"),
             ("dg", "tt"), ("dg", "dd"), ("dg", "dg"), ("mm", "tt"), ("mm", "br"), ("mm", "dl"),
             ("br", "dd"), ("br", "mm"), ("br", "br"), ("dl", "mm"), ("dl", "dl"), ("dl", "ff")],
    "back": [("tt", "tt"), ("dd", "dd"), ("dg", "dg"), ("mm", "mm"), ("br", "br"), ("dl", "dl"), ("gs", "tt")],
    "link": [("tt", "mm"), ("tt", "dg"), ("tt", "dd"), ("dd", "tt"), ("dd", "dg"), ("dd", "br"), ("dg", "tt"),
             ("dg", "dd"), ("mm", "tt"), ("mm", "br"), ("mm", "dl"), ("br", "dd"), ("br", "mm"), ("dl", "mm")],
}

# wall / trim / column / accent are tints over the pictures, which are nearly white.
STYLE = {
    "tt": dict(wall=(1.0, .86, .56), trim=(.24, .66, .62), column=(.93, .52, .38), accent=(.98, .80, .22), dark=(.62, .32, .26),
               wall_pic="stucco", column_pic="brick", lining="brick", lining_tint=(.98, .74, .52)),
    "dd": dict(wall=(.62, .76, .86), trim=(.97, .95, .88), column=(.66, .46, .30), accent=(.88, .27, .24), dark=(.38, .27, .20),
               wall_pic="planks", column_pic="planks", lining="planks", lining_tint=(.78, .60, .44)),
    "dg": dict(wall=(.46, .76, .34), trim=(.98, .96, .90), column=(.72, .50, .32), accent=(1.0, .55, .72), dark=(.26, .50, .22),
               wall_pic="leaves", column_pic="planks", lining="leaves", lining_tint=(.52, .78, .40)),
    "mm": dict(wall=(.90, .62, .88), trim=(1.0, .86, .40), column=(.58, .42, .84), accent=(.98, .42, .62), dark=(.36, .24, .52),
               wall_pic="stucco", column_pic="stucco", lining="stucco", lining_tint=(.82, .58, .90)),
    "br": dict(wall=(.70, .88, 1.0), trim=(1.0, 1.0, 1.0), column=(.52, .74, .95), accent=(.30, .56, .86), dark=(.30, .46, .68),
               wall_pic="ice", column_pic="ice", lining="ice", lining_tint=(.68, .86, 1.0)),
    "dl": dict(wall=(.56, .50, .84), trim=(.98, .88, .52), column=(.42, .40, .72), accent=(.72, .84, 1.0), dark=(.27, .24, .50),
               wall_pic="quilt", column_pic="quilt", lining="quilt", lining_tint=(.60, .54, .88)),
    "gs": dict(wall=(.93, .93, .95), trim=(.88, .20, .18), column=(.40, .42, .48), accent=(1.0, .80, .16), dark=(.18, .18, .21),
               wall_pic="stucco", column_pic="stucco", lining="stucco", lining_tint=(.78, .80, .86)),
    # The farm's own tunnels are barns already, so this is only ever a far side.
    "ff": dict(wall=(.86, .16, .14), trim=(.97, .94, .86), column=(.86, .16, .14), accent=(1.0, .78, .16), dark=(.42, .10, .08),
               wall_pic="planks", column_pic="planks", lining="planks", lining_tint=(.88, .66, .42)),
}


# ---------------------------------------------------------------- vectors
def add(a, b): return (a[0] + b[0], a[1] + b[1], a[2] + b[2])
def sub(a, b): return (a[0] - b[0], a[1] - b[1], a[2] - b[2])
def mul(a, k): return (a[0] * k, a[1] * k, a[2] * k)
def dot(a, b): return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
def cross(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def unit(a):
    size = math.sqrt(dot(a, a))
    return mul(a, 1.0 / size) if size > 1e-9 else (0.0, 0.0, 1.0)
def mix(a, b, t): return tuple(p + (q - p) * t for p, q in zip(a, b))
def tone(c, k): return tuple(min(max(v * k, 0.0), 1.0) for v in c)


_SUN = unit(SUN)


class Model:
    """Triangles, sorted by the picture they use."""

    def __init__(self, folder=""):
        self.parts = {}
        self.folder = folder   # where the pictures are, seen from the model

    def tri(self, pic, points, normals, uvs, colors, lit=True):
        a, b, c = points
        face = cross(sub(b, a), sub(c, a))
        if dot(face, face) < 1e-10:
            return
        order = (0, 1, 2) if dot(face, add(add(normals[0], normals[1]), normals[2])) >= 0 else (0, 2, 1)
        part = self.parts.setdefault(pic, [])
        for i in order:
            shade = 0.80 + 0.24 * dot(normals[i], _SUN) if lit else 1.0
            part.append((points[i], normals[i], uvs[i], tone(colors[i], shade)))

    def quad(self, pic, p, n, uv, c, lit=True):
        self.tri(pic, (p[0], p[1], p[2]), (n[0], n[1], n[2]), (uv[0], uv[1], uv[2]), (c[0], c[1], c[2]), lit)
        self.tri(pic, (p[0], p[2], p[3]), (n[0], n[2], n[3]), (uv[0], uv[2], uv[3]), (c[0], c[2], c[3]), lit)

    def flat(self, pic, p, n, color, scale=8.0, lit=True):
        """A flat four-sided piece, with the picture laid on it by position."""
        n = unit(n)
        if abs(n[1]) >= max(abs(n[0]), abs(n[2])):
            uv = [(q[0] / scale, -q[2] / scale) for q in p]
        elif abs(n[0]) >= abs(n[2]):
            uv = [(q[1] / scale, -q[2] / scale) for q in p]
        else:
            uv = [(q[0] / scale, q[1] / scale) for q in p]
        colors = color if isinstance(color, list) else [color] * 4
        self.quad(pic, p, [n] * 4, uv, colors, lit)

    def grid(self, pic, rows, color, uv_scale=(1.0, 1.0), closed=False, lit=True, center=None):
        """Smooth skin over rows of points. color may be a function of (row, col)."""
        high, wide = len(rows), len(rows[0])
        normals = []
        for r in range(high):
            line = []
            for c in range(wide):
                left = rows[r][(c - 1) % wide if closed else max(c - 1, 0)]
                right = rows[r][(c + 1) % wide if closed else min(c + 1, wide - 1)]
                n = cross(sub(right, left), sub(rows[min(r + 1, high - 1)][c], rows[max(r - 1, 0)][c]))
                if dot(n, n) < 1e-12 and center is not None:
                    n = sub(rows[r][c], center)
                line.append(unit(n))
            normals.append(line)
        if center is not None:
            score = sum(dot(normals[r][c], sub(rows[r][c], center)) for r in range(high) for c in range(wide))
            if score < 0:
                normals = [[mul(n, -1.0) for n in line] for line in normals]
        pick = color if callable(color) else (lambda r, c: color)
        for r in range(high - 1):
            for c in range(wide if closed else wide - 1):
                d = (c + 1) % wide
                corners = ((r, c, c), (r, d, c + 1), (r + 1, d, c + 1), (r + 1, c, c))
                self.quad(pic, [rows[i][j] for i, j, _ in corners], [normals[i][j] for i, j, _ in corners],
                          [(k / (wide - (0 if closed else 1)) * uv_scale[0], i / (high - 1) * uv_scale[1]) for i, _, k in corners],
                          [pick(i, j) for i, j, _ in corners], lit)

    # -------------------------------------------------------- shapes
    def box(self, pic, low, high, color, scale=8.0, bevel=0.0):
        x0, y0, z0 = low
        x1, y1, z1 = high
        b = min(bevel, (x1 - x0) * .45, (y1 - y0) * .45, (z1 - z0) * .45)
        for axis in range(3):
            u, v = [a for a in range(3) if a != axis]
            for side in (-1, 1):
                n = [0.0, 0.0, 0.0]
                n[axis] = side
                p = []
                for su, sv in ((0, 0), (1, 0), (1, 1), (0, 1)):
                    q = [0.0, 0.0, 0.0]
                    q[axis] = (high if side > 0 else low)[axis]
                    q[u] = (high[u] - b) if su else (low[u] + b)
                    q[v] = (high[v] - b) if sv else (low[v] + b)
                    p.append(tuple(q))
                self.flat(pic, p, tuple(n), color, scale)
        if b <= 0:
            return
        for axis in range(3):
            u, v = [a for a in range(3) if a != axis]
            for su in (-1, 1):
                for sv in (-1, 1):
                    n = [0.0, 0.0, 0.0]
                    n[u], n[v] = su, sv
                    p = []
                    for end, face in ((0, 0), (1, 0), (1, 1), (0, 1)):
                        q = [0.0, 0.0, 0.0]
                        q[axis] = (high[axis] - b) if end else (low[axis] + b)
                        q[u] = (high if su > 0 else low)[u] - (0 if face == 0 else su * b)
                        q[v] = (high if sv > 0 else low)[v] - (su * 0 + sv * b if face == 0 else 0)
                        p.append(tuple(q))
                    self.flat(pic, p, tuple(n), tone(color, 1.05), scale)

    def lathe(self, pic, at, profile, color, seg=16, uv=(4.0, 4.0), axis="z"):
        """profile is a list of (radius, height). color may be a function of (row, col)."""
        rows = []
        for radius, height in profile:
            line = []
            for i in range(seg):
                a = math.tau * i / seg
                c, s = math.cos(a) * radius, math.sin(a) * radius
                line.append(add(at, (c, s, height) if axis == "z" else (c, height, s)))
            rows.append(line)
        middle = sum(h for _, h in profile) / len(profile)
        self.grid(pic, rows, color, uv, True, True, add(at, (0, 0, middle) if axis == "z" else (0, middle, 0)))

    def ball(self, at, size, color, seg=14, rings=9, pic="plain"):
        size = size if isinstance(size, tuple) else (size, size, size)
        rows = []
        for r in range(rings):
            lat = math.pi * (r / (rings - 1) - .5)
            rows.append([add(at, (math.cos(lat) * math.cos(math.tau * i / seg) * size[0],
                                  math.cos(lat) * math.sin(math.tau * i / seg) * size[1],
                                  math.sin(lat) * size[2])) for i in range(seg)])
        self.grid(pic, rows, color, (2, 2), True, True, at)

    def ring(self, at, radius, tube, color, seg=24, sides=8, pic="plain"):
        """A ring facing the street."""
        for i in range(seg):
            a, b = math.tau * i / seg, math.tau * (i + 1) / seg
            tint = color(i) if callable(color) else color
            for j in range(sides):
                p, n = [], []
                for ang, k in ((a, j), (b, j), (b, j + 1), (a, j + 1)):
                    t = math.tau * k / sides
                    out = (math.cos(ang) * math.cos(t), math.sin(t), math.sin(ang) * math.cos(t))
                    p.append(add(at, (math.cos(ang) * radius + out[0] * tube, out[1] * tube, math.sin(ang) * radius + out[2] * tube)))
                    n.append(out)
                self.quad(pic, p, n, [(0, 0)] * 4, [tint] * 4)

    def slab(self, at, outline, thick, color, bulge=0.0, pic="plain", hub=(0.0, 0.0)):
        """A plate facing the street. The outline has to be visible from its hub."""
        count = len(outline)
        front = add(at, (hub[0], -thick - bulge, hub[1]))
        rim = [add(at, (x, -thick, z)) for x, z in outline]
        back = [add(at, (x, 0.0, z)) for x, z in outline]
        for i in range(count):
            j = (i + 1) % count
            edge = sub(rim[j], rim[i])
            out = unit((edge[2], 0.0, -edge[0]))
            if dot(out, sub(rim[i], front)) < 0:
                out = mul(out, -1.0)
            lean = unit(add((0, -1.0, 0), mul(out, .35 if bulge > 0 else 0.0)))
            self.tri(pic, (front, rim[i], rim[j]), ((0, -1, 0), lean, lean), [(0, 0)] * 3, [tone(color, 1.04), color, color])
            self.quad(pic, [rim[i], rim[j], back[j], back[i]], [out] * 4, [(0, 0)] * 4, [tone(color, .84)] * 4)

    def tube(self, path, radius, color, sides=8, pic="plain", uv=(1.0, 4.0)):
        rows = []
        for i, p in enumerate(path):
            ahead = unit(sub(path[min(i + 1, len(path) - 1)], path[max(i - 1, 0)]))
            side = unit(cross(ahead, (0, 1, 0) if abs(ahead[1]) < .9 else (1, 0, 0)))
            up = cross(side, ahead)
            r = radius(i / (len(path) - 1)) if callable(radius) else radius
            rows.append([add(p, add(mul(side, math.cos(math.tau * k / sides) * r), mul(up, math.sin(math.tau * k / sides) * r))) for k in range(sides)])
        for i in range(len(rows) - 1):
            for k in range(sides):
                l = (k + 1) % sides
                p = [rows[i][k], rows[i][l], rows[i + 1][l], rows[i + 1][k]]
                n = [unit(sub(rows[i][k], path[i])), unit(sub(rows[i][l], path[i])), unit(sub(rows[i + 1][l], path[i + 1])), unit(sub(rows[i + 1][k], path[i + 1]))]
                tint = color(i) if callable(color) else color
                self.quad(pic, p, n, [(k / sides * uv[0], i * uv[1] / len(rows)), ((k + 1) / sides * uv[0], i * uv[1] / len(rows)),
                                      ((k + 1) / sides * uv[0], (i + 1) * uv[1] / len(rows)), (k / sides * uv[0], (i + 1) * uv[1] / len(rows))], [tint] * 4)

    # -------------------------------------------------------- file
    def save(self, path):
        blob, views, access, prims, mats, images, textures = b"", [], [], [], [], [], []

        def put(data, count, kind, comp, low=None, high=None, normalized=False):
            nonlocal blob
            views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data), "target": 34963 if kind == "SCALAR" else 34962})
            entry = {"bufferView": len(views) - 1, "componentType": comp, "count": count, "type": kind}
            if low is not None:
                entry["min"], entry["max"] = low, high
            if normalized:
                entry["normalized"] = True
            access.append(entry)
            blob += data + b"\0" * (-len(data) % 4)
            return len(access) - 1

        for pic in sorted(self.parts):
            seen, verts, index = {}, [], []
            for p, n, uv, c in self.parts[pic]:
                key = (tuple(round(v, 3) for v in (p[0], p[2], -p[1])), tuple(round(v, 2) for v in (n[0], n[2], -n[1])),
                       tuple(round(v, 3) for v in uv), tuple(int(round(v * 255)) for v in c))
                if key not in seen:
                    seen[key] = len(verts)
                    verts.append(key)
                index.append(seen[key])
            spots = [v[0] for v in verts]
            attrs = {
                "POSITION": put(b"".join(struct.pack("<3f", *v[0]) for v in verts), len(verts), "VEC3", 5126,
                                [min(s[i] for s in spots) for i in range(3)], [max(s[i] for s in spots) for i in range(3)]),
                "NORMAL": put(b"".join(struct.pack("<3f", *unit(v[1])) for v in verts), len(verts), "VEC3", 5126),
                "TEXCOORD_0": put(b"".join(struct.pack("<2f", *v[2]) for v in verts), len(verts), "VEC2", 5126),
                "COLOR_0": put(b"".join(struct.pack("<4B", *v[3], 255) for v in verts), len(verts), "VEC4", 5121, normalized=True),
            }
            ids = put(b"".join(struct.pack("<I", i) for i in index), len(index), "SCALAR", 5125)
            look = {"metallicFactor": 0.0, "roughnessFactor": 1.0}
            if pic != "plain":
                images.append({"uri": "%s%s.png" % (self.folder, pic)})
                textures.append({"source": len(images) - 1, "sampler": 0})
                look["baseColorTexture"] = {"index": len(textures) - 1}
            mats.append({"name": "tunnel_" + pic, "pbrMetallicRoughness": look, "extensions": {"KHR_materials_unlit": {}}})
            prims.append({"attributes": attrs, "indices": ids, "material": len(mats) - 1})
        tree = {"asset": {"version": "2.0", "generator": "build_tunnels.py"}, "extensionsUsed": ["KHR_materials_unlit"], "scene": 0,
                "scenes": [{"nodes": [0]}], "nodes": [{"name": "tunnel_gate", "mesh": 0}], "meshes": [{"name": "tunnel_gate", "primitives": prims}],
                "materials": mats, "accessors": access, "bufferViews": views, "buffers": [{"byteLength": len(blob)}],
                "samplers": [{"wrapS": 10497, "wrapT": 10497, "magFilter": 9729, "minFilter": 9987}]}
        if images:
            tree["images"], tree["textures"] = images, textures
        text = json.dumps(tree, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        with open(path, "wb") as out:
            out.write(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(blob)))
            out.write(struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(blob), 0x004E4942) + blob)
        return sum(len(p) for p in self.parts.values()) // 3


# ---------------------------------------------------------------- the front
def arch(x): return SPRING + RISE * math.sqrt(max(1.0 - (x / HALF) ** 2, 0.0))


def top_of(home, x):
    """Each place has its own outline."""
    a = abs(x)
    if home == "tt":      # a town hall gable with rounded shoulders
        if a > 15.0:
            return 25.5
        return 25.5 + 6.5 * math.sqrt(max(1.0 - (a / 15.0) ** 2, 0.0))
    if home == "dd":      # a boathouse roof
        return 24.0 + (WIDE - a) * .52
    if home == "dg":      # a clipped hedge
        return 25.5 + 4.2 * math.cos(min(a / 14.0, 1.0) * math.pi / 2) + .5 * abs(math.sin(x * .55))
    if home == "mm":      # a stage that waves
        return 27.0 + 2.6 * math.cos(x * math.pi / 10.0) + (1.6 if a < 5 else 0.0) * math.cos(a / 5.0 * math.pi / 2)
    if home == "br":      # stacked ice, two steps
        return 31.0 if a < 9.0 else 28.0 if a < 14.5 else 25.0
    if home == "dl":      # a headboard
        return 25.0 + 6.0 * (1.0 - (a / WIDE) ** 2) ** .8
    return 28.0 if a < 13.0 else 24.5   # the speedway's scoring gantry


def edges(home):
    """Where to cut the front, with both sides of every step."""
    marks = {round(-WIDE + i * 1.0, 3) for i in range(int(WIDE * 2) + 1)} | {-HALF, HALF}
    steps = {"br": (9.0, 14.5), "gs": (13.0,), "tt": (15.0,)}.get(home, ())
    for s in steps:
        marks |= {s, -s}
    return sorted(marks)


def front(m, home, depth):
    s = STYLE[home]
    tiny = 1e-4
    xs = edges(home)
    for a, b in zip(xs, xs[1:]):
        inside = abs((a + b) / 2) < HALF
        la, lb = (arch(a), arch(b)) if inside else (0.0, 0.0)
        ta, tb = top_of(home, a + tiny), top_of(home, b - tiny)
        cuts = [0.0, .12, .5, 1.0]
        for u, v in zip(cuts, cuts[1:]):
            p = [(a, 0, la + (ta - la) * u), (b, 0, lb + (tb - lb) * u), (b, 0, lb + (tb - lb) * v), (a, 0, la + (ta - la) * v)]
            # Darker near the ground, the way the old buildings are painted.
            shade = [tone(s["wall"], .80 + .20 * min(q[2] / 9.0, 1.0)) for q in p]
            m.flat(s["wall_pic"], p, (0, -1, 0), shade, 9.0)
        m.flat(s["wall_pic"], [(a, 0, ta), (b, 0, tb), (b, depth, tb), (a, depth, ta)], (ta - tb, 0, b - a), tone(s["wall"], .9), 9.0)
    for x in (-WIDE, WIDE):
        t = top_of(home, x * .9999)
        m.flat(s["wall_pic"], [(x, 0, 0), (x, depth, 0), (x, depth, t), (x, 0, t)], (x, 0, 0), tone(s["wall"], .86), 9.0)
    for s0 in {"br": (9.0, 14.5), "gs": (13.0,)}.get(home, ()):
        for sign in (-1, 1):
            x = s0 * sign
            lo, hi = top_of(home, x + sign * .01), top_of(home, x - sign * .01)
            m.flat(s["wall_pic"], [(x, 0, lo), (x, depth, lo), (x, depth, hi), (x, 0, hi)], (sign, 0, 0), tone(s["wall"], .86), 9.0)


def cornice(m, home, color, out=1.2, tall=1.3, pic="plain", drop=0.0):
    """A trim that follows the outline."""
    xs = edges(home)
    for a, b in zip(xs, xs[1:]):
        ta, tb = top_of(home, a + 1e-4) - drop, top_of(home, b - 1e-4) - drop
        m.flat(pic, [(a, -out, ta - tall), (b, -out, tb - tall), (b, -out, tb + .3), (a, -out, ta + .3)], (0, -1, 0), color, 6)
        m.flat(pic, [(a, -out, ta + .3), (b, -out, tb + .3), (b, 1, tb + .3), (a, 1, ta + .3)], (ta - tb, 0, b - a), tone(color, 1.08), 6)
        m.flat(pic, [(a, -out, ta - tall), (b, -out, tb - tall), (b, 0, tb - tall), (a, 0, ta - tall)], (tb - ta, 0, a - b), tone(color, .62), 6)
        if abs(ta - top_of(home, a - 1e-4) + drop) > .5 and a > -WIDE:
            lo, hi = sorted((ta, top_of(home, a - 1e-4) - drop))
            side = 1 if top_of(home, a - 1e-4) > ta + drop else -1
            m.flat(pic, [(a, -out, lo - tall), (a, 0, lo - tall), (a, 0, hi + .3), (a, -out, hi + .3)], (side, 0, 0), tone(color, .9), 6)
    for x in (-WIDE, WIDE):
        t = top_of(home, x * .9999) - drop
        m.flat(pic, [(x, -out, t - tall), (x, 0, t - tall), (x, 0, t + .3), (x, -out, t + .3)], (x, 0, 0), tone(color, .9), 6)


def outline(grow=0.0, count=18):
    """The mouth, from the right foot over the top to the left one."""
    w = HALF + grow
    points = [(w, z) for z in (0.0, 2.5, 5.0, 7.5)]
    for i in range(count + 1):
        a = math.pi * i / count
        points.append((math.cos(a) * w, SPRING + math.sin(a) * (RISE + grow)))
    return points + [(-w, z) for z in (7.5, 5.0, 2.5, 0.0)]


def along(points, step):
    """Points spaced evenly on a line, each with its direction."""
    result, left = [], step / 2
    for a, b in zip(points, points[1:]):
        size = math.hypot(b[0] - a[0], b[1] - a[1])
        while left <= size and size > 0:
            t = left / size
            result.append(((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t), ((b[0] - a[0]) / size, (b[1] - a[1]) / size)))
            left += step
        left -= size
    return result


def band(m, pic, inner, outer, y0, y1, color):
    """The flat arch around the mouth. color may be a function of the step."""
    for i in range(len(inner) - 1):
        a, b, c, d = inner[i], inner[i + 1], outer[i + 1], outer[i]
        tint = color(i) if callable(color) else color
        m.flat(pic, [(a[0], y0, a[1]), (b[0], y0, b[1]), (c[0], y0, c[1]), (d[0], y0, d[1])], (0, -1, 0), tint, 5)
        middle = ((d[0] + c[0]) / 2, (d[1] + c[1]) / 2 - 5)
        m.flat(pic, [(d[0], y0, d[1]), (c[0], y0, c[1]), (c[0], y1, c[1]), (d[0], y1, d[1])], (middle[0], 0, max(middle[1], 0)), tone(tint, .9), 5)
        m.flat(pic, [(a[0], y0, a[1]), (b[0], y0, b[1]), (b[0], y1, b[1]), (a[0], y1, a[1])], (-a[0] - b[0], 0, -max(a[1] + b[1] - 12, 0)), tone(tint, .8), 5)


def ring_of(m, to):
    """The arch is in the style of the place the tunnel leads to."""
    s = STYLE[to]
    inner, outer = outline(0.0), outline(1.7)
    if to == "tt":        # painted blocks, two colors in turn
        blocks = along(outline(.85), 2.05)
        band(m, "plain", inner, outer, -.55, 0, s["dark"])
        for i, (p, d) in enumerate(blocks):
            block(m, p, d, 1.85, 1.9, -1.0, s["accent"] if i % 2 else s["column"], "plain")
    elif to == "dd":      # a hawser, laid round the mouth
        band(m, "planks", inner, outer, -.5, 0, s["column"])
        path = [(x, -.75, z) for x, z in outline(.85, 30)]
        fine = [mix(a, b, t / 4) for a, b in zip(path, path[1:]) for t in range(4)] + [path[-1]]
        m.tube(fine, .72, lambda i: (.93, .84, .64) if i % 3 else (.72, .58, .38), 8)
    elif to == "dg":      # a vine with flowers on it
        band(m, "leaves", inner, outer, -.5, 0, s["dark"])
        path = [(x + math.sin(i * 1.3) * .35, -.7 - .2 * math.cos(i), z + math.cos(i * 1.7) * .3) for i, (x, z) in enumerate(outline(.85, 26))]
        m.tube(path, .42, (.36, .58, .22), 6)
        for i, (p, d) in enumerate(along(outline(.85), 3.3)):
            if arch_sign(p):
                continue
            flower(m, (p[0], -1.0, p[1]), 1.25, [(1, 1, 1), s["accent"], (1.0, .86, .30)][i % 3], (.98, .72, .16) if i % 3 != 2 else (.70, .36, .16))
    elif to == "mm":      # piano keys
        band(m, "plain", inner, outline(2.0), -.45, 0, s["dark"])
        keys = along(outline(1.0), 1.42)
        for p, d in keys:
            block(m, p, d, 1.30, 1.9, -.95, (.99, .98, .94), "plain")
        for i, (p, d) in enumerate(keys):
            if i % 7 in (0, 1, 3, 4, 5) and i < len(keys) - 1:
                q = (p[0] + d[0] * .71 - d[1] * -.45, p[1] + d[1] * .71 - d[0] * .45)
                side = 1 if (q[0] ** 2 + max(q[1] - 5, 0) ** 2) >= (p[0] ** 2 + max(p[1] - 5, 0) ** 2) else -1
                q = (p[0] + d[0] * .71 + d[1] * .42, p[1] + d[1] * .71 - d[0] * .42)
                block(m, q, d, .72, 1.1, -1.35, (.16, .13, .20), "plain")
    elif to == "br":      # cut ice with icicles hanging from it
        band(m, "ice", inner, outer, -.55, 0, s["accent"])
        for i, (p, d) in enumerate(along(outline(.85), 2.4)):
            block(m, p, d, 2.2, 1.9, -1.0, [(.80, .93, 1.0), (.92, .98, 1.0)][i % 2], "ice")
        for i, x in enumerate([-8.2, -6.9, -5.8, -4.2, -2.9, -1.3, .2, 1.5, 3.1, 4.4, 5.9, 7.1, 8.3]):
            length = (1.5, .8, 1.2, .6)[i % 4]
            m.lathe("plain", (x, -.55, arch(x)), [(0.0, -length), (.10, -length * .6), (.24, -.1), (.26, .3)], (.88, .97, 1.0), 6)
    elif to == "dl":      # a soft bolster with stars on it
        band(m, "quilt", inner, outer, -.4, 0, s["dark"])
        m.tube([(x, -.6, z) for x, z in outline(.85, 26)], .95, s["accent"], 10, "quilt", (2.0, 14.0))
        for i, (p, d) in enumerate(along(outline(.85), 4.4)):
            if not arch_sign(p):
                star(m, (p[0], -1.4, p[1]), .95, (1.0, .90, .46))
    elif to == "ff":      # whitewashed barn boards, pegged at every joint
        band(m, "planks", inner, outer, -.5, 0, s["dark"])
        for i, (p, d) in enumerate(along(outline(.85), 2.6)):
            block(m, p, d, 2.5, 1.9, -.95, s["trim"] if i % 2 else s["wall"], "planks")
            if not arch_sign(p):
                m.ball((p[0], -1.0, p[1]), (.24, .14, .24), (.30, .30, .33), 8, 5)
    else:                 # the finish line
        band(m, "plain", inner, outer, -.5, 0, (.12, .12, .14))
        for r, off in enumerate((.42, 1.28)):
            for i, (p, d) in enumerate(along(outline(off), 1.0)):
                if (i + r) % 2:
                    block(m, p, d, .98, .84, -.62, (.97, .97, .97), "plain")


def arch_sign(p):
    """The street's sign covers the top of the arch."""
    return p[1] > 11.4 and abs(p[0]) < 8.0


def block(m, p, d, long, wide, y, color, pic):
    """A block lying along an arch."""
    n = (d[1], -d[0])
    def spot(u, v, depth): return (p[0] + d[0] * u + n[0] * v, depth, p[1] + d[1] * u + n[1] * v)
    a, b, e = long / 2, wide / 2, .16
    face = [spot(-a + e, -b + e, y), spot(a - e, -b + e, y), spot(a - e, b - e, y), spot(-a + e, b - e, y)]
    base = [spot(-a, -b, y + e), spot(a, -b, y + e), spot(a, b, y + e), spot(-a, b, y + e)]
    wall = [spot(-a, -b, 0), spot(a, -b, 0), spot(a, b, 0), spot(-a, b, 0)]
    m.flat(pic, face, (0, -1, 0), color, 5)
    outs = [(-n[0], -n[1]), (d[0], d[1]), (n[0], n[1]), (-d[0], -d[1])]
    for i in range(4):
        j = (i + 1) % 4
        o = outs[i]
        m.flat(pic, [face[i], face[j], base[j], base[i]], (o[0], -1, o[1]), tone(color, 1.06), 5)
        m.flat(pic, [base[i], base[j], wall[j], wall[i]], (o[0], 0, o[1]), tone(color, .78), 5)


# ---------------------------------------------------------------- ornaments
def star(m, at, size, color, points=5, turn=0.0, inner=.48, thick=.35):
    shape = []
    for i in range(points * 2):
        a = math.pi / 2 + turn + math.pi * i / points
        r = size * (1.0 if i % 2 == 0 else inner)
        shape.append((math.cos(a) * r, math.sin(a) * r))
    m.slab(at, shape, thick, color, size * .22)


def flower(m, at, size, petal, middle, petals=6):
    for i in range(petals):
        a = math.tau * i / petals + .3
        c = add(at, (math.cos(a) * size * .58, 0, math.sin(a) * size * .58))
        rows = []
        for r in range(5):
            lat = math.pi * (r / 4 - .5)
            line = []
            for k in range(8):
                t = math.tau * k / 8
                u, v = math.cos(lat) * math.cos(t) * size * .46, math.cos(lat) * math.sin(t) * size * .31
                line.append(add(c, (math.cos(a) * u - math.sin(a) * v, math.sin(lat) * size * .16, math.sin(a) * u + math.cos(a) * v)))
            rows.append(line)
        m.grid("plain", rows, petal, (1, 1), True, True, c)
    m.ball(add(at, (0, -size * .12, 0)), (size * .32, size * .22, size * .32), middle, 10, 6)


def note(m, at, size, color):
    for x in (-.62, .52):
        m.ball(add(at, (size * x, -.3, -size * .72)), (size * .36, size * .2, size * .27), color, 12, 7)
        m.box("plain", add(at, (size * (x + .24), -.5, -size * .7)), add(at, (size * (x + .37), -.12, size * .72)), color, 4, .05)
    low = [(-.38, .46), (.89, .62), (.89, .98), (-.38, .82)]
    m.slab(add(at, (0, -.05, 0)), [(size * x, size * z) for x, z in low], .5, color, 0, "plain", (size * .25, size * .72))


def moon(m, at, size, color):
    outer, inner, count = [], [], 16
    for i in range(count + 1):
        t = i / count
        a = math.radians(-120 + 240 * t) + math.pi
        outer.append((math.cos(a) * size, math.sin(a) * size))
        w = math.sin(t * math.pi) * .62 * size
        inner.append((math.cos(a) * (size - w), math.sin(a) * (size - w)))
    for i in range(count):
        a, b, c, d = outer[i], outer[i + 1], inner[i + 1], inner[i]
        mid = ((a[0] + d[0]) / 2, (a[1] + d[1]) / 2), ((b[0] + c[0]) / 2, (b[1] + c[1]) / 2)
        def f(p, y): return add(at, (p[0], y, p[1]))
        for p, q, r, s, lean in ((a, b, mid[1], mid[0], 1), (d, c, mid[1], mid[0], -1)):
            side = (p[0] - mid[0][0], p[1] - mid[0][1])
            m.quad("plain", [f(p, -.3), f(q, -.3), f(r, -.95), f(s, -.95)], [unit((side[0], -1, side[1]))] * 2 + [(0, -1, 0)] * 2, [(0, 0)] * 4, [color] * 4)
        m.flat("plain", [f(a, -.3), f(b, -.3), f(b, .2), f(a, .2)], (a[0], 0, a[1]), tone(color, .85))
        m.flat("plain", [f(d, -.3), f(c, -.3), f(c, .2), f(d, .2)], (-d[0] - .01, 0, -d[1]), tone(color, .7))


def snowflake(m, at, size, color):
    for i in range(6):
        a = math.pi / 6 + math.pi * i / 3
        d = (math.cos(a), math.sin(a))
        n = (-d[1], d[0])
        def spike(root, dirn, long, wide):
            side = (-dirn[1], dirn[0])
            p = [(root[0] + side[0] * wide, root[1] + side[1] * wide), (root[0] + dirn[0] * long, root[1] + dirn[1] * long),
                 (root[0] - side[0] * wide, root[1] - side[1] * wide), (root[0] - dirn[0] * wide, root[1] - dirn[1] * wide)]
            m.slab(at, p, .4, color, .22, "plain", (root[0] + dirn[0] * long * .3, root[1] + dirn[1] * long * .3))
        spike((0.0, 0.0), d, size, size * .11)
        for sign in (-1, 1):
            branch = unit((d[0] + n[0] * sign * .95, 0, d[1] + n[1] * sign * .95))
            spike((d[0] * size * .55, d[1] * size * .55), (branch[0], branch[2]), size * .38, size * .08)
    star(m, add(at, (0, -.15, 0)), size * .30, tone(color, .93), 6, 0, .7)


def ornament(m, to, at, size=2.6):
    """The sign of the place the tunnel leads to. It stands on a column."""
    x, y, z = at
    c = (x, y, z + size)
    if to == "tt":        # a striped ball under a star
        colors = [(.90, .28, .24), (1.0, .96, .88), (.24, .62, .84), (1.0, .96, .88), (.98, .78, .20), (1.0, .96, .88)]
        m.ball(c, size * .92, lambda r, i: colors[(i // 3) % 6], 18, 11)
        star(m, (x, y - size * .72, c[2]), size * .62, (1.0, .86, .26))
    elif to == "dd":      # a life ring
        m.ring(c, size * .70, size * .30, lambda i: (.90, .26, .22) if (i // 3) % 2 else (.98, .97, .93), 24, 10)
        for a in range(4):
            t = math.pi / 4 + math.pi * a / 2
            m.ball((c[0] + math.cos(t) * size * .98, c[1], c[2] + math.sin(t) * size * .98), size * .12, (.86, .74, .50), 8, 5)
        m.lathe("planks", (x, y, z - .2), [(.42, 0), (.42, size * .16)], (.60, .42, .28), 8)
    elif to == "dg":      # a daisy with two leaves
        m.tube([(x, y, z - .2), (x + .1, y, z + size * .5), (x, y, c[2])], .22, (.34, .60, .24), 6)
        for sign in (-1, 1):
            m.ball((x + sign * size * .42, y - .1, z + size * .30), (size * .42, .16, size * .17), (.42, .72, .30), 10, 6)
        flower(m, (x, y - .3, c[2] + .2), size * 1.02, (1, 1, 1), (.98, .74, .16), 9)
    elif to == "mm":
        note(m, (c[0], c[1], c[2] + .1), size * .98, (.40, .24, .74))
    elif to == "br":
        snowflake(m, (c[0], c[1], c[2] + .1), size * 1.08, (.93, .98, 1.0))
        m.ball((x, y, z + .05), (1.5, 1.2, .55), (1, 1, 1), 12, 6)
    elif to == "dl":
        moon(m, (c[0] + size * .22, c[1], c[2]), size, (1.0, .90, .48))
        star(m, (c[0] + size * .42, c[1] - .3, c[2] + size * .18), size * .34, (.80, .90, 1.0))
    elif to == "ff":      # a sunflower
        m.tube([(x, y, z - .2), (x + .1, y, z + size * .5), (x, y, c[2])], .26, (.34, .60, .24), 6)
        for sign in (-1, 1):
            m.ball((x + sign * size * .44, y - .1, z + size * .30), (size * .44, .16, size * .19), (.36, .66, .26), 10, 6)
        flower(m, (x, y - .3, c[2] + .2), size * 1.06, (1.0, .80, .14), (.46, .26, .12), 12)
    else:                 # a racing tire
        m.ring(c, size * .66, size * .33, (.17, .17, .19), 24, 10)
        m.lathe("plain", (c[0], c[1] - .15, c[2]), [(0.0, -.35), (size * .28, -.3), (size * .42, .0), (size * .42, .4)], (.86, .88, .92), 14, (1, 1), "y")
        star(m, (c[0], c[1] - .5, c[2]), size * .30, (.90, .24, .20))


# ---------------------------------------------------------------- what makes each place itself
def columns(m, home):
    """Two columns, and how high an ornament stands on them."""
    s = STYLE[home]
    x = 15.4
    for sign in (-1, 1):
        at = (x * sign, -.1, 0.0)
        if home == "tt":
            m.box("stucco", (at[0] - 3.0, -2.0, 0), (at[0] + 3.0, .5, 2.6), s["trim"], 8, .3)
            m.box("brick", (at[0] - 2.3, -1.5, 2.6), (at[0] + 2.3, .5, 17.6), s["column"], 7)
            m.box("stucco", (at[0] - 2.9, -2.0, 17.6), (at[0] + 2.9, .5, 19.2), s["trim"], 8, .3)
        elif home == "dd":
            for off in (-1.35, 1.35):
                m.lathe("planks", (at[0] + off, -.6, 0), [(1.45, 0), (1.35, 9), (1.3, 17.4), (1.2, 18.0), (.0, 18.2)],
                        lambda r, i: tone(s["column"], .74 if r == 0 else 1.0), 12, (3, 2))
            for z in (5.2, 14.4):
                for k in range(3):
                    loop = [(at[0] + math.cos(math.tau * i / 20) * 3.0, -.6 - math.sin(math.tau * i / 20) * 1.62, z + k * .62) for i in range(21)]
                    m.tube(loop, .33, lambda i: (.93, .84, .64) if i % 2 else (.80, .67, .46), 6)
            m.box("planks", (at[0] - 3.2, -2.1, 18.0), (at[0] + 3.2, .5, 19.2), s["trim"], 8, .2)
        elif home == "dg":
            for off in (-2.4, 2.4):
                m.box("planks", (at[0] + off - .42, -1.5, 0), (at[0] + off + .42, -.6, 18.4), s["trim"], 6, .1)
            for i in range(6):
                z = 1.8 + i * 3.0
                for lean in (-1, 1):
                    m.tube([(at[0] - 2.3, -.95 - .12 * lean, z - lean * 1.5), (at[0] + 2.3, -.95 - .12 * lean, z + lean * 1.5)], .20, s["trim"], 5)
            rnd = random.Random(int(sign) + 7)
            for i in range(11):
                p = (at[0] + rnd.uniform(-2.2, 2.2), -1.25, 1.2 + i * 1.55)
                m.ball(p, (rnd.uniform(.7, 1.15), .42, rnd.uniform(.6, .95)), tone((.46, .74, .30), rnd.uniform(.8, 1.1)), 9, 6, "leaves")
                if i % 2:
                    flower(m, (p[0] + .3, -1.8, p[2] + .3), .85, [(1, 1, 1), (1.0, .60, .74), (.78, .62, .98)][i // 2 % 3], (.98, .76, .20))
            m.box("planks", (at[0] - 3.1, -2.0, 18.4), (at[0] + 3.1, .5, 19.2), s["trim"], 8, .2)
        elif home == "mm":
            z = 0.0
            for i, color in enumerate((s["accent"], (.42, .78, .86), s["column"])):
                m.lathe("plain", (at[0], -.1, z), [(2.55, 0), (2.75, .15), (2.75, .7), (2.5, .8), (2.5, 5.2), (2.75, 5.3), (2.75, 5.85), (2.55, 6.0), (0, 6.0)],
                        lambda r, k, c=color: s["trim"] if r in (0, 1, 2, 5, 6, 7, 8) else c, 20, (1, 1))
                for k in range(9):
                    a, b = math.pi + math.pi * k / 9, math.pi + math.pi * (k + 1) / 9
                    za, zb = (z + 1.0, z + 5.0) if k % 2 else (z + 5.0, z + 1.0)
                    m.tube([(at[0] + math.cos(a) * 2.58, -.1 + math.sin(a) * 2.58, za), (at[0] + math.cos(b) * 2.58, -.1 + math.sin(b) * 2.58, zb)], .11, (1, 1, .96), 5)
                z += 6.1
            m.lathe("plain", (at[0], -.1, z), [(2.75, 0), (2.75, .7), (0.0, .75)], s["trim"], 20)
        elif home == "br":
            rnd = random.Random(int(sign) + 3)
            z = 0.0
            for i in range(6):
                w = 2.9 - .12 * i + rnd.uniform(-.12, .12)
                m.box("ice", (at[0] - w, -1.9 + .06 * i, z), (at[0] + w, .5, z + 3.05), tone(s["column"], rnd.uniform(.95, 1.16)), 6, .28)
                z += 3.05
            m.ball((at[0], -.7, 18.3), (3.4, 1.9, 1.0), (1, 1, 1), 16, 8)
            m.ball((at[0] + sign * .6, -1.4, .2), (4.0, 1.9, 1.5), (.97, .99, 1.0), 16, 8)
        elif home == "dl":
            profile = [(2.9, 0), (3.0, .6), (2.2, 1.5)]
            for i in range(5):
                base = 1.5 + i * 3.1
                profile += [(2.1, base), (2.65, base + .9), (2.75, base + 1.6), (2.6, base + 2.3), (2.1, base + 3.1)]
            m.lathe("quilt", (at[0], -.1, 0), profile, lambda r, i: s["trim"] if r < 3 else tone(s["column"], 1.28 if ((r - 3) // 5) % 2 else 1.0), 18, (6, 9))
            m.lathe("plain", (at[0], -.1, 17.0), [(2.1, 0), (3.0, .5), (3.0, 1.5), (2.4, 2.1), (0, 2.2)], s["trim"], 18)
        else:
            for i in range(9):
                z = i * 2.05
                r = 2.9 - .04 * i
                m.lathe("plain", (at[0], -.1, z), [(r * .55, 0), (r * .92, .1), (r, .55), (r, 1.5), (r * .92, 1.95), (r * .55, 2.05)],
                        (.21, .21, .24) if i % 3 != 1 else (.90, .24, .20), 18)
            m.lathe("plain", (at[0], -.1, 18.4), [(2.6, 0), (2.6, .7), (0, .8)], s["accent"], 18)
    return x, 19.2


def dress(m, home, depth):
    """The things only one place has."""
    s = STYLE[home]
    if home == "tt":
        cornice(m, home, s["trim"], 1.3, 1.4)
        cornice(m, home, s["accent"], .7, .6, drop=1.7)
        m.box("brick", (-WIDE, -.35, 0), (-HALF - 1.7, 0, 3.4), s["column"], 7)
        m.box("brick", (HALF + 1.7, -.35, 0), (WIDE, 0, 3.4), s["column"], 7)
        for x in (-18.6, 18.6):
            m.lathe("plain", (x, 0, 25.8), [(1.2, 0), (1.2, .5), (.5, .9), (.5, 1.2)], s["accent"], 12)
            m.ball((x, 0, 28.0), 1.25, s["column"])
        m.lathe("plain", (0, 0, 32.2), [(1.6, 0), (1.6, .6), (.45, 1.0), (.3, 5.4), (0, 5.5)], s["accent"], 12)
        flag(m, (0.1, 0, 37.2), (.90, .28, .24))
    elif home == "dd":
        roof(m, home, depth, (.80, .36, .28), "planks")
        m.box("planks", (-WIDE, -.5, 22.6), (WIDE, 0, 23.8), s["trim"], 8, .1)
        for sign in (-1, 1):
            m.box("planks", (sign * 19.4 - .6, -.5, 0), (sign * 19.4 + .6, 0, 23), s["trim"], 8, .1)
        porthole(m, (0, -.1, 28.4), 2.1, s["trim"], (.20, .38, .60))
    elif home == "dg":
        rnd = random.Random(11)
        for i in range(27):
            x = -19.5 + i * 1.5
            z = top_of(home, x)
            m.ball((x, rnd.uniform(-.5, .9), z - .5 + rnd.uniform(-.2, .3)), (rnd.uniform(1.3, 1.9), 1.5, rnd.uniform(1.1, 1.6)), tone(s["wall"], rnd.uniform(.84, 1.16)), 9, 6, "leaves")
            if i % 3 == 1:
                flower(m, (x + .4, -1.8, z - .3), 1.15, [(1, 1, 1), s["accent"], (1.0, .84, .28), (.80, .66, 1.0)][i // 3 % 4], (.98, .76, .20) if i // 3 % 4 != 2 else (.72, .38, .16))
        for i in range(16):
            x = -19.0 + i * 1.1 if i < 8 else 11.4 + (i - 8) * 1.1
            m.ball((x, -.4, .5), (1.0, .9, .9), tone(s["dark"], rnd.uniform(.95, 1.3)), 8, 5, "leaves")
    elif home == "mm":
        cornice(m, home, s["trim"], 1.4, 1.2)
        cornice(m, home, s["accent"], .8, .8, drop=1.5)
        for i in range(5):    # a stave runs behind the sign
            z = 21.6 + i * .62
            for a, b in ((-20.0, -11.9), (11.9, 20.0)):
                m.box("plain", (a, -.16, z), (b, 0, z + .16), s["dark"], 4)
        for x, z, k in ((-13.3, 23.2, .8), (18.2, 23.9, .8)):
            note(m, (x, -.35, z), k * 1.5, s["dark"])
        for i in range(12):
            x = -18.7 + i * 3.4
            m.ball((x, -1.6, top_of(home, x) - .45), .42, (1.0, .97, .78), 8, 5)
    elif home == "br":
        rnd = random.Random(5)
        for a, b in ((-20, -14.5), (-14.5, -9), (-9, 9), (9, 14.5), (14.5, 20)):
            z = top_of(home, (a + b) / 2)
            count = max(int((b - a) / 2.2), 2)
            for i in range(count):
                x = a + (b - a) * (i + .5) / count
                m.ball((x, rnd.uniform(-.2, .3), z + .1), ((b - a) / count * .85, 1.9, rnd.uniform(.9, 1.35)), (1, 1, 1), 10, 7)
            for i in range(int((b - a) * 1.1)):
                x = a + .45 + i / 1.1
                size = rnd.uniform(.7, 2.0)
                m.lathe("plain", (x, -.7, z - .35), [(0, -size), (.12, -size * .55), (.27, 0)], (.88, .97, 1.0), 6)
        for sign in (-1, 1):
            m.ball((sign * 18.6, -.8, .2), (2.6, 1.6, 1.5), (1, 1, 1), 12, 7)
    elif home == "dl":
        cornice(m, home, s["trim"], 1.3, 1.2)
        rnd = random.Random(9)
        for x, z, k in ((-18.0, 22.6, .7), (-12.9, 20.6, .55), (12.9, 21.6, .7), (18.2, 20.4, .55), (-7.4, 27.0, .7), (7.6, 27.2, .6), (-2.6, 25.7, .45), (3.0, 25.9, .5)):
            star(m, (x, -.05, z), k, (1.0, .92, .56), 5, rnd.uniform(-.3, .3))
        for sign in (-1, 1):
            for off, z, r in ((-1.9, 25.7, 1.6), (0, 26.4, 2.1), (1.7, 25.7, 1.5)):
                m.ball((sign * 17.4 + off, -.3, z), (r, 1.3, r * .75), (.82, .86, 1.0), 12, 7)
        moon(m, (.6, -.3, 33.7), 2.5, (1.0, .92, .56))
    else:
        cornice(m, home, s["trim"], 1.3, 1.2)
        for row in range(2):
            for i in range(26):
                if (i + row) % 2:
                    m.box("plain", (-13 + i, -.9, 25.0 + row), (-12 + i, 0, 26.0 + row), (.13, .13, .15), 4)
                else:
                    m.box("plain", (-13 + i, -.9, 25.0 + row), (-12 + i, 0, 26.0 + row), (.97, .97, .97), 4)
        for x in (-11.5, 11.5):
            m.lathe("plain", (x, 0, 28.2), [(.5, 0), (.25, .6), (.22, 5.0), (0, 5.1)], (.86, .88, .92), 10)
            flag(m, (x + .1, 0, 33.0), s["accent"] if x > 0 else s["trim"])


def flag(m, at, color):
    top, low = [], []
    for i in range(7):
        t = i / 6
        wave = math.sin(t * 5.0) * .35 * t
        top.append(add(at, (t * 4.4, wave, -.35 * t)))
        low.append(add(at, (t * 4.4, wave, -2.6 + 1.9 * t)))
    for i in range(6):
        p = [low[i], low[i + 1], top[i + 1], top[i]]
        for n in ((0, -1, 0), (0, 1, 0)):
            m.flat("plain", p, n, tone(color, 1.0 - .12 * (i % 2)))


def porthole(m, at, size, rim, glass):
    m.ring(at, size, size * .22, rim, 24, 8)
    m.lathe("plain", at, [(0, -.12), (size, -.1)], glass, 20, (1, 1), "y")
    for i in range(8):
        a = math.tau * i / 8
        m.ball((at[0] + math.cos(a) * size, at[1] - size * .2, at[2] + math.sin(a) * size), .17, tone(rim, .7), 6, 4)


def roof(m, home, depth, color, pic):
    """Two slopes of shingles that hang over the front."""
    for sign in (-1, 1):
        rows = 9
        for r in range(rows):
            a, b = r / rows, (r + 1) / rows
            x0, x1 = sign * (WIDE + 1.2) * (1 - a), sign * (WIDE + 1.2) * (1 - b)
            z0, z1 = top_of(home, 0) - abs(x0) * .52, top_of(home, 0) - abs(x1) * .52
            tint = tone(color, .92 + .16 * (r % 2))
            m.flat(pic, [(x0, -2.2, z0 + .75), (x1, -2.2, z1 + .45), (x1, depth, z1 + .45), (x0, depth, z0 + .75)], (sign * .46, 0, .89), tint, 6)
            m.flat(pic, [(x0, -2.2, z0), (x0, depth, z0), (x0, depth, z0 + .75), (x0, -2.2, z0 + .75)], (sign, 0, 0), tone(tint, .7), 6)
        x0 = sign * (WIDE + 1.2)
        zt, ze = top_of(home, 0), top_of(home, 0) - (WIDE + 1.2) * .52
        m.flat("planks", [(x0, -2.2, ze - 1.3), (0, -2.2, zt - 1.3), (0, -2.2, zt + .5), (x0, -2.2, ze + .7)], (0, -1, 0), STYLE[home]["trim"], 6)
        m.flat("planks", [(x0, -2.2, ze - 1.3), (0, -2.2, zt - 1.3), (0, 0, zt - 1.3), (x0, 0, ze - 1.3)], (-sign * .5, 0, -1), tone(STYLE[home]["trim"], .6), 6)


# ---------------------------------------------------------------- the shaft
def shaft(m, home, to, end):
    """In for ten feet, then right around the inner corner, and into the dark.

    The floor is the old one, so the walls have to turn where it turns."""
    a, b = STYLE[home], STYLE[to]
    profile = list(reversed(outline(0.0, 12)))
    sections = []
    for y in (0.0, 2.0, 4.0, 6.0, 8.0, TURN):
        sections.append(([(x, y, z) for x, z in profile], y))
    pivot = (HALF, TURN)
    for i in range(1, 11):
        t = math.pi / 2 * i / 10
        line = []
        for x, z in profile:
            r = pivot[0] - x
            line.append((pivot[0] - math.cos(t) * r, pivot[1] + math.sin(t) * r * DEEP, z))
        sections.append((line, TURN + HALF * t))
    for step in (.34, .67, 1.0):
        x = HALF + (end - HALF) * step
        sections.append(([(x, p[1], p[2]) for p in sections[15][0]], TURN + HALF * math.pi / 2 + (end - HALF) * step))
    total = sections[-1][1]
    travel = [0.0]
    for p, q in zip(profile, profile[1:]):
        travel.append(travel[-1] + math.hypot(q[0] - p[0], q[1] - p[1]))
    change = TURN + .1
    for i in range(len(sections) - 1):
        (pa, da), (pb, db) = sections[i], sections[i + 1]
        pic = a["lining"] if da < change else b["lining"]
        def tint(d, z):
            k = min(max((d - change + 2.5) / 5.0, 0.0), 1.0)
            glow = max(1.0 - max(d - 6.0, 0.0) / (total * .92), 0.0) ** 1.1
            return tone(mix(a["lining_tint"], b["lining_tint"], k), glow * (.84 + .16 * min(z / 9.0, 1.0)))
        for k in range(len(profile) - 1):
            p = [pa[k], pa[k + 1], pb[k + 1], pb[k]]
            inside = mul(add(add(p[0], p[1]), add(p[2], p[3])), .25)
            hub = (mix(pa[0], pa[-1], .5), mix(pb[0], pb[-1], .5))
            n = unit(sub(add(mul(add(hub[0], hub[1]), .5), (0, 0, min(inside[2], 5.0))), inside))
            width = lambda j: math.hypot(pa[j][0] - pb[j][0], pa[j][1] - pb[j][1])
            m.quad(pic, p, [n] * 4, [(da / 8, -travel[k] / 8), (da / 8, -travel[k + 1] / 8), (db / 8, -travel[k + 1] / 8), (db / 8, -travel[k] / 8)],
                   [tint(da, p[0][2]), tint(da, p[1][2]), tint(db, p[2][2]), tint(db, p[3][2])], False)
    # The old floor stops a little short of the inside corner. This one is just
    # under it, so the gap is dark ground and not sky.
    for i in range(5, len(sections) - 1):
        (pa, da), (pb, db) = sections[i], sections[i + 1]
        shade = [max(1.0 - max(d - 6.0, 0.0) / (total * .92), 0.0) * .5 for d in (da, db)]
        m.flat("stucco", [add(q, (0, 0, -.06)) for q in (pa[0], pa[-1], pb[-1], pb[0])], (0, 0, 1), [tone(b["lining_tint"], k) for k in (shade[0], shade[0], shade[1], shade[1])], 8, False)
    last = sections[-1][0]
    for k in range(len(last) - 1):
        m.tri("plain", (add(mix(last[0], last[-1], .5), (0, 0, 4)), last[k], last[k + 1]), ((-1, 0, 0),) * 3, [(0, 0)] * 3, [(0, 0, 0)] * 3, False)
    low = mix(last[0], last[-1], .5)
    m.tri("plain", (add(low, (0, 0, 4)), last[0], last[-1]), ((-1, 0, 0),) * 3, [(0, 0)] * 3, [(0, 0, 0)] * 3, False)
    ribs(m, home, sections[1][0], 1.0)
    ribs(m, to, sections[5][0], .92)
    ribs(m, to, sections[9][0], .68)
    ribs(m, to, sections[13][0], .44)
    # The corner the shaft turns around, so the right wall has an end to see.
    post = tone(b["trim"] if to != "br" else b["column"], .95)
    m.lathe("plain", (HALF + .25, TURN + .1, 0), [(1.55, 0), (1.55, .8), (1.15, 1.1), (1.15, 9.3), (1.5, 9.7), (1.5, 11.2)], post, 14)
    lamps(m, to, 3.2)


def ribs(m, place, line, light):
    """A frame across the shaft, standing in from the wall by half a foot."""
    s = STYLE[place]
    middle = mix(line[0], line[-1], .5)
    across = unit(sub(line[-1], line[0]))
    ahead = cross((0, 0, 1), across)
    def shrink(p, k): return (middle[0] + (p[0] - middle[0]) * k, middle[1] + (p[1] - middle[1]) * k, p[2] * (1.0 if p[2] < 9.9 else .955))
    tint = tone(s["trim"] if place != "br" else s["column"], light)
    for i in range(len(line) - 1):
        p, q = line[i], line[i + 1]
        a, b = shrink(p, .945), shrink(q, .945)
        for side in (-.45, .45):
            off = mul(ahead, side)
            m.flat("plain", [add(p, off), add(q, off), add(b, off), add(a, off)], off, tone(tint, .82), 6, False)
        inward = sub(add(middle, (0, 0, min(p[2], 5))), p)
        m.flat("plain", [add(a, mul(ahead, -.45)), add(b, mul(ahead, -.45)), add(b, mul(ahead, .45)), add(a, mul(ahead, .45))], inward, tint, 6, False)


def lamps(m, to, y):
    """A pair of lamps in the colors of the far side."""
    s = STYLE[to]
    glow = {"tt": (1.0, .92, .56), "dd": (1.0, .86, .50), "dg": (1.0, .80, .88), "mm": (1.0, .72, .92), "br": (.80, .95, 1.0), "dl": (.84, .84, 1.0), "gs": (1.0, .94, .60), "ff": (1.0, .88, .50)}[to]
    for sign in (-1, 1):
        x = sign * (HALF - .75)
        m.box("plain", (min(x, sign * HALF), y - .12, 7.5), (max(x, sign * HALF), y + .12, 7.75), s["dark"], 4)
        m.lathe("plain", (x, y, 6.2), [(.18, 0), (.42, .12), (.42, .2), (.0, .22)], s["dark"], 8)
        m.ball((x, y, 6.85), (.40, .40, .52), glow, 10, 7)
        m.lathe("plain", (x, y, 7.25), [(.46, 0), (.18, .35), (0, .4)], s["dark"], 8)


# ---------------------------------------------------------------- pictures
def png(path, size, pixel):
    rows = b""
    for y in range(size):
        rows += b"\0" + bytes(min(max(int(v * 255), 0), 255) for x in range(size) for v in pixel(x / size, y / size))
    def chunk(kind, data): return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    with open(path, "wb") as out:
        out.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b""))


def noise(seed, cells):
    """Soft noise that repeats."""
    rnd = random.Random(seed)
    field = [[rnd.random() for _ in range(cells)] for _ in range(cells)]
    def at(u, v):
        x, y = u * cells, v * cells
        i, j = int(x) % cells, int(y) % cells
        fx, fy = x - int(x), y - int(y)
        fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
        a, b = field[j][i], field[j][(i + 1) % cells]
        c, d = field[(j + 1) % cells][i], field[(j + 1) % cells][(i + 1) % cells]
        return (a + (b - a) * fx) * (1 - fy) + (c + (d - c) * fx) * fy
    return at


def smooth(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


def pictures():
    soft, fine, blot = noise(1, 8), noise(2, 32), noise(3, 5)
    gray = lambda v: (v, v, v)

    def tiles(cols, rows, gap, seed, shift=.5):
        rnd = random.Random(seed)
        tone_of = [[rnd.uniform(.86, 1.0) for _ in range(cols)] for _ in range(rows)]
        def at(u, v):
            r = int(v * rows) % rows
            x = (u * cols + (shift if r % 2 else 0.0)) % cols
            c = int(x) % cols
            fx, fy = x - int(x), v * rows - int(v * rows)
            edge = min(min(fx, 1 - fx) * rows / cols * (cols / rows) / 1.0 * (1.0 / cols), min(fy, 1 - fy) * (1.0 / rows))
            light = .05 * (smooth(.75, 1.0, 1 - fy) - smooth(.75, 1.0, fy))
            return tone_of[r][c] + light, smooth(gap * .4, gap, edge)
        return at

    bricks = tiles(4, 8, .016, 4)
    def brick(u, v):
        face, k = bricks(u, v)
        value = face - .06 * fine(u, v)
        return tuple(c * (1 - k) + value * k for c in (.80, .74, .66))

    cubes = tiles(2, 4, .022, 6)
    def ice(u, v):
        face, k = cubes(u, v)
        streak = .08 * smooth(.62, .8, soft((u + v) % 1.0, (v - u) % 1.0))
        value = min(face - .05 * blot(u, v) + streak, 1.0)
        return tuple(c * (1 - k) + value * k for c in (.66, .78, .90))

    def planks(u, v):
        row = int(v * 6)
        f = v * 6 - row
        grain = .5 + .5 * math.sin((f * 3 + 1.4 * soft(u, (row * .17 + f * .06) % 1.0)) * math.tau)
        value = (.90, .97, .87, .94, .99, .89)[row] - .07 * grain - .04 * fine(u, v)
        return gray(value * (.62 + .38 * smooth(0.0, .09, min(f, 1 - f))))

    def stucco(u, v): return gray(.965 - .07 * soft(u, v) - .035 * fine(u, v))

    rnd = random.Random(12)
    leaf_list = [(rnd.random(), rnd.random(), rnd.uniform(0, math.tau), rnd.uniform(.055, .085), rnd.uniform(.72, 1.0)) for _ in range(190)]
    size = 256
    canvas = [[.46] * size for _ in range(size)]
    for x, y, turn, long, light in leaf_list:
        reach = int(long * size) + 1
        for j in range(-reach, reach + 1):
            for i in range(-reach, reach + 1):
                du, dv = i / size, j / size
                along_leaf = (du * math.cos(turn) + dv * math.sin(turn)) / long
                side = (-du * math.sin(turn) + dv * math.cos(turn)) / (long * .46)
                if along_leaf ** 2 + abs(side) ** 1.5 < 1.0:
                    rim = along_leaf ** 2 + abs(side) ** 1.5
                    value = light * (1.0 - .20 * rim ** 3) - (.13 if abs(side) < .10 else 0.0) + .05 * side
                    canvas[int(y * size + j) % size][int(x * size + i) % size] = value
    def leaves(u, v):
        value = canvas[int(v * size) % size][int(u * size) % size]
        return (value * .97, value, value * .90)

    def quilt(u, v):
        p, q = (u + v) * 3 % 1.0, (u - v) * 3 % 1.0
        puff = math.sin(p * math.pi) * math.sin(q * math.pi)
        button = smooth(.05, .10, math.hypot(min(p, 1 - p), min(q, 1 - q)))
        return gray((.70 + .30 * puff ** .55 - .02 * fine(u, v)) * (.72 + .28 * button))

    for name, draw in (("brick", brick), ("ice", ice), ("planks", planks), ("stucco", stucco), ("leaves", leaves), ("quilt", quilt)):
        png(os.path.join(OUT, name + ".png"), size, draw)


def build(kind, home, to):
    m = Model()
    depth, end = KINDS[kind]
    front(m, home, depth)
    dress(m, home, depth)
    x, z = columns(m, home)
    ring_of(m, to)
    for sign in (-1, 1):
        ornament(m, to, (x * sign, -.9, z))
    shaft(m, home, to, end)
    return m


def main():
    os.makedirs(OUT, exist_ok=True)
    pictures()
    for kind, pairs in PAIRS.items():
        for home, to in pairs:
            path = os.path.join(OUT, "%s_%s_%s.glb" % (kind, home, to))
            count = build(kind, home, to).save(path)
            print("%-20s %5d triangles %4d KB" % (os.path.basename(path), count, os.path.getsize(path) // 1024))


if __name__ == "__main__":
    main()
