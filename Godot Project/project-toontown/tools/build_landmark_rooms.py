"""Builds the rooms inside Toontown Central's Toon Hall, Bank, School House and Library.

    python tools/build_landmark_rooms.py            (all four)
    python tools/build_landmark_rooms.py bank       (only the ones named)

Writes assets/interiors/themed/{toon_hall,bank,school,library}.glb. The doors and
the places the Toons stand are the originals', so everything is measured from
those. The Toon Hall also keeps its gag exhibits, pictures, Silly Meter and
Flippy's furniture, and this builds the halls around them.

x is right, y is into the room and z is up, the way the originals are.
scenes/interiors/landmark_room.gd puts these in place.
"""
import math
import os
import random
import sys

import build_tunnels as kit
from build_interiors import LOOK, OUT, PICTURES, TAU, dome, facing, motif, put, rail_along, ray, seat, side, spokes, spread, stations, walls
from build_tunnels import Model, flower, mix, star, tone, unit

GOLD = (1.0, .82, .34)
BRASS = (.93, .73, .32)
CREAM = (1.0, .96, .86)
WOOD = (.66, .40, .24)
DARK = (.46, .27, .17)
BOOKS = [(.80, .24, .22), (.24, .46, .74), (.26, .58, .36), (.94, .70, .22), (.54, .32, .66), (.90, .48, .24), (.20, .56, .60), (.70, .20, .40), (.92, .86, .70)]

LOOK["hall"] = dict(wall=("stucco", (1.0, .95, .80)), low=("marble", (.52, .70, .88)), trim=(1.0, .98, .92), accent=GOLD, floor=("marble", CREAM), top=("stucco", (.60, .82, .98)), wood=WOOD, soft=(.86, .26, .26), rise=16.0)
LOOK["bank"] = dict(wall=("stucco", (.86, .95, .80)), low=("marble", (.36, .62, .48)), trim=(1.0, .97, .88), accent=GOLD, floor=("marble", CREAM), top=("stucco", (1.0, .95, .80)), wood=WOOD, soft=(.22, .56, .40), rise=5.0)
LOOK["school"] = dict(wall=("stucco", (1.0, .92, .70)), low=("planks", (.80, .34, .27)), trim=(1.0, .98, .92), accent=(1.0, .80, .26), floor=("planks", (.94, .70, .46)), top=("planks", (.98, .95, .88)), wood=(.86, .58, .34), soft=(.30, .60, .86), rise=3.0)
LOOK["library"] = dict(wall=("stucco", (.90, .84, .68)), low=("planks", DARK), trim=WOOD, accent=GOLD, floor=("planks", (.70, .46, .30)), top=("stucco", (.96, .90, .76)), wood=DARK, soft=(.24, .50, .40), rise=7.0)


# ---------------------------------------------------------------- pieces
def disc(m, at, r0, r1, color, pic="plain", seg=48, wide=1.0):
    """A flat ring on the floor."""
    for i in range(seg):
        a, b = TAU * i / seg, TAU * (i + 1) / seg
        p = [(at[0] + math.cos(g) * r * wide, at[1] + math.sin(g) * r, at[2]) for g, r in ((a, r0), (a, r1), (b, r1), (b, r0))]
        m.quad(pic, p, [(0, 0, 1)] * 4, [(q[0] / 8, q[1] / 8) for q in p], [color(i) if callable(color) else color] * 4, False)


def sheet(m, low, high, z, color, pic="stucco", scale=5.0):
    p = [(low[0], low[1], z), (high[0], low[1], z), (high[0], high[1], z), (low[0], high[1], z)]
    m.quad(pic, p, [(0, 0, 1)] * 4, [(q[0] / scale, q[1] / scale) for q in p], [color] * 4, False)


def carpet(m, low, high, color, edge=GOLD):
    sheet(m, low, high, .05, edge)
    sheet(m, (low[0] + .35, low[1] + .35), (high[0] - .35, high[1] - .35), .075, tone(color, .82))
    sheet(m, (low[0] + .7, low[1] + .7), (high[0] - .7, high[1] - .7), .10, color)


def checker(m, x0, y0, x1, y1, size, one, two, z=0.0):
    """Square tiles, a little darker along the walls."""
    nx, ny = max(round((x1 - x0) / size), 1), max(round((y1 - y0) / size), 1)
    sx, sy = (x1 - x0) / nx, (y1 - y0) / ny
    for i in range(nx):
        for j in range(ny):
            p = [(x0 + (i + u) * sx, y0 + (j + v) * sy, z) for u, v in ((0, 0), (1, 0), (1, 1), (0, 1))]
            shade = [tone(one if (i + j) % 2 else two, .74 + .26 * min(min(q[0] - x0, x1 - q[0], q[1] - y0, y1 - q[1]) / 3.5, 1.0)) for q in p]
            m.quad("marble", p, [(0, 0, 1)] * 4, [(q[0] / 9, q[1] / 9) for q in p], shade, False)


def pillar(m, at, r, tall, body=(1.0, .98, .93), trim=GOLD):
    m.box("marble", (at[0] - r * 1.5, at[1] - r * 1.5, at[2]), (at[0] + r * 1.5, at[1] + r * 1.5, at[2] + r * .8), body, 5, .1)
    m.lathe("plain", at, [(r * 1.4, r * .8), (r * 1.45, r * 1.05), (r * 1.1, r * 1.3)], trim, 20)
    flutes = 20
    rows = [[(at[0] + math.cos(TAU * i / flutes) * w * (1.0 if i % 2 else .92), at[1] + math.sin(TAU * i / flutes) * w * (1.0 if i % 2 else .92), at[2] + z) for i in range(flutes)]
            for w, z in ((r, r * 1.2), (r * 1.03, tall * .4), (r * .86, tall - r * 1.7))]
    m.grid("plain", rows, lambda row, c: body if c % 2 else tone(body, .84), (3, tall / 6), True, True, (at[0], at[1], at[2] + tall / 2))
    m.lathe("plain", at, [(r * .9, tall - r * 1.75), (r * 1.1, tall - r * 1.55), (r * .95, tall - r * 1.4), (r * 1.35, tall - r * .8)], trim, 20)
    m.box("marble", (at[0] - r * 1.5, at[1] - r * 1.5, at[2] + tall - r * .8), (at[0] + r * 1.5, at[1] + r * 1.5, at[2] + tall), body, 5, .1)


def pane(w, h, glow=1.0, rim=(1.0, .98, .92)):
    """An arched window with a sunny Toontown hill outside. It stands on z 0."""
    m = Model()
    r = w / 2
    base = h - r
    shape = [(-r, 0), (r, 0)] + [(math.cos(math.pi * i / 16) * r, base + math.sin(math.pi * i / 16) * r) for i in range(17)]
    sky = lambda z: tone(mix((.80, .94, 1.0), (.40, .72, .98), min(z / h, 1.0)), glow)
    hub = (0, h * .45)
    for a, b in zip(shape, shape[1:] + shape[:1]):
        m.tri("plain", ((hub[0], -.05, hub[1]), (a[0], -.05, a[1]), (b[0], -.05, b[1])), [(0, -1, 0)] * 3, [(0, 0)] * 3, [sky(hub[1]), sky(a[1]), sky(b[1])], False)
    for x, wide, tall, color in ((-r * .45, r * .55, h * .24, (.44, .76, .36)), (r * .4, r * .6, h * .17, (.56, .84, .42))):
        pts = [(x + math.cos(math.pi * i / 10) * wide, .02 + math.sin(math.pi * i / 10) * tall) for i in range(11)]
        for a, b in zip(pts, pts[1:]):
            m.tri("plain", ((x, -.08, .02), (a[0], -.08, a[1]), (b[0], -.08, b[1])), [(0, -1, 0)] * 3, [(0, 0)] * 3, [color, tone(color, 1.12), tone(color, 1.12)], False)
    for x, z, s in ((-r * .3, h * .66, r * .22), (r * .32, h * .54, r * .17)):
        for off, k in ((-1, .8), (0, 1.1), (1, .75)):
            m.ball((x + off * s, -.10, z), (s * k, .02, s * k * .62), (1, 1, 1), 10, 5)
    rim_path = [(x, -.16, z) for x, z in shape] + [(-r, -.16, 0)]
    m.tube(rim_path, .20, rim, 6)
    m.tube([(0, -.14, 0), (0, -.14, h)], .09, rim, 5)
    for z in (base * .5, base):
        m.tube([(-r, -.14, z), (r, -.14, z)], .09, rim, 5)
    m.box("stucco", (-r - .45, -.8, -.4), (r + .45, .1, 0), rim, 5, .1)
    return m


def drapes(w, h, color):
    """A pair, held back, over a window w wide."""
    m = Model()
    for s in (-1, 1):
        rows = []
        for k in range(9):
            t = k / 8
            pull = .42 - .24 * math.sin(math.pi * min(t / .62, 1.0) * .5) if t < .62 else .18 + .16 * (t - .62) / .38
            rows.append([(s * (w / 2 + .5 - (i / 12) * w * pull), -.45 + .14 * math.cos(i * 1.6), h * (1 - t)) for i in range(13)])
        m.grid("stucco", rows, lambda r, c: color if c % 2 else tone(color, .84), (2, 3), False, True, (s * w * .3, 4, h / 2))
        m.ball((s * (w / 2 + .1), -.62, h * .38), (.5, .2, .2), GOLD, 8, 5)
    m.tube([(-w / 2 - 1.0, -.5, h + .1), (w / 2 + 1.0, -.5, h + .1)], .16, GOLD, 7)
    for s in (-1, 1):
        m.ball((s * (w / 2 + 1.1), -.5, h + .1), .32, GOLD, 9, 6)
    return m


def plant(size=1.0, pot=(.84, .44, .28)):
    m = Model()
    m.lathe("stucco", (0, 0, 0), [(.70, 0), (1.0, 1.5), (1.15, 1.55), (1.15, 1.9), (.95, 1.9), (0, 1.75)], pot, 14)
    for i in range(11):
        a, reach, up = TAU * i / 11 + (i % 3) * .2, 1.5 + .5 * (i % 3), 3.2 + .7 * ((i * 5) % 4)
        for k in range(4):
            t0, t1 = k / 4, (k + 1) / 4
            spot = lambda t, w: (math.cos(a) * reach * t ** 1.4 - math.sin(a) * w, math.sin(a) * reach * t ** 1.4 + math.cos(a) * w, 1.7 + up * math.sin(t * 2.0) / math.sin(1.57))
            w0, w1 = (.12, .34, .38, .24, .02)[k], (.12, .34, .38, .24, .02)[k + 1]
            p = [spot(t0, -w0), spot(t0, w0), spot(t1, w1), spot(t1, -w1)]
            green = tone((.34, .70, .30), .82 + .12 * k)
            for n in ((0, 0, 1), (0, 0, -1)):
                m.quad("plain", p, [n] * 4, [(0, 0)] * 4, [green] * 4, False)
    out = Model()
    put(out, m, (0, 0, 0), 0.0, size)
    return out


def chandelier(m, at, r, top, color=BRASS):
    """at is the middle of the ring of lamps. It hangs from top."""
    x, y, z = at
    m.tube([(x, y, z), (x, y, top)], .12, color, 6)
    m.lathe("plain", (x, y, z), [(0, -1.0), (.5, -.6), (.75, 0), (.3, .7), (.45, 1.2), (.15, 1.6)], color, 14)
    m.lathe("plain", (x, y, z), [(r - .14, -.1), (r + .14, -.1), (r + .14, .2), (r - .14, .2), (r - .14, -.1)], color, 32)
    for i in range(8):
        a = TAU * i / 8
        px, py = x + math.cos(a) * r, y + math.sin(a) * r
        m.tube([(x + math.cos(a) * .5, y + math.sin(a) * .5, z + .9), (px, py, z + .1)], .08, color, 5)
        m.lathe("plain", (px, py, z), [(.2, .2), (.55, .5), (.6, .9), (.4, 1.3), (0, 1.45)], (1.0, .97, .76), 10)


