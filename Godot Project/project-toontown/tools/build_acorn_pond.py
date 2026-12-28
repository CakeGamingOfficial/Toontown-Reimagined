"""Builds the fishing pier and the fisherman's things for Acorn Acres, and the Estate's fish bucket.

    python tools/build_acorn_pond.py

Writes fishing_pier.glb and fishing_tackle.glb into assets/neighborhoods/acorn_acres.
scenes/places/acorn_pond.gd puts them in place. fish_bucket.glb goes into toon_estate for
scenes/estate/fish_bucket.gd. A toon fishes from the pier's origin,
looking along y, and the bank is the other way.
"""
import math
import os
import random

import build_tunnels as kit
from build_tunnels import Model, tone

OUT = os.path.join(os.path.dirname(kit.OUT), "neighborhoods", "acorn_acres")
PICTURES = "../../tunnels/"
LOG, BOARD, DARK, ROPE = (.88, .56, .30), (.94, .70, .44), (.52, .31, .18), (.98, .92, .74)
NUT, CAP, RED, LEAF, CREAM = (.93, .62, .27), (.50, .30, .17), (.90, .30, .24), (.44, .72, .32), (1.0, .97, .88)
GOLD = (1.0, .80, .26)
HALF = 2.5
END, BANK, TOE = 3.1, -8.0, -11.0   # over the water, where the ramp starts, and its foot


def acorn(m, at, size):
    x, y, z = at
    m.lathe("plain", at, [(0, 0), (.50 * size, .04 * size), (.60 * size, .35 * size), (.58 * size, .62 * size)], NUT, 14)
    m.lathe("plain", (x, y, z + .56 * size), [(.58 * size, 0), (.74 * size, .06 * size), (.70 * size, .28 * size), (.42 * size, .52 * size), (0, .60 * size)],
            lambda r, c: tone(CAP, 1.12 if (r + c) % 2 else .92), 14)
    m.tube([(x, y, z + 1.1 * size), (x + .06 * size, y, z + 1.42 * size)], .08 * size, DARK, 6)


def log(m, a, b, r, color=LOG):
    m.tube([a, b], r, color, 10, "timber", (1.0, 3.0))
    for end in (a, b):
        m.ball(end, r * 1.02, tone(color, 1.12), 10, 6)


def rope(m, a, b, sag):
    path = []
    for i in range(9):
        t = i / 8
        path.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t - sag * 4 * t * (1 - t)))
    m.tube(path, .1, ROPE, 6)


def pier():
    m, rnd = Model(PICTURES), random.Random(6)
    y = END - .85
    while y > BANK - .2:
        out = rnd.uniform(-.08, .1)
        m.box("planks", (-HALF - .1 - out, y, -.24), (HALF + .1 + rnd.uniform(-.08, .1), y + .8, 0), tone(BOARD, rnd.uniform(.88, 1.06)), 5.0, .05)
        y -= .87
    # The ramp goes down to the grass.
    fall = -.75 / (BANK - TOE)
    count = 4
    for i in range(count):
        a, b = BANK - i * .78, BANK - (i + 1) * .78 + .07
        za, zb = (BANK - a) * fall, (BANK - b) * fall
        color, w = tone(BOARD, rnd.uniform(.88, 1.04)), HALF + rnd.uniform(0, .15)
        m.flat("planks", [(-w, b, zb), (w, b, zb), (w, a, za), (-w, a, za)], (0, fall, 1), color, 5.0)
        m.flat("planks", [(-w, b, zb - .22), (w, b, zb - .22), (w, b, zb), (-w, b, zb)], (0, -1, 0), tone(color, .8), 5.0)
        for side in (-1, 1):
            m.flat("planks", [(side * w, b, zb - .22), (side * w, a, za - .22), (side * w, a, za), (side * w, b, zb)], (side, 0, 0), tone(color, .85), 5.0)
    for side in (-1, 1):
        log(m, (side * 1.9, END - .1, -.5), (side * 1.9, BANK, -.5), .27, tone(LOG, .82))
    log(m, (-HALF - .3, -4.2, -.95), (HALF + .3, -4.2, -.95), .24, tone(LOG, .82))
    posts = (END - .35, -2.4, -7.6)
    for side in (-1, 1):
        x = side * (HALF + .3)
        for i, at in enumerate(posts):
            m.lathe("timber", (x, at, -6.6 if i < 2 else -2.0), [(.36, 0), (.33, 8.4 if i < 2 else 3.8), (0, 8.5 if i < 2 else 3.9)], LOG, 12, (2, 2))
            acorn(m, (x, at, 1.86), .74)
            m.lathe("plain", (x, at, 1.28), [(.40, 0), (.44, .1), (.40, .2)], ROPE, 12)
        for a, b in zip(posts, posts[1:]):
            rope(m, (x, a, 1.38), (x, b, 1.38), .42)
    log(m, (-HALF - .2, posts[0], 1.1), (HALF + .2, posts[0], 1.1), .2)
    log(m, (-HALF - .2, posts[0], .28), (HALF + .2, posts[0], .28), .24, tone(LOG, .92))
    # A lantern on the bank side.
    x = -HALF - .3
    m.tube([(x, -7.6, 1.6), (x, -8.5, 1.75), (x, -8.6, 1.45)], .06, DARK, 6)
    m.lathe("plain", (x, -8.6, .62), [(.26, 0), (.3, .08), (.3, .66), (.16, .8), (0, .86)], lambda r, c: (1.0, .90, .52) if r in (1, 2) else DARK, 10)
    return m


