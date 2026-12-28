"""Builds the places the Toontorial happens in: Tom's gag shop and the town outside it.

    python tools/build_tutorial_town.py

Writes to assets/interiors/toontorial:
  tom_shop.glb     the inside of the shop, in the room's own places
  tom_front.glb    the shop's front and its two neighbors
  town.glb         the rest of the town
  tom_shop.json, town_shop.json, town_plaza.json     what toons bump into
  town_shop_floor.json, town_plaza_floor.json        what they stand on
  town_words.json  what is written on the signs
and three pictures to assets/tunnels.

Toon HQ is the original one, and tutorial_dress.gd puts the new tunnel in. The town is in the scene twice, once
outside Tom's window and once after the Flunky, so it is made in the places of
tutorial_street.dna. scenes/interiors/tutorial_dress.gd puts it in place.
"""
import json
import math
import os
import random

import build_tunnels as kit
from build_interiors import balloons, bunting, dome, facing, put, rail_along, seat, side, spread, walls
from build_toontorial import BLUE, CREAM, DARK, FLAGS, GOLD, GREEN, PICTURES, PINK, RED, WOOD, bloom, bunch, pie, post, seltzer, tub_flowers
from build_tunnels import Model, add, flower, mix, smooth, star, sub, tone, unit

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "interiors", "toontorial")
TAU = math.tau
TEAL, PURPLE, ORANGE, SKY, LEAF = (.20, .62, .60), (.62, .46, .84), (.98, .58, .26), (.56, .82, .98), (.42, .74, .32)
INK = (.24, .17, .34)
METAL = (.80, .84, .90)


class Solid:
    """What stops a toon, as plain triangles."""

    def __init__(self):
        self.tris = []

    def quad(self, a, b, c, d):
        self.tris += [(a, b, c), (a, c, d)]

    def wall(self, a, b, low=-1.0, high=30.0):
        self.quad((a[0], a[1], low), (b[0], b[1], low), (b[0], b[1], high), (a[0], a[1], high))

    def fence(self, points, low=-1.0, high=9.0):
        for a, b in zip(points, points[1:] + points[:1]):
            self.wall(a, b, low, high)

    def post(self, at, r, high=9.0):
        self.fence([(at[0] + math.cos(TAU * i / 8) * r, at[1] + math.sin(TAU * i / 8) * r) for i in range(8)], -1.0, high)

    def box(self, x0, y0, x1, y1, high=9.0):
        self.fence([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], -1.0, high)

    def save(self, name, place, more=()):
        rows = [[round(v, 3) for p in tri for v in place(p)] for tri in self.tris] + list(more)
        with open(os.path.join(OUT, name), "w") as out:
            json.dump({"triangles": rows}, out, separators=(",", ":"))
        return len(rows)


WORDS = {"shop": [], "front": [], "town": []}


def words(where, text, at, turn, tall, color=INK):
    WORDS[where].append({"text": text, "at": [round(v, 3) for v in (at[0], at[2], -at[1])], "turn": round(math.degrees(turn), 2), "tall": tall, "color": list(color)})


# ---------------------------------------------------------------- pictures
def pictures():
    fine, soft = kit.noise(5, 48), kit.noise(6, 7)
    rnd = random.Random(21)
    side_, spots = 9, []
    for j in range(side_):
        for i in range(side_):
            spots.append(((i + .5 + (.5 if j % 2 else 0) + rnd.uniform(-.17, .17)) / side_ % 1, (j + .5 + rnd.uniform(-.15, .15)) / side_, rnd.uniform(.86, 1.0)))
    near = {}
    for j in range(side_):
        for i in range(side_ + 1):
            near[(i, j)] = [s for s in spots if min(abs(s[0] - (i + .5) / side_) % 1, 1 - abs(s[0] - (i + .5) / side_) % 1) < 2.1 / side_
                            and min(abs(s[1] - (j + .5) / side_), 1 - abs(s[1] - (j + .5) / side_)) < 1.8 / side_]

    def cobble(u, v):
        best = [(9, 1), (9, 1)]
        for x, y, light in near[(int(u * side_), int(v * side_))]:
            dx, dy = abs(u - x), abs(v - y)
            d = math.hypot(min(dx, 1 - dx), min(dy, 1 - dy))
            if d < best[0][0]:
                best = [(d, light), best[0]]
            elif d < best[1][0]:
                best[1] = (d, light)
        edge = (best[1][0] - best[0][0]) * side_
        k = smooth(.05, .22, edge)
        value = best[0][1] * (.92 + .08 * smooth(.2, .7, edge)) - .05 * fine(u, v)
        return tuple(a * (1 - k) + value * k for a in (.66, .60, .54))

    def grass(u, v):
        blade = .5 + .5 * math.sin((u * 26 + 2.5 * soft(v, u)) * TAU) * math.sin((v * 13 + 2 * soft(u, v)) * TAU)
        value = .86 + .10 * blade - .10 * soft(u, v) - .06 * fine(u, v)
        return (value * .98, value, value * .92)

    def paper(u, v):
        band = u * 8 % 1.0
        value = 1.0 if int(u * 8) % 2 else .925
        value -= .05 * (smooth(.06, 0, band) + smooth(.94, 1, band)) + .015 * fine(u, v)
        for x, y in ((.1875, .25), (.6875, .25), (.4375, .75), (.9375, .75)):
            a, r = math.atan2(v - y, u - x), math.hypot(u - x, v - y)
            if r < .030 + .014 * math.cos(5 * (a + math.pi / 2)):
                value = .86
        return (value, value, value)

    folder = os.path.join(ROOT, "assets", "tunnels")
    for name, draw in (("cobble", cobble), ("grass", grass), ("paper", paper)):
        kit.png(os.path.join(folder, name + ".png"), 256, draw)


# ---------------------------------------------------------------- small pieces
def arch_shape(w, h, count=8):
    """A window or door with a round top, standing on z = 0."""
    r = w / 2
    flat = max(h - r * .8, .1)
    return [(-r, 0), (r, 0)] + [(math.cos(math.pi * i / count) * r, flat + math.sin(math.pi * i / count) * (h - flat)) for i in range(count + 1)]


def round_shape(r, count=20):
    return [(math.cos(TAU * i / count) * r, math.sin(TAU * i / count) * r) for i in range(count)]


def card_shape(w, h, r=.35, count=4):
    """A board with round corners, around its middle."""
    out = []
    for cx, cz, start in ((w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 1), (-w / 2 + r, -h / 2 + r, 2), (w / 2 - r, -h / 2 + r, 3)):
        out += [(cx + math.cos((start + i / count) * math.pi / 2) * r, cz + math.sin((start + i / count) * math.pi / 2) * r) for i in range(count + 1)]
    return out


def pane(m, at, shape, low, high):
    """Glass: lighter toward the top, with a shine across it."""
    zs = [z for _, z in shape]
    z0, z1 = min(zs), max(zs)
    mid = (sum(x for x, _ in shape) / len(shape), (z0 + z1) / 2)
    tint = lambda z: mix(low, high, (z - z0) / (z1 - z0))
    n = (0, -1, 0)
    for a, b in zip(shape, shape[1:] + shape[:1]):
        m.tri("plain", (add(at, (mid[0], 0, mid[1])), add(at, (a[0], 0, a[1])), add(at, (b[0], 0, b[1]))), (n, n, n), [(0, 0)] * 3, (tint(mid[1]), tint(a[1]), tint(b[1])), False)
    w, h = max(x for x, _ in shape) - min(x for x, _ in shape), z1 - z0
    for k in (0, .16):
        p = [(mid[0] + w * (x + k), z0 + h * z) for x, z in ((-.30, .30), (-.22, .30), (-.02, .62), (-.10, .62))]
        m.quad("plain", [add(at, (x, -.03, z)) for x, z in p], [n] * 4, [(0, 0)] * 4, [(.96, .99, 1.0)] * 4, False)


def grown(shape, by):
    zs = [z for _, z in shape]
    mid = (sum(x for x, _ in shape) / len(shape), (min(zs) + max(zs)) / 2)
    w, h = max(x for x, _ in shape) - min(x for x, _ in shape), max(zs) - min(zs)
    return [(mid[0] + (x - mid[0]) * (1 + 2 * by / w), mid[1] + (z - mid[1]) * (1 + 2 * by / h)) for x, z in shape]


def window(m, at, w, h, trim, lit=False, shutter=None, box=None, rnd=None):
    shape = arch_shape(w, h)
    mid = (0, h * .5)
    m.slab(at, grown(shape, .34), .30, trim, .0, "plain", mid)
    glass = ((1.0, .80, .40), (1.0, .95, .70)) if lit else ((.42, .68, .90), (.80, .95, 1.0))
    pane(m, add(at, (0, -.33, 0)), shape, *glass)
    m.box("plain", add(at, (-.07, -.46, 0)), add(at, (.07, -.3, h - .05)), trim, 4)
    m.box("plain", add(at, (-w / 2, -.46, h * .46)), add(at, (w / 2, -.3, h * .46 + .14)), trim, 4)
    m.box("plain", add(at, (-w / 2 - .55, -.62, -.5)), add(at, (w / 2 + .55, .05, -.2)), trim, 4, .08)
    if shutter:
        for s in (-1, 1):
            x = s * (w / 2 + .82)
            m.box("planks", add(at, (x - .42, -.26, .05)), add(at, (x + .42, .02, h * .86)), shutter, 3, .08)
    if box:
        m.box("planks", add(at, (-w / 2 - .2, -1.15, -1.15)), add(at, (w / 2 + .2, -.05, -.42)), box, 4, .08)
        n = max(int(w / .75), 3)
        for i in range(n):
            x = -w / 2 + w * (i + .5) / n
            m.ball(add(at, (x, -.62, -.28)), (.44, .40, .34), LEAF, 7, 4, "leaves")
            m.ball(add(at, (x, -.86, .06)), .25, rnd.choice([PINK, GOLD, CREAM, RED, PURPLE]), 6, 4)


def door(m, at, w, h, trim, color):
    shape = arch_shape(w, h)
    mid = (0, h * .5)
    m.slab(at, grown(shape, .5), .45, trim, 0, "plain", mid)
    m.slab(at, shape, .52, color, .06, "plain", mid)
    pane(m, add(at, (0, -.62, h * .54)), arch_shape(w * .62, h * .33), (.42, .68, .90), (.84, .96, 1.0))
    for z in (.12, .30):
        m.box("plain", add(at, (-w * .33, -.66, h * z)), add(at, (w * .33, -.5, h * (z + .14))), tone(color, .84), 4, .05)
    m.ball(add(at, (w * .34, -.8, h * .46)), .2, GOLD, 8, 6)
    m.box("stucco", add(at, (-w / 2 - .7, -1.5, -.2)), add(at, (w / 2 + .7, 0, .14)), (.90, .86, .80), 5, .06)