def globe_lamp(m, at, top, r=.95):
    """A school or office lamp on a stem."""
    x, y, z = at
    m.tube([(x, y, z), (x, y, top)], .09, BRASS, 5)
    m.lathe("plain", (x, y, z), [(.3, r + .1), (.45, r - .1), (.4, r - .25)], BRASS, 10)
    m.ball((x, y, z), (r, r, r * .82), (1.0, .98, .86), 14, 8)


def spines(m, x0, x1, y, z, tall, rnd, deep=.9):
    """A row of books, backs toward -y."""
    x = x0
    while x < x1 - .2:
        if rnd.random() < .06:
            x += rnd.uniform(.3, .8)
            continue
        w, h = min(rnd.uniform(.20, .44), x1 - x), tall * rnd.uniform(.70, .95)
        c = tone(rnd.choice(BOOKS), rnd.uniform(.86, 1.08))
        f = y + rnd.uniform(0, .14)
        a, b = x + .012, x + w - .012
        m.flat("plain", [(a, f, z), (b, f, z), (b, f, z + h), (a, f, z + h)], (0, -1, 0), c)
        m.flat("plain", [(a, f, z + h), (b, f, z + h), (b, f + deep, z + h), (a, f + deep, z + h)], (0, 0, 1), CREAM)
        m.flat("plain", [(b, f, z), (b, f + .3, z), (b, f + .3, z + h), (b, f, z + h)], (1, 0, 0), tone(c, .8))
        m.flat("plain", [(a, f, z), (a, f + .3, z), (a, f + .3, z + h), (a, f, z + h)], (-1, 0, 0), tone(c, .8))
        if w > .28:
            for t in (.18, .76):
                m.flat("plain", [(a, f - .012, z + h * t), (b, f - .012, z + h * t), (b, f - .012, z + h * (t + .06)), (a, f - .012, z + h * (t + .06))], (0, -1, 0), GOLD)
        x += w


def bookcase(wide, tall, seed, color=DARK, deep=1.3, both=False, shelf=1.75):
    """Stands on the floor with its back on y 0, books toward -y."""
    m, rnd = Model(), random.Random(seed)
    w = wide / 2
    count = max(int((tall - .9) / shelf), 1)
    step = (tall - .9) / count
    back = .1
    for s in (-1, 1):
        m.box("timber", (s * w - .2, -deep, 0), (s * w + .2, deep if both else back, tall), color, 5, .06)
    m.box("timber", (-w, -.08, 0), (w, .08, tall), tone(color, .62), 5)
    for part, sign in ((m, 1), (Model(), -1)) if both else ((m, 1),):
        part.box("timber", (-w, -deep + .05, 0), (w, 0, .5), color, 5, .05)
        for i in range(count):
            z = .5 + i * step
            part.box("timber", (-w, -deep + .08, z - .12), (w, 0, z + .04), tone(color, 1.15), 5, .03)
            spines(part, -w + .28, w - .28, -deep + .22, z + .04, step - .25, rnd)
        if sign < 0:
            put(m, part, (0, 0, 0), math.pi)
    m.box("timber", (-w - .4, -deep - .25, tall - .4), (w + .4, (deep + .25) if both else back, tall), tone(color, 1.2), 5, .12)
    return m


def picture(w, h, rim=GOLD, back=(.62, .82, .96)):
    m = Model()
    m.box("plain", (-w / 2, -.16, -h / 2), (w / 2, 0, h / 2), back, 4)
    for low, high in (((-w / 2 - .3, -.32, -h / 2 - .3), (w / 2 + .3, .02, -h / 2)), ((-w / 2 - .3, -.32, h / 2), (w / 2 + .3, .02, h / 2 + .3)),
                      ((-w / 2 - .3, -.32, -h / 2), (-w / 2, .02, h / 2)), ((w / 2, -.32, -h / 2), (w / 2 + .3, .02, h / 2))):
        m.box("plain", low, high, rim, 4, .08)
    return m


def plate(m, at, r, color):
    """A round plaque, facing -y."""
    m.ball(at, (r, .07, r), color, 28, 9)


def crest(m, at, r):
    """Toontown's star on a blue shield, facing -y."""
    x, y, z = at
    m.ring((x, y - .1, z), r, r * .11, GOLD, 32, 8)
    plate(m, (x, y - .06, z), r, (.26, .52, .88))
    star(m, (x, y - .16, z), r * .62, GOLD, thick=.2)
    for k in range(5):
        a = TAU * k / 5 + math.pi / 2 + math.pi / 5
        m.ball((x + math.cos(a) * r * .72, y - .2, z + math.sin(a) * r * .72), r * .09, (1, 1, 1), 8, 5)


def pennant(color, trim, code):
    """A long banner that hangs from z 0."""
    m = Model()
    w, h = 1.9, 7.0
    pts = [(-w, 0), (w, 0), (w, -h), (0, -h - 1.4), (-w, -h)]
    m.slab((0, 0, 0), pts, .12, color, 0, "stucco", (0, -h * .5))
    for a, b in zip(pts[1:], pts[2:] + pts[:1]):
        m.tube([(a[0], -.12, a[1]), (b[0], -.12, b[1])], .11, trim, 5)
    m.tube([(-w - .5, -.12, .05), (w + .5, -.12, .05)], .18, GOLD, 7)
    for s in (-1, 1):
        m.ball((s * (w + .6), -.12, .05), .3, GOLD, 9, 6)
    plate(m, (0, -.14, -h * .5), 1.45, CREAM)
    motif(m, code, (0, -.26, -h * .5), 1.0, trim if code != "tt" else GOLD)
    return m


def arc_box(m, pic, hub, r0, r1, a0, a1, z0, z1, color, seg=18, scale=5.0):
    """A curved counter or step. Angles in degrees."""
    for i in range(seg):
        a, b = (math.radians(a0 + (a1 - a0) * (i + k) / seg) for k in (0, 1))
        p = lambda g, r, z: (hub[0] + math.cos(g) * r, hub[1] + math.sin(g) * r, z)
        mid = (a + b) / 2
        out = (math.cos(mid), math.sin(mid), 0)
        ua, ub = a * r1 / scale, b * r1 / scale
        for r, n in ((r1, out), (r0, (-out[0], -out[1], 0))):
            m.quad(pic, [p(a, r, z0), p(b, r, z0), p(b, r, z1), p(a, r, z1)], [n] * 4, [(ua, -z0 / scale), (ub, -z0 / scale), (ub, -z1 / scale), (ua, -z1 / scale)], [tone(color, .92)] * 4)
        for z, n in ((z1, (0, 0, 1)), (z0, (0, 0, -1))):
            q = [p(a, r0, z), p(a, r1, z), p(b, r1, z), p(b, r0, z)]
            m.quad(pic, q, [n] * 4, [(v[0] / scale, v[1] / scale) for v in q], [color] * 4)
    for a in (math.radians(a0), math.radians(a1)):
        q = [(hub[0] + math.cos(a) * r, hub[1] + math.sin(a) * r, z) for r, z in ((r0, z0), (r1, z0), (r1, z1), (r0, z1))]
        for s in (-1, 1):
            m.flat(pic, q, (-math.sin(a) * s, math.cos(a) * s, 0), color)


def table_lamp(m, at, shade=(.20, .62, .40)):
    x, y, z = at
    m.lathe("plain", (x, y, z), [(.38, 0), (.32, .12), (.08, .2), (.08, 1.0)], BRASS, 10)
    m.lathe("plain", (x, y, z), [(.62, .85), (.42, 1.3), (.1, 1.42)], shade, 12)
    m.lathe("plain", (x, y, z), [(0, .86), (.58, .86)], (1.0, .96, .70), 12)


def globe(size=1.0):
    m = Model()
    m.lathe("timber", (0, 0, 0), [(1.1, 0), (1.0, .25), (.22, .5), (.22, 1.6)], DARK, 12)
    rnd = random.Random(9)
    lands = [(rnd.uniform(0, TAU), rnd.uniform(-.7, .9), rnd.uniform(.35, .75)) for _ in range(8)]
    def tint(r, c):
        lat, lon = math.pi * (r / 15 - .5), TAU * c / 28
        for a, b, s in lands:
            if math.hypot(math.cos(lat) * ((lon - a + math.pi) % TAU - math.pi), lat - b) < s:
                return (.50, .80, .38)
        return (.32, .66, .94)
    m.ball((0, 0, 3.3), 1.55, tint, 28, 16)
    m.tube([(math.sin(TAU * i / 40) * 1.75, 0, 3.3 + math.cos(TAU * i / 40) * 1.75) for i in range(21)], .10, BRASS, 6)
    out = Model()
    put(out, m, (0, 0, 0), .5, size)
    return out


def hearth(mantel=3.5, wide=8.0, tall=9.0, chimney=True):
    """A fireplace with its back on y 0."""
    m, w = Model(), wide / 2
    for s in (-1, 1):
        m.box("brick", (min(s * w, s * (w - 1.8)), -1.7, 0), (max(s * w, s * (w - 1.8)), .1, mantel - .3), (.86, .48, .38), 5, .06)
    m.box("brick", (-w + 1.7, -1.6, mantel - 1.1), (w - 1.7, .1, mantel - .3), (.86, .48, .38), 5)
    m.box("plain", (-w + 1.7, -.3, 0), (w - 1.7, .1, mantel - 1.0), (.20, .13, .12), 5)
    m.box("timber", (-w - .5, -2.1, mantel - .35), (w + .5, .1, mantel), tone(WOOD, 1.1), 6, .1)
    m.box("marble", (-w - .3, -2.9, 0), (w + .3, -1.6, .25), (.78, .76, .76), 6, .06)
    if chimney:
        m.box("brick", (-w + .8, -.7, mantel), (w - .8, .1, tall), (.90, .52, .40), 5, .06)
    for x, a in ((-.5, .25), (.5, -.25), (0, .1)):
        m.tube([(x - 1.1, -.9 - a, .45), (x + 1.1, -.9 + a, .45 + (.5 if x == 0 else 0))], .26, DARK, 8, "timber")
    for x, h, c in ((-.7, 1.2, (1.0, .52, .16)), (.7, 1.3, (1.0, .52, .16)), (0, 1.7, (1.0, .62, .18)), (-.25, 1.0, (1.0, .88, .34)), (.35, .9, (1.0, .88, .34))):
        m.lathe("plain", (x, -.8 if h > 1.1 else -1.05, .5), [(.10, 0), (.42, h * .28), (.26, h * .62), (0, h)], c, 9)
    return m


def cage(m, x0, x1, y, z0, z1):
    """A teller's brass window."""
    for x in (x0, x1):
        m.box("timber", (x - .28, y - .35, z0), (x + .28, y + .35, z1 + .5), WOOD, 5, .06)
    m.box("timber", (x0 - .5, y - .5, z1 + .3), (x1 + .5, y + .5, z1 + .85), tone(WOOD, 1.15), 5, .1)
    n = max(int((x1 - x0) / .55), 2)
    mid = (x0 + x1) / 2
    for i in range(1, n):
        x = x0 + (x1 - x0) * i / n
        foot = z0 + (1.5 if abs(x - mid) < 1.0 else 0)
        m.tube([(x, y, foot), (x, y, z1 + .35)], .07, BRASS, 5)
    m.tube([(x0, y, z1 - .6), (x1, y, z1 - .6)], .09, BRASS, 5)
    m.tube([(mid - 1.05, y, z0)] + [(mid + math.cos(math.pi - math.pi * i / 10) * 1.05, y, z0 + .9 + math.sin(math.pi * i / 10) * .7) for i in range(11)] + [(mid + 1.05, y, z0)], .11, BRASS, 6)


