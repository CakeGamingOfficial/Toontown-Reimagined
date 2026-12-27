"""Builds the Toon HQ, Gag Shop, Clothing Store and Doodle Shop rooms, one look for each playground.

    python tools/build_interiors.py

Writes assets/interiors/themed/*.glb. A room keeps the original's floor plan to
the inch: the doors, the steps, the pit, the blackboards, Goofy's sign and the
places the Toons stand are measured from it. Everything around them is new.

hq_XX.glb is the room and hq_XX_props.glb is what was added to it, which has to
be solid. The HQ's own walls and steps stay solid through the original's
collision. The shops are one model each, and all of it is solid. The Doodle Shops
keep the original's aquarium, bowls and pictures.

x is right, y is into the room and z is up, the way the originals are.
scenes/interiors/themed_room.gd puts these in place.
"""
import math
import os
import random
import sys

import build_tunnels as kit
from build_landmark_tunnels import curve, log
from build_tunnels import Model, add, cross, flower, mix, moon, mul, note, snowflake, star, sub, tone, unit

OUT = os.path.join(os.path.dirname(kit.OUT), "interiors", "themed")
PICTURES = "../../tunnels/"
TAU = math.tau

# wall and low are the two halves of a wall. A picture and its tint each.
LOOK = {
    "tt": dict(wall=("stucco", (1.0, .90, .66)), low=("brick", (.96, .58, .44)), trim=(.24, .66, .62), accent=(.98, .80, .22), floor=("planks", (.92, .66, .44)),
               top=("stucco", (.80, .92, 1.0)), wood=(.80, .50, .30), soft=(.90, .28, .24), rise=4.0, scope=(.62, .86, .84)),
    "dd": dict(wall=("planks", (.66, .82, .92)), low=("planks", (.94, .92, .86)), trim=(.86, .30, .26), accent=(.96, .84, .54), floor=("planks", (.80, .62, .46)),
               top=("planks", (.86, .90, .92)), wood=(.62, .43, .29), soft=(.22, .42, .70), rise=5.0, scope=(.96, .78, .42)),
    "dg": dict(wall=("stucco", (.84, .95, .70)), low=("leaves", (.56, .86, .42)), trim=(.98, .96, .90), accent=(1.0, .60, .76), floor=("stucco", (.80, .62, .44)),
               top=("leaves", (.66, .92, .52)), wood=(.94, .92, .84), soft=(.98, .58, .74), rise=6.0, scope=(.66, .90, .56)),
    "mm": dict(wall=("stucco", (.95, .74, .94)), low=("stucco", (.60, .44, .84)), trim=(1.0, .84, .38), accent=(.98, .42, .62), floor=("planks", (.70, .46, .62)),
               top=("stucco", (.99, .86, .62)), wood=(.46, .30, .58), soft=(.98, .42, .62), rise=4.5, scope=(1.0, .84, .42)),
    "br": dict(wall=("ice", (.76, .91, 1.0)), low=("ice", (.56, .78, .97)), trim=(.96, .99, 1.0), accent=(.36, .62, .92), floor=("ice", (.90, .96, 1.0)),
               top=("ice", (.80, .93, 1.0)), wood=(.66, .84, .98), soft=(.30, .56, .88), rise=12.0, scope=(.70, .90, 1.0)),
    "dl": dict(wall=("quilt", (.60, .54, .90)), low=("quilt", (.40, .38, .72)), trim=(.98, .88, .52), accent=(.74, .86, 1.0), floor=("quilt", (.48, .60, .88)),
               top=("stucco", (.24, .22, .48)), wood=(.44, .38, .68), soft=(.96, .82, .92), rise=6.0, scope=(.86, .80, 1.0)),
    "ff": dict(wall=("planks", (.90, .26, .20)), low=("planks", (.97, .94, .86)), trim=(.97, .94, .86), accent=(1.0, .78, .18), floor=("planks", (.86, .68, .44)),
               top=("timber", (.76, .56, .36)), wood=(.70, .47, .27), soft=(.30, .56, .30), rise=7.0, scope=(.92, .90, .84)),
}

HQ = [(-17, -13), (7, -13), (7, -2.9), (26, 17.5), (39.2, 17.5), (39.2, 42.2), (26, 42.2), (7, 63.1), (7, 73), (-17, 73),
      (-17, 63.1), (-37.5, 42.1), (-47.5, 42.1), (-47.5, 17.6), (-37.5, 17.6), (-17, -2.9)]
PIT = [(-14.6, 4.5), (4.2, 4.5), (18.4, 20.5), (18.4, 39.2), (4.2, 55.6), (-14.6, 55.6), (-29.7, 39.2), (-29.7, 20.6)]
GAG = [(-5, -4), (5, -4), (5, 0), (15, 0), (15, 28), (-15, 28), (-15, 0), (-5, 0)]


# ---------------------------------------------------------------- helpers
def put(m, part, at, angle=0.0, size=1.0):
    """Adds a piece that was made facing -y, turned and moved."""
    c, s = math.cos(angle), math.sin(angle)
    spin = lambda v: (v[0] * c - v[1] * s, v[0] * s + v[1] * c, v[2])
    for pic, tris in part.parts.items():
        m.parts.setdefault(pic, []).extend((add(mul(spin(p), size), at), spin(n), uv, color) for p, n, uv, color in tris)


def facing(n):
    """The turn that points a piece's front along n."""
    return math.atan2(n[0], -n[1])


def ray(shape, hub, angle):
    """How far the outline is from the hub in one direction."""
    d = (math.cos(angle), math.sin(angle))
    far = 0.0
    for a, b in zip(shape, shape[1:] + shape[:1]):
        e = (b[0] - a[0], b[1] - a[1])
        det = d[0] * -e[1] + d[1] * e[0]
        if abs(det) < 1e-9:
            continue
        w = (a[0] - hub[0], a[1] - hub[1])
        t = (w[0] * -e[1] + w[1] * e[0]) / det
        u = (d[0] * w[1] - d[1] * w[0]) / det
        if t > 0 and -1e-6 <= u <= 1 + 1e-6:
            far = max(far, t)
    return far


def spokes(hub, *shapes):
    """Directions to every corner, and enough between them."""
    marks = {i / 72 * TAU for i in range(72)}
    for shape in shapes:
        for x, y in shape:
            a = math.atan2(y - hub[1], x - hub[0]) % TAU
            marks |= {(a - 1e-4) % TAU, (a + 1e-4) % TAU}
    return sorted(marks)


def spread(m, pic, color, hub, inner, outer, z, scale, dim=.70, grow=True):
    """A floor between two outlines, darker along the walls."""
    marks = spokes(hub, outer, *([inner] if inner else []))
    cuts = (0.0, .45, .8, 1.0)
    for a, b in zip(marks, marks[1:] + [marks[0] + TAU]):
        if b - a < 1e-7:
            continue
        ends = []
        for ang in (a, b):
            far = ray(outer, hub, ang) + (.12 if grow else 0)
            near = ray(inner, hub, ang) if inner else 0.0
            ends.append((ang, near, far))
        for u, v in zip(cuts, cuts[1:]):
            p = [(hub[0] + math.cos(g) * (n + (f - n) * t), hub[1] + math.sin(g) * (n + (f - n) * t), z)
                 for (g, n, f), t in ((ends[0], u), (ends[1], u), (ends[1], v), (ends[0], v))]
            shade = [tone(color, 1.0 if t < .7 else dim + .2 if t < .9 else dim) for t in (u, u, v, v)]
            m.quad(pic, p, [(0, 0, 1)] * 4, [(q[0] / scale, q[1] / scale) for q in p], shade, False)


def dome(m, pic, color, hub, outer, z, rise, scale, night=False):
    """A vaulted ceiling. Its edge sits on the walls."""
    marks = spokes(hub, outer)
    rings = [math.sin(math.pi / 2 * i / 9) for i in range(10)]
    for a, b in zip(marks, marks[1:] + [marks[0] + TAU]):
        if b - a < 1e-7:
            continue
        fa, fb = ray(outer, hub, a) + .12, ray(outer, hub, b) + .12
        for i, (u, v) in enumerate(zip(rings, rings[1:])):
            p = [(hub[0] + math.cos(g) * f * t, hub[1] + math.sin(g) * f * t, z + rise * math.sqrt(max(1 - t * t, 0)))
                 for g, f, t in ((a, fa, u), (b, fb, u), (b, fb, v), (a, fa, v))]
            shade = [tone(color, k) for k in ((1.0 - .24 * u ** 3,) * 2 + (1.0 - .24 * v ** 3,) * 2)]
            around = (a + b) / 2
            n = unit((-math.cos(around) * u, -math.sin(around) * u, -1.0))
            wrap = 16 / TAU
            uv = [(a * wrap, i * .42), (b * wrap, i * .42), (b * wrap, i * .42 + .42), (a * wrap, i * .42 + .42)] if pic == "ice" else [(q[0] / scale, q[1] / scale) for q in p]
            m.quad(pic, p, [n] * 4, uv, shade, False)


def side(a, b, back=.06):
    """A wall's length, its inward direction and its two ends moved out a hair."""
    long = math.hypot(b[0] - a[0], b[1] - a[1])
    n = (-(b[1] - a[1]) / long, (b[0] - a[0]) / long, 0.0)
    # Each end runs on as far as the wall moved out, so the corners still meet.
    e = ((b[0] - a[0]) / long * back, (b[1] - a[1]) / long * back)
    return long, n, (a[0] - n[0] * back - e[0], a[1] - n[1] * back - e[1]), (b[0] - n[0] * back + e[0], b[1] - n[1] * back + e[1])


def walls(m, look, shape, tall, low, step=5.0, base=0.0, skip=()):
    for i, (a, b) in enumerate(zip(shape, shape[1:] + shape[:1])):
        if i in skip:
            continue
        long, n, a, b = side(a, b)
        count = max(int(long / step), 1)
        # A wall that turns away from the lamps is a little darker.
        turn = .93 + .07 * n[1] * .6 + .03 * n[0]
        for k in range(count):
            u, v = k / count, (k + 1) / count
            p, q = mix(a, b, u), mix(a, b, v)
            for (pic, color), z0, z1 in ((look["low"], base, base + low), (look["wall"], base + low, tall)):
                cut = [z0, z0 + (z1 - z0) * .22, z1 - (z1 - z0) * .22, z1]
                for j, (za, zb) in enumerate(zip(cut, cut[1:])):
                    k0, k1 = ((.80, .97), (.97, 1.0), (1.0, .86))[j]
                    pts = [(p[0], p[1], za), (q[0], q[1], za), (q[0], q[1], zb), (p[0], p[1], zb)]
                    m.quad(pic, pts, [n] * 4, [(u * long / 8, -za / 8), (v * long / 8, -za / 8), (v * long / 8, -zb / 8), (u * long / 8, -zb / 8)],
                           [tone(color, turn * k0), tone(color, turn * k0), tone(color, turn * k1), tone(color, turn * k1)], False)


def rail_along(m, pic, shape, z, tall, deep, color, gaps=()):
    """A moulding around the room. gaps are (wall, from, to) in feet."""
    for i, (a, b) in enumerate(zip(shape, shape[1:] + shape[:1])):
        long, n, _, _ = side(a, b)
        cut = [g for g in gaps if g[0] == i]
        runs = [(0.0, long)] if not cut else [(0.0, cut[0][1]), (cut[0][2], long)]
        for s, e in runs:
            if e - s < .05:
                continue
            part = Model()
            part.box(pic, (-(e - s) / 2, -deep, 0), ((e - s) / 2, .1, tall), color, 6, min(deep, tall) * .3)
            spot = mix(a, b, (s + e) / 2 / long)
            put(m, part, (spot[0], spot[1], z), facing(n))


def stations(shape, every, inset=0.0, skip=()):
    """Evenly spaced spots along the walls, each with the way the wall faces."""
    out = []
    for i, (a, b) in enumerate(zip(shape, shape[1:] + shape[:1])):
        if i in skip:
            continue
        long, n, _, _ = side(a, b)
        count = max(int(round(long / every)), 1)
        for k in range(count):
            spot = mix(a, b, (k + .5) / count)
            out.append(((spot[0] + n[0] * inset, spot[1] + n[1] * inset), n, i, (k + .5) / count * long, long / count))
    return out


