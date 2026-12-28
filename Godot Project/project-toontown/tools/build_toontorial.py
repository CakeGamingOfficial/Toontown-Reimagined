"""The Toontorial's guide arrow, and the small pieces its places share.

    python tools/build_toontorial.py

Writes assets/interiors/toontorial/dress_arrow.glb. build_tutorial_town.py uses the pies,
bottles, flowers and posts from here.
"""
import math
import os
import random

import build_tunnels as kit
from build_tunnels import Model, flower, tone

OUT = os.path.join(os.path.dirname(kit.OUT), "interiors", "toontorial")
PICTURES = "../../tunnels/"
RED, GOLD, BLUE, GREEN, PINK, CREAM = (.92, .30, .26), (1.0, .82, .24), (.30, .62, .94), (.46, .78, .36), (.98, .56, .72), (1.0, .97, .90)
FLAGS = [RED, GOLD, BLUE, GREEN, PINK]
WOOD, DARK = (.74, .47, .28), (.50, .31, .20)


def pie(m, at, r, top):
    m.lathe("plain", at, [(0, 0), (r * .7, 0), (r, r * .42), (r * 1.08, r * .46), (r * 1.02, r * .56), (0, r * .5)], (.90, .66, .36), 18)
    for i in range(7):
        a = math.tau * i / 7
        m.ball((at[0] + math.cos(a) * r * .6, at[1] + math.sin(a) * r * .6, at[2] + r * .62), r * .32, top, 9, 6)
    m.ball((at[0], at[1], at[2] + r * .78), r * .46, top, 11, 7)
    m.ball((at[0], at[1], at[2] + r * 1.26), r * .17, RED, 8, 6)


def seltzer(m, at, tint):
    x, y, z = at
    m.lathe("plain", at, [(0, 0), (.42, 0), (.46, .12), (.46, 1.0), (.2, 1.38), (.18, 1.5), (0, 1.5)], tint, 16)
    m.lathe("plain", (x, y, z + 1.5), [(.24, 0), (.24, .26), (0, .3)], (.84, .87, .92), 12)
    m.tube([(x, y, z + 1.66), (x + .34, y, z + 1.72), (x + .5, y, z + 1.5)], .07, (.84, .87, .92), 6)


def bloom(m, at, r, tint, middle=(.98, .66, .16)):
    """A light flower seen from both sides of the street, for places with a lot of them."""
    x, y, z = at
    for way, turn in ((1, 0), (-1, .3)):
        for axis in (0, 1):
            put = (lambda a, k: (x + math.cos(a) * k, y - way * .03, z + math.sin(a) * k)) if axis == 0 else (lambda a, k: (x - way * .03, y + math.cos(a) * k, z + math.sin(a) * k))
            n = (0, -way, 0) if axis == 0 else (-way, 0, 0)
            for i in range(6):
                a = math.tau * i / 6 + turn
                m.quad("plain", [put(a, 0), put(a - .42, r * .72), put(a, r), put(a + .42, r * .72)], [n] * 4, [(0, 0)] * 4, [tone(tint, .86), tint, tint, tint], False)
    m.ball(at, r * .3, middle, 6, 4)


def post(m, at, tall, cap=GOLD):
    """A candy-striped pole in a tub of flowers."""
    x, y = at
    m.lathe("planks", (x, y, -.6), [(1.0, 0), (1.25, 1.5), (1.32, 1.55), (1.32, 1.8), (0, 1.7)], WOOD, 16, (2, 1))
    rows = [(.26, z * .5) for z in range(int(tall * 2) + 1)]
    m.lathe("plain", (x, y, 0), rows, lambda r, c: RED if ((r + c // 3) // 2) % 2 else CREAM, 12)
    m.ball((x, y, tall + .3), .52, cap, 12, 8)


def tub_flowers(m, at, rnd):
    for i in range(7):
        a = math.tau * i / 7
        x, y = at[0] + math.cos(a) * .85, at[1] + math.sin(a) * .85
        bloom(m, (x, y, 1.7 + rnd.random() * .5), .55, rnd.choice([PINK, GOLD, CREAM, BLUE]))
    m.ball((at[0], at[1], 1.2), (1.1, 1.1, .5), (.42, .74, .32), 12, 7, "leaves")


def bunch(m, at, z, rnd):
    x, y = at
    for i, tint in enumerate((RED, GOLD, BLUE)):
        a = math.tau * i / 3 + rnd.random()
        top = (x + math.cos(a) * .95, y + math.sin(a) * .95, z + 2.2 + i * .7)
        m.tube([(x, y, z), ((x + top[0]) / 2, (y + top[1]) / 2, z + 1.1), (top[0], top[1], top[2] - .9)], .035, CREAM, 4)
        m.ball(top, (.85, .85, 1.02), tint, 14, 10)


GATES = [(13.0, 4.0, 33.0, 12.0), (124.0, 3.5, 35.5, 12.5), (150.0, 3.5, 35.5, 14.5), (176.0, 3.5, 35.5, 12.5)]


def arrow():
    """The guide's arrow, pointing down at its tip."""
    m = Model()
    def outline(grow):
        g = grow
        return [(0, -g * 1.6), (1.35 + g * 1.5, 1.35 + g * .5), (1.35 + g * 1.5, 1.35 + g), (.62 + g, 1.35 + g), (.62 + g, 3.1 + g), (-.62 - g, 3.1 + g), (-.62 - g, 1.35 + g), (-1.35 - g * 1.5, 1.35 + g), (-1.35 - g * 1.5, 1.35 + g * .5)]
    ink = [(x, z) for x, z in outline(.16)]
    m.slab((0, .2, 0), ink, .4, (.16, .12, .30), 0, hub=(0, 1.4))
    m.slab((0, -.2, 0), outline(0), .12, GOLD, .16, hub=(0, 1.4))
    back = Model()
    back.slab((0, -.2, 0), outline(0), .12, GOLD, .16, hub=(0, 1.4))
    for pic, tris in back.parts.items():   # the same face on the other side
        for i in range(0, len(tris), 3):
            m.parts[pic] += [((-p[0], -p[1], p[2]), (-n[0], -n[1], n[2]), uv, c) for p, n, uv, c in tris[i:i + 3]]
    cap = Model()
    cap.slab((0, .2, 0), ink, 0.0, (.16, .12, .30), 0, hub=(0, 1.4))
    for pic, tris in cap.parts.items():
        m.parts[pic] += [((-p[0], .2, p[2]), (0, 1, 0), uv, (.16, .12, .30)) for p, n, uv, c in tris]
    return m


def main():
    path = os.path.join(OUT, "dress_arrow.glb")
    print("dress_arrow %d triangles %d KB" % (arrow().save(path), os.path.getsize(path) // 1024))


if __name__ == "__main__":
    main()