def tackle():
    """A barrel of rods, a crate and a bucket of worms, with a sign behind them facing -y."""
    m = Model(PICTURES)
    side = Model()
    side.lathe("planks", (0, 0, 0), [(.85, 0), (1.08, .9), (1.08, 1.5), (.88, 2.3), (.74, 2.3), (.7, 1.9), (0, 1.9)], LOG, 18, (3, 1))
    for z, r in ((.45, 1.02), (1.85, 1.03)):
        side.lathe("plain", (0, 0, z), [(r, 0), (r + .05, .04), (r + .05, .2), (r, .24)], DARK, 18)
    for lean, tint in ((-.1, RED), (.5, LEAF), (1.1, (.30, .56, .90))):
        top = (lean * 1.5, .5, 7.4)
        side.tube([(lean * .4, 0, 1.6), (lean * .75, .15, 3.6), top], .075, NUT, 6)
        side.tube([(lean * .48, .02, 2.1), (lean * .66, .1, 3.1)], .13, tint, 8)
        side.tube([top, (top[0] + .08, top[1] - .1, 5.4)], .02, CREAM, 4)
        side.ball((top[0] + .08, top[1] - .1, 5.3), .16, tint, 8, 6)
    side.box("planks", (1.6, -.7, 0), (3.5, .8, 1.25), BOARD, 4.0, .06)
    for z in (.22, .85):
        side.box("planks", (1.54, -.78, z), (3.56, .86, z + .2), DARK, 4.0, .03)
    side.lathe("plain", (2.5, 0, 1.25), [(.42, 0), (.56, .8), (.6, .84), (.52, .84), (.48, .6), (0, .6)], (.56, .72, .84), 16)
    for i in range(4):
        a = math.tau * i / 4 + .4
        x, y = 2.5 + math.cos(a) * .25, math.sin(a) * .25
        side.tube([(x, y, 1.8), (x + .12, y, 2.15), (x + math.cos(a) * .3, y + math.sin(a) * .3, 2.3)], .07, (.96, .56, .56), 6)
    for pic, tris in side.parts.items():
        m.parts.setdefault(pic, []).extend([((p[0] + 4.1, p[1], p[2]), n, uv, c) for p, n, uv, c in tris])
    # The sign: a jolly fish on a board between two logs.
    for x in (-3.0, 3.0):
        m.lathe("timber", (x, 1.7, -1.0), [(.32, 0), (.29, 6.4), (0, 6.5)], LOG, 12, (2, 2))
        acorn(m, (x, 1.7, 5.5), .72)
    m.box("planks", (-3.0, 1.5, 2.9), (3.0, 1.75, 5.2), BOARD, 6.0, .08)
    body = [(1.55 * math.cos(math.tau * i / 24) - .25, .72 * math.sin(math.tau * i / 24)) for i in range(24)]
    fin = [(1.05, 0), (2.05, .82), (1.82, 0), (2.05, -.82)]
    m.slab((0, 1.5, 4.05), fin, .12, tone(RED, .92), .02, hub=(1.5, 0))
    m.slab((0, 1.48, 4.05), body, .16, RED, .12, hub=(-.25, 0))
    m.slab((0, 1.34, 4.05), [(-.1, .1), (.62, .34), (.5, -.3)], .16, GOLD, .03, hub=(.35, .02))
    m.ball((-1.05, 1.24, 4.25), (.24, .12, .26), CREAM, 12, 8)
    m.ball((-1.11, 1.13, 4.25), (.11, .08, .13), (.10, .08, .12), 10, 6)
    m.tube([(-1.55, 1.22, 3.86), (-1.25, 1.16, 3.72), (-.9, 1.16, 3.78)], .05, DARK, 6)
    return m