def awning(m, x0, x1, z, colors, out=2.7, drop=1.7):
    n = max(int((x1 - x0) / 1.0), 3) | 1
    for i in range(n):
        a, b = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n
        tint = colors[i % 2]
        rows = [(-.1, z), (-out * .55, z - drop * .32), (-out, z - drop)]
        for (y0, z0), (y1, z1) in zip(rows, rows[1:]):
            n0 = unit((0, -(z0 - z1), y0 - y1))
            for way, k in ((1, 1.0), (-1, .70)):
                m.quad("plain", [(a, y0, z0 - (way < 0) * .02), (b, y0, z0 - (way < 0) * .02), (b, y1, z1 - (way < 0) * .02), (a, y1, z1 - (way < 0) * .02)], [tuple(v * way for v in n0)] * 4, [(0, 0)] * 4, [tone(tint, k)] * 4)
        c = (a + b) / 2
        for way in (1, -1):
            top, low = z - drop, z - drop - .75
            p = [(a, -out, top), (b, -out, top), (b, -out, low + .3), (c, -out, low), (a, -out, low + .3)]
            for i1, i2, i3 in ((0, 1, 2), (0, 2, 3), (0, 3, 4)):
                m.tri("plain", (p[i1], p[i2], p[i3]), ((0, -way, 0),) * 3, [(0, 0)] * 3, [tone(tint, .95 if way > 0 else .7)] * 3)


def board(m, at, w, h, face, rim):
    m.slab(at, card_shape(w + .5, h + .5, .55), .30, rim)
    m.slab(at, card_shape(w, h, .42), .40, face)


def chimney(m, at, tall, rnd):
    x, y, z = at
    lean = rnd.uniform(-.22, .22)
    for i in range(4):
        m.box("brick", (x - .9 + lean * i, y - .9, z + tall * i / 4), (x + .9 + lean * i, y + .9, z + tall * (i + 1) / 4 + .02), (.92, .52, .40), 5)
    m.box("stucco", (x - 1.2 + lean * 3, y - 1.2, z + tall), (x + 1.2 + lean * 3, y + 1.2, z + tall + .5), CREAM, 5, .1)
    m.lathe("plain", (x + lean * 3, y, z + tall + .5), [(.55, 0), (.42, 1.1), (.55, 1.2), (.3, 1.2)], ORANGE, 9)


def warp(m, w, h, flare, bow):
    """Nothing in Toontown is square. Walls get wider toward the top and lean out in the middle."""
    def bend(p):
        t = min(max(p[2] / h, 0.0), 1.25)
        return (p[0] * (1 + flare * t), p[1] - bow * math.sin(math.pi * min(t, 1.0)), p[2])
    for pic in m.parts:
        m.parts[pic] = [(bend(p), n, uv, c) for p, n, uv, c in m.parts[pic]]


def skin(m, pic, color, x0, x1, z0, z1, y=0.0, across=5, up=6):
    for i in range(across):
        for j in range(up):
            a, b = x0 + (x1 - x0) * i / across, x0 + (x1 - x0) * (i + 1) / across
            c, d = z0 + (z1 - z0) * j / up, z0 + (z1 - z0) * (j + 1) / up
            k = [tone(color, .84 + .16 * smooth(0, 5, z)) for z in (c, c, d, d)]
            m.quad(pic, [(a, y, c), (b, y, c), (b, y, d), (a, y, d)], [(0, -1, 0)] * 4, [(a / 7, -c / 7), (b / 7, -c / 7), (b / 7, -d / 7), (a / 7, -d / 7)], k)


def shingles(m, p, color, scale=5.0):
    """One slope of a roof, seen from both sides."""
    n = unit(kit.cross(sub(p[1], p[0]), sub(p[3], p[0])))
    long, tall = math.dist(p[0], p[1]), math.dist(p[0], p[3])
    uv = [(0, tall / scale), (long / scale, tall / scale), (long / scale, 0), (0, 0)]
    shade = [tone(color, .92)] * 2 + [tone(color, 1.06)] * 2
    m.quad("shingle", p, [n] * 4, uv, shade)
    m.quad("shingle", [add(q, tuple(-v * .03 for v in n)) for q in p], [tuple(-v for v in n)] * 4, uv, [tone(c, .7) for c in shade])


def roof(m, kind, w, h, look, rnd):
    r, trim, wall = look["roof"], look["trim"], look["wall"]
    x = w / 2
    if kind == "gable":
        top = h + w * .46
        n = (0, -1, 0)
        m.tri(wall[0], ((-x, 0, h), (x, 0, h), (0, 0, top)), (n, n, n), [(-x / 7, -h / 7), (x / 7, -h / 7), (0, -top / 7)], [wall[1]] * 3)
        for s in (-1, 1):
            shingles(m, [(s * (x + 1.1), -1.2, h - .9), (s * (x + 1.1), 9, h - .9), (0, 9, top + .35), (0, -1.2, top + .35)], r)
            m.tube([(s * (x + 1.1), -1.2, h - .9), (s * x * .5, -1.25, (h + top) / 2 - .1), (0, -1.2, top + .35)], .28, trim, 6)
        m.slab((0, 0, h + w * .17), round_shape(1.35, 16), .3, trim)
        pane(m, (0, -.33, h + w * .17), round_shape(1.0, 16), (.42, .68, .90), (.84, .96, 1.0))
        m.ball((0, -1.2, top + .8), .45, look["pop"], 9, 6)
    elif kind == "mansard":
        z = h + 5.0
        for a, b, c, d in (((-x - .8, -.9), (x + .8, -.9), (x - 1.6, 1.6), (-x + 1.6, 1.6)), ((x + .8, -.9), (x + .8, 9), (x - 1.6, 7), (x - 1.6, 1.6)), ((-x - .8, 9), (-x - .8, -.9), (-x + 1.6, 1.6), (-x + 1.6, 7))):
            shingles(m, [(a[0], a[1], h + .3), (b[0], b[1], h + .3), (c[0], c[1], z), (d[0], d[1], z)], r)
        m.box("stucco", (-x + 1.2, 1.2, z - .1), (x - 1.2, 7, z + .5), trim, 5, .1)
        for s in ((-1, 1) if w > 15 else (0,)):
            c = s * w * .22
            m.box("plain", (c - 1.35, -.7, h + .6), (c + 1.35, 1.6, h + 2.9), trim, 4, .1)
            m.lathe("plain", (c, .4, h + 2.8), [(1.55, -1.3), (1.55, 1.2)], look["pop"], 14, axis="y")
            m.slab((c, -.72, h + 2.8), round_shape(1.55, 16), .18, look["pop"])
            m.slab((c, -.72, h + 1.0), arch_shape(1.7, 2.5), .24, trim, 0, "plain", (0, 1.2))
            pane(m, (c, -.99, h + 1.1), arch_shape(1.4, 2.2), (1.0, .80, .40), (1.0, .95, .70))
    elif kind == "dome":
        m.lathe("shingle", (0, 4, h + .5), [(min(x * .72, 6) * math.cos(a), min(x * .8, 7) * math.sin(a)) for a in [i * math.pi / 14 for i in range(8)]], r, 18, (6, 2))
        top = h + .5 + min(x * .8, 7)
        m.ball((0, 4, top + .5), .7, look["pop"], 10, 7)
        m.tube([(0, 4, top + 1), (0, 4, top + 3.6)], .1, trim, 5)
        for way in (1, -1):
            m.tri("plain", ((0, 4, top + 3.6), (0, 4, top + 2.1), (2.6, 4, top + 2.85)), ((0, -way, 0),) * 3, [(0, 0)] * 3, [look["pop"]] * 3, False)
        parapet(m, w, h, look, .9)
    elif kind == "step":
        for k, (part, z0, z1) in enumerate(((1.0, 0, 1.7), (.68, 1.7, 3.3), (.36, 3.3, 4.7))):
            skin(m, wall[0], wall[1], -x * part, x * part, h + z0, h + z1, 0, 3, 1)
            m.box("stucco", (-x * part - .3, -.5, h + z1 - .1), (x * part + .3, .7, h + z1 + .4), trim, 5, .1)
        star(m, (0, -.05, h + 2.6), 1.25, look["pop"])
        m.ball((0, 0, h + 5.7), .65, look["pop"], 10, 7)
    else:       # a wavy top
        n = 20
        shape = [(x, 0), (-x, 0)] + [(-x + w * i / n, 2.0 + 2.6 * math.sin(math.pi * i / n) ** 2 + .7 * math.cos(3 * TAU * i / n)) for i in range(n + 1)]
        m.slab((0, .1, h), shape, .2, wall[1], 0, wall[0], (0, 1.2))
        m.tube([(px, -.15, h + pz) for px, pz in shape[2:]], .34, trim, 6)
        m.slab((0, -.1, h + 2.1), round_shape(1.2, 16), .3, look["pop"], .2)


def parapet(m, w, h, look, tall):
    m.box("stucco", (-w / 2, -.35, h), (w / 2, .5, h + tall), look["trim"], 5, .08)
    n = max(int(w / 2.4), 3)
    for i in range(n):
        m.ball((-w / 2 + w * (i + .5) / n, -.05, h + tall + .25), .4, look["pop"], 8, 5)


LOOKS = [
    dict(wall=("stucco", (1.0, .84, .50)), trim=(1.0, .97, .88), roof=(.88, .36, .30), pop=TEAL, door=(.30, .56, .84), cloth=(RED, CREAM), base="brick"),
    dict(wall=("stucco", (.62, .84, .92)), trim=(1.0, .98, .94), roof=(.42, .46, .78), pop=GOLD, door=(.90, .40, .34), cloth=(BLUE, CREAM), base="brick"),
    dict(wall=("brick", (.98, .60, .46)), trim=(.98, .93, .80), roof=(.30, .60, .56), pop=GOLD, door=(.28, .60, .44), cloth=(GREEN, CREAM), base="stucco"),
    dict(wall=("stucco", (.98, .72, .76)), trim=(1.0, .97, .94), roof=(.60, .40, .66), pop=(.52, .82, .84), door=(.52, .40, .74), cloth=(PINK, CREAM), base="brick"),
    dict(wall=("planks", (.72, .88, .56)), trim=(1.0, .98, .88), roof=(.80, .50, .30), pop=RED, door=(.94, .62, .26), cloth=(ORANGE, CREAM), base="stucco"),
    dict(wall=("stucco", (.80, .72, .94)), trim=(1.0, .96, .84), roof=(.34, .56, .72), pop=PINK, door=(.86, .34, .46), cloth=(PURPLE, CREAM), base="brick"),
    dict(wall=("planks", (.98, .80, .56)), trim=(.30, .60, .58), roof=(.92, .52, .32), pop=CREAM, door=(.24, .54, .60), cloth=(TEAL, CREAM), base="brick"),
]
ROOFS = ["gable", "mansard", "wave", "step", "dome"]