def coin(m, at, r, turn=0.0):
    part = Model()
    part.lathe("plain", (0, 0, 0), [(0, -.18), (r * .82, -.18), (r * .86, -.28), (r, -.28), (r, .1)], lambda row, c: GOLD if row > 1 else tone(GOLD, .92), 28, (1, 1), "y")
    star(part, (0, -.2, 0), r * .6, (1.0, .92, .56), thick=.12)
    put(m, part, at, turn)


def stool(m, at, color, tall=1.5):
    m.lathe("plain", at, [(.75, tall), (.8, tall + .15), (.6, tall + .32), (0, tall + .36)], color, 14)
    for i in range(4):
        a = TAU * i / 4 + .78
        m.tube([(at[0] + math.cos(a) * .7, at[1] + math.sin(a) * .7, at[2]), (at[0] + math.cos(a) * .4, at[1] + math.sin(a) * .4, at[2] + tall)], .10, WOOD, 6)


def chair(color=WOOD, pad=(.24, .50, .40)):
    """Faces -y."""
    m = Model()
    for x in (-.75, .75):
        for y in (-.7, .7):
            m.box("timber", (x - .12, y - .12, 0), (x + .12, y + .12, 1.5 if y < 0 else 4.0), color, 4, .03)
    m.box("timber", (-.95, -.95, 1.4), (.95, .95, 1.65), color, 4, .06)
    m.ball((0, 0, 1.7), (.85, .8, .16), pad, 12, 6)
    m.box("timber", (-.8, .6, 2.9), (.8, .8, 3.9), tone(color, 1.1), 4, .08)
    return m


# ---------------------------------------------------------------- the Toon Hall
HALL = [(-4.6, -38.6), (4.6, -38.6), (4.6, -37.1), (15.4, -37.1), (21.95, -30.55), (22.7, -31.3), (31.3, -22.7), (30.55, -21.95), (37.1, -15.4), (37.1, -4.6), (38.6, -4.6),
        (38.6, 4.6), (37.1, 4.6), (37.1, 15.4), (29.8, 22.7), (30.9, 23.8), (23.8, 30.9), (22.7, 29.8), (15.4, 37.1), (4.6, 37.1), (4.6, 38.6), (-4.6, 38.6), (-4.6, 37.1),
        (-15.4, 37.1), (-37.1, 15.4), (-37.1, 6.4), (-37.1, -6.4), (-37.1, -15.4), (-29.8, -22.7), (-30.9, -23.8), (-23.8, -30.9), (-22.7, -29.8), (-15.4, -37.1), (-4.6, -37.1)]
WAY = [(-65.7, -6.6), (-37.1, -6.6), (-37.1, 6.6), (-52.6, 6.6), (-52.6, 19.4), (-65.7, 19.4)]
OFFICE = [(-65.7, 19.4), (-52.6, 19.4), (-51.1, 19.4), (-51.1, 41.9), (-79.0, 41.9), (-83.4, 37.8), (-83.4, 22.6), (-80.4, 19.4)]


def toon_hall():
    m, look = Model(PICTURES), LOOK["hall"]
    tall, low = 16.0, 3.0
    hub = (0.0, 0.0)
    # A round floor of tiles, with a star under the Silly Meter.
    marks = spokes(hub, HALL)
    rings = [0.0, 16.6, 17.4, 21.0, 24.6, 28.2, 31.8, 35.4, 60.0]
    one, two = (1.0, .97, .88), (.66, .82, .96)
    for a, b in zip(marks, marks[1:] + [marks[0] + TAU]):
        if b - a < 1e-7:
            continue
        fa, fb = ray(HALL, hub, a) + .12, ray(HALL, hub, b) + .12
        sector = int(((a + b) / 2) / TAU * 32)
        for k, (r0, r1) in enumerate(zip(rings, rings[1:])):
            p = [(math.cos(g) * min(r, f), math.sin(g) * min(r, f), 0) for g, f, r in ((a, fa, r0), (a, fa, r1), (b, fb, r1), (b, fb, r0))]
            color = (1.0, .93, .76) if k == 0 else GOLD if k == 1 else one if (sector + k) % 2 else two
            shade = [tone(color, .74 + .26 * min((f - min(r, f)) / 5.0, 1.0)) for f, r in ((fa, r0), (fa, r1), (fb, r1), (fb, r0))]
            m.quad("marble", p, [(0, 0, 1)] * 4, [(q[0] / 9, q[1] / 9) for q in p], shade, False)
    for turn, long, color in ((math.pi / 4, 12.5, (.40, .66, .94)), (0.0, 15.6, (.94, .42, .34))):
        for i in range(4):
            a = turn + TAU * i / 4
            for s in (-1, 1):
                w = a + s * math.pi / 4
                p = [(0, 0), (math.cos(a) * long, math.sin(a) * long), (math.cos(w) * 3.6, math.sin(w) * 3.6)]
                z = .03 if turn else .05
                m.tri("marble", [(q[0], q[1], z) for q in p], [(0, 0, 1)] * 3, [(q[0] / 9, q[1] / 9) for q in p], [tone(color, 1.0 if s > 0 else .80)] * 3, False)
    walls(m, look, HALL, tall, low, 4.0, 0.0, (25,))
    # The way to Flippy's office.
    over = Model()
    over.box("stucco", (-6.6, -.1, 11.5), (6.6, 1.1, tall), look["wall"][1], 8)
    over.box("stucco", (-7.0, -.5, 11.0), (7.0, 1.0, 11.9), look["trim"], 6, .12)
    put(m, over, (-37.1, 0, 0), facing((1, 0)))
    gate = [(25, 0, 12.9)]
    rail_along(m, "marble", HALL, 0, .7, .22, (.32, .50, .70), gate)
    rail_along(m, "stucco", HALL, low, .35, .2, GOLD, gate + [(5, .3, 11.9)])
    rail_along(m, "stucco", HALL, tall - .4, 1.4, .7, look["trim"])
    rail_along(m, "plain", HALL, tall - .8, .3, .5, GOLD)
    # The dome, with its ribs, its stars and a round window on top.
    rise = look["rise"]
    dome(m, *look["top"], hub, HALL, tall + .6, rise, 9.0)
    for i in range(16):
        a = TAU * (i + .5) / 16
        f = ray(HALL, hub, a)
        m.tube([(math.cos(a) * f * t, math.sin(a) * f * t, tall + .45 + rise * math.sqrt(max(1 - t * t, 0))) for t in (.26, .4, .55, .7, .82, .91, .97, 1.0)], .42, GOLD if i % 2 else look["trim"], 6)
    top = tall + .3 + rise * math.sqrt(1 - .26 ** 2)
    disc(m, (0, 0, top), 0, 9.6, (1.0, .98, .84))
    flip = Model()
    for i in range(16):
        a, b = TAU * i / 16, TAU * (i + 1) / 16
        p = [(0, 0, top - .1)] + [(math.cos(g) * 9.3, math.sin(g) * 9.3, top - .1) for g in (b, a)]
        flip.tri("plain", p, [(0, 0, -1)] * 3, [(0, 0)] * 3, [(1.0, .99, .90)] + [((1.0, .88, .46), (.62, .86, 1.0))[i % 2]] * 2, False)
    put(m, flip, (0, 0, 0))
    m.lathe("plain", (0, 0, top), [(9.2, -.5), (10.0, -.5), (10.2, .4)], GOLD, 40)
    # Columns stand beside every alcove, and in the corners.
    for x, y in ((5.9, -36.6), (-5.9, -36.6), (5.9, 36.6), (-5.9, 36.6), (36.6, 5.9), (36.6, -5.9), (-36.2, 7.9), (-36.2, -7.9),
                 (28.9, 22.4), (22.4, 28.9), (-28.9, -22.4), (-22.4, -28.9), (30.5, -20.6), (20.6, -30.5)):
        pillar(m, (x, y, 0), 1.15, tall - .3)
    # The places a Toon can go, one banner each.
    flags = [((10.6, -37.0), (0, 1), (.94, .36, .30), "tt"), ((-10.6, -37.0), (0, 1), (.26, .54, .84), "dd"), ((37.0, -10.6), (-1, 0), (.40, .74, .36), "dg"),
             ((37.0, 10.6), (-1, 0), (.86, .46, .80), "mm"), ((10.6, 37.0), (0, -1), (.52, .78, .96), "br"), ((-10.6, 37.0), (0, -1), (.44, .38, .76), "dl"),
             ((-37.0, -12.2), (1, 0), (.92, .30, .24), "ff"), ((-37.0, 12.2), (1, 0), (.94, .36, .30), "tt")]
    for at, n, color, code in flags:
        put(m, pennant(color, CREAM, code), (*at, 14.2), facing(n))
    # Where the Mayor makes a speech, on the long wall.
    d = math.sqrt(.5)
    stage = Model()
    stage.box("marble", (-11.0, -6.0, 0), (11.0, .1, .7), (.92, .90, .88), 6, .08)
    stage.box("marble", (-8.6, -7.6, 0), (8.6, -5.9, .36), (.84, .84, .86), 6, .06)
    p = [(-10.4, -5.4, .72), (10.4, -5.4, .72), (10.4, -.2, .72), (-10.4, -.2, .72)]
    stage.quad("stucco", p, [(0, 0, 1)] * 4, [(q[0] / 5, q[1] / 5) for q in p], [(.84, .26, .26)] * 4, False)
    crest(stage, (0, -.25, 10.0), 3.3)
    for s in (-1, 1):
        put(stage, drapes(4.4, 13.0, (.82, .24, .26)), (s * 7.6, 0, .9))
        stage.tube([(s * 5.0, -2.6, .7), (s * 5.0, -2.6, 9.4)], .15, GOLD, 7)
        stage.ball((s * 5.0, -2.6, 9.6), .4, GOLD, 10, 7)
        for k in range(5):     # a flag at rest
            stage.box("stucco", (s * 5.0 + s * (.1 + k * .3) - .16, -2.8 + .14 * (k % 2), 4.6 + k * .34), (s * 5.0 + s * (.1 + k * .3) + .16, -2.5 + .14 * (k % 2), 9.0 - k * .12), ((.26, .52, .86), CREAM)[k % 2], 4, .04)
    stage.box("timber", (-1.7, -4.2, .7), (1.7, -2.4, 4.4), WOOD, 5, .1)
    stage.box("timber", (-2.0, -4.6, 4.3), (2.0, -2.2, 4.7), tone(WOOD, 1.2), 5, .1)
    crest(stage, (0, -4.22, 2.7), 1.05)
    stage.tube([(.7, -3.9, 4.7), (.7, -4.0, 5.5), (.7, -4.4, 5.8)], .07, (.3, .3, .34), 6)
    stage.ball((.7, -4.5, 5.85), .24, (.24, .24, .28), 9, 6)
    put(m, stage, (-26.25, 26.25, 0), facing((d, -d)))
    # Benches for town meetings, facing it.
    bench = Model()
    for x in (-3.6, 3.6):
        bench.box("timber", (x - .2, -.8, 0), (x + .2, .9, 1.4), DARK, 4, .05)
    bench.box("timber", (-4.4, -.9, 1.3), (4.4, .7, 1.62), WOOD, 5, .08)
    bench.box("timber", (-4.4, .62, 1.9), (4.4, .9, 3.5), tone(WOOD, 1.1), 5, .08)
    for s in (-1, 1):
        put(m, bench, (-14.3 + s * 5.6 * d, 14.3 + s * 5.6 * d, 0), facing((-d, d)))
    # Steps down from the front door.
    for reach, wide, z in ((5.2, 6.6, .25), (3.8, 5.6, .5)):
        part = Model()
        part.box("marble", (-wide, -reach, 0), (wide, .6, z), (.94, .90, .84), 6, .05)
        put(m, part, (27.0, -27.0, 0), facing((-d, d)))
    runner = Model()
    carpet(runner, (-2.6, -20.0), (2.6, -5.4), (.84, .26, .26))
    put(m, runner, (27.0, -27.0, 0), facing((-d, d)))
    part = Model()
    carpet(part, (-2.6, -20.4), (2.6, 4.0), (.84, .26, .26))
    put(m, part, (-37.1, 0, 0), facing((1, 0)))
    for x, y in ((14.6, -35.2), (35.2, -14.6), (35.2, 14.6), (14.6, 35.2), (-14.0, -35.4), (-35.4, -14.8)):
        put(m, plant(1.25, (.30, .52, .80)), (x, y, 0), x)
    # The hallway.
    way, tall2 = dict(look, wall=("stucco", (.99, .90, .72)), low=("planks", WOOD)), 12.0
    spread(m, "planks", (.86, .62, .42), (-59.2, 0), None, WAY, 0, 8.0)
    walls(m, way, WAY, tall2, low, 4.0, 0.0, (1, 4))
    dome(m, "stucco", (1.0, .96, .86), (-59.2, 0), WAY, tall2, 1.6, 9.0)
    rail_along(m, "timber", WAY, 0, .6, .18, DARK, [(1, 0, 99), (4, 0, 99)])
    rail_along(m, "timber", WAY, low, .35, .2, tone(WOOD, 1.2), [(1, 0, 99), (4, 0, 99)])
    rail_along(m, "stucco", WAY, tall2 - .5, .8, .4, look["trim"], [(1, 0, 99), (4, 0, 99)])
    part = Model()
    carpet(part, (-62.0, -2.6), (-41.5, 2.6), (.84, .26, .26))
    carpet(part, (-61.8, 3.4), (-56.6, 24.0), (.26, .50, .80))
    put(m, part, (0, 0, 0))
    for at, n in (((-41.0, -6.4), (0, 1)), ((-52.0, -6.4), (0, 1)), ((-65.5, 0), (1, 0)), ((-65.5, 9.4), (1, 0)), ((-52.8, 13.2), (-1, 0))):
        put(m, portrait(int(abs(at[0] + at[1] * 3))), (*at, 6.8), facing(n))
    for at, n in (((-46.6, -6.4), (0, 1)), ((-65.5, 4.8), (1, 0)), ((-65.5, 14.6), (1, 0)), ((-40.2, 6.4), (0, -1)), ((-51.2, 6.4), (0, -1))):
        sconce = Model()
        sconce.tube([(0, 0, 0), (0, -.7, .1), (0, -.8, .6)], .10, GOLD, 6)
        sconce.lathe("plain", (0, -.8, .5), [(.25, 0), (.5, .5), (.42, 1.0), (0, 1.1)], (1.0, .96, .74), 10)
        put(m, sconce, (*at, 7.0), facing(n))
    m.box("timber", (-49.0, 4.6, 3.2), (-43.0, 6.7, 3.55), WOOD, 5, .08)       # under the fishing trophies
    # Flippy's office.
    room, tall3 = dict(look, wall=("stucco", (.74, .88, .96)), low=("planks", WOOD)), 14.0
    mid = (-67.0, 31.0)
    spread(m, "planks", (.80, .56, .38), mid, None, OFFICE, 0, 8.0)
    walls(m, room, OFFICE, tall3, low, 4.0, 0.0, (0,))
    dome(m, "stucco", (1.0, .95, .82), mid, OFFICE, tall3, 3.0, 9.0)
    door = [(0, 0, 99)]
    rail_along(m, "timber", OFFICE, 0, .6, .18, DARK, door)
    rail_along(m, "timber", OFFICE, low, .35, .2, tone(WOOD, 1.2), door)
    rail_along(m, "stucco", OFFICE, tall3 - .5, .9, .45, look["trim"], [])
    m.box("stucco", (-65.8, 18.9, tall2 - .1), (-52.5, 19.5, tall3), room["wall"][1], 8)
    disc(m, (-66.0, 30.5, .05), 0, 7.4, (.24, .46, .76), "stucco", 48, 1.0)
    disc(m, (-66.0, 30.5, .07), 6.2, 6.8, GOLD, "stucco")
    disc(m, (-66.0, 30.5, .07), 0, 2.6, GOLD, "stucco")
    part = Model()
    star(part, (0, 0, 0), 2.3, CREAM, thick=.04)
    for pic, tris in part.parts.items():     # laid flat
        for i in range(0, len(tris), 3):
            m.tri(pic, [(-66.0 + t[0][0], 30.5 + t[0][2], .12 - t[0][1] * .2) for t in tris[i:i + 3]], [(0, 0, 1)] * 3, [(0, 0)] * 3, [CREAM] * 3, False)
    arc_box(m, "timber", (-82.0, 31.3), 6.35, 9.05, -47, 47, 0, 1.92, WOOD)
    arc_box(m, "timber", (-82.0, 31.3), 6.15, 9.3, -49, 49, 1.92, 2.2, tone(WOOD, 1.25))
    part = Model()
    crest(part, (0, 0, 0), .85)
    put(m, part, (-72.85, 31.3, 1.0), facing((1, 0)))
    for k, z in enumerate((2.2, 2.38, 2.56)):
        m.box("plain", (-74.9 + k * .05, 26.6 + k * .06, z), (-73.7, 27.9, z + .17), BOOKS[k], 4, .03)
    m.box("plain", (-74.6, 33.4, 2.2), (-73.4, 34.9, 2.23), (1, 1, 1), 4)
    put(m, pane(6.0, 7.6), (-83.3, 30.0, 4.0), facing((1, 0)))
    put(m, drapes(6.0, 8.6, (.26, .50, .82)), (-83.2, 30.0, 3.8), facing((1, 0)))
    put(m, hearth(3.45, 8.6, tall3), (-64.6, 41.9, 0))
    put(m, bookcase(5.6, 8.4, 3, WOOD), (-54.4, 41.7, 0))
    put(m, bookcase(6.4, 8.4, 4, WOOD), (-74.0, 19.6, 0), math.pi)
    put(m, plant(1.1), (-53.2, 22.0, 0))
    put(m, globe(.95), (-54.0, 25.4, 0))
    chandelier(m, (-66.0, 30.5, 10.6), 2.6, tall3 + 2.8)
    return m


