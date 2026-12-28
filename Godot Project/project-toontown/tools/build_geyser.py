"""Builds the rocks around the Acorn Acres geyser and its sign.

    python tools/build_geyser.py

Writes geyser_rocks.glb and geyser_sign.glb into assets/neighborhoods/acorn_acres/props.
scenes/places/acorn_geyser.gd places them, makes the water, and writes the words.
"""
import math
import os
import random

import build_acorn_pond as pond
from build_tunnels import Model, tone

OUT = os.path.join(pond.OUT, "props")
STONE, MOSS, WATER, FOAM = (.66, .64, .62), (.48, .70, .34), (.30, .72, .94), (.90, .98, 1.0)


def rocks():
    """A broken ring of round stones. z 0 is the water, and the pool is 2.6 deep."""
    m, rnd = Model(), random.Random(11)
    for i in range(11):
        a = math.tau * i / 11 + rnd.uniform(-.12, .12)
        far, size = rnd.uniform(4.9, 5.6), rnd.uniform(.85, 1.35)
        x, y = math.cos(a) * far, math.sin(a) * far
        tall = rnd.uniform(1.35, 1.75)
        m.ball((x, y, -1.5), (size, size * rnd.uniform(.8, 1.1), tall), tone(STONE, rnd.uniform(.85, 1.1)), 12, 8)
        m.ball((x * .985, y * .985, -1.5 + tall * .30), (size * .86, size * .82, tall * .74), tone(MOSS, rnd.uniform(.9, 1.1)), 12, 7)
        m.ball((x * 1.16, y * 1.16, -2.2), (size * .7, size * .7, .8), tone(STONE, rnd.uniform(.75, .95)), 10, 6)
    # The hole it all comes out of.
    m.lathe("plain", (0, 0, -2.75), [(4.6, 0), (3.9, .5), (3.1, .62), (2.6, .3), (2.4, -.1), (0, -.1)], lambda r, c: tone(STONE, (.9, 1.0, 1.08, .7, .35, .25)[min(r, 5)]), 20)
    return m


def sign():
    """A board between two logs that faces -y, with a toon-sized geyser on it."""
    # props is one folder deeper than the pond's own models.
    m = Model("../" + pond.PICTURES)
    for x in (-3.0, 3.0):
        m.lathe("timber", (x, .25, -1.2), [(.32, 0), (.29, 7.6), (0, 7.7)], pond.LOG, 12, (2, 2))
        pond.acorn(m, (x, .25, 6.5), .72)
    m.box("planks", (-3.0, .05, 2.2), (3.0, .3, 6.2), pond.BOARD, 6.0, .08)
    m.slab((-1.95, .05, 2.75), [(-.75, 0), (.75, 0), (.6, .22), (-.6, .22)], .1, (.24, .56, .84), .02, hub=(0, .1))
    m.slab((-1.95, .02, 2.9), [(-.22, 0), (.22, 0), (.34, 1.7), (-.34, 1.7)], .14, WATER, .05, hub=(0, .8))
    for x, z, r in ((-2.5, 4.55, .36), (-1.4, 4.55, .36), (-1.95, 4.8, .5), (-2.25, 4.7, .4), (-1.65, 4.7, .4)):
        m.ball((x, -.02, z), (r, .16, r * .8), FOAM, 12, 8)
    for x, z in ((-2.72, 4.0), (-1.2, 4.05), (-2.55, 3.6), (-1.36, 3.55)):
        m.ball((x, -.02, z), (.09, .07, .14), WATER, 8, 6)
    return m


def main():
    for name, model in (("geyser_rocks", rocks()), ("geyser_sign", sign())):
        path = os.path.join(OUT, name + ".glb")
        print("%s %d triangles %d KB" % (name, model.save(path), os.path.getsize(path) // 1024))


if __name__ == "__main__":
    main()