def house(w, look, kind, rnd, name=""):
    """One storefront, facing -y, standing on z = 0 with its wall at y = 0."""
    m = Model(PICTURES)
    h = rnd.uniform(15.5, 18.5)
    x, trim = w / 2, look["trim"]
    skin(m, *look["wall"], -x, x, 0, h)
    m.box(look["wall"][0], (-x, .1, 0), (x, 9, h), tone(look["wall"][1], .86), 7)
    m.box(look["base"], (-x, -.35, 0), (x, .1, 1.5), (.94, .62, .50) if look["base"] == "brick" else (.86, .82, .78), 6, .06)
    for s in (-1, 1):
        for k in range(8):
            wide = 1.25 if k % 2 else .85
            a, b = sorted((s * x, s * (x - wide)))
            m.box("stucco", (a, -.28, 1.5 + (h - 1.5) * k / 8), (b, .1, 1.5 + (h - 1.5) * (k + 1) / 8 - .12), trim, 5, .06)
    m.box("stucco", (-x - .1, -.5, 9.1), (x + .1, .1, 9.6), trim, 5, .1)
    m.box("stucco", (-x - .35, -.8, h - .5), (x + .35, .1, h + .35), trim, 5, .14)
    for i in range(max(int(w / 1.9), 4)):
        c = -x + w * (i + .5) / max(int(w / 1.9), 4)
        m.box("stucco", (c - .22, -.66, h - 1.3), (c + .22, 0, h - .5), tone(trim, .93), 5, .06)
    # The ground floor: a door to one side and shop windows beside it.
    left = rnd.random() < .5
    at = 0.0 if w < 13 else (-1 if left else 1) * (x - 3.7)
    door(m, (at, 0, 0), 3.5, 6.6, trim, look["door"])
    if w >= 13:
        room = (at + 2.6, x - 1.6) if left else (-x + 1.6, at - 2.6)
        wide = room[1] - room[0]
        c = (room[0] + room[1]) / 2
        m.box("planks", (room[0], -.7, 1.1), (room[1], 0, 1.9), look["door"], 4, .08)
        m.box("plain", (room[0], -.3, 1.8), (room[1], .02, 6.4), trim, 4, .08)
        pane(m, (c, -.34, 0), [(-wide / 2 + .3, 2.0), (wide / 2 - .3, 2.0), (wide / 2 - .3, 6.1), (-wide / 2 + .3, 6.1)], (.36, .62, .84), (.78, .94, 1.0))
        for i in range(1, max(int(wide / 3), 2)):
            p = room[0] + wide * i / max(int(wide / 3), 2)
            m.box("plain", (p - .1, -.46, 1.9), (p + .1, -.3, 6.2), trim, 4)
        awning(m, room[0] - .3, room[1] + .3, 8.3, look["cloth"])
    else:
        awning(m, -2.6, 2.6, 8.9, look["cloth"], 2.2, 1.3)
    # The floor above.
    n = 1 if w < 11 else 2 if w < 17 else 3
    for i in range(n):
        c = -x + 1.4 + (w - 2.8) * (i + .5) / n
        window(m, (c, 0, 11.2 if name else 10.9), 2.3, 3.1, trim, rnd.random() < .3, look["pop"] if w / n > 5.6 else None, look["door"] if not name else None, rnd)
    roof(m, kind, w, h, look, rnd)
    if kind in ("mansard", "gable", "wave"):
        chimney(m, (rnd.choice([-1, 1]) * x * .55, 5.5, h + 2), rnd.uniform(3.5, 5.5), rnd)
    if name:
        tall = min(1.15, (w - 3) / (len(name) * .56))
        z = 9.35
        board(m, (0, -.45, z), len(name) * tall * .52 + 1.2, tall + .7, CREAM, look["pop"])
    flare, bow = rnd.uniform(.015, .045), rnd.uniform(.35, .8)
    warp(m, w, h, flare, bow)
    said = []
    if name:
        t = z / h
        said.append((name, (0, -.93 - bow * math.sin(math.pi * t), z), tall))
    return m, said


def place(m, where, part, said, spot, n):
    turn = facing(n)
    put(m, part, spot, turn)
    c, s = math.cos(turn), math.sin(turn)
    for text, p, tall in said:
        words(where, text, (spot[0] + p[0] * c - p[1] * s, spot[1] + p[0] * s + p[1] * c, spot[2] + p[2]), turn, tall)


def tower(m, at, look, tall=21.0, r=2.7):
    m.lathe(look["wall"][0], (at[0], at[1], 0), [(r * 1.12, 0), (r * 1.12, 1.4), (r, 1.5), (r * .96, tall * .5), (r * 1.08, tall)], look["wall"][1], 16, (3, 3))
    for z in (1.4, tall * .46, tall - .3):
        m.lathe("stucco", (at[0], at[1], z), [(r, -.05), (r * 1.2, .05), (r * 1.2, .5), (r, .6)], look["trim"], 16)
    m.lathe("shingle", (at[0], at[1], tall), [(r * 1.55, -.3), (r * 1.05, 1.6), (r * .5, 5.2), (.05, 8.2)], look["roof"], 16, (5, 3))
    m.lathe("plain", (at[0], at[1], tall), [(r * 1.0, -.1), (r * 1.55, -.32)], tone(look["roof"], .6), 16)
    m.ball((at[0], at[1], tall + 8.5), .5, look["pop"], 9, 6)


def tree(m, at, size, tint, rnd):
    skin_ = "leaves" if tint[1] > max(tint[0], tint[2]) else "stucco"     # the leaf picture turns blossoms brown
    x, y = at
    lean = rnd.uniform(-.5, .5)
    m.tube([(x, y, -.2), (x + lean * .3, y, 2.2 * size), (x + lean, y, 4.6 * size), (x + lean * .7, y, 7.0 * size)], lambda t: (.78 - .42 * t) * size, (.66, .44, .30), 8, "timber", (2, 4))
    m.lathe("timber", (x, y, 0), [(1.25 * size, -.05), (.7 * size, .9 * size)], (.62, .41, .28), 8, (3, 1))
    turn = rnd.uniform(0, TAU)
    puffs = [(0, 0, 9.6, 3.3)] + [(math.cos(turn + TAU * i / 5) * 2.4, math.sin(turn + TAU * i / 5) * 2.4, 7.4 + (i % 2) * .9, 2.35) for i in range(5)]
    for px, py, pz, r in puffs:
        c = tone(tint, rnd.uniform(.94, 1.05))
        m.ball((x + lean + px * size, y + py * size, pz * size), (r * size, r * size, r * .86 * size), lambda a, b, c=c: tone(c, .74 + .30 * a / 6), 10, 7, skin_)


def hedge(m, a, b, rnd, tall=7.0):
    long, n, _, _ = side(a, b)
    count = max(int(long / 2.6), 1)
    rows = []
    for i in range(count + 1):
        p = mix(a, b, i / count)
        k = 1 + .10 * math.sin(i * 1.7) + rnd.uniform(-.04, .04)
        rows.append([(p[0] + n[0] * out * k, p[1] + n[1] * out * k, z * k) for out, z in ((.5, 0), (1.2, 1.2), (1.35, tall * .55), (.9, tall * .88), (0, tall), (-1.6, tall * .9), (-1.9, 0))])
    mid = mix(a, b, .5)
    m.grid("leaves", rows, lambda r, c: tone((.46, .78, .34), (.72, .88, 1.0, 1.06, 1.1, .9, .7)[c]), (2, long / 7), False, True, (mid[0] - n[0], mid[1] - n[1], tall * .4))
    for i in range(int(long / 3.4)):
        p = mix(a, b, rnd.random())
        z = rnd.uniform(1.2, tall * .8)
        part = Model(PICTURES)
        bloom(part, (0, 0, 0), .55, rnd.choice([PINK, CREAM, GOLD, PURPLE]))
        put(m, part, (p[0] + n[0] * 1.45, p[1] + n[1] * 1.45, z), facing(n))


def lamppost(m, solid, at, turn):
    part = Model(PICTURES)
    part.lathe("plain", (0, 0, 0), [(.95, 0), (.95, .35), (.6, .7), (.42, 1.4), (.55, 1.6), (.28, 1.9), (.24, 6.0)], TEAL, 10)
    part.tube([(0, 0, 6.0), (.15, 0, 8.4), (0, 0, 9.8), (-.7, 0, 10.7), (-1.6, 0, 10.6), (-2.0, 0, 9.9)], .22, TEAL, 7)
    part.ball((0, 0, 6.1), .42, GOLD, 9, 6)
    part.lathe("plain", (-2.0, 0, 9.3), [(1.05, -.2), (.7, .4), (.2, .75)], RED, 12)
    part.ball((-2.0, 0, 8.9), .66, (1.0, .95, .70), 10, 7)
    put(m, part, (at[0], at[1], 0), turn)
    solid.post(at, .75)


def bench(m, solid, at, turn):
    part = Model(PICTURES)
    for x in (-1.9, 1.9):
        part.box("plain", (x - .16, -.7, 0), (x + .16, .7, 1.35), TEAL, 4, .06)
        part.tube([(x, .55, 1.3), (x, .85, 3.0)], .14, TEAL, 6)
        part.ball((x, .87, 3.1), .24, GOLD, 8, 5)
    for y in (-.55, 0, .5):
        part.box("planks", (-2.4, y - .22, 1.35), (2.4, y + .22, 1.55), RED, 4, .05)
    for z in (1.95, 2.55):
        part.box("planks", (-2.4, .6, z), (2.4, .8, z + .42), RED, 4, .05)
    put(m, part, (at[0], at[1], 0), turn)
    solid.post(at, 1.7, 5)


def barrel_of_gags(m, at, rnd):
    x, y = at
    m.lathe("planks", (x, y, 0), [(1.0, 0), (1.3, 1.1), (1.3, 1.9), (1.05, 3.0), (.9, 3.0), (.9, 2.7), (0, 2.7)], WOOD, 14, (3, 1))
    for z, r in ((.6, 1.21), (2.35, 1.22)):
        m.lathe("plain", (x, y, z), [(r, 0), (r + .06, .02), (r + .04, .28), (r - .02, .3)], METAL, 14)
    for i in range(5):
        a = TAU * i / 5 + rnd.random()
        m.ball((x + math.cos(a) * .5, y + math.sin(a) * .5, 3.05), .42, rnd.choice(FLAGS), 8, 6)


# ---------------------------------------------------------------- the inside of Tom's shop
ROOM = [(-16, -9), (12, -9), (20, -1), (20, 22), (13, 29), (-16, 29)]
SHOP_LOOK = dict(wall=("paper", (1.0, .90, .62)), low=("planks", (.36, .72, .68)))


def panel(m, a, b, z0, z1):
    """A piece of the wall that has the window in it."""
    long, n, _, _ = side(a, b)
    a, b = [(p[0] - n[0] * .06, p[1] - n[1] * .06) for p in (a, b)]
    for low, high, (pic, color) in ((z0, min(z1, 3.2), SHOP_LOOK["low"]), (max(z0, 3.2), z1, SHOP_LOOK["wall"])):
        if high - low < .01:
            continue
        uv = [(a[1] / 8, -low / 8), (b[1] / 8, -low / 8), (b[1] / 8, -high / 8), (a[1] / 8, -high / 8)]
        k0, k1 = (.84, .97) if low < 1 else (.99, .90 if high > 11 else .99)
        m.quad(pic, [(a[0], a[1], low), (b[0], b[1], low), (b[0], b[1], high), (a[0], a[1], high)], [n] * 4, uv, [tone(color, k0)] * 2 + [tone(color, k1)] * 2, False)