def portrait(seed):
    """A Toon's silhouette in a gold frame."""
    rnd = random.Random(seed)
    m = picture(3.4, 4.2, GOLD, rnd.choice([(.60, .82, .96), (.98, .82, .60), (.72, .90, .64), (.90, .74, .94)]))
    fur = rnd.choice([(.94, .56, .30), (.52, .60, .92), (.94, .84, .40), (.72, .50, .34), (.92, .60, .72)])
    coat = rnd.choice(BOOKS)
    m.ball((0, -.18, -1.5), (1.15, .10, 1.0), coat, 14, 7)
    m.ball((0, -.22, .15), (.88, .10, .82), fur, 14, 8)
    kind = rnd.randrange(3)
    for s in (-1, 1):
        if kind == 0:
            m.ball((s * .45, -.2, 1.25), (.22, .07, .72), fur, 10, 6)
        elif kind == 1:
            m.ball((s * .72, -.2, .86), (.40, .07, .40), fur, 10, 6)
        else:
            m.ball((s * .92, -.2, -.05), (.24, .07, .62), tone(fur, .8), 10, 6)
        m.ball((s * .28, -.32, .34), (.20, .04, .27), (1, 1, 1), 9, 5)
        m.ball((s * .23, -.36, .30), (.09, .03, .13), (.1, .1, .12), 8, 5)
    m.ball((0, -.32, -.12), (.44, .06, .26), tone(fur, 1.3), 10, 6)
    m.ball((0, -.38, .02), (.13, .04, .10), (.16, .12, .14), 8, 5)
    return m


# ---------------------------------------------------------------- the bank
LOBBY = [(-22, -4), (22, -4), (22, 27), (-22, 27)]
VAULT = [(-14, 28.4), (14, 28.4), (14, 46), (-14, 46)]
HOLE = (0.0, 5.7, 6.5)