# ---------------------------------------------------------------- pieces every theme has
def pillar(code, tall):
    """Stands in a corner. Made around the origin."""
    m, look = Model(), LOOK[code]
    if code == "br":
        rnd, z = random.Random(4), 0.0
        while z < tall - .1:
            high = min(2.2, tall - z)
            w = 1.25 + rnd.uniform(-.1, .12)
            m.box("ice", (-w, -w, z), (w, w, z + high), tone(look["low"][1], rnd.uniform(1.0, 1.18)), 5, .18)
            z += high
        m.ball((0, 0, .1), (2.2, 2.2, .9), (1, 1, 1), 14, 7)
    elif code == "mm":
        seg = tall / 4
        for i in range(4):
            tint = (look["accent"], (.42, .78, .86), look["low"][1], (.98, .66, .34))[i]
            m.lathe("plain", (0, 0, i * seg), [(1.2, 0), (1.45, .1), (1.45, .5), (1.22, .55), (1.22, seg - .55), (1.45, seg - .5), (1.45, seg - .1), (1.2, seg)],
                    lambda r, c, t=tint: look["trim"] if r in (0, 1, 2, 5, 6, 7) else t, 18)
            for k in range(10):
                a, b = TAU * k / 10, TAU * (k + 1) / 10
                za, zb = i * seg + (.7 if k % 2 else seg - .7), i * seg + (seg - .7 if k % 2 else .7)
                m.tube([(math.cos(a) * 1.27, math.sin(a) * 1.27, za), (math.cos(b) * 1.27, math.sin(b) * 1.27, zb)], .07, (1, 1, .96), 5)
    elif code == "dd":
        m.lathe("timber", (0, 0, 0), [(1.3, 0), (1.2, tall * .5), (1.15, tall)], look["wood"], 14, (2, tall / 5))
        for z in (tall * .14, tall * .72):
            for k in range(4):
                m.tube([(math.cos(TAU * i / 16) * 1.36, math.sin(TAU * i / 16) * 1.36, z + k * .42) for i in range(17)], .23, (.93, .84, .64) if k % 2 else (.82, .69, .48), 6)
    elif code == "dg":
        for x, y in ((-.9, -.9), (.9, -.9), (-.9, .9), (.9, .9)):
            m.box("planks", (x - .2, y - .2, 0), (x + .2, y + .2, tall), look["trim"], 6, .06)
        path = [(math.cos(i * .62) * 1.25, math.sin(i * .62) * 1.25, tall * i / 40) for i in range(41)]
        m.tube(path, .20, (.36, .62, .24), 6)
        for i in range(3, 41, 6):
            p = path[i]
            m.ball((p[0] * 1.05, p[1] * 1.05, p[2]), (.62, .62, .42), (.46, .80, .32), 8, 5, "leaves")
            bloom = Model()
            flower(bloom, (0, 0, 0), .62, [(1, 1, 1), look["accent"], (1.0, .86, .32)][i // 4 % 3], (.98, .74, .18))
            put(m, bloom, (p[0] * 1.35, p[1] * 1.35, p[2] + .3), facing(unit((p[0], p[1], 0))))
    elif code == "dl":
        rows, count = [], max(int(tall / 2.6), 3)
        for i in range(count):
            z, h = tall * i / count, tall / count
            rows += [(1.05, z), (1.42, z + h * .3), (1.45, z + h * .6), (1.05, z + h)]
        m.lathe("quilt", (0, 0, 0), rows, lambda r, c: tone(look["low"][1], 1.45 if (r // 4) % 2 else 1.15), 16, (4, tall / 3))
        m.lathe("plain", (0, 0, 0), [(1.7, 0), (1.7, .5), (1.2, .9)], look["trim"], 16)
        m.lathe("plain", (0, 0, tall - 1.0), [(1.1, 0), (1.7, .4), (1.7, 1.0)], look["trim"], 16)
    elif code == "ff":
        m.box("timber", (-.85, -.85, 0), (.85, .85, tall), look["wood"], 7, .12)
        for z in (1.0, tall - 2.4):
            m.box("plain", (-.95, -.95, z), (.95, .95, z + .3), (.30, .30, .33), 5, .05)
        for sx in (-1, 1):
            m.tube([(0, 0, tall - 3.6), (sx * 2.8, 0, tall - .5)], .34, tone(look["wood"], .92), 6, "timber")
    else:
        m.box("stucco", (-1.6, -1.6, 0), (1.6, 1.6, 1.2), look["trim"], 6, .15)
        m.box("brick", (-1.25, -1.25, 1.2), (1.25, 1.25, tall - 1.3), look["low"][1], 6)
        m.box("stucco", (-1.55, -1.55, tall - 1.3), (1.55, 1.55, tall), look["trim"], 6, .15)
    return m


def fence(code, a, b):
    """A railing from one post to another, on the floor."""
    m, look = Model(), LOOK[code]
    long = math.hypot(b[0] - a[0], b[1] - a[1])
    ahead = ((b[0] - a[0]) / long, (b[1] - a[1]) / long)
    spot = lambda t, z: (a[0] + ahead[0] * long * t, a[1] + ahead[1] * long * t, z)
    count = int(long / 1.55)
    for t in (0.0, 1.0):
        x, y, _ = spot(t, 0)
        if code == "br":
            m.box("ice", (x - .8, y - .8, 0), (x + .8, y + .8, 2.6), look["low"][1], 4, .14)
            m.ball((x, y, 3.0), .78, (1, 1, 1), 14, 9)
        elif code == "dd":
            m.lathe("timber", (x, y, 0), [(.78, 0), (.72, 2.7), (.55, 2.95), (0, 3.0)], look["wood"], 12, (2, 1))
            m.tube([(x + math.cos(TAU * i / 14) * .82, y + math.sin(TAU * i / 14) * .82, 2.2) for i in range(15)], .16, (.95, .88, .68), 6)
        elif code == "mm":
            m.lathe("plain", (x, y, 0), [(.7, 0), (.85, .1), (.85, .4), (.7, .5), (.7, 2.2), (.85, 2.3), (.85, 2.6), (.7, 2.7), (0, 2.75)],
                    lambda r, c: look["trim"] if r in (0, 1, 2, 5, 6, 7) else look["accent"], 16)
        elif code == "dl":
            m.lathe("quilt", (x, y, 0), [(.7, 0), (.85, .8), (.6, 1.4), (.85, 2.1), (.6, 2.7)], look["low"][1], 14, (3, 2))
            top = Model()
            star(top, (0, 0, 0), .85, look["trim"], thick=.3)
            for turn in (0, math.pi):
                put(m, top, (x, y, 3.4), math.atan2(ahead[1], ahead[0]) + turn)
        else:
            m.box("timber", (x - .7, y - .7, 0), (x + .7, y + .7, 2.7), look["wood"] if code != "tt" else look["trim"], 5, .1)
            if code == "dg":
                m.ball((x, y, 3.1), (.95, .95, .7), (.50, .84, .36), 10, 6, "leaves")
                for k in range(5):
                    bloom = Model()
                    flower(bloom, (0, 0, 0), .42, (look["accent"], (1, 1, 1))[k % 2], (.98, .76, .2))
                    turn = TAU * k / 5
                    put(m, bloom, (x + math.sin(turn) * .85, y - math.cos(turn) * .85, 3.2), turn)
            elif code == "ff":
                m.box("timber", (x - .85, y - .85, 2.6), (x + .85, y + .85, 2.95), look["trim"], 5, .08)
            else:
                m.ball((x, y, 3.2), .72, look["accent"], 14, 9)
    if code == "dd":     # two sagging ropes
        for z in (1.2, 2.2):
            m.tube([spot(t / 16, z - math.sin(math.pi * (t / 16 * 3 % 1.0)) * .35) for t in range(17)], .17, (.93, .84, .64), 6)
        for t in (1 / 3, 2 / 3):
            m.lathe("timber", spot(t, 0), [(.32, 0), (.30, 2.4), (0, 2.5)], look["wood"], 9)
        return m
    top = {"br": (.96, .99, 1.0), "mm": (.99, .98, .94), "dl": look["trim"], "ff": look["trim"], "dg": look["trim"], "tt": look["trim"]}[code]
    m.tube([spot(t / 4, 2.35) for t in range(5)], .30, top, 8, "ice" if code == "br" else "plain")
    m.tube([spot(t / 4, .35) for t in range(5)], .20, top, 6)
    for i in range(1, count):
        x, y, _ = spot(i / count, 0)
        if code == "br":
            m.lathe("plain", (x, y, .3), [(.10, 0), (.26, .5), (.26, 1.5), (.12, 2.0)], (.80, .93, 1.0), 7)
        elif code == "mm":
            m.box("plain", (x - .34, y - .34, .3), (x + .34, y + .34, 2.2), (.99, .98, .94) if i % 3 else (.17, .14, .22), 4, .06)
        elif code == "dl":
            m.lathe("plain", (x, y, .3), [(.12, 0), (.30, .7), (.12, 1.3), (.24, 1.7), (.12, 2.0)], look["accent"], 8)
        elif code == "ff" and i % 2:
            m.box("timber", (x - .3, y - .3, .3), (x + .3, y + .3, 2.2), look["low"][1], 4, .05)
        else:
            m.lathe("plain", (x, y, .3), [(.14, 0), (.28, .4), (.14, .9), (.28, 1.4), (.14, 2.0)], look["wood"] if code != "tt" else (.98, .94, .84), 8)
    return m


def bar(code, wide, deep, tall):
    """A counter, front toward -y and standing on the floor."""
    m, look = Model(), LOOK[code]
    w, d = wide / 2, deep / 2
    pic, color = {"br": ("ice", look["low"][1]), "dl": ("quilt", look["low"][1]), "dg": ("planks", look["trim"]), "mm": ("plain", look["low"][1]),
                  "ff": ("planks", look["wall"][1]), "dd": ("planks", look["wood"]), "tt": ("brick", look["low"][1])}[code]
    m.box(pic, (-w + .15, -d + .15, 0), (w - .15, d - .15, tall - .3), color, 5, .08)
    m.box({"br": "ice", "ff": "timber", "dd": "timber"}.get(code, "stucco"), (-w, -d, tall - .34), (w, d, tall), look["trim"] if code not in ("dd", "ff") else tone(look["wood"], 1.25), 5, .12)
    m.box("plain", (-w + .05, -d + .05, 0), (w - .05, d - .05, .22), tone(look["trim"], .8), 5, .05)
    n = max(int(wide / 1.7), 2)
    for i in range(n):
        x = -w + wide * (i + .5) / n
        z = (tall - .1) * .5
        if code == "br":
            m.lathe("plain", (x, -d - .02, tall - .36), [(0, -.75 - .3 * (i % 2)), (.08, -.4), (.17, 0)], (.92, .98, 1.0), 6)
            if i % 2:
                snowflake(m, (x, -d + .12, z * .9), .5, (1, 1, 1))
        elif code == "mm":
            for k in range(3):
                kx = x + (k - 1) * wide / n / 3
                m.box("plain", (kx - wide / n / 6.6, -d + .02, .3), (kx + wide / n / 6.6, -d + .2, tall - .4), (.99, .98, .94), 4, .03)
                if k < 2:
                    m.box("plain", (kx + wide / n / 6 - .1, -d - .08, tall * .45), (kx + wide / n / 6 + .1, -d + .1, tall - .4), (.16, .13, .20), 4, .02)
        elif code == "dl":
            star(m, (x, -d + .12, z), .42, look["trim"], thick=.18)
        elif code == "dg":
            flower(m, (x, -d + .1, z), .5, [(1.0, .60, .76), (1.0, .86, .32), (.74, .62, 1.0)][i % 3], (.98, .76, .2))
        elif code == "dd":
            m.ring((x, -d + .08, z), .40, .13, look["accent"], 18, 7)
            m.lathe("plain", (x, -d + .10, z), [(0, 0), (.36, .02)], (.40, .70, .86), 16, (1, 1), "y")
        elif code == "ff":
            m.tube([(x - .7, -d + .08, .35), (x + .7, -d + .08, tall - .45)], .12, look["trim"], 5)
            m.tube([(x + .7, -d + .08, .35), (x - .7, -d + .08, tall - .45)], .12, look["trim"], 5)
        else:
            m.box("stucco", (x - .55, -d + .03, .45), (x + .55, -d + .2, tall - .6), look["accent"] if i % 2 else look["trim"], 5, .08)
    return m


def seat(code, wide):
    """A sofa, wide enough for one or two."""
    m, look = Model(), LOOK[code]
    w = wide / 2
    if code in ("ff",):       # a hay bale with a blanket
        m.box("needles", (-w, -1.3, 0), (w, 1.1, 1.7), (1.0, .84, .40), 3, .22)
        m.box("needles", (-w, .3, 1.6), (w, 1.4, 3.4), (.98, .80, .36), 3, .22)
        for x in (-w * .5, w * .5):
            m.box("plain", (x - .09, -1.34, 0), (x + .09, 1.14, 1.74), (.72, .30, .22), 4)
        for i in range(6):
            m.box("plain", (-w * .8 + i * w * .27, -1.38, .7), (-w * .8 + (i + 1) * w * .27, 1.2, 1.82), look["soft"] if i % 2 else look["trim"], 4, .04)
        return m
    frame = {"br": "ice", "dd": "timber", "dl": "quilt"}.get(code, "plain")
    body = look["low"][1] if code in ("br", "dl") else look["wood"]
    m.box(frame, (-w, -1.2, .35), (w, 1.4, 1.2), body, 4, .16)
    for x in (-w + .35, w - .35):
        for y in (-.9, 1.1):
            m.lathe("plain", (x, y, 0), [(.16, 0), (.26, .36)], tone(look["trim"], .9), 8)
    n = 2 if wide > 4.5 else 1
    for i in range(n):
        x = -w + .55 + (wide - 1.1) * (i + .5) / n
        half = (wide - 1.2) / n / 2
        m.ball((x, -.1, 1.45), (half * 1.12, 1.45, .55), look["soft"] if code != "br" else (1, 1, 1), 16, 8, "stucco")
        m.ball((x, 1.0, 2.6), (half * 1.10, .52, 1.25), tone(look["soft"], 1.08) if code != "br" else (.96, .98, 1.0), 16, 10, "stucco")
    for side_ in (-1, 1):
        x = side_ * (w - .1)
        if code == "mm":       # the arms are drums
            m.lathe("plain", (x, .1, .9), [(.55, 0), (.62, .1), (.62, 1.1), (.55, 1.2), (0, 1.22)], look["trim"], 14)
        else:
            m.tube([(x, -1.25, 1.9), (x, 1.2, 1.95)], .48, body if code in ("br", "dl") else look["soft"], 10, frame if code in ("br", "dl") else "stucco")
            m.box(frame, (x - .32, -1.1, .4), (x + .32, 1.2, 1.7), body, 4, .1)
    return m


def shelf(code):
    """Six feet of gags against a wall."""
    m, look = Model(), LOOK[code]
    pic = {"br": "ice", "dd": "timber", "ff": "timber", "dl": "stucco"}.get(code, "planks")
    color = look["wood"] if code not in ("br", "dg") else look["low"][1] if code == "br" else look["trim"]
    for x in (-2.9, 2.6):
        m.box(pic, (x, -1.3, 0), (x + .3, 1.3, 6.8), color, 5, .06)
    m.box(pic, (-2.8, 1.0, 0), (2.8, 1.3, 6.8), tone(color, .72), 5)
    for z in (.3, 2.1, 3.9, 5.7):
        m.box(pic, (-2.8, -1.3, z), (2.8, 1.3, z + .25), tone(color, 1.08), 5, .05)
    m.box("ice" if code == "br" else "stucco", (-3.2, -1.5, 6.7), (3.2, 1.4, 7.1), look["trim"], 5, .1)
    rnd = random.Random(code)
    bright = [(.94, .34, .28), (1.0, .80, .24), (.36, .68, .92), (.52, .82, .40), (.80, .52, .94), (1.0, .60, .30)]
    for row, z in enumerate((.55, 2.35, 4.15)):
        x = -2.3
        while x < 2.3:
            pick, tint = rnd.randrange(5), rnd.choice(bright)
            if pick == 0:       # a cream pie
                m.lathe("plain", (x + .45, -.2, z), [(.35, 0), (.55, .25), (.50, .3), (.42, .5), (.2, .72), (0, .8)], lambda r, c: (.88, .62, .32) if r < 2 else (1.0, .97, .88), 12)
                m.ball((x + .45, -.2, z + .84), .12, (.88, .16, .18), 8, 5)
                x += 1.25
            elif pick == 1:     # a wrapped box with a ribbon
                m.box("plain", (x, -.7, z), (x + .9, .3, z + .9), tint, 4, .08)
                m.box("plain", (x + .36, -.74, z), (x + .54, .34, z + .94), look["trim"], 4, .02)
                x += 1.1
            elif pick == 2:     # a seltzer bottle
                m.lathe("plain", (x + .35, -.2, z), [(.32, 0), (.34, .7), (.14, 1.0), (.14, 1.2), (0, 1.2)], (.62, .86, .92), 10)
                m.tube([(x + .35, -.2, z + 1.2), (x + .35, -.45, z + 1.3), (x + .35, -.7, z + 1.1)], .07, (.86, .88, .90), 6)
                x += .85
            elif pick == 3:     # a whoopee cushion of a ball
                m.ball((x + .45, -.2, z + .42), .42, lambda r, c, t=tint: t if (c // 3) % 2 else (1, 1, 1), 12, 8)
                x += 1.05
            else:               # books
                for k in range(3):
                    high = rnd.uniform(.9, 1.25)
                    m.box("plain", (x, -.6, z), (x + .24, .4, z + high), rnd.choice(bright), 4, .03)
                    x += .28
                x += .15
    return m


def lamp(code):
    m, look = Model(), LOOK[code]
    glow = (1.0, .95, .70)
    if code == "br":
        m.lathe("ice", (0, 0, 0), [(1.0, 0), (.9, .5), (.25, .8), (.2, 4.2), (.5, 4.5)], look["low"][1], 10, (2, 2))
        m.ball((0, 0, 5.2), .95, (.90, .98, 1.0), 16, 10)
        for k in range(6):
            m.lathe("plain", (math.cos(TAU * k / 6) * .5, math.sin(TAU * k / 6) * .5, 4.4), [(0, -.8), (.14, 0)], (.90, .98, 1.0), 6)
    elif code == "dd":
        m.lathe("timber", (0, 0, 0), [(.9, 0), (.9, .3), (.22, .5), (.18, 4.0)], look["wood"], 10)
        m.lathe("plain", (0, 0, 4.0), [(.55, 0), (.6, .2), (.5, .3)], (.78, .58, .24), 12)
        m.ball((0, 0, 4.8), (.5, .5, .62), glow, 12, 8)
        m.lathe("plain", (0, 0, 5.3), [(.6, 0), (.3, .5), (.1, .8), (0, .8)], (.78, .58, .24), 12)
        for k in range(4):
            a = TAU * k / 4 + .4
            m.tube([(math.cos(a) * .56, math.sin(a) * .56, 4.2), (math.cos(a) * .56, math.sin(a) * .56, 5.4)], .06, (.78, .58, .24), 5)
    elif code == "dg":        # a bellflower
        m.lathe("stucco", (0, 0, 0), [(.6, 0), (.85, 1.0), (.95, 1.1), (.7, 1.1), (0, 1.0)], (.86, .52, .36), 12)
        path = [(math.sin(i * .28) * i * .10, 0, 1.0 + i * .52) for i in range(9)] + [(1.5, 0, 5.4), (1.9, 0, 5.0)]
        m.tube(path, .13, (.36, .62, .24), 6)
        m.lathe("plain", (1.95, 0, 3.6), [(1.0, 0), (.75, .35), (.6, .9), (.2, 1.4), (0, 1.45)], look["accent"], 12)
        m.ball((1.95, 0, 3.8), .42, glow, 10, 7)
    elif code == "mm":        # an old horn
        m.box("timber", (-.8, -.8, 0), (.8, .8, .7), look["wood"], 5, .1)
        m.tube([(0, .3, .7), (0, .4, 2.4), (0, .2, 3.6), (0, -.2, 4.2)], .16, look["trim"], 8)
        m.lathe("plain", (0, -.2, 4.4), [(.2, .3), (.4, -.2), (.8, -.7), (1.5, -1.0)], lambda r, c: look["trim"] if (c // 2) % 2 else look["accent"], 16, (1, 1), "y")
        m.ball((0, -.75, 4.4), .4, glow, 10, 7)
    elif code == "dl":
        m.lathe("plain", (0, 0, 0), [(.9, 0), (.8, .3), (.18, .5), (.15, 3.8)], look["trim"], 12)
        for turn in (0, math.pi):
            part = Model()
            moon(part, (.4, 0, 0), 1.35, (1.0, .92, .56))
            put(m, part, (0, 0, 5.1), turn)
    elif code == "ff":
        m.lathe("timber", (0, 0, 0), [(.8, 0), (.8, .3), (.25, .4), (.22, 3.9)], look["wood"], 8)
        m.lathe("plain", (0, 0, 3.9), [(.6, 0), (.6, .25), (.45, .3)], (.34, .36, .40), 12)
        m.ball((0, 0, 4.75), (.46, .46, .6), glow, 12, 8)
        m.lathe("plain", (0, 0, 5.2), [(.6, 0), (.35, .4), (.2, .6), (0, .6)], (.34, .36, .40), 12)
        m.tube([(-.6, 0, 4.2), (-.7, 0, 5.4), (0, 0, 6.3), (.7, 0, 5.4), (.6, 0, 4.2)], .05, (.34, .36, .40), 5)
    else:
        m.lathe("plain", (0, 0, 0), [(.9, 0), (.8, .3), (.2, .5), (.16, 3.7)], look["accent"], 12)
        m.lathe("plain", (0, 0, 3.6), [(1.3, 0), (.7, 1.5), (.6, 1.5), (0, 1.45)], lambda r, c: look["soft"] if (c // 2) % 2 else (1.0, .96, .86), 16)
        m.ball((0, 0, 3.75), .45, glow, 10, 6)
    return m


# ---------------------------------------------------------------- what only one place has
def centerpiece(code):
    """The big thing in the HQ's side room, about fourteen wide and seven deep."""
    m, look = Model(), LOOK[code]
    if code == "br":           # a little igloo with a fire going, and a snowman
        for r in range(7):
            z0, z1 = 6.4 * math.sin(math.pi / 2 * r / 7), 6.4 * math.sin(math.pi / 2 * (r + 1) / 7)
            r0, r1 = 5.2 * math.cos(math.pi / 2 * r / 7), 5.2 * math.cos(math.pi / 2 * (r + 1) / 7)
            n = max(int(r0 * 2.6), 5)
            for i in range(n):
                a, b = TAU * (i + .5 * (r % 2)) / n + .012, TAU * (i + 1 + .5 * (r % 2)) / n - .012
                mid = (a + b) / 2
                if r < 4 and abs(math.atan2(math.sin(mid + math.pi / 2), math.cos(mid + math.pi / 2))) < .42:
                    continue
                p = [(-2.6 + math.cos(g) * q, 1.2 + math.sin(g) * q, z) for g, q, z in ((a, r0, z0 + .04), (b, r0, z0 + .04), (b, r1, z1 - .03), (a, r1, z1 - .03))]
                n_ = unit((math.cos(mid) * (z1 - z0), math.sin(mid) * (z1 - z0), r0 - r1))
                m.quad("ice", p, [n_] * 4, [(.05, .02), (.45, .02), (.45, .23), (.05, .23)], [tone((.88, .96, 1.0), .92 + .08 * ((i * 7 + r * 3) % 3) / 2)] * 4)
        dark = [(-2.6 + math.cos(TAU * i / 20) * 5.05, 1.2 + math.sin(TAU * i / 20) * 5.05, 0) for i in range(20)]
        for i in range(20):
            for r in range(5):
                t0, t1 = math.pi / 2 * r / 5, math.pi / 2 * (r + 1) / 5
                spot = lambda q, t: (-2.6 + (q[0] + 2.6) * math.cos(t), 1.2 + (q[1] - 1.2) * math.cos(t), 6.2 * math.sin(t))
                q0, q1 = dark[i], dark[(i + 1) % 20]
                mid = TAU * (i + .5) / 20
                if r < 3 and abs(math.atan2(math.sin(mid + math.pi / 2), math.cos(mid + math.pi / 2))) < .42:
                    continue
                m.quad("plain", [spot(q0, t0), spot(q1, t0), spot(q1, t1), spot(q0, t1)], [(math.cos(mid), math.sin(mid), .3)] * 4, [(0, 0)] * 4, [(.44, .64, .86)] * 4)
        m.tube([(-4.7, -3.9, 0), (-4.7, -4.0, 2.4), (-3.7, -4.2, 3.7), (-2.6, -4.3, 4.1), (-1.5, -4.2, 3.7), (-.5, -4.0, 2.4), (-.5, -3.9, 0)], .5, (.97, .99, 1.0), 10, "ice")
        m.ball((-2.6, -1.0, .5), (1.3, .9, .7), (1.0, .62, .22), 10, 7)
        m.ball((-2.6, -1.2, 1.0), (.7, .5, 1.0), (1.0, .86, .34), 9, 7)
        snowman(m, (5.0, -1.6))
    elif code == "dd":         # a rowboat with a fish in it
        rows = []
        for i in range(13):
            t = i / 12 * 2 - 1
            half = 2.3 * (1 - abs(t) ** 2.4)
            lift = 1.2 * t * t
            rows.append([(t * 6.4, math.sin(a) * half, .5 + lift + (1 - math.cos(a)) * (1.9 - .3 * lift)) for a in [(-1.35 + 2.7 * k / 10) for k in range(11)]])
        m.grid("planks", rows, (.92, .34, .28), (3, 2), False, True, (0, 0, 3))
        m.grid("planks", [[(x * .97, y * .93, z + .16) for x, y, z in r] for r in rows], (.96, .82, .58), (3, 2), False, True, (0, 0, -4))
        for k in (0, -1):
            m.tube([(r[k][0], r[k][1], r[k][2]) for r in rows], .17, (.97, .95, .88), 7)
        for x in (-2.6, 1.4):
            m.box("timber", (x, -1.9, 1.75), (x + 1.0, 1.9, 1.95), look["wood"], 5, .05)
        for s_ in (-1, 1):
            m.tube([(-.6 + s_ * .4, s_ * 1.4, 2.2), (2.8, s_ * 3.0, 1.1)], .13, look["wood"], 6)
            m.ball((3.4, s_ * 3.3, .95), (1.0, .36, .12), tone(look["wood"], 1.2), 10, 5)
        m.ball((-1.0, 0, 2.6), (1.3, .5, .7), (.98, .66, .22), 14, 9)
        m.slab((-2.5, .1, 2.6), [(0, 0), (-1.0, .8), (-.8, 0), (-1.0, -.8)], .15, (.98, .56, .18), 0, "plain", (-.4, 0))
        m.ball((-.2, -.42, 2.8), .13, (.1, .1, .14), 8, 5)
        for x in (-4.2, 4.2):
            m.box("timber", (x - .4, -1.6, 0), (x + .4, 1.6, 1.1), tone(look["wood"], .85), 5, .08)
        barrel(m, (-8.6, 1.0), look["wood"])
        barrel(m, (8.4, 1.4), look["wood"])
    elif code == "dg":         # three giant flowers in a planter
        m.box("planks", (-6.4, -1.8, 0), (6.4, 1.8, 2.0), look["trim"], 5, .14)
        m.box("planks", (-6.7, -2.1, 1.8), (6.7, 2.1, 2.3), look["trim"], 5, .1)
        m.box("stucco", (-6.0, -1.5, 2.1), (6.0, 1.5, 2.45), (.44, .29, .18), 3)
        for x, z, size, petal in ((-3.9, 7.4, 2.1, (1.0, .55, .74)), (0, 9.8, 2.7, (1.0, .84, .28)), (3.9, 7.0, 2.1, (.74, .62, 1.0))):
            m.tube([(x, .2, 2.3), (x + .35, .2, z * .45), (x - .2, .2, z * .75), (x, .1, z)], .26, (.34, .62, .24), 8)
            for s_ in (-1, 1):
                m.ball((x + s_ * 1.1, 0, z * .46), (1.15, .25, .42), (.46, .80, .32), 10, 6, "leaves")
            flower(m, (x, -.3, z), size, petal, (.98, .74, .18) if petal[1] < .8 else (.58, .32, .14), 9)
        rnd = random.Random(2)
        for i in range(9):
            m.ball((-5.4 + i * 1.35, rnd.uniform(-.8, .4), 2.7), (.8, .7, .55), tone((.50, .84, .36), rnd.uniform(.9, 1.1)), 9, 6, "leaves")
    elif code == "mm":         # a grand piano
        shape = [(-3.9, -2.3), (3.1, -2.3), (3.1, 0.0)] + [(3.1 - t * 3.9 - .5 * math.sin(t * 6.2), .2 + 3.4 * t ** .8) for t in (.2, .4, .6, .8, 1.0)] + [(-2.6, 4.2), (-3.9, 3.6)]
        lid = (.20, .15, .28)
        for i in range(len(shape)):
            a, b = shape[i], shape[(i + 1) % len(shape)]
            n = unit((b[1] - a[1], a[0] - b[0], 0))
            m.quad("plain", [(a[0], a[1], 2.6), (b[0], b[1], 2.6), (b[0], b[1], 4.1), (a[0], a[1], 4.1)], [n] * 4, [(0, 0)] * 4, [tone(lid, .9), tone(lid, .9), tone(lid, 1.35), tone(lid, 1.35)])
            m.tri("plain", ((-.8, .4, 4.1), (a[0], a[1], 4.1), (b[0], b[1], 4.1)), ((0, 0, 1),) * 3, [(0, 0)] * 3, [look["trim"]] * 3)
            up = lambda q: (q[0] * 1.02, q[1], 4.3 + (q[0] + 3.9) * .55)
            for way in (1, -1):
                m.tri("plain", (up((-.8, .4)), up(a), up(b)), ((-.5 * way, 0, .86 * way),) * 3, [(0, 0)] * 3, [tone(lid, 1.5)] * 3)
        for k in range(9):
            m.tube([(-3.3 + k * .62, -.9, 4.2), (-3.2 + k * .52, 2.8 - k * .24, 4.2)], .03, (.96, .90, .70), 4)
        m.tube([(2.4, .4, 4.2), (2.4, .5, 7.5)], .08, look["trim"], 6)
        m.box("plain", (-3.9, -3.7, 2.6), (3.1, -2.2, 3.1), lid, 5, .08)
        for k in range(18):
            x = -3.7 + k * .37
            m.box("plain", (x, -3.6, 3.08), (x + .34, -2.35, 3.26), (.99, .98, .94), 4, .02)
            if k % 7 in (0, 1, 3, 4, 5) and k < 17:
                m.box("plain", (x + .25, -3.1, 3.2), (x + .45, -2.35, 3.42), (.14, .11, .18), 4, .02)
        for x, y in ((-3.3, -1.8), (2.5, -1.8), (-2.6, 3.2)):
            m.lathe("plain", (x, y, 0), [(.32, 0), (.32, .2), (.2, .4), (.34, 2.0), (.4, 2.6)], look["trim"], 10)
        m.lathe("stucco", (-.4, -6.0, 0), [(.7, 0), (.2, .3), (.2, 1.6), (1.1, 1.8), (1.15, 2.2), (0, 2.35)], look["accent"], 16)
        for x, z, s_ in ((-7.4, 3.0, 2.4), (6.6, 3.4, 2.7)):
            note(m, (x, 1.5, z), s_, look["accent"] if x < 0 else (.42, .78, .86))
    elif code == "dl":         # a very large bed
        m.box("timber", (-4.4, -3.6, .6), (4.4, 3.4, 1.5), look["wood"], 5, .15)
        for x in (-4.1, 4.1):
            for y in (-3.3, 3.1):
                m.lathe("plain", (x, y, 0), [(.45, 0), (.5, .5), (.35, .8)], look["trim"], 10)
        m.box("stucco", (-4.2, -3.4, 1.4), (4.2, 3.2, 2.7), (.98, .96, 1.0), 6, .4)
        rows = [[(x * 4.55, y, 2.80 + .25 * math.cos(x * 1.5) - (1.4 if abs(x) == 1 else 0)) for x in (-1, -.94, -.6, -.2, .2, .6, .94, 1)] for y in (-3.7, -2.4, -1.0, .6)]
        m.grid("quilt", rows, look["accent"], (3, 2), False, True, (0, -1, 0))
        m.box("stucco", (-4.6, .3, 2.7), (4.6, 1.2, 3.05), (1, 1, 1), 5, .14)
        for x in (-2.0, 2.0):
            m.ball((x, 2.0, 3.2), (1.75, 1.0, .62), look["soft"], 16, 8, "stucco")
        head = [(-4.7, 0)] + [(-4.7 + 9.4 * i / 12, 3.4 + 2.4 * math.sin(math.pi * i / 12)) for i in range(13)] + [(4.7, 0)]
        m.slab((0, 3.6, 1.0), head, .5, look["low"][1], 0, "plain", (0, 2.0))
        m.tube([(x, 3.35, z + 1.0) for x, z in head[1:-1]], .28, look["trim"], 8)
        moon(m, (.4, 2.9, 5.4), 1.2, look["trim"])
        for x in (-7.0, 7.0):
            for k, r in enumerate((1.7, 1.45, 1.2)):
                m.ball((x + (.2 if k % 2 else -.1), .6, .6 + k * 1.0), (r, r * .9, .6), [look["soft"], look["accent"], look["trim"]][k], 14, 8, "stucco")
    elif code == "ff":         # hay, pumpkins and a scarecrow's hat
        for x, z in ((-4.4, 0), (0, 0), (4.4, 0), (-2.2, 2.5), (2.2, 2.5), (0, 5.0)):
            m.box("needles", (x - 2.1, -1.4, z), (x + 2.1, 1.6, z + 2.45), tone((1.0, .84, .40), .94 + .04 * ((x + z) % 3)), 3, .22)
            for off in (-1.0, 1.0):
                m.box("plain", (x + off - .08, -1.45, z), (x + off + .08, 1.65, z + 2.49), (.74, .32, .22), 4)
        for x, y, r in ((-7.6, -.6, 1.15), (-6.4, -2.6, .8), (7.4, -1.0, 1.3)):
            pumpkin(m, (x, y), r)
        m.tube([(3.4, -1.9, 0), (4.6, -1.0, 7.6)], .13, look["wood"], 6)
        for k in (-1, 0, 1):
            m.tube([(4.6, -1.0, 7.5), (4.72 + k * .5, -.95, 8.1), (4.86 + k * .5, -.88, 9.4)], .07, (.62, .64, .68), 5)
        m.lathe("needles", (0, 0, 7.4), [(2.0, 0), (1.9, .15), (.95, .3), (.8, 1.3), (0, 1.4)], (.96, .80, .44), 16, (4, 1))
    else:                      # a three-tiered fountain with a star on top
        m.lathe("stucco", (0, 0, 0), [(4.6, 0), (4.8, .3), (4.6, 1.6), (4.9, 1.8), (4.9, 2.1), (4.3, 2.1), (4.2, 1.5)], (.98, .92, .80), 28, (6, 1))
        m.lathe("plain", (0, 0, 1.6), [(4.3, 0), (0, .02)], (.42, .78, .94), 28)
        for z, r in ((1.6, 2.8), (4.4, 1.8)):
            m.lathe("stucco", (0, 0, z), [(.7, 0), (.45, .6), (.45, 2.0), (r, 2.6), (r + .1, 2.9), (r - .25, 2.9)], look["trim"], 24)
            m.lathe("plain", (0, 0, z + 2.72), [(r - .2, 0), (0, .02)], (.52, .86, .98), 24)
            for k in range(8):
                a = TAU * k / 8
                m.tube([(math.cos(a) * (r + d), math.sin(a) * (r + d), z + 2.85 - d * d * 3.2) for d in (0, .25, .5, .75, .9)], .11, (.74, .94, 1.0), 6)
        m.lathe("plain", (0, 0, 7.1), [(.3, 0), (.3, .5)], look["accent"], 10)
        for turn in (0, math.pi):
            part = Model()
            star(part, (0, 0, 0), 1.2, look["accent"], thick=.4)
            put(m, part, (0, 0, 8.4), turn)
        for x in (-8.0, 8.0):
            balloons(m, (x, .5))
    return m


def snowman(m, at, size=1.0):
    x, y = at
    for z, r in ((1.35, 1.5), (3.3, 1.15), (4.95, .85)):
        m.ball((x, y, z * size), r * size, (.98, .99, 1.0), 18, 11, "stucco")
    for sx in (-1, 1):
        m.ball((x + sx * .28 * size, y - .74 * size, 5.15 * size), .11 * size, (.1, .1, .14), 8, 5)
        m.tube([(x + sx * size, y, 3.5 * size), (x + sx * 2.1 * size, y - .2, 4.2 * size), (x + sx * 2.5 * size, y - .2, 4.9 * size)], .09 * size, (.46, .32, .22), 5)
    m.tube([(x, y - .75 * size, 4.95 * size), (x, y - 1.55 * size, 4.85 * size)], lambda t: (.20 * (1 - t) + .03) * size, (1.0, .56, .18), 7)
    for z in (2.9, 3.4, 3.9):
        m.ball((x, y - 1.1 * size, z * size), .12 * size, (.1, .1, .14), 8, 5)
    m.tube([(x + math.cos(TAU * i / 16) * .82 * size, y + math.sin(TAU * i / 16) * .82 * size, 4.25 * size) for i in range(17)], .24 * size, (.90, .28, .26), 8)
    m.lathe("plain", (x, y, 5.6 * size), [(1.15 * size, 0), (1.15 * size, .12 * size), (.7 * size, .14 * size), (.66 * size, 1.2 * size), (0, 1.25 * size)], (.18, .18, .24), 16)


def barrel(m, at, color):
    m.lathe("planks", (at[0], at[1], 0), [(1.0, 0), (1.25, .8), (1.3, 1.5), (1.25, 2.2), (1.0, 3.0), (.85, 3.0), (0, 2.9)], color, 16, (2, 1))
    for z, r in ((.6, 1.2), (2.4, 1.21)):
        m.tube([(at[0] + math.cos(TAU * i / 18) * r, at[1] + math.sin(TAU * i / 18) * r, z) for i in range(19)], .09, (.50, .52, .56), 5)


def pumpkin(m, at, r):
    x, y = at
    rows = []
    for j in range(10):
        lat = math.pi * (j / 9 - .5)
        rows.append([(x + math.cos(lat) * math.cos(TAU * i / 32) * r * (1 - .13 * abs(math.sin(TAU * i / 32 * 4))), y + math.cos(lat) * math.sin(TAU * i / 32) * r * (1 - .13 * abs(math.sin(TAU * i / 32 * 4))),
                      r * .78 + math.sin(lat) * r * .8) for i in range(32)])
    m.grid("plain", rows, lambda a, c: tone((1.0, .56, .14), 1.0 if c % 4 else .84), (1, 1), True, True, (x, y, r * .8))
    m.tube([(x, y, r * 1.45), (x + .1, y, r * 1.75), (x + .3, y, r * 1.9)], .13, (.40, .56, .24), 6)


def balloons(m, at):
    x, y = at
    m.box("plain", (x - .6, y - .6, 0), (x + .6, y + .6, 1.1), (.90, .28, .24), 4, .1)
    for i, (dx, z, tint) in enumerate(((-1.3, 6.6, (.94, .34, .30)), (0, 7.8, (1.0, .82, .24)), (1.3, 6.8, (.36, .66, .94)), (.2, 5.8, (.52, .82, .40)))):
        m.tube([(x, y, 1.1), (x + dx * .5, y, z * .5), (x + dx, y, z - 1.1)], .035, (.98, .98, .98), 4)
        m.ball((x + dx, y + (.5 if i == 3 else 0), z), (1.0, 1.0, 1.2), tint, 14, 10)


def corner(code):
    """Something about four wide to stand in a corner."""
    m, look = Model(), LOOK[code]
    if code == "br":
        snowman(m, (0, 0), .85)
    elif code == "dd":
        barrel(m, (-.9, .4), look["wood"])
        m.ring((1.0, -.7, 1.25), .86, .34, lambda i: (.92, .28, .24) if (i // 3) % 2 else (.98, .97, .93), 24, 10)
        m.ball((-.9, .4, 3.3), (.9, .9, .5), (.96, .62, .22), 12, 7)
    elif code == "dg":
        m.lathe("stucco", (0, 0, 0), [(1.0, 0), (1.45, 1.8), (1.6, 1.9), (1.6, 2.2), (1.2, 2.2), (0, 2.0)], (.88, .52, .36), 18)
        for x, z, petal in ((-.9, 4.4, (1.0, .60, .76)), (.1, 5.5, (1, 1, 1)), (1.0, 4.2, (1.0, .84, .28))):
            m.tube([(x * .3, 0, 2.0), (x * .8, 0, z * .6), (x, -.1, z)], .13, (.34, .62, .24), 6)
            flower(m, (x, -.3, z), 1.05, petal, (.98, .74, .18), 8)
        m.ball((0, 0, 2.5), (1.3, 1.2, .7), (.48, .82, .34), 12, 7, "leaves")
    elif code == "mm":
        for z, r, tint in ((0, 1.6, look["accent"]), (2.0, 1.2, (.42, .78, .86)), (3.6, .85, look["trim"])):
            high = r * 1.2
            m.lathe("plain", (0, 0, z), [(r * .95, 0), (r, .08), (r, .3), (r * .94, .32), (r * .94, high - .32), (r, high - .3), (r, high - .08), (0, high)],
                    lambda a, c, t=tint: (1.0, .97, .90) if a == 7 else look["trim"] if a in (0, 1, 2, 5, 6) else t, 20)
        note(m, (.2, -.1, 6.1), 1.4, look["low"][1])
    elif code == "dl":
        for k, r in enumerate((1.9, 1.6, 1.3, 1.0)):
            m.ball(((.2, -.2, .15, 0)[k], 0, .65 + k * 1.05), (r, r * .9, .62), [look["soft"], look["accent"], look["trim"], (.62, .56, .92)][k], 16, 8, "stucco")
        star(m, (0, -.2, 5.3), .95, look["trim"])
    elif code == "ff":
        m.lathe("plain", (-.6, .3, 0), [(1.0, 0), (1.05, 2.2), (.6, 3.0), (.6, 3.4), (.8, 3.5), (0, 3.6)], (.80, .82, .86), 16)
        for s_ in (-1, 1):
            m.ring((-.6 + s_ * 1.05, .3, 2.6), .3, .08, (.62, .64, .68), 12, 6)
        pumpkin(m, (1.2, -.4), .95)
        m.tube([(-.6, .3, 3.4), (-.4, .2, 5.2), (-.6, .1, 6.2)], .13, (.34, .62, .24), 6)
        flower(m, (-.6, -.1, 6.3), 1.2, (1.0, .80, .14), (.46, .26, .12), 12)
    else:
        m.box("stucco", (-1.2, -1.2, 0), (1.2, 1.2, 1.9), look["trim"], 5, .2)
        stripe = [(.90, .28, .24), (1.0, .96, .88), (.24, .62, .84), (1.0, .96, .88), (.98, .78, .20), (1.0, .96, .88)]
        m.ball((0, 0, 3.4), 1.55, lambda r, i: stripe[(i // 3) % 6], 18, 11)
        star(m, (0, -1.3, 3.4), .85, look["accent"])
    return m


def bunting(m, a, b, z, sag, colors, size=1.0):
    """Pennants on a line."""
    long = math.hypot(b[0] - a[0], b[1] - a[1])
    n = max(int(long / (1.5 * size)), 2)
    path = [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n, z - sag * 4 * (i / n) * (1 - i / n)) for i in range(n + 1)]
    m.tube(path, .05, (.98, .96, .90), 4)
    for i, (p, q) in enumerate(zip(path, path[1:])):
        low = add(mix(p, q, .5), (0, 0, -1.4 * size))
        across = unit(cross(sub(q, p), (0, 0, 1)))
        for way in (1, -1):
            m.tri("plain", (p, q, low), (mul(across, way),) * 3, [(0, 0)] * 3, [colors[i % len(colors)]] * 3, False)


def decorate(m, code, shape, tall, low, clear, bare=()):
    """What hangs on the walls. clear(wall, along, z) says if a spot is free.
    Nothing hangs from the top of a bare wall, where Goofy's sign is."""
    look = LOOK[code]
    rnd = random.Random(code)
    if code == "br":
        for (x, y), n, i, along, wide in stations(shape, 1.5, .25):
            length = rnd.uniform(.8, 1.2 if i in bare else 2.6)
            m.lathe("plain", (x, y, tall - .5), [(0, -length), (.10, -length * .6), (.26, -.1), (.30, .3)], (.90, .98, 1.0), 6)
        for (x, y), n, i, along, wide in stations(shape, 2.6, .1):
            if clear(i, along, 1.0):
                m.ball((x, y, 0), (1.7, 1.25, rnd.uniform(.5, 1.0)), (1, 1, 1), 10, 6)
    elif code == "mm":
        for i, (a, b) in enumerate(zip(shape, shape[1:] + shape[:1])):
            long, n, _, _ = side(a, b)
            if long < 6 or i in bare:
                continue
            for k in range(5):
                part = Model()
                part.box("plain", (-long / 2 + .1, -.10, 0), (long / 2 - .1, 0, .13), look["low"][1], 4)
                put(m, part, (*mix(a, b, .5), tall - 5.0 + k * .62), facing(n))
            for k in range(int(long / 3.4)):
                part = Model()
                note(part, (0, 0, 0), .85, [look["accent"], look["low"][1], (.30, .62, .78)][k % 3])
                spot = mix(a, b, (k + .5) / int(long / 3.4))
                put(m, part, (spot[0] + n[0] * .3, spot[1] + n[1] * .3, tall - 4.0 + 1.5 * math.sin(k * 1.9 + i)), facing(n))
    elif code == "dl":
        for (x, y), n, i, along, wide in stations(shape, 3.4, .15, bare):
            for _ in range(2):
                part = Model()
                star(part, (0, 0, 0), rnd.uniform(.35, .75), look["trim"], 5, rnd.uniform(-.4, .4), thick=.15)
                put(m, part, (x, y, tall - rnd.uniform(1.6, 5.0)), facing(n))
        for (x, y), n, i, along, wide in stations(shape, 4.2, .2):
            for off, r in ((-.9, 1.0), (0, 1.35), (1.0, .95)):
                m.ball((x - n[1] * off * 1.3, y + n[0] * off * 1.3, tall - .2), (r * 1.2, r * 1.2, r * .75), (.84, .88, 1.0), 10, 6)
    elif code == "dg":
        for (x, y), n, i, along, wide in stations(shape, 2.1, .2):
            m.ball((x, y, tall - .35), (1.6, 1.6, rnd.uniform(.6, 1.0)), tone((.50, .84, .36), rnd.uniform(.86, 1.12)), 8, 5, "leaves")
            if rnd.random() < .45:
                part = Model()
                flower(part, (0, 0, 0), rnd.uniform(.6, .85), rnd.choice([(1, 1, 1), look["accent"], (1.0, .86, .32), (.76, .64, 1.0)]), (.98, .76, .2))
                put(m, part, (x + n[0] * .8, y + n[1] * .8, tall - rnd.uniform(.3, 1.2)), facing(n))
        for (x, y), n, i, along, wide in stations(shape, 6.0, .12):
            if clear(i, along, low + 2):
                part = Model()
                for lean in (-1, 1):
                    for k in range(-1, 3):
                        part.tube([(-1.4, -.06, k * 1.5 + (0 if lean > 0 else 2.8)), (1.4, -.06, k * 1.5 + (2.8 if lean > 0 else 0))], .09, look["trim"], 4)
                for k in range(5):
                    p = (rnd.uniform(-1.1, 1.1), -.3, k * 1.15)
                    part.ball(p, (.55, .22, .45), (.48, .82, .34), 7, 5, "leaves")
                    if k % 2:
                        flower(part, (p[0] + .2, -.5, p[2] + .2), .5, rnd.choice([(1, 1, 1), look["accent"], (1.0, .86, .32)]), (.98, .76, .2))
                put(m, part, (x, y, low + .4), facing(n))
    elif code == "dd":
        for i, (a, b) in enumerate(zip(shape, shape[1:] + shape[:1])):
            long, n, _, _ = side(a, b)
            if long < 6 or i in bare:
                continue
            count = max(int(long / 6.5), 1)
            for k in range(count):
                p, q = mix(a, b, k / count), mix(a, b, (k + 1) / count)
                m.tube([(p[0] + (q[0] - p[0]) * t / 10 + n[0] * .3, p[1] + (q[1] - p[1]) * t / 10 + n[1] * .3, tall - .9 - 1.5 * math.sin(math.pi * t / 10)) for t in range(11)], .20, (.94, .85, .65), 6)
                m.ball((p[0] + n[0] * .35, p[1] + n[1] * .35, tall - .9), .42, look["trim"], 9, 6)
                if clear(i, (k + .5) * long / count, low + 2.6):
                    part = Model()
                    part.ring((0, -.1, 0), 1.25, .26, look["accent"], 24, 8)
                    part.lathe("plain", (0, -.05, 0), [(0, 0), (1.15, .01)], (.34, .64, .84), 20, (1, 1), "y")
                    part.ball((-.2, -.16, -.1), (.46, .06, .26), (1.0, .66, .24), 10, 6)
                    part.slab((-.72, -.12, -.1), [(0, 0), (-.34, .28), (-.34, -.28)], .06, (1.0, .56, .2), 0, "plain", (-.2, 0))
                    for ang in range(6):
                        part.ball((math.cos(TAU * ang / 6) * 1.25, -.36, math.sin(TAU * ang / 6) * 1.25), .10, (.72, .56, .26), 6, 4)
                    put(m, part, (*mix(a, b, (k + .5) / count), low + 2.6), facing(n))
    elif code == "ff":
        for (x, y), n, i, along, wide in stations(shape, 5.2, .1):
            if clear(i, along, low + 2.0):
                part = Model()
                if int(along * 3) % 2:
                    flower(part, (0, -.1, 0), 1.15, (1.0, .80, .14), (.46, .26, .12), 12)
                else:             # a horseshoe
                    part.tube([(math.sin(t) * .95, -.14, -math.cos(t) * 1.05) for t in [(.55 + 5.2 * k / 14) + math.pi * 0 for k in range(15)]], .17, (.62, .64, .70), 6)
                put(m, part, (x, y, low + 2.2), facing(n))
        for i, (a, b) in enumerate(zip(shape, shape[1:] + shape[:1])):
            long, n, _, _ = side(a, b)
            if long > 6 and i not in bare:
                bunting(m, (a[0] + n[0] * .3, a[1] + n[1] * .3), (b[0] + n[0] * .3, b[1] + n[1] * .3), tall - .8, 1.2, [look["soft"], look["trim"], look["accent"]], 1.0)
    else:
        for i, (a, b) in enumerate(zip(shape, shape[1:] + shape[:1])):
            long, n, _, _ = side(a, b)
            if long < 6 or i in bare:
                continue
            count = max(int(long / 13), 1)
            for k in range(count):
                p, q = mix(a, b, k / count), mix(a, b, (k + 1) / count)
                bunting(m, (p[0] + n[0] * .3, p[1] + n[1] * .3), (q[0] + n[0] * .3, q[1] + n[1] * .3), tall - .9, 1.6, [(.92, .32, .28), (1.0, .82, .26), (.34, .66, .88), (.50, .80, .42)], 1.15)
        for (x, y), n, i, along, wide in stations(shape, 6.0, .1):
            if clear(i, along, low + 2.4):
                part = Model()
                star(part, (0, 0, 0), .95, look["accent"], thick=.25)
                put(m, part, (x, y, low + 2.4), facing(n))


def overhead(m, code, hub, outer, z, rise, reach):
    """What hangs from the ceiling, or holds it up."""
    look = LOOK[code]
    rnd = random.Random(code + "up")
    height = lambda t: z + rise * math.sqrt(max(1 - t * t, 0))
    if code == "dl":           # a night sky
        for _ in range(46):
            a, t = rnd.uniform(0, TAU), rnd.uniform(.25, .93)
            f = ray(outer, hub, a) * t
            part = Model()
            star(part, (0, 0, 0), rnd.uniform(.35, .9), (1.0, .94, .66), 5, rnd.uniform(0, 1), thick=.08)
            tilted = Model()
            for pic, tris in part.parts.items():     # lay it flat, looking down
                tilted.parts[pic] = [((p[0], p[2], p[1]), (n[0], n[2], n[1]), uv, (1.0, .94, .66)) for p, n, uv, c in (t_ for k in range(0, len(tris), 3) for t_ in (tris[k], tris[k + 2], tris[k + 1]))]
            put(m, tilted, (hub[0] + math.cos(a) * f, hub[1] + math.sin(a) * f, height(t) - .25))
    elif code in ("ff", "dd", "tt", "mm"):     # ribs
        color = {"ff": look["wood"], "dd": look["wood"], "tt": look["trim"], "mm": look["trim"]}[code]
        for k in range(12):
            a = TAU * (k + .5) / 12
            f = ray(outer, hub, a)
            path = [(hub[0] + math.cos(a) * f * t, hub[1] + math.sin(a) * f * t, height(t) - .1) for t in (reach, .4, .6, .75, .87, .95, 1.0) if t >= reach]
            m.tube(path, .55 if rise > 3 else .3, color, 6, "timber" if code in ("ff", "dd") else "plain", (1, 6))


# ---------------------------------------------------------------- the rooms
def hq(code):
    look = LOOK[code]
    m, props = Model(PICTURES), Model(PICTURES)
    hub, tall, low = (-5.3, 30.0), 21.5, 4.6 if code not in ("dl", "br") else 3.4
    spread(m, *look["floor"], hub, PIT, HQ, 0.0, 9.0)
    spread(m, look["floor"][0], tone(look["floor"][1], .90), hub, None, PIT, -5.0, 9.0, .62, False)
    walls(m, look, HQ, tall, low)
    dome(m, *look["top"], hub, HQ, tall, look["rise"], 10.0)
    # Walls of the pit, with steps let into the four long sides
    for i, (a, b) in enumerate(zip(PIT, PIT[1:] + PIT[:1])):
        long, n, _, _ = side(a, b, 0)
        p = [(a[0], a[1], -5), (b[0], b[1], -5), (b[0], b[1], 0), (a[0], a[1], 0)]
        m.quad(look["low"][0], p, [n] * 4, [(0, .625), (long / 8, .625), (long / 8, 0), (0, 0)], [tone(look["low"][1], .74)] * 2 + [tone(look["low"][1], .98)] * 2, False)
    step_pic, step_color = {"br": ("ice", (.86, .95, 1.0)), "dl": ("quilt", (.62, .72, .96)), "dg": ("stucco", (.88, .84, .76)), "tt": ("stucco", (.96, .86, .68)), "mm": ("plain", None)}.get(code, ("timber", tone(look["wood"], 1.25)))
    for (x0, x1, y0, y1, dx, dy) in ((-29.7, None, 15.55, 43.15, 1, 0), (18.4, None, 15.6, 43.2, -1, 0), (-19.1, 8.5, 4.5, None, 0, 1), (-19.1, 8.5, 55.6, None, 0, -1)):
        for k in range(4):
            z = -1.0 - k
            color = step_color or ((.99, .98, .94) if k % 2 == 0 else (.24, .19, .32))
            # Each tread stands a hair proud of the original's, inside its own collision.
            if dx:
                lo, hi = sorted((x0 + dx * k, x0 + dx * (k + 1)))
                box = (lo, y0, -5.0), (hi, y1, z)
            else:
                lo, hi = sorted((y0 + dy * k, y0 + dy * (k + 1)))
                box = (x0, lo, -5.0), (x1, hi, z)
            m.box(step_pic, *box, color, 7, .10)
            lip = [(box[0][0] - .04, box[0][1] - .04, z - .28), (box[1][0] + .04, box[1][1] + .04, z - .04)]
            m.box("plain", *lip, look["trim"] if code != "mm" else (look["accent"], look["trim"])[k % 2], 5, .03)
    gaps = [(0, 7.4, 16.6), (8, 7.4, 16.6)]
    base_pic = "ice" if code == "br" else "stucco"
    rail_along(m, base_pic, HQ, 0, .9, .28, tone(look["trim"], .92), gaps)
    # This one also stops at either side of a blackboard.
    rail_along(m, base_pic, HQ, low, .5, .26, look["trim"], gaps + [(2, 6.7, 20.7), (6, 3.4, 23.9), (10, 8.4, 21.7), (12, 2.6, 21.9), (14, 11.1, 19.9)])
    rail_along(m, base_pic, HQ, tall - .5, 1.2, .55, look["trim"])
    shaft = pillar(code, tall)
    for i in (2, 3, 6, 7, 10, 11, 14, 15):
        put(m, shaft, (HQ[i][0], HQ[i][1], 0))
    # The boards, the lab window and the doors stay clear.
    boards = {2: (.12, .88), 6: (.02, .98), 10: (.02, .98), 14: (.02, .98), 12: (.2, .8)}
    def clear(i, along, z):
        a, b = HQ[i], HQ[(i + 1) % len(HQ)]
        t = along / math.hypot(b[0] - a[0], b[1] - a[1])
        if i in (0, 8):
            return not .26 < t < .74
        if i in (3, 4, 5):
            return False
        return i not in boards or z < 1.5 and i != 12
    decorate(m, code, HQ, tall, low, clear)
    overhead(m, code, hub, HQ, tall, look["rise"], .22)
    for a, b in (((18.8, 40.0), (5.1, 55.8)), ((-29.7, 40.2), (-15.7, 55.6)), ((-15.4, 4.4), (-29.6, 19.5)), ((18.9, 19.8), (5.0, 4.3))):
        put(m, fence(code, a, b), (0, 0, 0))
    # The wall over the lab window, and the window's frame
    for x, n in ((25.9, -1), (26.3, 1)):
        for k in range(5):
            y0, y1 = 17.5 + 24.7 * k / 5, 17.5 + 24.7 * (k + 1) / 5
            m.quad(look["wall"][0], [(x, y0, 16.2), (x, y1, 16.2), (x, y1, 21.6), (x, y0, 21.6)], [(n, 0, 0)] * 4, [(y0 / 8, -2.0), (y1 / 8, -2.0), (y1 / 8, -2.7), (y0 / 8, -2.7)], [tone(look["wall"][1], .95)] * 4)
    for z in (0.0, 15.9):
        m.box(base_pic, (25.6, 17.5, z), (26.4, 42.2, z + .7), look["trim"], 6, .1)
    for y in (18.6, 25.75, 33.95, 41.1):
        m.box(base_pic, (25.7, y - .3, .5), (26.3, y + .3, 16.0), look["trim"], 6, .08)
    # The periscope goes on up through the taller ceilings.
    if look["rise"] > 3.9:
        m.lathe("plain", (-5.3, 30.1, 25.2), [(2.0, 0), (2.0, look["rise"] - 3.6)], tuple(a * b for a, b in zip((.71, .68, .76), look["scope"])), 16)
    # The officers' counter is four bars around the periscope
    for at, wide, turn in (((-5.35, 21.45), 18.9, 0.0), ((-5.35, 38.45), 18.9, math.pi), ((-13.85, 29.95), 15.2, -math.pi / 2), ((3.15, 29.95), 15.2, math.pi / 2)):
        put(m, bar(code, wide, 1.9, 2.1), (at[0], at[1], -5.0), turn)
    put(props, centerpiece(code), (-43.2, 29.9, 0), math.pi / 2)
    for x, y, turn in ((-14.6, -10.6, math.pi * .78), (4.6, -10.6, -math.pi * .78), (-14.6, 70.6, .7), (4.6, 70.6, -.7)):
        put(props, corner(code), (x, y, 0), turn, .82)
    for x, y, n in ((-36.4, 38.6, (.7, -.7)), (-36.4, 21.0, (.7, .7))):
        put(props, lamp(code), (x, y, 0), facing((*n, 0)), 1.25)
    return m, props


def gag(code):
    look = LOOK[code]
    m = Model(PICTURES)
    hub, tall, low = (0.0, 14.0), 12.0, 2.5
    spread(m, *look["floor"], hub, None, GAG, 0.0, 8.0)
    walls(m, look, GAG, tall, low)
    rise = {"br": 6.0, "ff": 4.0, "dl": 4.0}.get(code, 2.6)
    dome(m, *look["top"], hub, GAG, tall, rise, 8.0)
    gaps = [(0, .4, 9.6), (4, 3.2, 9.8)]
    base_pic = "ice" if code == "br" else "stucco"
    rail_along(m, base_pic, GAG, 0, .55, .18, tone(look["trim"], .92), gaps)
    rail_along(m, base_pic, GAG, low, .32, .16, look["trim"], gaps)
    rail_along(m, base_pic, GAG, tall - .3, .8, .4, look["trim"])
    post = pillar(code, tall)
    for x in (-13.6, 13.6):
        put(m, post, (x, 20.5, 0), 0.0, 1.0)
    for x in (-15.0, 15.0):
        for y in (0.0, 28.0):
            put(m, post, (x, y, 0))
    def clear(i, along, z):
        # Goofy's sign and the closet are on the back wall. Windows are at the far ends of the sides.
        if i in (0, 1, 7):
            return False
        if i == 4:
            return along > 21.5 and z > 1.5
        if i == 3:
            return 13.0 < along < 19.0
        if i == 5:
            return 9.5 < along < 26.0
        return True
    decorate(m, code, GAG, tall, low, clear, (4,))
    overhead(m, code, hub, GAG, tall, rise, 0.0)
    put(m, bar(code, 11.0, 2.2, 2.5), (-5.7, 19.5, 0))
    put(m, bar(code, 11.0, 2.2, 2.5), (6.1, 19.3, 0))
    put(m, shelf(code), (-8.8, 26.6, 0))
    put(m, seat(code, 6.6), (-13.2, 10.0, 0), math.pi / 2)
    put(m, seat(code, 4.0), (13.0, 16.2, 0), -math.pi / 2)
    put(m, lamp(code), (13.3, 12.6, 0), -math.pi / 2)
    # The front corner where the piano fell has the place's own centerpiece now.
    put(m, centerpiece(code), (11.0, 5.2, 0), -math.pi / 2 - .35, .52)
    put(m, corner(code), (-12.6, 15.8, 0), math.pi / 2 - .3, .72)
    put(m, corner(code), (-11.6, 3.4, 0), math.pi * .72, .80)
    return m


# ---------------------------------------------------------------- the clothing store
def motif(m, code, at, size, color):
    """The little picture a place prints on its shirts."""
    if code == "br":
        snowflake(m, at, size, color)
    elif code == "mm":
        note(m, (at[0], at[1], at[2]), size * 1.3, color)
    elif code == "dl":
        star(m, at, size, color, thick=.12)
    elif code == "dd":
        m.ring(at, size * .72, size * .24, color, 14, 6)
    elif code in ("dg", "ff"):
        flower(m, at, size, color, (.98, .76, .2) if code == "dg" else (.46, .26, .12), 6 if code == "dg" else 9)
    else:
        star(m, at, size, color, thick=.12)


def shirt(m, code, at, color, size=1.0, pattern=None):
    """A shirt on its hanger. at is the collar."""
    cut = [(-.34, 0), (-.95, -.26), (-1.42, -1.02), (-1.02, -1.26), (-.78, -.94), (-.80, -2.25), (.80, -2.25), (.78, -.94), (1.02, -1.26), (1.42, -1.02), (.95, -.26), (.34, 0), (0, -.16)]
    m.slab(at, [(x * size, z * size) for x, z in cut], .22 * size, color, 0, "stucco", (0, -1.0 * size))
    for s in (-1, 1):
        m.tube([(at[0], at[1], at[2] + .30 * size), (at[0] + s * .36 * size, at[1], at[2] + .02)], .045, (.86, .80, .66), 5)
    m.tube([(at[0], at[1], at[2] + .28 * size), (at[0], at[1], at[2] + .62 * size)], .035, (.80, .82, .86), 5)
    if pattern:
        motif(m, code, (at[0], at[1] - .10 * size, at[2] - 1.15 * size), .40 * size, pattern)


def tints(code):
    look = LOOK[code]
    return [look["accent"], look["soft"], look["trim"], look["low"][1], (1.0, .97, .90), look["wall"][1]]


def rack(code, wide=7.0):
    """Clothes on a rail."""
    m, look = Model(), LOOK[code]
    w = wide / 2
    pole = "ice" if code == "br" else "timber" if code in ("dd", "ff") else "plain"
    metal = look["trim"] if pole != "timber" else look["wood"]
    for x in (-w, w):
        m.tube([(x, 0, .2), (x, 0, 5.2)], .16, metal, 8, pole)
        m.tube([(x, -1.1, .2), (x, 1.1, .2)], .16, metal, 8, pole)
        m.ball((x, 0, 5.35), .32, look["accent"], 12, 8)
    m.tube([(-w, 0, 5.0), (w, 0, 5.0)], .13, metal, 8, pole)
    colors, n = tints(code), int(wide / 1.1)
    for i in range(n):          # they hang edge-on, turned a little to the room
        part = Model()
        shirt(part, code, (0, 0, 0), colors[i % len(colors)], .92, colors[(i + 3) % len(colors)])
        put(m, part, (-w + wide * (i + .5) / n, 0, 4.42), .85)
    m.box({"br": "ice", "ff": "timber", "dd": "timber"}.get(code, "stucco"), (-w, -.8, .55), (w, .8, .75), metal, 5, .05)
    for i in range(int(wide / 1.8)):      # shoes under them
        for s in (-.28, .28):
            m.ball((-w + 1 + i * 1.8 + s, -.1, .95), (.22, .48, .22), colors[(i + 1) % len(colors)], 9, 6)
    return m


def dummy(code, dress=False):
    """A dressmaker's figure in something from the shop."""
    m, look = Model(), LOOK[code]
    colors = tints(code)
    m.lathe("plain", (0, 0, 0), [(1.0, 0), (.9, .25), (.18, .45), (.15, 2.3)], look["wood"], 16)
    if dress:
        m.lathe("stucco", (0, 0, 1.3), [(1.45, 0), (1.35, .15), (.62, 1.65), (.50, 1.9), (.80, 2.6), (.74, 3.1), (.28, 3.4)], lambda r, c: colors[2] if r < 2 else colors[0], 18, (4, 2))
    else:
        m.lathe("stucco", (0, 0, 2.1), [(.72, 0), (.70, 1.0), (.90, 1.9), (.78, 2.35), (.28, 2.6)], colors[1], 18, (4, 2))
        m.lathe("stucco", (0, 0, 1.25), [(.62, 0), (.74, .1), (.72, .95)], colors[3], 14)
    neck = 4.7
    for s in (-1, 1):
        m.tube([(s * .66, 0, neck - .45), (s * 1.05, -.05, neck - .85), (s * 1.12, -.1, neck - 1.3)], .32, colors[0] if dress else colors[1], 8)
    motif(m, code, (0, -.80, 3.55), .42, colors[4])
    m.lathe("plain", (0, 0, neck - .1), [(.26, 0), (.24, .45), (0, .5)], look["wood"], 10)
    m.ball((0, 0, neck + .85), (.62, .6, .66), (.96, .88, .74), 14, 9)
    if code == "br":            # a knitted hat and scarf
        m.lathe("stucco", (0, 0, neck + 1.0), [(.72, 0), (.74, .3), (.60, .65), (0, 1.0)], colors[1], 14)
        m.ball((0, 0, neck + 2.05), .24, (1, 1, 1), 9, 6)
        m.tube([(math.cos(TAU * i / 14) * .42, math.sin(TAU * i / 14) * .42, neck + .2) for i in range(15)], .20, colors[0], 7)
    elif code == "dd":          # a captain's
        m.lathe("plain", (0, 0, neck + 1.15), [(.66, 0), (.66, .25), (.95, .45), (.85, .7), (0, .75)], lambda r, c: (.16, .22, .42) if r < 1 else (1, 1, 1), 16)
        m.ball((0, -.62, neck + 1.18), (.45, .35, .07), (.12, .12, .16), 10, 5)
    elif code == "dl":          # a nightcap
        m.tube([(0, 0, neck + 1.1), (.1, 0, neck + 1.8), (.65, 0, neck + 2.1), (1.1, 0, neck + 1.5)], lambda t: .66 * (1 - t) + .08, colors[0], 12)
        m.ball((1.12, 0, neck + 1.35), .22, (1, 1, 1), 9, 6)
    elif code == "mm":          # a bandleader's
        m.lathe("plain", (0, 0, neck + 1.2), [(.60, 0), (.72, 1.0), (.78, 1.05), (0, 1.1)], colors[0], 16)
        m.tube([(0, -.6, neck + 1.6), (0, -.7, neck + 2.4), (0, -.55, neck + 2.9)], .14, (1, 1, 1), 7)
        m.ball((0, -.72, neck + 1.3), (.5, .3, .06), (.14, .12, .2), 10, 5)
    else:                       # a wide brim
        brim = (.96, .82, .48) if code in ("ff", "dg") else colors[1]
        pic = "needles" if code in ("ff", "dg") else "stucco"
        m.lathe(pic, (0, 0, neck + 1.15), [(1.25, 0), (1.22, .08), (.62, .16), (.56, .75), (0, .85)], brim, 18, (4, 1))
        m.tube([(math.cos(TAU * i / 16) * .64, math.sin(TAU * i / 16) * .64, neck + 1.36) for i in range(17)], .09, colors[0], 6)
        if code == "dg":
            flower(m, (.4, -.6, neck + 1.4), .38, look["accent"], (.98, .76, .2))
    return m


def mirror(code):
    m, look = Model(), LOOK[code]
    ring = [(math.cos(TAU * i / 28) * 1.55, 0, 3.9 + math.sin(TAU * i / 28) * 2.9) for i in range(28)]
    for i in range(28):
        a, b = ring[i], ring[(i + 1) % 28]
        m.tri("plain", ((0, -.05, 3.9), a, b), ((0, -1, 0),) * 3, [(0, 0)] * 3, [(.93, .98, 1.0), tone((.66, .82, .92), 1 + .12 * math.sin(i)), tone((.66, .82, .92), 1 + .12 * math.sin(i + 1))], False)
        m.tri("plain", ((0, .1, 3.9), b, a), ((0, 1, 0),) * 3, [(0, 0)] * 3, [look["wood"]] * 3, False)
    m.tube(ring + ring[:1], .24, look["trim"] if code != "dd" else look["wood"], 8, "ice" if code == "br" else "plain")
    m.slab((0, -.12, 3.9), [(-.9, .2), (.2, 1.7), (.45, 1.55), (-.75, -.15)], .02, (1, 1, 1), 0, "plain", (-.25, .8))
    for s in (-1, 1):
        m.tube([(s * 1.6, .1, 3.9), (s * 1.75, .1, .2)], .14, look["wood"], 7)
        m.tube([(s * 1.75, -1.0, .15), (s * 1.75, 1.0, .15)], .15, look["wood"], 7)
    motif(m, code, (0, -.35, 7.0), .62, look["accent"])
    return m


def booth(code):
    """Somewhere to change, with the curtain half drawn."""
    m, look = Model(), LOOK[code]
    pic = {"br": "ice", "dd": "planks", "ff": "planks", "dl": "quilt", "dg": "planks"}.get(code, "stucco")
    color = look["low"][1] if code not in ("dg",) else look["trim"]
    m.box(pic, (-2.3, -1.6, 0), (-2.05, 1.6, 8.2), color, 5, .05)
    m.box(pic, (2.05, -1.6, 0), (2.3, 1.6, 8.2), color, 5, .05)
    m.box(pic, (-2.2, 1.4, 0), (2.2, 1.6, 8.2), tone(color, .8), 5)
    m.box("ice" if code == "br" else "stucco", (-2.6, -1.9, 8.1), (2.6, 1.7, 8.6), look["trim"], 5, .12)
    m.tube([(-2.1, -1.35, 7.7), (2.1, -1.35, 7.7)], .10, look["accent"], 7)
    rows = []
    for z in (7.6, 4.0, .35):
        rows.append([(-2.0 + 2.9 * i / 28, -1.35 + .20 * math.cos(i * 1.35), z) for i in range(29)])
    stripes = [look["soft"], look["soft"], look["soft"], tone(look["soft"], .84)]
    m.grid("stucco", rows, lambda r, c: stripes[c % 4], (4, 2), False, True, (0, 3, 4))
    m.grid("stucco", [[(x, y + .03, z) for x, y, z in r] for r in rows], lambda r, c: tone(stripes[c % 4], .8), (4, 2), False, True, (0, -9, 4))
    for i in range(8):
        m.ring((-1.9 + i * .39, -1.35, 7.7), .16, .035, look["trim"], 10, 5)
    motif(m, code, (0, -2.0, 9.3), .85, look["accent"])
    m.lathe("stucco", (1.0, .5, 0), [(.7, 0), (.75, 1.3), (.6, 1.5), (0, 1.55)], look["accent"], 14)
    return m


def bolts(code):
    """Shelves of cloth, folded and rolled."""
    m, look = Model(), LOOK[code]
    pic = {"br": "ice", "dd": "timber", "ff": "timber"}.get(code, "planks")
    color = look["low"][1] if code == "br" else look["trim"] if code == "dg" else look["wood"]
    for x in (-2.9, 2.6):
        m.box(pic, (x, -1.2, 0), (x + .3, 1.2, 6.8), color, 5, .06)
    m.box(pic, (-2.8, 1.0, 0), (2.8, 1.2, 6.8), tone(color, .72), 5)
    for z in (.3, 2.3, 4.3):
        m.box(pic, (-2.8, -1.2, z), (2.8, 1.2, z + .25), tone(color, 1.08), 5, .05)
    m.box("ice" if code == "br" else "stucco", (-3.2, -1.4, 6.7), (3.2, 1.3, 7.1), look["trim"], 5, .1)
    colors = tints(code)
    for i in range(6):          # rolls, end on
        x, z = -2.1 + i * .84, .98
        m.lathe("stucco", (x, -1.0, z), [(.40, 0), (.40, 1.9), (0, 1.9)], colors[i % 6], 12, (1, 1), "y")
        m.lathe("plain", (x, -1.04, z), [(0, 0), (.14, 0), (.40, .03)], lambda r, c, k=i: (.92, .86, .72) if r == 0 else tone(colors[k % 6], .86), 12, (1, 1), "y")
    for i in range(3):          # folded piles
        for k in range(4):
            m.box("stucco", (-2.4 + i * 1.7, -.8, 2.56 + k * .34), (-1.0 + i * 1.7, .8, 2.88 + k * .34), colors[(i * 2 + k) % 6], 4, .09)
    for i in range(5):          # spools and hats
        x = -2.1 + i * 1.05
        if i % 2:
            m.lathe("stucco", (x, -.2, 4.55), [(.62, 0), (.6, .1), (.36, .14), (.34, .6), (0, .68)], colors[i % 6], 14)
        else:
            m.lathe("plain", (x, -.2, 4.55), [(.38, 0), (.38, .12), (.28, .16), (.28, .9), (.38, .94), (.38, 1.06), (0, 1.06)], lambda r, c, k=i: (.90, .78, .58) if r in (0, 1, 4, 5) else colors[(k + 1) % 6], 12)
    return m


def rug(code, at, wide, long, turn=0.0):
    m, look = Model(), LOOK[code]
    colors = [look["trim"], look["soft"], look["accent"], tone(look["soft"], 1.1), look["trim"]]
    n = 40
    # Each ring is a thin sheet of its own. That way none of them fight.
    for k, (r0, r1) in enumerate(((1.0, .92), (.92, .74), (.74, .66), (.66, .3), (.3, 0))):
        for i in range(n):
            a, b = TAU * i / n, TAU * (i + 1) / n
            p = [(math.cos(g) * wide * r, math.sin(g) * long * r, .045) for g, r in ((a, r1), (a, r0), (b, r0), (b, r1))]
            m.quad("stucco", p, [(0, 0, 1)] * 4, [(q[0] / 4, q[1] / 4) for q in p], [colors[k]] * 4, False)
    out = Model()
    put(out, m, at, turn)
    return out


WEAR = [(-5, -4), (5, -4), (5, 0), (11, 0), (11, 28), (-11, 28), (-11, 0), (-5, 0)]


def wear(code):
    look = LOOK[code]
    m = Model(PICTURES)
    hub, tall, low = (0.0, 14.0), 12.0, 2.5
    spread(m, *look["floor"], hub, None, WEAR, 0.0, 8.0)
    walls(m, look, WEAR, tall, low)
    rise = {"br": 6.0, "ff": 4.0, "dl": 4.0}.get(code, 2.6)
    dome(m, *look["top"], hub, WEAR, tall, rise, 8.0)
    gaps = [(0, .4, 9.6)]
    base_pic = "ice" if code == "br" else "stucco"
    rail_along(m, base_pic, WEAR, 0, .55, .18, tone(look["trim"], .92), gaps)
    rail_along(m, base_pic, WEAR, low, .32, .16, look["trim"], gaps)
    rail_along(m, base_pic, WEAR, tall - .3, .8, .4, look["trim"])
    post = pillar(code, tall / .8)
    for x in (-11.0, 11.0):
        for y in (0.0, 16.5, 28.0):
            put(m, post, (x, y, 0), 0.0, .8)
    def clear(i, along, z):
        if i in (0, 1, 7):
            return False
        if i in (3, 5):          # the booths and the pillars
            return not (15.0 < along < 27.0 if i == 3 else 1.0 < along < 13.0)
        return True
    decorate(m, code, WEAR, tall, low, clear, (4,))
    overhead(m, code, hub, WEAR, tall, rise, 0.0)
    # Three shirts and the place's own picture, big, over the counter
    for k, x in enumerate((-4.6, 0, 4.6)):
        shirt(m, code, (x, 27.55, 10.5), tints(code)[(k + 1) % 3], 1.45 if k == 1 else 1.1, (1.0, .97, .90) if k != 1 else tints(code)[0])
    put(m, bar(code, 9.0, 2.2, 2.0), (0, 18.4, 0))
    put(m, bolts(code), (-6.4, 26.6, 0))
    put(m, bolts(code), (6.4, 26.6, 0))
    put(m, booth(code), (9.2, 20.6, 0), -math.pi / 2)
    put(m, booth(code), (-9.2, 20.6, 0), math.pi / 2)
    put(m, rack(code), (-9.2, 8.2, 0), math.pi / 2)
    put(m, rack(code), (9.2, 8.2, 0), -math.pi / 2)
    put(m, mirror(code), (8.8, 13.8, 0), -math.pi / 2 - .3, .95)
    put(m, dummy(code), (-8.8, 13.9, 0), math.pi / 2 - .3)
    put(m, dummy(code, True), (-8.2, 2.2, 0), math.pi - .7)
    put(m, corner(code), (8.4, 2.3, 0), math.pi + .7, .72)
    put(m, rug(code, (0, 9.0, 0), 5.0, 4.6), (0, 0, 0))
    return m


# ---------------------------------------------------------------- the doodle shop
PET = [(-8.25, -19.9), (8.25, -19.9), (19.9, -8.25), (19.9, 8.25), (8.25, 19.9), (-8.25, 19.9), (-19.9, 8.25), (-19.9, -8.25)]


def kennel(code):
    m, look = Model(), LOOK[code]
    pic = {"br": "ice", "dl": "quilt", "tt": "brick"}.get(code, "planks")
    color = look["low"][1] if code in ("br", "dl", "tt", "mm") else look["wall"][1]
    m.box(pic, (-1.9, -1.5, 0), (-1.65, 2.2, 2.7), color, 5, .04)
    m.box(pic, (1.65, -1.5, 0), (1.9, 2.2, 2.7), color, 5, .04)
    m.box(pic, (-1.8, 2.0, 0), (1.8, 2.2, 2.7), color, 5)
    front_ = [(-1.9, 0), (-1.05, 0)] + [(-math.cos(math.pi * i / 10) * 1.05, 1.35 + math.sin(math.pi * i / 10) * 1.0) for i in range(11)] + [(1.05, 0), (1.9, 0), (1.9, 2.6), (0, 4.4), (-1.9, 2.6)]
    for a, b in (((-1.9, -1.05), None), ((1.05, 1.9), None)):       # either side of the way in, then over it
        m.box(pic, (a[0], -1.6, 0), (a[1], -1.4, 2.7), color, 5)
    arch_ = front_[2:13]
    for p, q in zip(arch_, arch_[1:]):
        top = lambda x: 2.6 + 1.8 * (1 - abs(x) / 1.9)
        m.quad(pic, [(p[0], -1.6, p[1]), (q[0], -1.6, q[1]), (q[0], -1.6, top(q[0])), (p[0], -1.6, top(p[0]))], [(0, -1, 0)] * 4,
               [(p[0] / 5, -p[1] / 5), (q[0] / 5, -q[1] / 5), (q[0] / 5, -top(q[0]) / 5), (p[0] / 5, -top(p[0]) / 5)], [color] * 4)
    for s in (-1, 1):
        x0, x1 = sorted((s * 1.05, s * 1.9))
        t0, t1 = 2.6 + 1.8 * (1 - abs(x0) / 1.9), 2.6 + 1.8 * (1 - abs(x1) / 1.9)
        m.quad(pic, [(x0, -1.6, 2.6), (x1, -1.6, 2.6), (x1, -1.6, t1), (x0, -1.6, t0)], [(0, -1, 0)] * 4, [(0, 0), (.2, 0), (.2, .2), (0, .2)], [color] * 4)
        roof_ = [(s * 2.3, -1.9, 2.25), (s * 2.3, 2.4, 2.25), (0, 2.4, 4.6), (0, -1.9, 4.6)]
        n = unit((s * .72, 0, .70))
        for off in (0, -.22):
            p = [(x, y, z + off) for x, y, z in roof_]
            if (s < 0) == (off == 0):
                p.reverse()
            m.quad("ice" if code == "br" else "planks", p, [n if off == 0 else mul(n, -1)] * 4, [(0, 0), (.8, 0), (.8, .6), (0, .6)], [look["trim"] if off == 0 else tone(look["trim"], .7)] * 4)
    m.tube([(0, -1.95, 4.62), (0, 2.45, 4.62)], .20, look["accent"], 8)
    m.box("plain", (-1.7, -1.3, 0), (1.7, 2.1, .06), tone(color, .35), 4)
    motif(m, code, (0, -1.85, 3.2), .5, look["accent"])
    m.ball((2.7, -1.9, .55), .55, lambda r, c: look["soft"] if (c // 3) % 2 else (1, 1, 1), 14, 9)
    for x in (-3.2, -2.2):       # a bone
        for y in (-2.05, -1.75):
            m.ball((x, y, .2), .22, (1.0, .98, .90), 9, 6)
    m.tube([(-3.2, -1.9, .2), (-2.2, -1.9, .2)], .14, (1.0, .98, .90), 7)
    return m


def counter(m, code, shape, tall=2.1):
    """A counter of any outline, seen from inside the room and from above."""
    look = LOOK[code]
    pic, color = {"br": ("ice", look["low"][1]), "dl": ("quilt", look["low"][1]), "dg": ("planks", look["trim"]), "mm": ("plain", look["low"][1]),
                  "ff": ("planks", look["wall"][1]), "dd": ("planks", look["wood"]), "tt": ("brick", look["low"][1])}[code]
    cap = look["trim"] if code not in ("dd", "ff", "dg") else tone(look["wood"], 1.25) if code != "dg" else look["accent"]
    top_pic = {"br": "ice", "dd": "timber", "ff": "timber"}.get(code, "stucco")
    hub = (sum(p[0] for p in shape) / len(shape), sum(p[1] for p in shape) / len(shape))
    for a, b in zip(shape, shape[1:] + shape[:1]):
        long = math.hypot(b[0] - a[0], b[1] - a[1])
        n = ((b[1] - a[1]) / long, -(b[0] - a[0]) / long, 0)
        in_ = lambda p, d: (p[0] - n[0] * d, p[1] - n[1] * d)
        p, q = in_(a, .15), in_(b, .15)
        m.quad(pic, [(*p, 0), (*q, 0), (*q, tall - .3), (*p, tall - .3)], [n] * 4, [(0, 0), (long / 5, 0), (long / 5, -.36), (0, -.36)], [tone(color, .82)] * 2 + [color] * 2)
        m.quad(top_pic, [(*a, tall - .34), (*b, tall - .34), (*b, tall), (*a, tall)], [n] * 4, [(0, 0), (long / 5, 0), (long / 5, -.07), (0, -.07)], [tone(cap, .88)] * 4)
        for i in range(int(long / 2.2)):
            part = Model()
            motif(part, code, (0, 0, 0), .42, look["accent"] if code != "dg" else [(1.0, .60, .76), (1.0, .86, .32), (.74, .62, 1.0)][i % 3])
            t = (i + .5) / int(long / 2.2)
            spot = mix(p, q, t)
            put(m, part, (spot[0] + n[0] * .08, spot[1] + n[1] * .08, .95), facing(n))
    return pic, cap, top_pic


def flat_top(m, pic, points, z, color):
    """Fills four corners, given around the edge."""
    m.quad(pic, [(*p, z) for p in points], [(0, 0, 1)] * 4, [(p[0] / 5, p[1] / 5) for p in points], [color] * 4, False)


def pet(code):
    look = LOOK[code]
    m = Model(PICTURES)
    hub, tall, low = (0.0, 0.0), 18.1, 2.5
    spread(m, *look["floor"], hub, None, PET, 0.0, 8.0)
    # The three walls at the back are the front of the aquarium.
    glass = (3, 4, 5)
    walls(m, look, PET, tall, low, skip=glass)
    rise = {"br": 7.0, "ff": 5.0, "dl": 5.0}.get(code, 3.4)
    dome(m, *look["top"], hub, PET, tall, rise, 9.0)
    base_pic = "ice" if code == "br" else "stucco"
    bare = [(i, 0.0, math.hypot(PET[(i + 1) % 8][0] - PET[i][0], PET[(i + 1) % 8][1] - PET[i][1])) for i in glass]
    rail_along(m, base_pic, PET, 0, .55, .18, tone(look["trim"], .92), [(0, 4.2, 12.3)] + bare)
    rail_along(m, base_pic, PET, low, .32, .16, look["trim"], [(0, 4.2, 12.3)] + bare)
    rail_along(m, base_pic, PET, tall - .3, .8, .5, look["trim"])
    for i in glass:              # the frame the glass sits in
        a, b = PET[i], PET[(i + 1) % 8]
        long, n, _, _ = side(a, b)
        for z0, z1 in ((0, 1.9), (16.5, 18.2)):
            part = Model()
            part.box(base_pic, (-long / 2, -.35, z0), (long / 2, .1, z1), tone(look["trim"], .95), 6, .12)
            put(m, part, (*mix(a, b, .5), 0), facing(n))
    post = pillar(code, tall / .72)
    for i, (x, y) in enumerate(PET):
        put(m, post, (x, y, 0), 0.0, .72)
    # Along the top of the door wall only. The rest have pictures on them.
    a, b = PET[0], PET[1]
    if code in ("tt", "ff"):
        bunting(m, (a[0] + 1, a[1] + .3), (b[0] - 1, b[1] + .3), 16.6, 1.8, [look["soft"], look["trim"], look["accent"]], 1.3)
    line = PET[6:] + PET[:4]
    rnd = random.Random(code)
    for a, b in zip(line, line[1:]):
        long, n, _, _ = side(a, b)
        for k in range(int(long / 2.0)):
            x, y = mix(a, b, (k + .5) / int(long / 2.0))
            x, y = x + n[0] * .3, y + n[1] * .3
            if code == "br":
                m.lathe("plain", (x, y, 17.7), [(0, -rnd.uniform(.6, 1.2)), (.10, -.5), (.26, -.1), (.30, .3)], (.90, .98, 1.0), 6)
            elif code == "dg":
                m.ball((x, y, 17.7), (1.5, 1.5, rnd.uniform(.5, .8)), tone((.50, .84, .36), rnd.uniform(.86, 1.12)), 8, 5, "leaves")
            elif code == "dl":
                m.ball((x, y, 18.0), (1.6, 1.6, rnd.uniform(.6, 1.0)), (.84, .88, 1.0), 10, 6)
            elif code == "dd":
                m.ball((x, y, 17.4), .3, look["trim"], 8, 5)
                q = mix(a, b, min((k + 1.5) / int(long / 2.0), 1.0))
                m.tube([(x + (q[0] + n[0] * .3 - x) * t / 5, y + (q[1] + n[1] * .3 - y) * t / 5, 17.4 - .5 * math.sin(math.pi * t / 5)) for t in range(6)], .12, (.94, .85, .65), 5)
    if code == "mm":
        for i in range(4):
            part = Model()
            note(part, (0, 0, 0), 1.3, [look["accent"], look["low"][1]][i % 2])
            put(m, part, (-6.4 + i * 4.3, -19.5, 12.5 + 1.4 * (i % 2)), math.pi)
    else:
        for x in (-6.0, 6.0):
            part = Model()
            motif(part, code, (0, 0, 0), 1.3, look["accent"])
            put(m, part, (x, -19.6, 8.5), math.pi)
    overhead(m, code, hub, PET, tall, rise, 0.0)
    # The counters follow the originals, which the bowls and tanks stand on.
    _, cap, pic = counter(m, code, [(-17.3, 9.0), (-16.9, 8.25), (17.0, 8.25), (17.3, 9.0), (17.5, 10.5), (-17.7, 10.5)])
    for pts in ([(-20, 8.2), (19.9, 8.2), (17.5, 10.5), (-17.7, 10.5)],):
        flat_top(m, pic, pts, 2.1, cap)
    for s in (-1, 1):
        edge = [(s * 16.9, -7.2), (s * 16.9, 8.3)], [(s * 8.3, -15.6), (s * 16.9, -7.2)], [(s * 8.3, -19.8), (s * 8.3, -15.6)]
        for a, b in edge:
            if s < 0:
                a, b = b, a
            strip = Model()
            long = math.hypot(b[0] - a[0], b[1] - a[1])
            n = (-(b[1] - a[1]) / long, (b[0] - a[0]) / long, 0)
            look_pic, color = {"br": ("ice", look["low"][1]), "dl": ("quilt", look["low"][1]), "dg": ("planks", look["trim"]), "mm": ("plain", look["low"][1]),
                               "ff": ("planks", look["wall"][1]), "dd": ("planks", look["wood"]), "tt": ("brick", look["low"][1])}[code]
            strip.box(look_pic, (-long / 2, .2, 0), (long / 2, .5, 1.8), color, 5)
            strip.box(pic, (-long / 2, -.02, 1.76), (long / 2, .5, 2.1), cap, 5, .08)
            count = max(int(long / 2.4), 1)
            for k in range(count):
                motif(strip, code, (-long / 2 + long * (k + .5) / count, .16, .95), .42, look["accent"] if code != "dg" else [(1.0, .60, .76), (1.0, .86, .32), (.74, .62, 1.0)][k % 3])
            put(m, strip, (*mix(a, b, .5), 0), facing(n))
        flat = [(s * 19.9, -8.2), (s * 19.9, 8.3), (s * 16.9, 8.3), (s * 16.9, -7.2)], [(s * 8.3, -19.8), (s * 19.9, -8.2), (s * 16.9, -7.2), (s * 8.3, -15.6)]
        for pts in flat:
            flat_top(m, pic, pts if s > 0 else pts[::-1], 2.1, cap)
    put(m, kennel(code), (-9.6, -9.0, 0), math.pi * .75)
    put(m, corner(code), (11.8, -8.0, 0), -math.pi * .75, .72)
    put(m, rug(code, (0, -2.5, 0), 5.4, 4.0), (0, 0, 0))
    return m


def main():
    """With names after it, only those are built: hq, gag, wear or pet."""
    os.makedirs(OUT, exist_ok=True)
    wanted = sys.argv[1:] or ["hq", "gag", "wear", "pet"]
    for code in LOOK:
        made = []
        if "hq" in wanted:
            room, props = hq(code)
            made += [("hq_" + code, room), ("hq_%s_props" % code, props)]
        made += [("%s_%s" % (kind, code), build(code)) for kind, build in (("gag", gag), ("wear", wear), ("pet", pet)) if kind in wanted]
        for name, model in made:
            path = os.path.join(OUT, name + ".glb")
            print("%-14s %6d triangles %5d KB" % (name, model.save(path), os.path.getsize(path) // 1024))


if __name__ == "__main__":
    main()