def disc(m, at, r0, r1, color, count=40):
    for i in range(count):
        a, b = TAU * i / count, TAU * (i + 1) / count
        tint = color(i) if callable(color) else color
        m.quad("stucco", [(at[0] + math.cos(g) * r, at[1] + math.sin(g) * r, at[2]) for g, r in ((a, r0), (b, r0), (b, r1), (a, r1))], [(0, 0, 1)] * 4,
               [(math.cos(g) * r / 5, math.sin(g) * r / 5) for g, r in ((a, r0), (b, r0), (b, r1), (a, r1))], [tint] * 4, False)


def gag_shelf(wide, rows, rnd):
    """Shelves of gags against a wall, facing -y."""
    m = Model(PICTURES)
    x = wide / 2
    top = rows[-1] + 2.5
    m.box("planks", (-x, .9, 0), (x, 1.1, top), tone(WOOD, .78), 5)
    for s in (-x, x - .35):
        m.box("planks", (s, -.8, 0), (s + .35, 1.1, top), WOOD, 5, .06)
    m.box("stucco", (-x - .3, -1.1, top - .1), (x + .3, 1.1, top + .4), RED, 5, .12)
    for i in range(int(wide / 1.3)):
        m.ball((-x + wide * (i + .5) / int(wide / 1.3), -1.12, top + .15), .2, (1.0, .92, .60), 7, 5)
    m.box("planks", (-x, -.75, .1), (x, .9, rows[0] - .1), tone(TEAL, 1.1), 5, .08)
    for i in range(max(int(wide / 2.6), 1)):
        c = -x + wide * (i + .5) / max(int(wide / 2.6), 1)
        m.box("planks", (c - 1.0, -.9, .5), (c + 1.0, -.7, rows[0] - .5), CREAM, 5, .08)
        m.ball((c, -1.0, rows[0] * .5), .16, GOLD, 8, 5)
    for z in rows:
        m.box("planks", (-x, -.9, z - .2), (x, 1.0, z), tone(WOOD, 1.1), 5, .05)
        c = -x + .95
        while c < x - .7:
            pick = rnd.randrange(6)
            if pick == 0:
                pie(m, (c, 0, z), .55, rnd.choice([CREAM, PINK, (.74, .46, .86), (.98, .84, .44)]))
            elif pick == 1:
                part = Model(PICTURES)
                seltzer(part, (0, 0, 0), rnd.choice([(.52, .80, .98), (.96, .62, .74), (.62, .88, .62)]))
                put(m, part, (c, 0, z), 0, .92)
            elif pick == 2:       # a flower that squirts
                m.lathe("plain", (c, 0, z), [(.34, 0), (.46, .7), (.52, .72), (.52, .86), (0, .8)], ORANGE, 10)
                m.tube([(c, 0, z + .8), (c, -.05, z + 1.4)], .06, LEAF, 5)
                flower(m, (c, -.15, z + 1.45), .46, rnd.choice([GOLD, PINK, CREAM]), (.46, .26, .12), 7)
            elif pick == 3:       # a horn
                m.lathe("plain", (c, -.1, z + .5), [(.02, -.3), (.1, -.2), (.13, .2), (.2, .5), (.44, .75), (.38, .78), (0, .4)], GOLD, 11, axis="y")
                m.ball((c, .85, z + .5), .3, RED, 8, 6)
            elif pick == 4:       # presents
                tint = rnd.choice(FLAGS)
                m.box("plain", (c - .5, -.45, z), (c + .5, .5, z + 1.0), tint, 4, .07)
                m.box("plain", (c - .1, -.49, z), (c + .1, .54, z + 1.04), CREAM, 4)
                m.ball((c, 0, z + 1.12), .2, CREAM, 7, 5)
            else:                 # a jar of gumballs
                m.lathe("plain", (c, 0, z), [(.42, 0), (.5, .2), (.5, .85), (.34, 1.05), (0, 1.05)], (.80, .93, .98), 11)
                for i in range(7):
                    a = TAU * i / 7
                    m.ball((c + math.cos(a) * .42, math.sin(a) * .42, z + .28 + .2 * (i % 3)), .15, rnd.choice(FLAGS), 5, 4)
                m.lathe("plain", (c, 0, z + 1.05), [(.42, 0), (.42, .2), (0, .24)], RED, 11)
            c += rnd.uniform(1.25, 1.5)
    return m


def gear(m, at, r, color, teeth=10):
    shape = []
    for i in range(teeth * 4):
        k = r * (1.0 if i % 4 < 2 else .80)
        a = TAU * i / (teeth * 4)
        shape.append((math.cos(a) * k, math.sin(a) * k))
    m.slab(at, shape, .4, color)
    m.slab(add(at, (0, -.4, 0)), round_shape(r * .4, 12), .15, tone(color, .8), .1)


def pie_machine():
    """Tom's own invention: flour goes in at one end and cream pies come out of the other. Faces -y."""
    m = Model(PICTURES)
    m.box("stucco", (-8, -.6, 0), (8, 2.2, .7), (.52, .48, .62), 5, .1)
    m.box("plain", (-7.6, 0, .7), (-2.4, 2.0, 6.2), RED, 5, .25)
    m.lathe("plain", (-5.0, 1.0, 6.2), [(.7, 0), (.7, .5), (2.1, 2.3), (2.1, 2.6), (1.9, 2.6), (.5, .7)], METAL, 16)
    m.ball((-5.0, 1.0, 8.5), (1.8, 1.8, .7), CREAM, 14, 7)
    for x, z in ((-6.6, 1.2), (-3.4, 1.2), (-6.6, 5.7), (-3.4, 5.7)):
        m.ball((x, -.02, z), .16, GOLD, 7, 5)
    m.slab((-5.0, 0, 3.7), round_shape(1.35, 20), .25, CREAM)
    for i in range(9):
        a = math.radians(210 - 30 * i)
        m.box("plain", (-5.0 + math.cos(a) * 1.08 - .06, -.32, 3.7 + math.sin(a) * 1.08 - .06), (-5.0 + math.cos(a) * 1.08 + .06, -.22, 3.7 + math.sin(a) * 1.08 + .06), INK, 4)
    m.tube([(-5.0, -.34, 3.7), (-4.35, -.34, 4.4)], .08, RED, 5)
    gear(m, (-1.0, .3, 4.6), 1.35, GOLD)
    gear(m, (.75, .3, 3.2), 1.0, TEAL, 8)
    gear(m, (1.0, .5, 5.5), .95, PURPLE, 8)
    m.box("plain", (-2.4, .3, .7), (2.0, 2.0, 6.4), (.42, .66, .88), 5, .2)
    m.tube([(-3.5, 1.2, 6.2), (-3.4, 1.2, 8.2), (-1.8, 1.2, 9.4), (.6, 1.2, 9.2), (1.2, 1.2, 7.6), (1.2, 1.2, 6.4)], .42, METAL, 10)
    m.tube([(1.9, 1.4, 5.0), (3.4, 1.4, 6.6), (5.2, 1.4, 6.4), (5.4, 1.2, 5.2)], .36, METAL, 9)
    m.lathe("plain", (5.4, 1.0, 4.2), [(.55, 0), (.75, .4), (.8, 1.2), (.4, 1.5)], GOLD, 12)
    for i, tint in enumerate((RED, GOLD, GREEN)):
        m.ball((-1.6 + i * 1.3, .28, 1.6), .32, tint, 9, 6)
    # The belt, and three pies on their way.
    m.box("plain", (2.0, -.2, .7), (8.0, 2.0, 2.2), (.42, .38, .52), 5, .1)
    m.box("tread", (2.0, -.4, 2.2), (8.2, 2.1, 2.5), (.56, .52, .62), 4, .1)
    for x in (2.8, 4.6, 6.4, 7.7):
        m.lathe("plain", (x, -.32, 1.9), [(0, 0), (.3, .02), (.3, .2)], GOLD, 10, axis="y")
    for x, tint in ((3.5, (.90, .66, .36)), (5.4, CREAM), (7.3, CREAM)):
        pie(m, (x, .8, 2.5), .72, tint)
    m.tube([(7.7, 1.6, 2.4), (7.7, 1.6, 5.4)], .12, GOLD, 6)
    m.ball((7.7, 1.6, 5.7), .42, RED, 9, 6)
    return m


def giant_seltzer(m, at):
    x, y = at
    m.lathe("stucco", (x, y, 0), [(2.4, 0), (2.4, .6), (2.0, .8), (0, .8)], RED, 20)
    m.lathe("plain", (x, y, .8), [(1.7, 0), (1.85, .4), (1.85, 4.2), (1.2, 5.6), (.7, 6.0), (.7, 6.4), (0, 6.4)], lambda r, c: tone((.52, .82, .98), 1.0 + .10 * math.cos(c / 18 * TAU)), 18)
    m.lathe("plain", (x, y, 2.4), [(1.87, 0), (1.92, .1), (1.92, 1.9), (1.87, 2.0)], CREAM, 18)
    m.lathe("plain", (x, y, 7.2), [(.85, 0), (.85, .9), (.3, 1.3), (0, 1.3)], METAL, 14)
    m.tube([(x, y, 7.8), (x - 1.3, y, 8.1), (x - 2.0, y, 7.2)], .24, METAL, 8)
    m.tube([(x, y, 8.3), (x + 1.2, y, 8.7), (x + 1.9, y, 7.9)], .15, RED, 7)
    star(m, (x, y - 1.92, 3.4), .8, GOLD, thick=.1)