def bank():
    m, look = Model(PICTURES), LOOK["bank"]
    tall, low, hub = 18.0, 3.2, (0.0, 11.5)
    checker(m, -22.1, -4.1, 22.1, 27.1, 2.45, (1.0, .97, .88), (.52, .76, .60))
    walls(m, look, LOBBY, tall, low, 4.0, 0.0, (2,))
    dome(m, *look["top"], hub, LOBBY, tall + .5, look["rise"], 9.0)
    rail_along(m, "marble", LOBBY, 0, .7, .22, (.24, .44, .34), [(0, 18.0, 26.0), (2, 0, 99)])
    rail_along(m, "plain", LOBBY, low, .32, .2, GOLD, [(0, 18.0, 26.0), (2, 0, 99)])
    rail_along(m, "stucco", LOBBY, tall - .6, 1.5, .8, look["trim"])
    rail_along(m, "plain", LOBBY, tall - 1.0, .3, .5, GOLD)
    for i in range(12):
        a = TAU * (i + .5) / 12
        f = ray(LOBBY, hub, a)
        m.tube([(hub[0] + math.cos(a) * f * t, hub[1] + math.sin(a) * f * t, tall + .4 + look["rise"] * math.sqrt(max(1 - t * t, 0))) for t in (.12, .4, .6, .78, .9, .97, 1.0)], .3, GOLD, 6)
    # The vault wall, with a round way through it.
    cx, cz, r = HOLE
    ends = [(-22.06, 0), (22.06, 0), (22.06, tall), (-22.06, tall)]
    start, stop = math.asin(-cz / r), math.pi - math.asin(-cz / r)
    marks = sorted({start + (stop - start) * i / 48 for i in range(49)} | {math.atan2(tall - cz, 22.06), math.pi - math.atan2(tall - cz, 22.06), math.atan2(low - cz, 22.06), math.pi - math.atan2(low - cz, 22.06)})
    def rim(a):
        c, s = math.cos(a), math.sin(a)
        t = min([(22.06 / abs(c)) if abs(c) > 1e-6 else 1e9, ((tall - cz) / s) if s > 1e-6 else (cz / -s) if s < -1e-6 else 1e9])
        return (cx + c * t, cz + s * t)
    for a, b in zip(marks, marks[1:]):
        p = [(cx + math.cos(a) * r, 27, cz + math.sin(a) * r), (rim(a)[0], 27, rim(a)[1]), (rim(b)[0], 27, rim(b)[1]), (cx + math.cos(b) * r, 27, cz + math.sin(b) * r)]
        m.quad("marble", p, [(0, -1, 0)] * 4, [(q[0] / 9, -q[2] / 9) for q in p], [tone((.62, .80, .68), .92)] * 4, False)
        q = [(cx + math.cos(a) * r, 27, cz + math.sin(a) * r), (cx + math.cos(b) * r, 27, cz + math.sin(b) * r), (cx + math.cos(b) * r, 28.6, cz + math.sin(b) * r), (cx + math.cos(a) * r, 28.6, cz + math.sin(a) * r)]
        n = (-math.cos((a + b) / 2), 0, -math.sin((a + b) / 2))
        m.quad("plain", q, [n] * 4, [(0, 0)] * 4, [(.78, .80, .84), (.78, .80, .84), (.56, .58, .63), (.56, .58, .63)], False)
        q = [(v[0], 28.4, v[2]) for v in p]
        m.quad("plain", q, [(0, 1, 0)] * 4, [(0, 0)] * 4, [(.62, .66, .72)] * 4, False)
    for a, b in ((-22.06, -math.cos(start) * r), (math.cos(start) * r, 22.06)):     # under the lowest marks
        if rim(start)[1] > .01:
            m.flat("marble", [(a, 27, 0), (b, 27, 0), (b, 27, rim(start)[1]), (a, 27, rim(start)[1])], (0, -1, 0), (.62, .80, .68))
    m.tube([(cx + math.cos(start + (stop - start) * i / 48) * (r + .1), 26.8, cz + math.sin(start + (stop - start) * i / 48) * (r + .1)) for i in range(49)], .55, (.80, .82, .87), 10)
    for i in range(18):
        a = start + (stop - start) * (i + .5) / 18
        m.ball((cx + math.cos(a) * (r + .1), 26.25, cz + math.sin(a) * (r + .1)), .22, GOLD, 8, 5)
    sheet(m, (-3.4, 26.9), (3.4, 28.6), .02, (.70, .72, .78), "plain")
    # The round door, swung open against the wall.
    gate = Model()
    gate.lathe("plain", (0, 0, 0), [(0, -1.2), (2.4, -1.2), (2.5, -.95), (4.6, -.95), (4.75, -1.15), (5.7, -1.15), (6.0, -.9), (6.0, 0)],
               lambda row, c: [(.86, .88, .92), (.86, .88, .92), (.66, .68, .74), (.72, .75, .80), (.84, .86, .90), (.88, .90, .94), (.70, .72, .78), (.60, .62, .68)][row], 40, (1, 1), "y")
    for i in range(12):
        a = TAU * i / 12
        gate.ball((math.cos(a) * 5.2, -1.2, math.sin(a) * 5.2), .30, GOLD, 9, 6)
    gate.ring((0, -1.9, 0), 1.7, .17, GOLD, 28, 8)
    for i in range(6):
        a = TAU * i / 6
        gate.tube([(0, -1.7, 0), (math.cos(a) * 2.2, -1.9, math.sin(a) * 2.2)], .13, GOLD, 7)
        gate.ball((math.cos(a) * 2.25, -1.9, math.sin(a) * 2.25), .26, (.90, .32, .28), 9, 6)
    gate.ball((0, -1.8, 0), .5, GOLD, 12, 8)
    put(m, gate, (-14.2, 27.0, 6.3))
    m.box("plain", (-8.4, 26.2, 2.6), (-6.8, 27.1, 4.2), (.66, .68, .74), 4, .1)
    m.box("plain", (-8.4, 26.2, 8.4), (-6.8, 27.1, 10.0), (.66, .68, .74), 4, .1)
    # Inside the vault.
    steel = dict(look, wall=("plain", (.70, .75, .82)), low=("plain", (.58, .63, .70)))
    checker(m, -14.1, 28.3, 14.1, 46.1, 2.35, (.84, .87, .92), (.70, .74, .81))
    walls(m, steel, VAULT, 13.0, 2.6, 4.0, 0.0, (0,))
    dome(m, "plain", (.74, .79, .86), (0, 37.2), VAULT, 13.0, 2.2, 9.0)
    rail_along(m, "plain", VAULT, 12.6, .7, .35, GOLD)
    for i, (a, b) in enumerate(zip(VAULT, VAULT[1:] + VAULT[:1])):
        if i == 0:
            continue
        long, n, _, _ = side(a, b)
        across = int((long - 1.6) / 2.0)
        for k in range(across):
            spot = mix(a, b, (k + .5 + (long / 2.0 - across) / 2) * 2.0 / long)
            for j in range(4):
                part = Model()
                shade = tone((.86, .89, .94), .9 + .05 * ((k + j) % 3))
                part.box("plain", (-.9, -.22, 0), (.9, .02, 1.7), shade, 4, .10)
                part.ball((.45, -.26, .85), .13, GOLD, 7, 4)
                part.box("plain", (-.55, -.27, 1.1), (.15, -.2, 1.4), GOLD, 4)
                put(m, part, (*spot, 3.9 + j * 1.95), facing(n))
    # A gold pig, coins and jars of jellybeans.
    m.lathe("marble", (0, 38.5, 0), [(3.0, 0), (3.0, .5), (2.4, .7), (2.2, 1.9), (2.6, 2.2), (0, 2.2)], (1.0, .98, .93), 24)
    pig(m, (0, 38.5, 2.2), 1.15)
    rnd = random.Random(5)
    for hx, hy, big in ((-10.2, 42.0, 1.0), (10.2, 42.0, 1.0), (-10.8, 32.4, .72), (10.8, 32.4, .72)):
        m.lathe("plain", (hx, hy, 0), [(3.0 * big, 0), (2.2 * big, 1.0 * big), (1.0 * big, 1.9 * big), (0, 2.2 * big)], tone(GOLD, .86), 16)
        for _ in range(int(80 * big)):
            a, t = rnd.uniform(0, TAU), rnd.random() ** .6
            z = 2.2 * big * (1 - t) ** .8
            part = Model()
            part.lathe("plain", (0, 0, 0), [(.40, 0), (.40, .10), (0, .11)], tone(GOLD, rnd.uniform(.9, 1.12)), 9)
            tip = rnd.uniform(-.5, .5)
            put(m, tilt(part, tip), (hx + math.cos(a) * 3.0 * big * t, hy + math.sin(a) * 3.0 * big * t, z + .06), a)
    for x, y in ((-5.0, 44.0), (5.0, 44.0)):
        jar(m, (x, y, 0), 1.7, rnd)
    # The counter runs right across. The gap on the right leads to the vault.
    for x0, x1 in ((-22.0, 14.6), (19.6, 22.0)):
        m.box("timber", (x0, 18.5, 0), (x1, 20.1, 2.35), WOOD, 6, .06)
        m.box("marble", (x0, 18.2, 2.35), (x1, 20.4, 2.68), (.96, .98, .94), 6, .10)
        m.box("plain", (x0, 18.35, 0), (x1, 18.6, .4), GOLD, 4, .05)
        n = max(int((x1 - x0) / 2.6), 1)
        for i in range(n):
            x = x0 + (x1 - x0) * (i + .5) / n
            m.box("timber", (x - .95, 18.36, .65), (x + .95, 18.6, 2.05), tone(WOOD, 1.25), 5, .08)
            m.ball((x, 18.36, 1.35), (.26, .08, .26), GOLD, 9, 5)
    for x0, x1 in ((-20.6, -15.6), (-13.4, -8.4), (8.4, 13.4)):
        cage(m, x0, x1, 19.3, 2.68, 7.2)
    for s in (-1, 1):
        m.lathe("plain", (s * 6.2, 19.3, 2.68), [(.45, 0), (.38, .2), (.14, .4), (.14, 4.4), (.3, 4.6)], GOLD, 12)
        m.ball((s * 6.2, 19.3, 7.75), .62, (1.0, .97, .78), 12, 8)
    # Where the line waits.
    carpet(m, (-2.5, -2.6), (2.5, 17.6), (.20, .54, .38))
    for s in (-1, 1):
        for k in range(5):
            y = 4.4 + k * 2.9
            m.lathe("plain", (s * 3.6, y, 0), [(.52, 0), (.45, .18), (.11, .3), (.11, 2.5), (.24, 2.62), (0, 2.9)], GOLD, 12)
            if k < 4:
                m.tube([(s * 3.6, y + 2.9 * t / 8, 2.35 - .65 * math.sin(math.pi * t / 8)) for t in range(9)], .13, (.80, .22, .28), 7)
    # Columns, windows and somewhere to sit.
    for s in (-1, 1):
        for y in (1.2, 13.4):
            pillar(m, (s * 14.8, y, 0), 1.1, tall - .4, (.98, .98, .92))
        for y in (-.1, 14.4):
            put(m, pane(4.6, 9.0), (s * 21.95, y, 5.0), facing((-s, 0)))
        put(m, pane(4.6, 9.0), (s * 12.0, -3.95, 5.0), facing((0, 1)))
        put(m, seat("bank", 6.0), (s * 12.0, -2.2, 0), math.pi)
        put(m, plant(1.2, (.28, .56, .42)), (s * 19.8, -2.0, 0))
        put(m, plant(1.2, (.28, .56, .42)), (s * 20.2, 16.0, 0))
        m.lathe("marble", (s * 9.4, 8.6, 0), [(1.4, 0), (1.3, .3), (.4, .5), (.4, 2.4), (.7, 2.7)], (.96, .98, .94), 16)      # tables to write at
        m.lathe("timber", (s * 9.4, 8.6, 0), [(2.2, 2.7), (2.3, 2.8), (2.3, 3.0), (0, 3.02)], tone(WOOD, 1.15), 24)
        for k in range(3):
            a = TAU * k / 3 + .4
            part = Model()
            part.box("plain", (-.55, -.3, 0), (.55, .3, .04), (1, 1, 1), 4)
            part.box("plain", (-.4, -.1, .04), (.1, -.05, .05), (.3, .5, .8), 4)
            put(m, part, (s * 9.4 + math.cos(a) * 1.4, 8.6 + math.sin(a) * 1.4, 3.02), a + math.pi / 2)
        m.lathe("plain", (s * 9.4, 8.6, 3.0), [(.22, 0), (.28, .5), (.2, .55)], GOLD, 10)
        m.tube([(s * 9.4, 8.6, 3.2), (s * 9.4 + .3, 8.7, 4.4)], .05, (.92, .30, .28), 5)
        coin(m, (s * 10.5, 26.9, 13.6), 1.9)
    clock(m, (0, -3.9, 11.6), 1.7, math.pi)
    chandelier(m, (0, 8.6, 14.0), 3.6, tall + look["rise"] + .3)
    part = Model()
    part.box("timber", (-9.4, -.5, -1.1), (9.4, .1, 1.1), (.18, .46, .34), 6, .14)
    part.box("plain", (-9.7, -.4, -1.4), (9.7, .05, 1.4), GOLD, 6, .1)
    put(m, part, (0, 27.0, 14.9))
    return m


def tilt(part, angle):
    c, s = math.cos(angle), math.sin(angle)
    turn = lambda v: (v[0] * c - v[2] * s, v[1], v[0] * s + v[2] * c)
    out = Model()
    out.parts = {k: [(turn(p), turn(n), uv, col) for p, n, uv, col in tris] for k, tris in part.parts.items()}
    return out


def pig(m, at, s):
    """A piggy bank, looking toward -y."""
    x, y, z = at
    m.ball((x, y, z + 2.3 * s), (1.9 * s, 2.3 * s, 1.7 * s), GOLD, 22, 14)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.lathe("plain", (x + sx * s, y + sy * 1.1 * s, z), [(.42 * s, 0), (.5 * s, .9 * s), (.5 * s, 1.4 * s)], tone(GOLD, .92), 12)
        m.ball((x + sx * .95 * s, y - 1.75 * s, z + 3.75 * s), (.42 * s, .2 * s, .55 * s), tone(GOLD, .94), 10, 6)
        m.ball((x + sx * .6 * s, y - 2.18 * s, z + 2.95 * s), (.17 * s, .1 * s, .24 * s), (.14, .12, .12), 9, 6)
        m.ball((x + sx * .2 * s, y - 2.86 * s, z + 2.35 * s), (.09 * s, .05 * s, .15 * s), (.56, .36, .12), 8, 5)
    m.lathe("plain", (x, y - 2.0 * s, z + 2.35 * s), [(0, -.84 * s), (.6 * s, -.84 * s), (.64 * s, -.6 * s), (.6 * s, 0)], (1.0, .88, .46), 16, (1, 1), "y")
    m.tube([(x + math.cos(i * .9) * .28 * s, y + (2.2 + i * .07) * s, z + (2.7 + math.sin(i * .9) * .28) * s) for i in range(12)], .1 * s, GOLD, 6)
    m.box("plain", (x - .1 * s, y - .7 * s, z + 3.9 * s), (x + .1 * s, y + .7 * s, z + 4.05 * s), (.40, .26, .10), 4)