def fish_tail(m, at, lean, tint):
    """The back half of a fish that went in head first."""
    x, y, z = at
    top = (x + lean * .5, y, z + 1.05)
    m.tube([at, (x + lean * .2, y, z + .55), top], .24, tint, 10)
    for way in (-1, 1):
        tip = (top[0] + way * .5 + lean * .25, y, top[2] + .55)
        for face in (-1, 1):
            m.tri("plain", ((top[0], y + face * .05, top[2] - .2), (tip[0], y + face * .05, tip[2]), (top[0] + lean * .1, y + face * .05, top[2] + .2)), ((0, face, 0),) * 3, [(0, 0)] * 3, [tint, tone(tint, 1.15), tint], False)


def bucket():
    """A bucket of fish with a board behind it, facing -y. fish_bucket.gd writes on the board."""
    m = Model(PICTURES)
    m.lathe("planks", (0, 0, 0), [(.78, 0), (1.05, 1.55), (1.12, 1.6), (1.12, 1.7), (.96, 1.7), (.92, 1.45), (0, 1.45)], LOG, 20, (3, 1))
    for z, r in ((.3, .85), (1.15, 1.0)):
        m.lathe("plain", (0, 0, z), [(r, 0), (r + .06, .04), (r + .09, .2), (r, .24)], (.62, .68, .76), 20)
    m.lathe("plain", (0, 0, 1.46), [(.93, 0), (0, .05)], (.42, .78, .90), 20)
    # The handle hangs down the front.
    m.tube([(-math.cos(math.pi * i / 16) * 1.2, -.18 - math.sin(math.pi * i / 16) * 1.0, 1.62 - math.sin(math.pi * i / 16) * .95) for i in range(17)], .07, ROPE, 6)
    fish_tail(m, (-.45, .1, 1.3), -.7, (.98, .56, .24))
    fish_tail(m, (.45, .2, 1.3), .7, (.36, .62, .94))
    fish_tail(m, (.02, -.3, 1.2), .1, (.94, .40, .52))
    for x in (-1.75, 1.75):
        m.lathe("timber", (x, 1.35, -.8), [(.2, 0), (.18, 5.0), (0, 5.08)], LOG, 10, (2, 2))
        m.ball((x, 1.35, 4.35), .3, GOLD, 12, 8)
    m.box("planks", (-1.75, 1.2, 2.75), (1.75, 1.42, 4.0), BOARD, 5.0, .06)
    # Jellybeans along the foot of the board show what you get for them.
    for i, tint in enumerate((RED, GOLD, LEAF, (.36, .62, .94), (.96, .56, .78))):
        m.ball((-1.1 + i * .55, 1.12, 2.62), (.2, .13, .13), tint, 10, 7)
    return m


def main():
    estate = os.path.join(os.path.dirname(OUT), "toon_estate")
    for name, model, folder in (("fishing_pier", pier(), OUT), ("fishing_tackle", tackle(), OUT), ("fish_bucket", bucket(), estate)):
        path = os.path.join(folder, name + ".glb")
        print("%s %d triangles %d KB" % (name, model.save(path), os.path.getsize(path) // 1024))


if __name__ == "__main__":
    main()