def shop():
    m, solid, rnd = Model(PICTURES), Solid(), random.Random(11)
    hub = (2.0, 10.0)
    # The shell. The wall with the window and the door is built around them.
    spread(m, "planks", (.90, .62, .42), hub, None, ROOM, 0.0, 7.0, .74)
    walls(m, SHOP_LOOK, ROOM, 12.0, 3.2, 4.0, 0.0, (5,))
    for y0, y1, z0, z1 in ((18, 29, 0, 12), (9.9, 18, 0, 1.4), (9.9, 18, 7, 12), (-9, 9.9, 0, 12)):
        panel(m, (-16, y1), (-16, y0), z0, z1)
    dome(m, "plain", (.66, .89, 1.0), hub, ROOM, 12.0, 4.5, 9.0)
    for x, y, z, r in ((-8, 4, 14.6, 1.5), (8, 18, 14.7, 1.7), (9, 1, 14.3, 1.3), (-6, 20, 14.4, 1.4)):
        for dx, k in ((-1.1, .75), (0, 1.0), (1.2, .8)):
            m.ball((x + dx * r, y, z), (r * k * 1.1, r * k, .35), (1, 1, 1), 12, 6, "plain")
    door_gap = (5, 29 - 28.3, 29 - 20.7)
    rail_along(m, "stucco", ROOM, 0.0, .7, .35, CREAM, [door_gap])
    rail_along(m, "stucco", ROOM, 3.1, .35, .30, CREAM, [(5, 29 - 28.3, 29 - 9.6)])
    rail_along(m, "stucco", ROOM, 11.3, .9, .55, RED)
    for i, (a, b) in enumerate(zip(ROOM, ROOM[1:] + ROOM[:1])):
        long, n, _, _ = side(a, b)
        for k in range(int(long / 1.6)):
            p = mix(a, b, (k + .5) / int(long / 1.6))
            m.ball((p[0] + n[0] * .62, p[1] + n[1] * .62, 11.75), .24, (1.0, .94, .66), 6, 4)
    for x, y in ROOM[1:5]:
        m.lathe("plain", (x + (hub[0] - x) * .02, y + (hub[1] - y) * .02, 0), [(.55, z * .5) for z in range(24)], lambda r, c: RED if ((r + c // 2) // 2) % 2 else CREAM, 10)
    # The window frame.
    for y0, y1, z0, z1 in ((9.4, 18.5, 6.9, 7.6), (9.4, 10.0, 1.2, 7.2), (17.9, 18.5, 1.2, 7.2), (13.8, 14.1, 1.4, 7.0)):
        m.box("stucco", (-16.2, y0, z0), (-15.6, y1, z1), CREAM, 5, .08)
    m.box("planks", (-16.2, 9.2, .8), (-14.9, 18.7, 1.35), WOOD, 5, .1)
    for y in (9.2, 18.7):           # curtains
        for k in range(3):
            s = 1 if y < 14 else -1
            m.tube([(-15.6, y + s * (k * .5 - .2), 8.2), (-15.5, y + s * (k * .34 - .3), 4.4), (-15.6, y + s * (k * .5 - .4), 1.6)], .32, RED if k % 2 else tone(RED, 1.12), 7)
    m.tube([(-15.4, 8.4, 8.3), (-15.4, 19.5, 8.3)], .16, GOLD, 7)
    # A round rug with a star on it, and a mat at the door.
    rug = (-1.0, 9.0, .02)
    disc(m, rug, 0, 5.2, (.32, .60, .86))
    disc(m, rug, 5.2, 6.0, CREAM)
    disc(m, rug, 6.0, 7.2, lambda i: RED if (i // 2) % 2 else GOLD)
    for i in range(5):
        tips = [(math.cos(a) * r + rug[0], math.sin(a) * r + rug[1], .05) for a, r in ((TAU * i / 5 + math.pi / 2, 4.6), (TAU * (i + .5) / 5 + math.pi / 2, 1.9), (TAU * (i - .5) / 5 + math.pi / 2, 1.9))]
        for q in (1, 2):
            m.tri("stucco", ((rug[0], rug[1], .05), tips[0], tips[q]), ((0, 0, 1),) * 3, [(0, 0), (.5, .5), (.5, 0)], [GOLD, GOLD, tone(GOLD, .84)], False)
    m.box("stucco", (-15.6, 21.8, 0), (-12.6, 27.2, .06), (.52, .72, .40), 4)
    # The counter is a horseshoe around Tom.
    c, turns = (1.0, 27.0), [math.radians(166 + 208 * i / 34) for i in range(35)]
    at = lambda a, r, z: (c[0] + math.cos(a) * r, min(c[1] + math.sin(a) * r, 29.0), z)
    for i, (a, b) in enumerate(zip(turns, turns[1:])):
        n = (math.cos((a + b) / 2), math.sin((a + b) / 2), 0)
        tint = RED if i % 2 else CREAM
        for z0, z1, r0, r1 in ((0, .4, 8.7, 8.7), (.4, 2.0, 8.45, 8.45)):
            m.quad("planks", [at(a, r0, z0), at(b, r0, z0), at(b, r1, z1), at(a, r1, z1)], [n] * 4, [(0, z0 / 4), (.25, z0 / 4), (.25, z1 / 4), (0, z1 / 4)], [tone(TEAL, .8) if z1 < 1 else tone(tint, .82)] * 2 + [tone(TEAL, .8) if z1 < 1 else tint] * 2)
        m.quad("planks", [at(a, 6.5, 0), at(b, 6.5, 0), at(b, 6.5, 2.0), at(a, 6.5, 2.0)], [tuple(-v for v in n)] * 4, [(0, 0), (.3, 0), (.3, .5), (0, .5)], [WOOD] * 4)
        m.quad("planks", [at(a, 6.2, 2.35), at(b, 6.2, 2.35), at(b, 8.9, 2.35), at(a, 8.9, 2.35)], [(0, 0, 1)] * 4, [(i / 6, 0), ((i + 1) / 6, 0), ((i + 1) / 6, .5), (i / 6, .5)], [tone(WOOD, 1.22)] * 4)
        for r, way in ((8.9, 1), (6.2, -1)):
            m.quad("plain", [at(a, r, 1.95), at(b, r, 1.95), at(b, r, 2.35), at(a, r, 2.35)], [tuple(v * way for v in n)] * 4, [(0, 0)] * 4, [GOLD] * 4)
        m.quad("plain", [at(a, 8.4, 1.95), at(b, 8.4, 1.95), at(b, 8.9, 1.95), at(a, 8.9, 1.95)], [(0, 0, -1)] * 4, [(0, 0)] * 4, [tone(GOLD, .6)] * 4)
        solid.quad(at(a, 8.9, -1), at(b, 8.9, -1), at(b, 8.9, 9), at(a, 8.9, 9))
    # On the counter: the till, a bell, gumballs and a stack of pies.
    till = Model(PICTURES)
    till.box("plain", (-.9, -.7, 0), (.9, .8, .8), PURPLE, 4, .12)
    till.box("plain", (-.75, .0, .8), (.75, .7, 1.9), tone(PURPLE, 1.1), 4, .14)
    till.box("plain", (-.55, -.06, 1.3), (.55, .05, 1.7), CREAM, 4)
    for i in range(8):
        till.ball((-.55 + (i % 4) * .36, -.5 + (i // 4) * .3, .84), .11, CREAM if i % 3 else GOLD, 6, 4)
    p = at(math.radians(207), 7.5, 2.35)
    put(m, till, p, math.radians(-50))
    p = at(math.radians(228), 7.6, 2.35)
    m.lathe("plain", p, [(.42, 0), (.42, .08), (.36, .1), (.3, .3), (0, .42)], GOLD, 12)
    p = at(math.radians(322), 7.5, 2.35)
    m.lathe("plain", p, [(.5, 0), (.42, .5), (.62, .7), (.72, 1.2), (.5, 1.8), (.3, 1.9), (0, 2.1)], lambda r, c: RED if r < 2 or r > 4 else (.84, .95, 1.0), 14)
    for i in range(12):
        a = TAU * i / 6
        m.ball((p[0] + math.cos(a) * .56, p[1] + math.sin(a) * .56, p[2] + 1.0 + .3 * (i // 6)), .17, rnd.choice(FLAGS), 6, 4)
    p = at(math.radians(343), 7.5, 2.35)
    for i in range(3):
        pie(m, (p[0], p[1], p[2] + i * .52), .78, CREAM)
    # Behind him: shelves to both sides, and the shop's own pie in the middle.
    for x, wide in ((-10.6, 6.4), (10.9, 3.6)):
        put(m, gag_shelf(wide, (2.6, 5.0, 7.4), rnd), (x, 27.8, 0))
        solid.box(x - wide / 2 - .3, 26.6, x + wide / 2 + .3, 29)
    m.slab((1.0, 29, 6.0), round_shape(2.9, 28), .25, GOLD)
    m.slab((1.0, 29, 6.0), round_shape(2.55, 28), .35, RED)
    part = Model(PICTURES)
    pie(part, (0, 0, 0), 1.5, CREAM)
    put(m, part, (1.0, 28.2, 4.9), 0, 1.0)
    for i in range(12):
        a = TAU * i / 12
        m.ball((1 + math.cos(a) * 2.72, 28.7, 6 + math.sin(a) * 2.72), .16, (1.0, .95, .70), 6, 4)
    board(m, (1.0, 29, 10.15), 11.6, 1.7, CREAM, RED)
    for s in (-1, 1):
        star(m, (1.0 + s * 6.5, 28.7, 10.15), .95, GOLD)
    words("shop", "Tom's Gags & Giggles", (1.0, 28.5, 10.1), 0, 1.05)
    # The machine along the right wall.
    put(m, pie_machine(), (17.5, 10.6, 0), facing((-1, 0)))
    solid.box(15.2, 2.4, 20, 18.8)
    sign = Model(PICTURES)
    board(sign, (0, 0, 0), 6.4, 1.2, GOLD, TEAL)
    put(m, sign, (20.0, 10.6, 10.0), facing((-1, 0)))
    words("shop", "Pie-O-Matic", (19.5, 10.6, 9.97), facing((-1, 0)), .85)
    # The near side: shelves, a place to sit, and a very large bottle.
    for x, wide in ((-3.2, 7.8), (6.4, 7.8)):
        put(m, gag_shelf(wide, (2.6, 5.0, 7.4), rnd), (x, -7.8, 0), math.pi)
        solid.box(x - wide / 2 - .3, -9, x + wide / 2 + .3, -6.6)
    giant_seltzer(m, (14.2, -1.6))
    solid.post((14.2, -1.6), 2.6)
    couch = seat("tt", 6.0)
    put(m, couch, (-14.2, 3.0, 0), facing((1, 0)))
    solid.box(-16, -.4, -12.6, 6.4, 5)
    for i, at_ in enumerate(((-13.8, -6.6), (-10.9, -7.4))):
        barrel_of_gags(m, at_, rnd)
        solid.post(at_, 1.5)
    balloons(m, (-14.6, 19.9))
    # What hangs up high.
    for y, z in ((2.0, 11.6), (18.5, 11.6)):
        bunting(m, (-15.6, y), (2, y), z, 1.0, FLAGS, .85)
        bunting(m, (2, y), (19.6, y), z, 1.0, FLAGS[2:] + FLAGS[:2], .85)
    for x, y, tint in ((-9.0, 10.0, RED), (12.5, 8.0, TEAL), (1.5, -3.5, GOLD)):
        m.tube([(x, y, 15.5), (x, y, 11.2)], .07, INK, 5)
        m.lathe("plain", (x, y, 9.9), [(1.5, 0), (1.1, .7), (.35, 1.2), (.2, 1.5)], tint, 16)
        m.lathe("plain", (x, y, 9.9), [(1.0, .65), (1.48, 0)], CREAM, 16)
        m.ball((x, y, 9.95), .55, (1.0, .96, .74), 10, 6)
    # The walls and the floor a toon stands on.
    solid.fence(ROOM, -1, 12)
    lo, hi = (-16, -9), (20, 29)
    solid.quad((lo[0], lo[1], 0), (hi[0], lo[1], 0), (hi[0], hi[1], 0), (lo[0], hi[1], 0))
    return m, solid


# ---------------------------------------------------------------- the town
HQ = (108.7, 19.8)
# Where the town ends, with Toons on the left of the line, and what stands on each side.
EDGE = [
    (3, 46, "front"), (3, -6, 2), (30, -6, "pier"), (30, -12, 1), (22, -22, 1), (22, -42, 1), (32, -54, 2), (62, -54, 1), (72, -42, 1), (72, -22, 1), (64, -12, "pier"),
    (64, -6, 1), (76, -6, 1), (90, -20, 2), (128, -20, 1), (146, -6, "hedge"), (206, -6, "hedge"), (206, 0, "open"),
    (206, 40, "hedge"), (206, 46, "hedge"), (146, 46, 1), (128, 60, 2), (90, 60, 1), (76, 46, 1), (64, 46, "pier"), (64, 52, 1), (72, 62, 1), (72, 82, 1), (62, 94, 2), (32, 94, 1), (22, 82, 1),
    (22, 62, 1), (30, 52, "pier"), (30, 46, 2),
]
GATES = {(30, -6), (64, -6), (76, -6), (146, -6), (146, 46), (76, 46), (64, 46), (30, 46)}
NAMES = ["Slapstick Supplies", "The Daily Pie", "Knock-Knock Doors", "Seltzer & Sons", "Rubber Chicken Inn", "Banana Splits", "Giggle Gazette", "Whoopee Cushions", "Joke Books", "Tickle Trunk",
         "Silly String Quartet", "The Punch Line", "Wacky Wigs", "Hiccup Cures", "Bubble Trouble", "Big Shoe Repair"]
BEDS = [  # middle, half sizes
    ((84, -4), (4.4, 4.4)), ((84, 44), (4.4, 4.4)), ((134, -4), (5.2, 5.2)), ((134, 44), (5.2, 5.2)),
    ((172, 4.5), (24, 3.4)), ((172, 35.5), (24, 3.4)), ((16.5, 1.2), (7.5, 2.0)), ((16.5, 38.8), (7.5, 2.0)),
]
COURTS = [(47, -31), (47, 71)]


def away(p, a, b):
    vx, vy = b[0] - a[0], b[1] - a[1]
    t = min(max(((p[0] - a[0]) * vx + (p[1] - a[1]) * vy) / (vx * vx + vy * vy), 0), 1)
    return math.hypot(p[0] - a[0] - vx * t, p[1] - a[1] - vy * t)


LINES = [((a[0], a[1]), (b[0], b[1])) for a, b in zip(EDGE, EDGE[1:] + EDGE[:1]) if a[2] != "open"]
_seen = {}


def wall_gap(x, y):
    """How far a spot is from the edge of town. Less than zero is outside of it."""
    key = (round(x, 3), round(y, 3))
    if key not in _seen:
        near = min(away(key, a, b) for a, b in LINES)
        inside = False
        for a, b in zip(EDGE, EDGE[1:] + EDGE[:1]):
            if (a[1] > y) != (b[1] > y) and x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) + a[0]:
                inside = not inside
        _seen[key] = near if inside else -near
    return _seen[key]


def bed_gap(x, y):
    """Less than one is inside a flower bed."""
    return min(((abs(x - c[0]) / r[0]) ** 2.6 + (abs(y - c[1]) / r[1]) ** 2.6) ** (1 / 2.6) for c, r in BEDS)


SURFACE = {   # picture, tint, feet per repeat
    "grass": ("grass", (.50, .80, .36), 9.0), "walk": ("cobble", (1.0, .90, .80), 7.0), "road": ("cobble", (.94, .78, .58), 11.0),
    "brick": ("brick", (.98, .62, .50), 6.0), "apron": ("stucco", (1.0, .92, .76), 8.0), "tile": ("stucco", (.60, .82, .88), 8.0), "gold": ("stucco", (1.0, .84, .44), 8.0),
}


def surface(x, y):
    if bed_gap(x, y) < 1:
        return "grass"
    r = math.hypot(x - HQ[0], y - HQ[1])
    if r < 25:
        return "apron"
    if r < 27:
        return "brick"
    for c in COURTS:
        r = math.hypot(x - c[0], y - c[1])
        if r < 12.5:
            a = (math.atan2(y - c[1], x - c[0]) / TAU * 8) % 1.0
            return "brick" if r > 11.3 else "gold" if r < 11 * (.45 + .55 * abs(a * 2 - 1)) else "tile"
    gap = wall_gap(x, y)
    if x > 143:
        return "grass" if gap < 5.5 else "road"
    if gap < 7.5:
        return "walk"
    if gap < 8.6:
        return "brick"
    return "road"


def ground(m):
    def cell(x, y, s):
        marks = [(x + s * i / 4, y + s * j / 4) for i in range(5) for j in range(5)]
        gaps = [wall_gap(*p) for p in marks]
        if max(gaps) < -3:
            return
        kinds = {surface(*p) for p in marks}
        if s > .55 and (len(kinds) > 1 or (s > 2.1 and min(gaps) < 6)):
            for i in (0, 1):
                for j in (0, 1):
                    cell(x + i * s / 2, y + j * s / 2, s / 2)
            return
        pic, tint, scale = SURFACE[surface(x + s / 2, y + s / 2)]
        p = [(x, y, 0), (x + s, y, 0), (x + s, y + s, 0), (x, y + s, 0)]
        shade = [tone(tint, .70 + .30 * smooth(-1.0, 5.0, wall_gap(q[0], q[1]))) for q in p]
        m.quad(pic, p, [(0, 0, 1)] * 4, [(q[0] / scale, q[1] / scale) for q in p], shade, False)

    for i in range(-1, 27):
        for j in range(-8, 13):
            cell(i * 8.0, j * 8.0, 8.0)
    # Something under the seams between big and small pieces, and in front of the tunnel.
    m.quad("plain", [(-8, -64, -.12), (214, -64, -.12), (214, 104, -.12), (-8, 104, -.12)], [(0, 0, 1)] * 4, [(0, 0)] * 4, [(.80, .68, .52)] * 4, False)


def curb(m, field, level, box, step, tall, wide, color):
    """A low edging along the line where the field crosses the level."""
    x0, y0, x1, y1 = box
    nx, ny = int((x1 - x0) / step), int((y1 - y0) / step)
    for i in range(nx):
        for j in range(ny):
            c = [(x0 + (i + a) * step, y0 + (j + b) * step) for a, b in ((0, 0), (1, 0), (1, 1), (0, 1))]
            f = [field(*p) - level for p in c]
            hits = []
            for k in range(4):
                a, b = f[k], f[(k + 1) % 4]
                if (a < 0) != (b < 0):
                    hits.append(mix(c[k], c[(k + 1) % 4], a / (a - b)))
            for a, b in zip(hits[::2], hits[1::2]):
                long = math.dist(a, b)
                if long < .01:
                    continue
                n = (-(b[1] - a[1]) / long * wide / 2, (b[0] - a[0]) / long * wide / 2)
                e = ((b[0] - a[0]) / long * .06, (b[1] - a[1]) / long * .06)
                a, b = (a[0] - e[0], a[1] - e[1]), (b[0] + e[0], b[1] + e[1])
                m.quad("plain", [(a[0] - n[0] * .7, a[1] - n[1] * .7, tall), (b[0] - n[0] * .7, b[1] - n[1] * .7, tall), (b[0] + n[0] * .7, b[1] + n[1] * .7, tall), (a[0] + n[0] * .7, a[1] + n[1] * .7, tall)], [(0, 0, 1)] * 4, [(0, 0)] * 4, [color] * 4)
                for s in (-1, 1):
                    m.quad("plain", [(a[0] + n[0] * s, a[1] + n[1] * s, 0), (b[0] + n[0] * s, b[1] + n[1] * s, 0), (b[0] + n[0] * s * .7, b[1] + n[1] * s * .7, tall), (a[0] + n[0] * s * .7, a[1] + n[1] * s * .7, tall)],
                           [unit((n[0] * s, n[1] * s, .4))] * 4, [(0, 0)] * 4, [tone(color, .86)] * 4)


def fountain(m, solid, at):
    """A flower that squirts, standing in a pool."""
    x, y = at
    m.lathe("stucco", (x, y, 0), [(8.2, 0), (8.2, .3), (7.6, .5), (7.6, 1.9), (8.1, 2.0), (8.1, 2.5), (7.0, 2.5), (7.0, 1.0)], (1.0, .90, .78), 28, (8, 2))
    m.lathe("plain", (x, y, 1.9), [(7.05, 0), (4.5, .05), (0, .05)], lambda r, c: ((.40, .74, .92), (.52, .84, .97), (.70, .93, 1.0))[r], 28)
    for i in range(14):
        a = TAU * i / 14
        m.ball((x + math.cos(a) * 7.62, y + math.sin(a) * 7.62, 1.2), .34, FLAGS[i % 5], 7, 5)
    m.lathe("stucco", (x, y, 1.6), [(2.2, 0), (1.6, .8), (1.2, 2.4), (1.6, 2.9), (3.6, 3.6), (3.8, 4.1), (3.3, 4.1), (0, 3.7)], (1.0, .84, .66), 20, (5, 2))
    m.lathe("plain", (x, y, 5.45), [(3.4, 0), (0, .03)], (.62, .89, 1.0), 20)
    m.tube([(x, y, 5), (x + .4, y, 7.4), (x, y, 9.6)], .34, LEAF, 8)
    for s in (-1, 1):
        m.ball((x + s * 1.1, y, 7.3), (1.1, .5, .28), LEAF, 9, 5)
    for turn in (0, math.pi):
        part = Model(PICTURES)
        flower(part, (0, -.15, 0), 2.5, GOLD, (.94, .44, .30), 9)
        put(m, part, (x, y, 10.8), turn)
    for i in range(8):
        a = TAU * i / 8
        path = [(x + math.cos(a) * r, y + math.sin(a) * r, z) for r, z in ((.8, 11.0), (2.2, 12.2), (3.6, 11.6), (4.8, 8.6), (5.6, 5.0), (6.0, 2.0))]
        m.tube(path, lambda t: .12 + .10 * t, (.78, .94, 1.0), 5)
        m.ball(path[-1], (.6, .6, .18), (.94, .99, 1.0), 7, 4)
    solid.post(at, 8.5)


def cutout(m, at, turn, tint, hits):
    """A wooden Cog to throw pies at, facing -y before it is turned."""
    part = Model(PICTURES)
    part.box("planks", (-.25, .05, 0), (.25, .35, 5), DARK, 4)
    part.box("planks", (-1.6, -.5, 0), (1.6, .7, .3), DARK, 4, .06)
    part.slab((0, 0, 0), [(-1.0, .4), (1.0, .4), (1.2, 2.4), (2.1, 4.4), (1.7, 5.6), (.8, 5.9), (-.8, 5.9), (-1.7, 5.6), (-2.1, 4.4), (-1.2, 2.4)], .2, tint, 0, "plain", (0, 3))
    part.slab((0, -.2, 0), [(-.55, 5.8), (0, 3.6), (.55, 5.8)], .04, (.96, .96, .94), 0, "plain", (0, 5.2))
    part.slab((0, -.24, 0), [(-.2, 5.6), (0, 3.8), (.2, 5.6)], .04, RED, 0, "plain", (0, 5.0))
    part.slab((0, 0, 7.2), [(-.95, -1.2), (.95, -1.2), (1.2, .2), (.9, 1.4), (-.9, 1.4), (-1.2, .2)], .22, (.80, .78, .76))
    for s in (-1, 1):
        part.slab((s * .45, -.22, 7.45), round_shape(.3, 10), .04, (1.0, .96, .70))
        part.tube([(s * .8, -.3, 8.1), (s * .15, -.3, 7.8)], .09, INK, 5)
    part.tube([(-.5, -.3, 6.5), (0, -.3, 6.62), (.5, -.3, 6.45)], .08, INK, 5)
    for r, c in ((1.15, RED), (.8, CREAM), (.42, RED)):
        part.slab((0, -.29 - .04 * (1.2 - r), 3.0), round_shape(r, 18), .04, c)
    for px, pz, r in hits:
        part.ball((px, -.4, pz), (r, .22, r), CREAM, 10, 6)
        for i in range(6):
            a = TAU * i / 6 + px
            part.ball((px + math.cos(a) * r * 1.15, -.36, pz + math.sin(a) * r * 1.15), (r * .34, .12, r * .34), CREAM, 6, 4)
    put(m, part, (at[0], at[1], 0), turn)


def stand(m, solid, at, turn, cloth):
    """A cart with a striped umbrella."""
    part = Model(PICTURES)
    part.box("planks", (-2.6, -1.4, 1.0), (2.6, 1.4, 3.1), cloth, 5, .1)
    part.box("planks", (-2.9, -1.7, 3.1), (2.9, 1.7, 3.4), CREAM, 5, .08)
    for s in (-1, 1):
        part.ring((s * 1.6, -1.6, 1.1), .95, .16, RED, 18, 6)
        for k in range(4):
            a = math.pi * k / 4
            part.tube([(s * 1.6 - math.cos(a) * .9, -1.6, 1.1 - math.sin(a) * .9), (s * 1.6 + math.cos(a) * .9, -1.6, 1.1 + math.sin(a) * .9)], .06, GOLD, 4)
    part.tube([(0, 0, 3.3), (0, 0, 8.6)], .13, CREAM, 6)
    part.lathe("plain", (0, 0, 7.2), [(3.6, 0), (2.2, 1.0), (0, 1.6)], lambda r, c: cloth if (c // 2) % 2 else CREAM, 16)
    part.lathe("plain", (0, 0, 7.18), [(0, 1.5), (2.2, .95), (3.58, 0)], tone(cloth, .7), 16)
    part.ball((0, 0, 8.95), .28, GOLD, 7, 5)
    for x, top in ((-1.8, CREAM), (-.6, PINK), (.9, (.98, .86, .46)), (2.0, CREAM)):
        pie(part, (x, -.2, 3.4), .55, top)
    put(m, part, (at[0], at[1], 0), turn)
    solid.post(at, 2.7)


def front():
    """Tom's shop from the street, with a neighbor on each side. The real door goes over the middle."""
    m, rnd, solid = Model(PICTURES), random.Random(5), Solid()
    part = Model(PICTURES)
    # Made facing -y around the door.
    x, h = 13.5, 17.0
    skin(part, "stucco", (1.0, .80, .46), -x, x, 0, h, 0, 9, 7)
    part.box("stucco", (-x, .1, 0), (x, 9, h), (.92, .72, .42), 7)
    part.box("brick", (-x, -.4, 0), (-4.7, .1, 1.5), (.98, .60, .46), 6, .06)
    part.box("brick", (4.7, -.4, 0), (x, .1, 1.5), (.98, .60, .46), 6, .06)
    for s in (-1, 1):
        for cx, r in ((s * 5.4, .7), (s * (x - .6), .8)):
            part.lathe("plain", (cx, -.5, 0), [(r * 1.4, 0), (r * 1.4, .8), (r, 1.0)] + [(r, 1.0 + k * .7) for k in range(1, 12)] + [(r * 1.4, 9.0), (r * 1.4, 9.7), (0, 9.7)],
                       lambda a, c: GOLD if a < 3 or a > 13 else RED if ((a + c // 2) // 2) % 2 else CREAM, 12)
        # A bay window full of gags.
        cx = s * 9.3
        part.box("planks", (cx - 2.9, -1.9, .9), (cx + 2.9, 0, 2.0), TEAL, 4, .12)
        part.box("planks", (cx - 2.9, -1.9, 7.0), (cx + 2.9, 0, 7.5), TEAL, 4, .12)
        for px in (-2.7, 0, 2.7):
            part.box("plain", (cx + px - .14, -1.8, 2.0), (cx + px + .14, -1.5, 7.0), CREAM, 4)
        part.quad("plain", [(cx - 2.8, -.3, 2.0), (cx + 2.8, -.3, 2.0), (cx + 2.8, -.3, 7.0), (cx - 2.8, -.3, 7.0)], [(0, -1, 0)] * 4, [(0, 0)] * 4, [(.98, .84, .52)] * 2 + [(1.0, .95, .74)] * 2, False)
        for k, px in enumerate((-1.8, -.5, .9, 2.0)):
            if k % 2:
                pie(part, (cx + px, -1.0, 2.0), .62, rnd.choice([CREAM, PINK]))
            else:
                seltzer(part, (cx + px, -1.0, 2.0), rnd.choice([(.52, .80, .98), (.96, .62, .74)]))
        awning(part, cx - 3.3, cx + 3.3, 9.4, (RED, CREAM), 3.4, 1.9)
    part.box("stucco", (-x - .3, -.8, 9.6), (x + .3, .1, 10.3), CREAM, 5, .12)
    board(part, (0, -.1, 12.6), 20.0, 3.0, CREAM, RED)
    for i in range(24):
        t = i / 24 * 4
        px, pz = ((-10.1 + 20.2 * (t % 1), 1.62) if t < 1 else (10.1, 1.62 - 3.24 * (t % 1)) if t < 2 else (10.1 - 20.2 * (t % 1), -1.62) if t < 3 else (-10.1, -1.62 + 3.24 * (t % 1)))
        part.ball((px, -.45, 12.6 + pz), .2, (1.0, .94, .62), 7, 5)
    part.box("stucco", (-x - .4, -.9, h - .6), (x + .4, .1, h + .3), CREAM, 5, .14)
    look = dict(wall=("stucco", (1.0, .80, .46)), trim=CREAM, roof=(.88, .36, .30), pop=GOLD)
    n = 24
    shape = [(x, 0), (-x, 0)] + [(-x + 2 * x * i / n, 1.4 + 3.4 * math.sin(math.pi * i / n) ** 2 + .8 * math.cos(3 * TAU * i / n)) for i in range(n + 1)]
    part.slab((0, .1, h), shape, .2, look["wall"][1], 0, "stucco", (0, 1.2))
    part.tube([(px, -.15, h + pz) for px, pz in shape[2:]], .4, TEAL, 7)
    # A pie on the roof that can be seen from the other end of town.
    crust = [(0, 0), (4.0, 0), (5.8, 2.2), (6.3, 2.4), (5.9, 3.0), (0, 2.8)]
    part.lathe("plain", (0, 4.6, h + 4.0), crust, lambda r, c: tone((.92, .66, .34), 1.0 if c % 2 else .92), 28)
    for i in range(11):
        a = TAU * i / 11
        part.ball((math.cos(a) * 4.2, 4.6 + math.sin(a) * 4.2, h + 7.3), 1.7, CREAM, 11, 7)
    part.ball((0, 4.6, h + 8.2), 3.4, CREAM, 14, 8)
    part.ball((0, 4.6, h + 11.0), 1.5, tone(CREAM, 1.02), 12, 7)
    part.ball((0, 4.6, h + 12.8), 1.0, RED, 12, 8)
    part.tube([(0, 4.6, h + 13.6), (.4, 4.6, h + 14.9), (1.2, 4.6, h + 15.5)], .13, LEAF, 5)
    n_ = (1.0, 0.0, 0.0)
    place(m, "front", part, [("Tom's Gags & Giggles", (0, -.72, 12.55), 1.85)], (3.0, 17.5, 0), n_)
    for y0, y1, look, kind in ((-6, 4, LOOKS[1], "gable"), (31, 46, LOOKS[3], "mansard")):
        piece, said = house(y1 - y0, look, kind, rnd, "" if y1 < 10 else "Gag Repairs")
        place(m, "front", piece, said, (3.0, (y0 + y1) / 2, 0), n_)
    for y in (-6, 46):
        pillar(m, (3, y))
    solid.wall((3.0, -6), (3.0, 46))
    for y in (8.2, 26.8):
        solid.box(3, y - 3, 5.2, y + 3, 9)
    return m, solid


def pillar(m, at):
    m.lathe("brick", (at[0], at[1], 0), [(1.6, 0), (1.6, 17.5)], (.96, .60, .48), 10, (2, 4))
    for z in (0, 16.8):
        m.lathe("stucco", (at[0], at[1], z), [(1.6, 0), (2.0, .1), (2.0, .9), (1.6, 1.1)], CREAM, 10)
    m.ball((at[0], at[1], 18.8), 1.3, GOLD, 11, 7)


def town():
    m, solid, rnd = Model(PICTURES), Solid(), random.Random(3)
    ground(m)
    curb(m, wall_gap, 8.05, (0, -56, 143, 97), 1.6, .10, 1.0, (1.0, .95, .84))
    curb(m, wall_gap, 5.5, (143, -8, 206, 48), 1.6, .12, .7, (1.0, .95, .84))
    for c, r in BEDS:
        curb(m, bed_gap, 1.0, (c[0] - r[0] - 1.2, c[1] - r[1] - 1.2, c[0] + r[0] + 1.2, c[1] + r[1] + 1.2), .6, .28, .7, (1.0, .95, .84))
    names, count = list(NAMES), 0
    for a, b in zip(EDGE, EDGE[1:] + EDGE[:1]):
        kind, a2, b2 = a[2], (a[0], a[1]), (b[0], b[1])
        if kind in ("open", "front"):
            continue
        solid.wall(a2, b2)
        long, n, _, _ = side(a2, b2)
        if kind == "hedge":
            hedge(m, a2, b2, rnd)
            solid.wall((a[0] + n[0] * 1.2, a[1] + n[1] * 1.2), (b[0] + n[0] * 1.2, b[1] + n[1] * 1.2))
            continue
        if kind == "pier":
            part = Model(PICTURES)
            skin(part, "brick", (.98, .62, .50), -long / 2, long / 2, 0, 13, 0, 2, 4)
            part.box("stucco", (-long / 2, -.5, 12.6), (long / 2, .6, 13.6), CREAM, 5, .1)
            window(part, (0, 0, 5.6), 2.2, 3.4, CREAM, True, None, TEAL, rnd)
            put(m, part, (*mix(a2, b2, .5), 0), facing(n))
            continue
        for k in range(kind):
            w = long / kind
            look = LOOKS[(count * 3 + 1) % len(LOOKS)]
            name = names.pop(0) if names and w > 12.9 and count % 5 != 3 and a[1] != -54 else ""
            piece, said = house(w, look, ROOFS[(count * 2 + count // 5) % 5], rnd, name)
            place(m, "town", piece, said, (*mix(a2, b2, (k + .5) / kind), 0), n)
            count += 1
    for i, (x, y, kind) in enumerate(EDGE):
        if (x, y) in GATES:
            tower(m, (x, y), LOOKS[(i * 2) % len(LOOKS)])
            solid.post((x, y), 3.0, 30)
        elif 3 < x < 150:
            pillar(m, (x, y))
            solid.post((x, y), 1.8, 30)
    # The two courts.
    fountain(m, solid, COURTS[1])
    x, y = COURTS[0]
    for dx, dy, tint, hits in ((-8.5, -13.5, (.42, .34, .32), [(-.6, 5.0, .62)]), (0, -15.5, (.30, .36, .54), [(.3, 7.2, .8), (-.9, 3.4, .4)]), (8.5, -13.5, (.30, .48, .34), [(.7, 3.8, .7)])):
        cutout(m, (x + dx, y + dy), facing(unit((-dx, -dy, 0))), tint, hits)
        solid.post((x + dx, y + dy), 1.7)
    for dx in (-13.5, 13.5):
        stand(m, solid, (x + dx, y + 2), facing((-1 if dx > 0 else 1, 0)), RED if dx < 0 else TEAL)
    board_ = Model(PICTURES)
    board(board_, (0, 0, 0), 13, 1.9, CREAM, RED)
    for s in (-1, 1):
        board_.box("planks", (s * 5.6 - .25, .02, -9.6), (s * 5.6 + .25, .5, .8), WOOD, 4, .05)
    put(m, board_, (x, y - 18.3, 10.4), facing((0, 1)))
    words("town", "Pie Practice", (x, y - 17.75, 10.35), facing((0, 1)), 1.4)
    for dx in (-5.6, 5.6):
        solid.post((x + dx, y - 18.5), .7)
    for i, c in enumerate(COURTS):
        for dx in (-17.5, 17.5):
            tint = [(.98, .66, .80), (.52, .82, .36)][i]
            for dy in (-12, 12):
                spot = (c[0] + dx, c[1] + dy)
                if wall_gap(*spot) > 2.5:
                    tree(m, spot, .85, tint, rnd)
                    solid.post(spot, 1.0)
    for dx in (-13, 13):
        bench(m, solid, (COURTS[1][0] + dx, COURTS[1][1]), facing((-1 if dx > 0 else 1, 0)))
    # The avenue and the round square.
    for spot, turn in (((11, 9.0), 0), ((11, 33.5), 0), ((27, 2.5), math.pi / 2), ((27, 37.5), -math.pi / 2), ((68, 1.5), math.pi / 2), ((68, 38.5), -math.pi / 2), ((86, -10), math.pi / 2), ((86, 50), -math.pi / 2), ((131, -11), math.pi / 2),
                       ((131, 51), -math.pi / 2), ((152, 9.5), math.pi / 2), ((152, 30.5), -math.pi / 2), ((174, 9.5), math.pi / 2), ((174, 30.5), -math.pi / 2), ((195, 9.5), math.pi / 2), ((195, 30.5), -math.pi / 2)):
        lamppost(m, solid, spot, turn)
    for spot, size, tint in (((22, -1.5), .9, (.52, .82, .36)), ((22, 41.5), .9, (.52, .82, .36)), ((84, -4), 1.0, (.98, .66, .80)), ((84, 44), 1.0, (.98, .66, .80)), ((134, -4), 1.15, (.98, .74, .36)), ((134, 44), 1.15, (.98, .74, .36)),
                             ((100, -14), .85, (.52, .82, .36)), ((118, -14), .85, (.44, .76, .40)), ((100, 54), .85, (.44, .76, .40)), ((118, 54), .85, (.52, .82, .36))):
        tree(m, spot, size, tint, rnd)
        solid.post(spot, 1.2)
    for spot, turn in (((8.6, -2), facing((1, 0))), ((8.6, 42), facing((1, 0))), ((109, -14.5), facing((0, 1))), ((109, 54.5), facing((0, -1))), ((163, 9.8), facing((0, 1))), ((163, 30.2), facing((0, -1))), ((185, 9.8), facing((0, 1))), ((185, 30.2), facing((0, -1)))):
        bench(m, solid, spot, turn)
    stand(m, solid, (78, 6), facing(unit((-1, 1.2, 0))), BLUE)
    for spot in ((9.0, 6.0), (13.5, 41.8), (70.5, -1.5), (124.5, -14.0)):
        barrel_of_gags(m, spot, rnd)
        solid.post(spot, 1.5)
    # Flowers in every bed.
    for c, r in BEDS:
        for _ in range(int(r[0] * r[1] * .55) + 8):
            a, k = rnd.uniform(0, TAU), math.sqrt(rnd.random()) * .78
            fx, fy = c[0] + math.cos(a) * r[0] * k, c[1] + math.sin(a) * r[1] * k
            tall = rnd.uniform(.7, 1.4)
            m.tube([(fx, fy, 0), (fx + .1, fy, tall)], .05, LEAF, 4)
            bloom(m, (fx + .1, fy, tall + .2), .52, rnd.choice([PINK, GOLD, CREAM, RED, PURPLE]))
    # Clipped bushes down the park, and what stands behind the hedges.
    for x in (150, 161, 172, 183, 194):
        for y in (4.5, 35.5):
            m.lathe("stucco", (x, y, 0), [(1.3, 0), (1.6, 1.5), (1.75, 1.6), (1.75, 2.0), (0, 1.9)], [RED, BLUE, GOLD][x % 3], 14)
            for z, r in ((3.4, 1.75), (6.0, 1.3), (8.0, .85)):
                m.ball((x, y, z), r, lambda a, b: tone((.40, .74, .32), .76 + .28 * a / 7), 11, 8, "leaves")
            solid.post((x, y), 1.8)
    for i in range(9):
        for y in (-13, 53):
            tree(m, (149 + i * 7.2, y + rnd.uniform(-3, 2) * (1 if y < 0 else -1)), rnd.uniform(1.05, 1.5), rnd.choice([(.50, .80, .36), (.42, .74, .40), (.98, .70, .82), (.66, .86, .38)]), rnd)
    for a, b in (((209, -11), (209, 1)), ((209, 39), (209, 51))):      # the gaps beside the tunnel front
        hedge(m, a, b, rnd, 13.0)
    for x, y in ((209, -8.5), (206, -13), (207, -21), (204, -29), (206, 53), (207, 61), (204, 69)):      # in front of the back of the tunnel
        tree(m, (x, y), 1.55, (.46, .78, .38), rnd)
    for x, y, r in ((160, -52, 34), (205, -58, 40), (120, -78, 40), (60, -98, 44), (0, -70, 38), (160, 94, 36), (210, 98, 42), (110, 122, 42), (50, 142, 46), (-10, 112, 40)):
        m.ball((x, y, -8), (r, r, r * .78), lambda a, b: tone((.52, .82, .46), .70 + .34 * a / 11), 22, 12, "grass")
    # Flags and balloons over the avenue, and the arch that says welcome.
    for x, y0, y1, tall in ((30, -3, 43, 17.5), (64, -3, 43, 17.5)):
        bunting(m, (x, y0), (x, y1), tall, 1.8, FLAGS, 1.1)
    for y in (4.0, 36.0):
        post(m, (90.0, y), 10.0)
        tub_flowers(m, (90.0, y), rnd)
        bunch(m, (90.0, y), 10.6, rnd)
        solid.post((90.0, y), 1.5)
    for y in (6.5, 33.5):
        for k in range(9):
            m.box("brick", (145.6 - .1 * (k % 2), y - 1.6, k * 1.4), (148.4 + .1 * (k % 2), y + 1.6, k * 1.4 + 1.42), (.98, .64, .50), 5)
        m.box("stucco", (145.2, y - 2.0, 12.5), (148.8, y + 2.0, 13.3), CREAM, 5, .14)
        m.ball((147, y, 14.4), 1.2, GOLD, 12, 8)
        solid.box(145.4, y - 1.8, 148.6, y + 1.8, 14)
    rows = []
    for r in (1.5, -1.5):
        rows.append([(147, 20 - 12.4 * math.cos(math.pi * i / 18), 13.6 + 4.2 * math.sin(math.pi * i / 18) + r) for i in range(19)])
    for way in (-1, 1):
        for i in range(18):
            p = [add(q, (way * .4, 0, 0)) for q in (rows[1][i], rows[1][i + 1], rows[0][i + 1], rows[0][i])]
            m.quad("stucco", p, [(way, 0, 0)] * 4, [(0, 0)] * 4, [CREAM] * 4, False)
    for row in rows:
        m.tube(row, .55, RED, 7)
    for way in (-1, 1):
        turn = facing((way, 0))
        text = "Welcome to Toontown!"
        wide = [dict(W=1.0, l=.36, m=.92, w=.84, T=.72, t=.48).get(ch, .38 if ch in " !" else .64) * 1.62 for ch in text]
        across = -sum(wide) / 2
        for ch, w in zip(text, wide):      # one letter at a time, so the words follow the arch
            k = (across + w / 2) / 12.4
            high = math.sqrt(1 - k * k)
            if ch != " ":
                words("town", ch, (147 + way * .48, 20 + way * k * 12.4, 13.6 + 4.2 * high), turn, 1.75)
                WORDS["town"][-1]["tilt"] = round(-math.degrees(math.atan(4.2 / 12.4 * k / high)), 2)
            across += w
    return m, solid


# ---------------------------------------------------------------- files
def kept(path, back):
    """The old walls of Toon HQ and the tunnel's shaft, which are the same shape as ever."""
    with open(os.path.join(ROOT, path)) as f:
        rows = json.load(f)["triangles"]
    out = []
    for row in rows:
        p = [back(row[i:i + 3]) for i in (0, 3, 6)]
        if all(92 < q[0] < 126 and 3 < q[1] < 37 for q in p) or min(q[0] for q in p) > 209.5:
            out.append(row)
    return out


def main():
    pictures()
    room, bumps = shop()
    near, near_solid = front()
    far, far_solid = town()
    far_solid.tris += near_solid.tris
    # What stands out from the wall of the new tunnel: a column and the side of the arch, left and right.
    for x, y0, y1 in ((208, 1, 8), (208, 32, 39), (209, 8, 10.6), (209, 29.4, 32)):
        far_solid.box(x, y0, 210, y1, 20.0)
    print("tom_shop.json", bumps.save("tom_shop.json", lambda p: (p[0], p[2], -p[1])))
    print("town_shop.json", far_solid.save("town_shop.json", lambda p: (-17 - p[0], p[2] - .5, p[1] - 42),
                                           kept("assets/interiors/toontorial/street_walls.json", lambda p: (-17 - p[0], p[2] + 42))))
    print("town_plaza.json", far_solid.save("town_plaza.json", lambda p: (p[0] - 86.0945, p[2], 19.848 - p[1]),
                                            kept("assets/neighborhoods/tutorial_zone/street_walls.json", lambda p: (p[0] + 86.0945, 19.848 - p[2]))))
    for name, model in (("tom_shop", room), ("tom_front", near), ("town", far)):
        path = os.path.join(OUT, name + ".glb")
        print("%-10s %6d triangles %5d KB" % (name, model.save(path), os.path.getsize(path) // 1024))
    # One slab under each copy of the town: middle x and z, then size.
    for name, slab in (("town_shop_floor", (-167, 28, 310, 280)), ("town_plaza_floor", (63.9, -.2, 310, 280))):
        with open(os.path.join(OUT, name + ".json"), "w") as out:
            json.dump([slab], out)
    with open(os.path.join(OUT, "town_words.json"), "w") as out:
        json.dump(WORDS, out, indent=1)


if __name__ == "__main__":
    main()