def jar(m, at, r, rnd):
    """Jellybeans in a glass, with a red lid."""
    x, y, z = at
    colors = [(.94, .30, .30), (1.0, .82, .26), (.36, .74, .40), (.36, .60, .94), (.96, .56, .80), (1.0, .58, .24), (.66, .44, .86)]
    m.lathe("plain", at, [(r * .9, 0), (r, .3), (r, r * 2.1), (r * .7, r * 2.6)], (.72, .84, .92), 16)
    for row in range(int(r * 2.1 / .34)):
        for k in range(18):
            a = TAU * (k + .5 * (row % 2)) / 18
            m.ball((x + math.cos(a) * r * 1.0, y + math.sin(a) * r * 1.0, z + .3 + row * .34), (.26, .26, .19), rnd.choice(colors), 6, 4)
    m.lathe("plain", at, [(r * .8, r * 2.5), (r * .85, r * 2.6), (r * .85, r * 2.9), (0, r * 2.95)], (.90, .32, .28), 16)


def clock(m, at, r, turn):
    part = Model()
    part.ring((0, -.12, 0), r, r * .12, GOLD, 32, 8)
    plate(part, (0, -.08, 0), r, (1, 1, .97))
    for i in range(12):
        a = TAU * i / 12
        part.ball((math.sin(a) * r * .8, -.17, math.cos(a) * r * .8), r * (.07 if i % 3 else .11), (.2, .2, .26), 7, 4)
    for a, long, w in ((TAU * 10 / 12, r * .48, .10), (TAU * 2 / 12, r * .70, .07)):
        part.tube([(0, -.22, 0), (math.sin(a) * long, -.22, math.cos(a) * long)], w, (.2, .2, .26), 5)
    part.ball((0, -.24, 0), r * .09, (.90, .32, .28), 8, 5)
    put(m, part, at, turn)


# ---------------------------------------------------------------- the school house
CLASS = [(-24, -8), (22, -8), (22, 26), (-24, 26)]


def school():
    m, look = Model(PICTURES), LOOK["school"]
    tall, low, hub = 14.0, 3.2, (-1.0, 9.0)
    spread(m, *look["floor"], hub, None, CLASS, 0.0, 8.0)
    walls(m, look, CLASS, tall, low, 4.0)
    # A pitched ceiling with beams.
    ridge = 6.0
    for y0, y1, z0, z1 in ((-8.1, 9, tall, tall + ridge), (26.1, 9, tall, tall + ridge)):
        p = [(-24.1, y0, z0), (22.1, y0, z0), (22.1, y1, z1), (-24.1, y1, z1)]
        m.quad("planks", p, [(0, 0, -1)] * 4, [(q[0] / 8, q[2] / 4) for q in p], [tone(look["top"][1], .86)] * 2 + [look["top"][1]] * 2, False)
    for x, n in ((-24.06, (1, 0, 0)), (22.06, (-1, 0, 0))):
        m.tri("stucco", ((x, -8.1, tall), (x, 26.1, tall), (x, 9, tall + ridge)), [n] * 3, [(0, 0), (4, 0), (2, -.8)], [look["wall"][1]] * 3, False)
    for x in (-18.0, -9.5, -1.0, 7.5, 16.0):
        m.box("timber", (x - .35, -8, tall - .3), (x + .35, 26, tall + .5), look["wood"], 6, .08)
        for s in (-1, 1):
            m.tube([(x, 9 + s * 17, tall + .2), (x, 9, tall + ridge - .1)], .34, look["wood"], 6, "timber")
        m.box("timber", (x - .3, 8.7, tall + .3), (x + .3, 9.3, tall + ridge), look["wood"], 5, .05)
    for x in (-13.8, -5.2, 3.2):
        for y in (2.5, 15.5):
            globe_lamp(m, (x, y, 11.2), tall + 3.4)
    doorway = [(0, 21.2, 28.8)]
    rail_along(m, "planks", CLASS, 0, .6, .2, look["trim"], doorway)
    rail_along(m, "planks", CLASS, low, .4, .24, look["trim"], doorway)
    rail_along(m, "planks", CLASS, tall - .5, .8, .4, look["trim"])
    # The teacher's end, one step up.
    m.box("planks", (12.6, -3.0, 0), (22.1, 23.0, .6), (.88, .60, .38), 8, .06)
    board = Model()
    board.box("plain", (-7.4, -.2, 0), (7.4, .05, 6.2), (.17, .40, .32), 6)
    for low_, high in (((-7.8, -.4, -.4), (7.8, .05, 0)), ((-7.8, -.4, 6.2), (7.8, .05, 6.6)), ((-7.8, -.4, 0), (-7.4, .05, 6.2)), ((7.4, -.4, 0), (7.8, .05, 6.2))):
        board.box("timber", low_, high, look["wood"], 5, .06)
    board.box("timber", (-7.4, -.95, -.35), (7.4, -.2, -.12), tone(look["wood"], 1.1), 5, .05)
    for k in range(5):
        board.box("plain", (-6.4 + k * .8, -.72, -.12), (-5.9 + k * .8, -.6, 0), [(1, 1, 1), (1.0, .88, .4), (1.0, .62, .70), (.62, .86, 1.0), (1, 1, 1)][k], 4)
    board.box("plain", (4.6, -.85, -.12), (6.0, -.45, .2), (.42, .32, .28), 4, .06)
    # A pie on its way to a Cog, in chalk.
    chalk = (.96, .98, .94)
    board.tube([(3.0 + math.cos(TAU * i / 20) * 1.0, -.24, 1.6 + math.sin(TAU * i / 20) * .30) for i in range(21)], .05, chalk, 4)
    board.tube([(2.0, -.24, 1.6), (2.4, -.24, .9), (3.6, -.24, .9), (4.0, -.24, 1.6)], .05, chalk, 4)
    board.tube([(2.3 + i * .2, -.24, 1.9 + .45 * math.sin(math.pi * i / 7)) for i in range(8)], .05, (1.0, .74, .78), 4)
    for k in range(3):
        board.tube([(1.5 - k * .35, -.24, 1.1 + k * .35), (.7 - k * .35, -.24, 1.1 + k * .35)], .04, chalk, 4)
    put(m, board, (21.95, 10.0, 4.0), facing((-1, 0)))
    clock(m, (21.9, 20.6, 9.4), 1.35, facing((-1, 0)))
    # Pete's desk, with an apple on it.
    desk = Model()
    for s in (-1, 1):
        desk.box("timber", (min(s * 2.9, s * 1.5), -.9, 0), (max(s * 2.9, s * 1.5), .9, 2.0), look["wood"], 5, .06)
        for k in range(2):
            desk.ball((s * 2.2, .95, .6 + k * .85), .12, GOLD, 7, 4)
    desk.box("timber", (-2.6, -.85, .4), (2.6, -.6, 2.0), tone(look["wood"], 1.1), 5, .05)
    desk.box("timber", (-3.2, -1.1, 1.98), (3.2, 1.1, 2.24), tone(look["wood"], 1.22), 5, .08)
    desk.ball((-2.0, -.2, 2.62), (.40, .40, .37), (.92, .24, .22), 14, 9)
    desk.tube([(-2.0, -.2, 2.92), (-1.93, -.2, 3.2)], .05, DARK, 5)
    desk.ball((-1.75, -.2, 3.12), (.20, .09, .07), (.44, .78, .34), 7, 4)
    for k in range(3):
        desk.box("plain", (1.4, -.55 + k * .04, 2.24 + k * .2), (2.7, .4 + k * .04, 2.43 + k * .2), BOOKS[k * 2], 4, .04)
    desk.lathe("plain", (.4, -.4, 2.24), [(.42, 0), (.36, .14), (.30, .42), (.12, .6), (0, .62)], GOLD, 12)      # a bell
    put(m, desk, (14.5, 10.0, .6), facing((-1, 0)))
    pole = Model()
    pole.lathe("plain", (0, 0, 0), [(.7, 0), (.6, .25), (.12, .4), (.12, 9.6)], GOLD, 10)
    pole.ball((0, 0, 9.8), .34, GOLD, 9, 6)
    for k in range(6):
        pole.box("stucco", (.1 + k * .34, -.14 + .14 * (k % 2), 5.2 + k * .26), (.46 + k * .34, .14 + .14 * (k % 2), 9.3 - k * .1), ((.92, .34, .30), CREAM)[k % 2], 4, .04)
    put(m, pole, (20.6, -.8, .6), facing((-1, 0)))
    put(m, globe(.9), (19.4, 21.2, .6))
    # Rows of desks.
    rnd = random.Random(12)
    for row, x in enumerate((-13.0, -7.4, -1.8, 3.8)):
        for col, y in enumerate((3.6, 9.2, 14.8, 20.4)):
            part = Model()
            tint = [(.94, .44, .36), (1.0, .80, .30), (.42, .72, .94), (.50, .80, .44)][(row + col) % 4]
            for sx in (-1.15, 1.15):
                part.tube([(sx, -.75, .1), (sx, -.75, 1.95)], .10, (.62, .66, .72), 6)
                part.tube([(sx, .55, .1), (sx, .55, 1.95)], .10, (.62, .66, .72), 6)
                part.tube([(sx, -.9, .1), (sx, .8, .1)], .10, (.62, .66, .72), 6)
            part.box("timber", (-1.45, -1.0, 1.9), (1.45, .8, 2.4), look["wood"], 4, .10)
            part.box("plain", (-1.2, -.78, 1.98), (1.2, .84, 2.2), tone(DARK, .8), 4)
            pick = rnd.randrange(4)
            if pick == 0:
                part.box("plain", (-.6, -.5, 2.4), (.5, .3, 2.58), rnd.choice(BOOKS), 4, .04)
            elif pick == 1:
                part.box("plain", (-.7, -.6, 2.4), (.3, .5, 2.43), (1, 1, 1), 4)
                part.tube([(.5, -.4, 2.46), (.8, .3, 2.46)], .05, (1.0, .78, .2), 5)
            elif pick == 2:          # a paper plane
                for s in (-1, 1):
                    q = [(0, -.8, 2.55), (0, .4, 2.45), (s * .5, .4, 2.7)]
                    for n in ((0, 0, 1), (0, 0, -1)):
                        part.tri("plain", q, [n] * 3, [(0, 0)] * 3, [(1, 1, 1), (.9, .92, .96), (.9, .92, .96)], False)
            # The chair is part of it.
            for sx in (-.65, .65):
                part.tube([(sx, 1.5, 0), (sx, 1.6, 1.4)], .09, (.62, .66, .72), 5)
                part.tube([(sx, 2.7, 0), (sx, 2.6, 1.5), (sx, 2.85, 3.3)], .09, (.62, .66, .72), 5)
            part.box("plain", (-.9, 1.3, 1.36), (.9, 2.8, 1.56), tint, 4, .08)
            part.box("plain", (-.9, 2.62, 2.3), (.9, 2.84, 3.4), tint, 4, .09)
            put(m, part, (x, y, 0), facing((1, 0)))
    # Windows down the far side, with a shelf of books below them.
    for x in (-17.5, -7.0, 3.5):
        put(m, pane(6.4, 7.2), (x, 25.95, 4.6), 0.0)
        put(m, drapes(6.4, 7.8, (1.0, .80, .34)), (x, 25.9, 4.5), 0.0)
    put(m, bookcase(9.0, 3.0, 21, look["wood"], 1.3), (-12.2, 25.8, 0))
    put(m, bookcase(9.0, 3.0, 22, look["wood"], 1.3), (-1.6, 25.8, 0))
    # Hooks and cubbies by the door.
    cub = Model()
    cub.box("timber", (-6.2, -.1, 0), (6.2, .1, 6.0), tone(look["wood"], .75), 5)
    for k in range(7):
        x = -6.2 + k * 12.4 / 6
        cub.box("timber", (x - .12, -1.5, 0), (x + .12, .1, 6.0), look["wood"], 5, .04)
    for z in (0.0, 1.5, 4.7, 5.8):
        cub.box("timber", (-6.3, -1.5, z), (6.3, .1, z + .22), tone(look["wood"], 1.12), 5, .04)
    for k in range(6):
        x, tint = -5.17 + k * 12.4 / 6, BOOKS[(k * 2) % 8]
        cub.ball((x, -.7, 3.3), (.66, .45, .85), tint, 11, 8, "stucco")             # a backpack
        cub.ball((x, -1.08, 3.0), (.44, .2, .42), tone(tint, 1.2), 9, 6, "stucco")
        if k % 2:
            cub.lathe("plain", (x, -.8, 4.92), [(.7, 0), (.66, .1), (.42, .14), (.38, .55), (0, .62)], tone(tint, 1.1), 12)
        else:
            cub.box("plain", (x - .55, -1.1, 4.92), (x + .55, -.3, 5.5), (.96, .56, .36), 4, .08)       # a lunch box
        for s in (-1, 1):
            cub.ball((x + s * .34, -.8, .42), (.27, .46, .24), tone(tint, .8), 9, 6)
    put(m, cub, (-14.6, -7.95, 0), math.pi)
    # Letters all the way along the back, and pictures on the last wall.
    for k in range(13):
        part = Model()
        part.box("plain", (-.95, -.1, -1.05), (.95, .02, 1.05), [(1.0, .78, .72), (1.0, .92, .62), (.76, .90, 1.0), (.80, .94, .70)][k % 4], 4, .05)
        put(m, part, (-23.9, 21.8 - k * 2.15, 11.2), facing((1, 0)))
    rnd = random.Random(30)
    cork = Model()
    cork.box("stucco", (-8.0, -.15, 0), (8.0, .05, 5.4), (.86, .66, .44), 4)
    for low_, high in (((-8.4, -.3, -.4), (8.4, .05, 0)), ((-8.4, -.3, 5.4), (8.4, .05, 5.8)), ((-8.4, -.3, 0), (-8.0, .05, 5.4)), ((8.0, -.3, 0), (8.4, .05, 5.4))):
        cork.box("timber", low_, high, look["wood"], 5, .06)
    for k in range(10):          # paintings from class
        x, z = -6.4 + (k % 5) * 3.2 + rnd.uniform(-.2, .2), 1.4 + (k // 5) * 2.6 + rnd.uniform(-.15, .15)
        cork.box("plain", (x - 1.15, -.22, z - .95), (x + 1.15, -.12, z + .95), (1, 1, 1), 4)
        kind = k % 5
        if kind == 0:
            flower(cork, (x, -.24, z), .7, (.94, .44, .60), (1.0, .82, .3))
        elif kind == 1:
            for a, c in enumerate(((.92, .32, .30), (1.0, .82, .30), (.40, .72, .40), (.36, .60, .92))):
                cork.tube([(x + math.cos(math.pi * i / 10) * (.95 - a * .17), -.26, z - .5 + math.sin(math.pi * i / 10) * (.95 - a * .17)) for i in range(11)], .075, c, 4)
        elif kind == 2:
            cork.box("plain", (x - .5, -.27, z - .7), (x + .5, -.2, z + .1), (.92, .44, .34), 4)
            cork.slab((x, -.2, z + .1), [(-.7, 0), (.7, 0), (0, .6)], .07, (.36, .56, .88), 0, "plain", (0, .2))
        elif kind == 3:
            star(cork, (x, -.22, z), .75, (1.0, .82, .28), thick=.06)
        else:
            cork.ball((x, -.24, z), (.62, .05, .56), (.98, .68, .34), 12, 7)
            for s in (-1, 1):
                cork.ball((x + s * .45, -.24, z + .55), (.24, .05, .26), (.98, .68, .34), 8, 5)
                cork.ball((x + s * .22, -.30, z + .1), (.09, .03, .13), (.12, .12, .14), 7, 4)
        cork.ball((x, -.28, z + .85), .10, BOOKS[k % 8], 6, 4)
    put(m, cork, (-23.95, 8.9, 3.9), facing((1, 0)))
    # The sun and its planets hang over the room.
    m.ball((-1.0, 9.0, 13.2), 1.35, (1.0, .82, .26), 16, 10)
    m.tube([(-1, 9, 14.4), (-1, 9, tall + ridge - .2)], .04, (.8, .8, .84), 4)
    for r, a, size, c in ((3.0, .4, .42, (.96, .60, .40)), (4.4, 2.3, .62, (.40, .68, .96)), (5.8, 4.2, .52, (.92, .40, .34)), (7.4, 5.5, .95, (.94, .78, .52)), (8.8, 1.3, .8, (.60, .86, .84))):
        x, y = -1 + math.cos(a) * r, 9 + math.sin(a) * r
        m.ball((x, y, 13.0), size, c, 13, 8)
        m.tube([(x, y, 13 + size), (x, y, tall + ridge * (1 - abs(y - 9) / 17) - .1)], .04, (.8, .8, .84), 4)
        if size > .9:
            m.lathe("plain", (x, y, 13), [(1.25, 0), (1.75, .04), (1.25, .05)], (1.0, .90, .66), 24)
    # The reading corner.
    disc(m, (-19.2, -1.0, .05), 0, 4.2, lambda i: [(.94, .44, .36), (1.0, .82, .34), (.46, .74, .94), (.54, .82, .46)][i // 6 % 4], "stucco")
    disc(m, (-19.2, -1.0, .07), 0, 1.7, CREAM, "stucco")
    for x, y, c in ((-21.8, -2.6, (.94, .46, .40)), (-21.6, 1.6, (.46, .72, .94))):
        m.ball((x, y, .75), (1.35, 1.35, .85), c, 14, 8, "stucco")
        m.ball((x - .5, y, 1.5), (.85, 1.1, .75), tone(c, 1.08), 12, 8, "stucco")
    # An easel, half painted.
    part = Model()
    for x in (-1.1, 1.1):
        part.tube([(x, -.4, 0), (x * .5, .2, 5.6)], .11, look["wood"], 6, "timber")
    part.tube([(0, 1.6, 0), (0, .2, 5.2)], .11, look["wood"], 6, "timber")
    part.box("plain", (-1.6, -.35, 2.2), (1.6, -.2, 4.9), (1, 1, 1), 4)
    part.box("timber", (-1.7, -.6, 2.0), (1.7, -.1, 2.2), tone(look["wood"], 1.1), 4, .04)
    part.ball((-.5, -.36, 3.7), (.55, .03, .5), (1.0, .82, .3), 10, 6)
    part.ball((.5, -.36, 3.0), (.8, .03, .42), (.46, .78, .38), 10, 6)
    put(m, part, (-20.4, 22.6, 0), .8)
    for x, tint in ((7.6, (.62, .84, 1.0)), (13.2, (1.0, .86, .58)), (18.8, (.80, .92, .68))):
        sheet_ = picture(3.8, 5.0, look["wood"], tint)
        if x < 8:          # a pie
            plate(sheet_, (0, -.18, -.3), 1.35, (.92, .66, .38))
            plate(sheet_, (0, -.26, -.3), 1.05, (1.0, .97, .88))
            sheet_.ball((0, -.44, -.3), .24, (.90, .20, .22), 9, 6)
        elif x < 14:       # a seltzer bottle
            sheet_.ball((0, -.2, -.7), (.75, .08, 1.0), (.60, .84, .94), 14, 8)
            sheet_.box("plain", (-.2, -.3, .1), (.2, -.12, .9), (.84, .87, .90), 4)
            sheet_.tube([(0, -.24, .9), (-.7, -.24, 1.0), (-.9, -.24, .6)], .10, (.84, .87, .90), 5)
        else:              # a banana peel
            for s in (-1, 0, 1):
                sheet_.tube([(0, -.24, .7), (s * .7, -.24, .1), (s * 1.3, -.24, -.8)], .22, (1.0, .84, .28), 6)
        put(m, sheet_, (x, -7.9, 7.0), math.pi)
    put(m, plant(1.0, (.94, .56, .36)), (10.6, -6.2, 0))
    put(m, seat("school", 5.6), (17.6, -6.0, 0), math.pi)
    return m


# ---------------------------------------------------------------- the library
STACKS = [(-29, -15), (21, -15), (21, 35), (-29, 35)]


def library():
    m, look = Model(PICTURES), LOOK["library"]
    tall, low, hub = 21.0, 3.2, (-4.0, 10.0)
    spread(m, *look["floor"], hub, None, STACKS, 0.0, 8.0)
    walls(m, look, STACKS, tall, low, 5.0)
    dome(m, *look["top"], hub, STACKS, tall + .4, look["rise"], 9.0)
    doorway = [(0, 20.2, 27.8)]
    rail_along(m, "timber", STACKS, 0, .7, .25, DARK, doorway)
    rail_along(m, "timber", STACKS, low, .35, .2, WOOD, doorway)
    rail_along(m, "timber", STACKS, tall - .6, 1.5, .8, WOOD)
    rail_along(m, "plain", STACKS, tall - 1.0, .3, .5, GOLD)
    for i in range(16):
        a = TAU * (i + .5) / 16
        f = ray(STACKS, hub, a)
        m.tube([(hub[0] + math.cos(a) * f * t, hub[1] + math.sin(a) * f * t, tall + .3 + look["rise"] * math.sqrt(max(1 - t * t, 0))) for t in (.36, .5, .64, .78, .9, .97, 1.0)], .42, WOOD, 6, "timber", (1, 6))
    # Stained glass at the top.
    top = tall + .2 + look["rise"] * math.sqrt(1 - .36 ** 2)
    glass = [(.96, .46, .38), (1.0, .82, .36), (.44, .76, .54), (.42, .66, .94), (.74, .54, .88), (1.0, .66, .36)]
    for ring_, (r0, r1) in enumerate(((0, 2.6), (2.6, 5.6), (5.6, 9.2))):
        for i in range(24):
            a, b = TAU * i / 24, TAU * (i + 1) / 24
            p = [(hub[0] + math.cos(g) * r, hub[1] + math.sin(g) * r, top) for g, r in ((a, r0), (a, r1), (b, r1), (b, r0))]
            c = (1.0, .92, .62) if ring_ == 0 else glass[(i // (3 - ring_) + ring_ * 2) % 6]
            m.quad("plain", p, [(0, 0, -1)] * 4, [(0, 0)] * 4, [tone(mix(c, (1, 1, 1), .25), 1.0)] * 4, False)
    for r in (2.6, 5.6, 9.2):
        m.lathe("plain", (hub[0], hub[1], top), [(r - .12, -.02), (r + .12, -.02), (r + .12, -.3), (r - .12, -.3), (r - .12, -.02)], DARK, 40)
    for i in range(12):
        a = TAU * i / 12
        m.tube([(hub[0] + math.cos(a) * 2.6, hub[1] + math.sin(a) * 2.6, top - .1), (hub[0] + math.cos(a) * 9.2, hub[1] + math.sin(a) * 9.2, top - .1)], .10, DARK, 4)
    # Books on every wall, and again upstairs behind a railing.
    deck, deep = 10.6, 4.2
    seed = 40
    runs = [((21, y), (-1, 0)) for y in (-9.6, .2, 10.0, 19.8, 29.6)] + [((-29, y), (1, 0)) for y in (-9.6, .2, 10.0, 19.8, 29.6)] + [((x, 35), (0, -1)) for x in (-23.4, -14.0, 6.0, 15.4)]
    for at, n in runs:
        seed += 1
        spot = (at[0] + n[0] * .15, at[1] + n[1] * .15)
        put(m, bookcase(8.6, 9.6, seed, WOOD), (*spot, 0), facing(n))
        put(m, bookcase(8.6, 8.6, seed + 100, WOOD), (*spot, deck + .1), facing(n))
    put(m, bookcase(8.6, 8.6, 99, WOOD), (-4.0, 34.85, deck + .1))
    for low_, high in (((-29, -15, deck - .6), (-29 + deep, 35, deck + .1)), ((21 - deep, -15, deck - .6), (21, 35, deck + .1)), ((-29 + deep, 35 - deep, deck - .6), (21 - deep, 35, deck + .1))):
        m.box("planks", low_, high, tone(WOOD, 1.05), 7, .08)
    edge = [((-29 + deep, -14.8), (-29 + deep, 35 - deep)), ((-29 + deep, 35 - deep), (21 - deep, 35 - deep)), ((21 - deep, 35 - deep), (21 - deep, -14.8))]
    for a, b in edge:
        long = math.hypot(b[0] - a[0], b[1] - a[1])
        for z, r in ((deck + 3.0, .24), (deck + .5, .14)):
            m.tube([(*mix(a, b, t / 4), z) for t in range(5)], r, GOLD if r < .2 else WOOD, 7)
        for k in range(1, int(long / 1.3)):
            p = mix(a, b, k * 1.3 / long)
            m.lathe("plain", (*p, deck + .1), [(.10, 0), (.2, .6), (.1, 1.2), (.2, 1.9), (.1, 2.8)], CREAM, 6)
        posts = 5 if a[0] == b[0] else 3       # none in front of the fire
        for k in range(posts + 1):
            p = mix(a, b, k / posts)
            m.box("timber", (p[0] - .5, p[1] - .5, 0), (p[0] + .5, p[1] + .5, deck - .5), WOOD, 5, .1)
            m.box("timber", (p[0] - .75, p[1] - .75, 0), (p[0] + .75, p[1] + .75, .9), DARK, 5, .08)
            m.box("timber", (p[0] - .75, p[1] - .75, deck - 1.4), (p[0] + .75, p[1] + .75, deck - .55), DARK, 5, .08)
            m.ball((p[0], p[1], deck + 3.5), .42, GOLD, 10, 7)
    # Ladders on rails.
    for x, y, n in ((-27.4, 5.1, (1, 0)), (19.4, 14.9, (-1, 0))):
        part = Model()
        for s in (-.8, .8):
            part.tube([(s, -2.6, .3), (s, -.4, 9.3)], .13, tone(WOOD, 1.3), 6, "timber")
            part.lathe("plain", (s, -2.6, .3), [(0, -.12), (.3, -.12), (.3, .12), (0, .12)], (.3, .3, .34), 10, (1, 1), "y")
        for k in range(9):
            t = (k + .6) / 9.4
            part.tube([(-.8, -2.6 + 2.2 * t, .3 + 9 * t), (.8, -2.6 + 2.2 * t, .3 + 9 * t)], .10, tone(WOOD, 1.3), 5, "timber")
        put(m, part, (x, y, 0), facing(n))
    # Larry's desk wraps around him.
    carpet(m, (-7.9, -12.4), (-2.1, 8.4), (.22, .48, .40))
    arc_box(m, "timber", (-3.0, 15.2), 3.7, 5.3, 190, 350, 0, 1.92, DARK, 24)
    arc_box(m, "timber", (-3.0, 15.2), 3.5, 5.6, 188, 352, 1.92, 2.2, tone(WOOD, 1.25), 24)
    for i in range(9):
        a = math.radians(200 + 140 * i / 8)
        part = Model()
        part.box("timber", (-.62, -.12, .4), (.62, .05, 1.65), WOOD, 4, .08)
        part.ball((0, -.14, 1.02), (.17, .08, .17), GOLD, 8, 5)
        put(m, part, (-3 + math.cos(a) * 5.3, 15.2 + math.sin(a) * 5.3, 0), facing((math.cos(a), math.sin(a))))
    table_lamp(m, (-6.6, 12.6, 2.2))
    for k in range(5):
        c = BOOKS[k]
        m.box("plain", (-.3 + .06 * (k % 2), 11.0 + .05 * k, 2.2 + k * .24), (1.0 + .06 * (k % 2), 12.0 + .05 * k, 2.43 + k * .24), c, 4, .04)
    m.lathe("plain", (-4.6, 10.9, 2.2), [(.36, 0), (.32, .1), (.26, .32), (.08, .44), (0, .46)], GOLD, 12)
    # Shelves to walk between, on the left.
    for k, y in enumerate((-5.6, 1.6, 8.8, 16.0, 23.2)):
        put(m, bookcase(9.6, 7.4, 60 + k, WOOD, 1.35, True), (-17.2, y, 0))
        for s in (-1, 1):
            part = Model()
            part.slab((0, 0, 0), [(-.8, -.5), (.8, -.5), (.8, .5), (-.8, .5)], .1, CREAM)
            part.tube([(x, -.12, z) for x, z in ((-.8, -.5), (.8, -.5), (.8, .5), (-.8, .5), (-.8, -.5))], .07, GOLD, 4)
            put(m, part, (-17.2 + s * 5.05, y, 5.4), facing((s, 0)))
    # Tables to read at, on the right.
    for y in (-5.0, 5.0, 15.0):
        m.box("timber", (5.6, y - 1.9, 2.1), (13.4, y + 1.9, 2.5), tone(WOOD, 1.2), 6, .12)
        m.box("stucco", (6.2, y - 1.4, 2.5), (12.8, y + 1.4, 2.53), (.22, .48, .38), 5)
        for x in (6.6, 12.4):
            m.lathe("timber", (x, y, 0), [(1.1, 0), (1.0, .25), (.35, .5), (.45, 1.3), (.3, 2.1)], DARK, 12)
        for x in (7.8, 11.2):
            table_lamp(m, (x, y, 2.5))
        for x, s in ((7.2, -1), (11.6, -1), (9.4, 1), (12.2, 1)):
            put(m, chair(WOOD, (.76, .26, .28)), (x, y + s * 2.9, 0), 0.0 if s > 0 else math.pi)
        for x, c in ((9.4, 1), (12.0, 4)):     # an open book
            part = Model()
            part.box("plain", (-.85, -.55, 0), (.85, .55, .06), BOOKS[c], 4)
            for s in (-1, 1):
                for k in range(4):
                    x0, x1 = s * k * .2, s * (k + 1) * .2
                    z0, z1 = .08 + .16 * math.sin(k * .8), .08 + .16 * math.sin((k + 1) * .8)
                    part.flat("plain", [(x0, -.5, z0), (x1, -.5, z1), (x1, .5, z1), (x0, .5, z0)], (0, 0, 1), tone((1.0, .99, .92), 1 - .05 * k))
            put(m, part, (x, y - .7, 2.54), .3 * c)
    # The fire, and chairs around it.
    put(m, hearth(5.0, 9.2, deck - .6), (-4.0, 35.0, 0))
    disc(m, (-4.0, 27.2, .05), 0, 6.2, (.74, .26, .28), "stucco", 48, 1.25)
    disc(m, (-4.0, 27.2, .07), 5.0, 5.5, GOLD, "stucco", 48, 1.25)
    disc(m, (-4.0, 27.2, .07), 0, 2.4, GOLD, "stucco", 48, 1.25)
    for x, turn in ((-9.2, math.pi - .75), (1.2, math.pi + .75)):
        put(m, seat("library", 4.2), (x, 25.4, 0), turn)
    m.lathe("timber", (-4.0, 24.6, 0), [(.9, 0), (.8, .2), (.25, .4), (.25, 1.7)], DARK, 12)
    m.lathe("timber", (-4.0, 24.6, 0), [(1.4, 1.7), (1.45, 1.9), (0, 1.92)], tone(WOOD, 1.2), 18)
    m.box("plain", (-4.6, 24.2, 1.92), (-3.6, 25.0, 2.16), BOOKS[1], 4, .04)
    m.box("plain", (-4.5, 24.3, 2.16), (-3.6, 25.1, 2.38), BOOKS[3], 4, .04)
    put(m, globe(1.25), (9.6, 23.6, 0))
    # A book taller than a Toon, open over the fire.
    part = Model()
    for s in (-1, 1):
        rows = [[(s * 3.0 * i / 8, -.7 - .55 * math.sin(math.pi * i / 8 * .9), z) for i in range(9)] for z in (0, 3.6)]
        part.grid("plain", rows, (1.0, .98, .90), (1, 1), False, True, (s * 1.5, 6, 2))
        part.box("plain", (min(0, s * 3.25), -.62, -.25), (max(0, s * 3.25), -.35, 3.85), (.70, .24, .26), 4, .06)
        for k in range(5):
            part.box("plain", (s * 1.5 - .95, -1.29, .6 + k * .55), (s * 1.5 + (.95 if k % 3 else .5), -1.24, .74 + k * .55), (.56, .56, .60), 4)
    put(m, part, (-4.0, 34.4, 5.6))
    # Little drawers of cards, by the door.
    part = Model()
    part.box("timber", (-3.0, -1.6, 0), (3.0, .1, 4.4), WOOD, 5, .08)
    part.box("timber", (-3.2, -1.8, 4.3), (3.2, .1, 4.65), tone(WOOD, 1.2), 5, .08)
    for i in range(6):
        for j in range(4):
            part.box("timber", (-2.85 + i * .96, -1.72, .5 + j * .92), (-2.0 + i * .96, -1.55, 1.3 + j * .92), tone(WOOD, 1.3), 3, .05)
            part.ball((-2.42 + i * .96, -1.78, .82 + j * .92), .09, GOLD, 6, 4)
    put(m, part, (4.6, -14.9, 0), math.pi)
    for x in (-19.0, 10.0):
        put(m, pane(7.0, 11.0), (x, -14.95, 5.6), math.pi)
        put(m, drapes(7.0, 12.0, (.70, .24, .28)), (x, -14.9, 5.4), math.pi)
    for x, y in ((-10.4, -13.2), (14.6, -12.8), (12.4, 28.8), (-22.6, 28.8)):
        put(m, plant(1.2, (.30, .52, .44)), (x, y, 0))
    for x, y in ((-17.2, 5.2), (-17.2, 19.6), (9.4, 0.0), (9.4, 10.0)):
        chandelier(m, (x, y, 13.4), 2.6, tall + look["rise"] * .5)
    clock(m, (-5.0, -14.8, 11.0), 1.7, math.pi)
    return m


def marble(path):
    big, small, vein = kit.noise(91, 4), kit.noise(92, 16), kit.noise(93, 3)
    def pixel(u, v):
        line = abs(vein(u, v) * .7 + small(u, v) * .3 - .5)
        k = 1.0 - .16 * max(1 - line / .035, 0) - .06 * big(u, v) - .02 * small(u, v)
        return (min(k, 1.0),) * 3
    kit.png(path, 256, pixel)


def main():
    os.makedirs(OUT, exist_ok=True)
    picture_ = os.path.join(kit.OUT, "marble.png")
    if not os.path.exists(picture_):
        marble(picture_)
    rooms = {"toon_hall": toon_hall, "bank": bank, "school": school, "library": library}
    for name in sys.argv[1:] or rooms:
        path = os.path.join(OUT, name + ".glb")
        print("%-10s %6d triangles %5d KB" % (name, rooms[name]().save(path), os.path.getsize(path) // 1024))


if __name__ == "__main__":
    main()
