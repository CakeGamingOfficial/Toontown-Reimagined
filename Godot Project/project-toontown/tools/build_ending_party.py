"""Builds the party in Toon Hall that ends the main story.

    python tools/build_ending_party.py            (everything)
    python tools/build_ending_party.py cake       (only the ones named)

Writes assets/ending/*.glb. x is right, y is into the room and z is up. Every piece
faces -y. scenes/ending/toon_party_scene.gd puts them in place.
"""
import math
import os
import sys

import build_tunnels as kit
from build_interiors import TAU
from build_tunnels import Model, mix, tone

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "ending")
PICTURES = "../tunnels/"
GOLD = (1.0, .80, .28)
WOOD = (.72, .43, .25)
DARK = (.48, .28, .18)
WHITE = (1.0, .98, .95)
RED = (.92, .24, .24)
BLUE = (.26, .56, .94)
PINK = (1.0, .56, .74)
GREEN = (.36, .78, .36)
PURPLE = (.62, .38, .86)
ORANGE = (1.0, .58, .20)
YELLOW = (1.0, .86, .26)
PARTY = [RED, YELLOW, BLUE, GREEN, PINK, ORANGE, PURPLE]


def cake():
    """Three tiers, frosted by somebody who was having fun."""
    m = Model()
    m.lathe("plain", (0, 0, 0), [(0, 0), (1.5, 0), (1.3, .16), (2.9, .3), (3.0, .42), (0, .42)], GOLD, 36)
    z = .42
    for r, h, body, icing, dot in ((2.45, 1.35, (1.0, .90, .72), PINK, WHITE), (1.75, 1.2, (.62, .36, .22), WHITE, RED), (1.1, 1.05, (1.0, .90, .72), (.52, .82, 1.0), YELLOW)):
        m.lathe("plain", (0, 0, z), [(0, 0), (r, 0), (r + .04, .1), (r, h - .12), (r - .14, h), (0, h)], body, 36)
        # The frosting runs down the side in drips.
        rows = []
        for k in range(8):
            t = k / 7
            line = []
            for i in range(72):
                a = TAU * i / 72
                deep = h * (.34 + .2 * math.sin(a * 9 + r * 3) + .1 * math.sin(a * 5))
                out = r + .10 + .07 * math.sin(math.pi * min(t * 1.1, 1.0))
                line.append((math.cos(a) * out, math.sin(a) * out, z + h + .06 - deep * t))
            rows.append(line)
        m.grid("plain", rows, icing, (1, 1), True, True, (0, 0, z + h * .5))
        m.lathe("plain", (0, 0, z + h), [(0, .10), (r - .2, .10), (r + .02, .09), (r + .12, .02)], tone(icing, 1.04), 36)
        many = int(r * 8)
        for i in range(many):
            a = TAU * i / many
            m.ball((math.cos(a) * (r - .06), math.sin(a) * (r - .06), z + h + .2), (.24, .24, .20), dot if i % 2 else tone(icing, 1.06), 8, 6)
            m.ball((math.cos(a) * (r + .14), math.sin(a) * (r + .14), z + .1), (.2, .2, .17), WHITE if i % 2 else icing, 8, 5)
        z += h
    for i in range(7):
        a = TAU * i / 7
        x, y = math.cos(a) * .68, math.sin(a) * .68
        tint = PARTY[i]
        m.lathe("plain", (x, y, z + .08), [(.09, 0), (.09, .75), (0, .75)], lambda r, c, tint=tint: tint if (c + r) % 2 else WHITE, 8)
        m.ball((x, y, z + 1.0), (.09, .09, .19), (1.0, .82, .30), 7, 6)
    m.ball((0, 0, z + .36), .34, (.88, .12, .16), 12, 8)
    m.tube([(0, 0, z + .66), (.06, 0, z + .95), (.22, 0, z + 1.15)], .035, GREEN, 5)
    return m


def table():
    m = Model()
    w, d, h = 5.6, 1.9, 2.3
    m.box("plain", (-w, -d, h - .2), (w, d, h), WHITE, 5, .05)
    # A striped cloth that hangs in folds.
    path = []
    for (x0, y0), (x1, y1), n in (((-w, -d), (w, -d), 44), ((w, -d), (w, d), 14), ((w, d), (-w, d), 44), ((-w, d), (-w, -d), 14)):
        path += [(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n) for i in range(n)]
    rows = []
    for k in range(5):
        t = k / 4
        line = []
        for i, (x, y) in enumerate(path):
            f = 1.0 + .012 + t * (.02 + .012 * math.sin(i * 1.55))
            drop = 1.75 + .16 * abs(math.sin(i * math.pi / 8))
            line.append((x * f, y * (1.0 + .03 + t * (.06 + .05 * math.sin(i * 1.55))), h + .01 - drop * t))
        rows.append(line)
    m.grid("plain", rows, lambda r, c: (RED if (c // 4) % 2 else WHITE) if r < 4 else GOLD, (1, 1), True, True, (0, 0, h * .5))
    for x in (-w + .5, w - .5):
        for y in (-d + .4, d - .4):
            m.box("plain", (x - .16, y - .16, 0), (x + .16, y + .16, h - .2), WOOD, 5, .03)
    # Plates, and cupcakes for everybody.
    for i in range(4):
        x = .7 + i * 1.35
        y = -.7 + .5 * (i % 2)
        m.lathe("plain", (x, y, h), [(0, .03), (.35, .03), (.55, .10), (.57, .07), (.3, 0)], (.80, .92, 1.0), 16)
        m.lathe("plain", (x, y, h + .06), [(.20, 0), (.30, .34)], lambda r, c, i=i: PARTY[i] if c % 2 else WHITE, 14)
        m.ball((x, y, h + .48), (.34, .34, .24), (PINK, WHITE, (.56, .34, .22), YELLOW)[i], 12, 7)
        m.ball((x, y, h + .74), .10, RED, 8, 6)
    return m


def frame():
    """What the board turns in. The axle is 5.4 up."""
    m = Model()
    for s in (-1, 1):
        x = s * 6.15
        m.box("timber", (x - .22, -.24, .5), (x + .22, .24, 6.3), WOOD, 5, .06)
        m.box("timber", (x - .24, -2.0, .36), (x + .24, 2.0, .8), DARK, 5, .08)
        for y in (-1.6, 1.6):
            m.ball((x, y, .34), (.18, .34, .34), GOLD, 14, 8)
            m.tube([(x, y * .5, .7), (x, y * .05, 2.4)], .09, DARK, 6)
        m.ball((x, 0, 6.55), .42, GOLD, 14, 9)
        m.ball((x + s * .34, 0, 5.4), (.26, .34, .34), GOLD, 14, 8)
        m.ball((x - s * .36, 0, 5.4), (.20, .22, .22), GOLD, 12, 7)
    m.box("timber", (-6.0, -.13, .46), (6.0, .13, .74), DARK, 5, .04)
    return m


def board():
    """A frame that is open in the middle, so both sides of the paper show. Its middle is the axle."""
    m = Model()
    w, h = 5.55, 3.95
    for x0, x1, z0, z1 in ((-w, w, h - .34, h), (-w, w, -h, -h + .34), (-w, -w + .34, -h, h), (w - .34, w, -h, h)):
        m.box("timber", (x0, -.22, z0), (x1, .22, z1), WOOD, 5, .07)
    for x in (-w + .17, w - .17):
        for z in (-h + .17, h - .17):
            for y in (-.24, .24):
                m.ball((x, y, z), (.17, .07, .17), GOLD, 10, 6)
    return m


def balloon_at(m, at, r, color, tail=True):
    """An egg, a knot and a shine."""
    x, y, z = at
    rows = []
    for k in range(13):
        t = k / 12
        a = math.pi * (t - .5)
        wide = math.cos(a) * r * (1.0 if t > .5 else 1.0 - .16 * (1 - t * 2) ** 2)
        rows.append([(x + math.cos(TAU * i / 18) * wide, y + math.sin(TAU * i / 18) * wide, z + math.sin(a) * r * (1.12 if t > .5 else 1.3)) for i in range(18)])
    m.grid("plain", rows, lambda q, c: tone(color, .84 + .26 * q / 12), (1, 1), True, True, at)
    m.lathe("plain", (x, y, z - r * 1.46), [(.13 * r, 0), (.04 * r, .2 * r), (0, .24 * r)], tone(color, .8), 8)
    m.ball((x - r * .36, y - r * .74, z + r * .5), (r * .16, r * .06, r * .22), WHITE, 8, 6)


def balloons():
    """A bunch on strings. The strings meet at 0."""
    m = Model()
    spots = [(-1.5, .2, 6.3, 1.0, RED), (1.45, .1, 6.6, 1.0, BLUE), (0, .5, 8.3, 1.05, YELLOW), (-.1, -.6, 6.0, 1.0, GREEN), (-2.1, .4, 8.2, .95, PURPLE), (2.05, .4, 8.5, .95, ORANGE), (0, .2, 10.0, .95, PINK)]
    for x, y, z, r, color in spots:
        balloon_at(m, (x, y, z), r, color)
        foot = z - r * 1.46
        m.tube([(x, y, foot), (x * .8 + .1, y, foot * .66), (x * .3 - .08, y, foot * .3), (0, 0, 0)], .028, WHITE, 4)
    return m


def weight():
    """The little present that keeps a bunch of balloons on the floor."""
    m = Model()
    present(m, (0, 0, 0), (.75, .75, 1.1), PURPLE, YELLOW)
    return m


def balloon():
    m = Model()
    balloon_at(m, (0, 0, 0), 1.0, PINK)
    m.tube([(0, 0, -1.46), (.12, 0, -2.4), (-.1, 0, -3.3), (.06, 0, -4.2)], .028, WHITE, 4)
    return m


def present(m, at, half, color, ribbon):
    x, y, z = at
    a, b, h = half
    m.box("plain", (x - a, y - b, z), (x + a, y + b, z + h), color, 5, .06)
    m.box("plain", (x - a - .08, y - b - .08, z + h - .28), (x + a + .08, y + b + .08, z + h + .04), tone(color, 1.1), 5, .05)
    m.box("plain", (x - .16, y - b - .11, z), (x + .16, y + b + .11, z + h + .07), ribbon, 5, .01)
    m.box("plain", (x - a - .11, y - .16, z), (x + a + .11, y + .16, z + h + .07), ribbon, 5, .01)
    for s in (-1, 1):
        loop = [(x + s * .02, y, z + h + .1), (x + s * .5, y, z + h + .55), (x + s * .85, y, z + h + .5), (x + s * .75, y, z + h + .2), (x + s * .02, y, z + h + .1)]
        m.tube(loop, .10, ribbon, 6)
    m.ball((x, y, z + h + .18), .17, ribbon, 8, 6)


def gifts():
    m = Model()
    present(m, (-1.5, .3, 0), (1.4, 1.3, 2.0), BLUE, YELLOW)
    present(m, (1.5, .6, 0), (1.3, 1.2, 2.6), RED, WHITE)
    present(m, (.1, -1.6, 0), (1.0, .8, 1.2), GREEN, PINK)
    present(m, (-1.3, .3, 2.05), (.9, .85, 1.2), PINK, PURPLE)
    present(m, (2.6, -1.3, 0), (.7, .7, .9), YELLOW, BLUE)
    return m


def banner():
    """The cloth that says what happened. The words are added in the game."""
    m = Model()
    wave = lambda x: .16 * math.sin(x * .9)
    sag = lambda x: -.55 * (1 - (x / 7.2) ** 2)
    rows = []
    for z in (1.35, 1.05, -1.05, -1.35):
        rows.append([(x * .2, wave(x * .2), z + sag(x * .2)) for x in range(-36, 37)])
    m.grid("plain", rows, lambda r, c: YELLOW if r in (0, 3) else RED, (1, 1), False, True, (0, 9, 0))
    m.grid("plain", [[(x, y + .03, z) for x, y, z in row] for row in rows], lambda r, c: tone(RED, .7), (1, 1), False, True, (0, -9, 0))
    for s in (-1, 1):
        x = s * 7.2
        m.tube([(x, wave(x), 1.5), (x, wave(x), -1.5)], .10, GOLD, 8)
        for z in (1.6, -1.6):
            m.ball((x, wave(x), z), .22, GOLD, 10, 7)
    return m


def bunting():
    """Flags on a string, 16 across."""
    m = Model()
    low = lambda x: -1.8 * (1 - (x / 8) ** 2)
    m.tube([(-8 + i * .5, 0, low(-8 + i * .5)) for i in range(33)], .05, WHITE, 5)
    for i in range(13):
        x = -7.4 + i * 1.23
        a, b = (x - .5, 0, low(x - .5)), (x + .5, 0, low(x + .5))
        tip = (x, 0, low(x) - 1.35)
        for n in ((0, -1, 0), (0, 1, 0)):
            m.tri("plain", (a, b, tip), (n, n, n), ((0, 0),) * 3, (PARTY[i % 7], PARTY[i % 7], tone(PARTY[i % 7], .84)))
    return m


def streamer(color, long):
    """A curl of paper that hangs down from 0."""
    m = Model()
    rows = [[], []]
    for i in range(97):
        t = i / 96
        a = TAU * t * long / 1.7
        r = .34 + .10 * math.sin(t * 9)
        for row, off in zip(rows, (0, -.42)):
            row.append((math.cos(a) * r, math.sin(a) * r, -t * long + off))
    m.grid("plain", rows, lambda r, c: tone(color, .82 + .2 * abs(math.sin(TAU * c / 96 * long / 1.7))), (1, 1), False, True, (0, 0, -long / 2))
    m.grid("plain", [[(x * .97, y * .97, z) for x, y, z in row] for row in rows], tone(color, .72), (1, 1), False, True)
    return m


BROWN = (.66, .36, .18)


def case():
    """Justin Case's suitcase, without its lid. The hinge of the lid is at (0, .75, 1.2)."""
    m = Model()
    w, d, h = 1.5, .75, 1.2
    m.box("plain", (-w, -d, 0), (w, d, .16), BROWN, 5, .06)
    for low, high in (((-w, -d, 0), (w, -d + .14, h)), ((-w, d - .14, 0), (w, d, h)), ((-w, -d, 0), (-w + .14, d, h)), ((w - .14, -d, 0), (w, d, h))):
        m.box("plain", low, high, BROWN, 5, .05)
    m.box("plain", (-w + .1, -d + .1, .12), (w - .1, d - .1, .3), (.98, .80, .86), 5, .02)
    # What is left of the confetti, which was packed very tightly.
    for i in range(90):
        a, b = math.sin(i * 12.9) * .5 + .5, math.sin(i * 78.2 + 1) * .5 + .5
        x, y = -w + .3 + a * (2 * w - .6), -d + .3 + b * (2 * d - .6)
        m.ball((x, y, .62 + .32 * math.sin(math.pi * a) * math.sin(math.pi * b)), (.17, .12, .05), PARTY[i % 7], 6, 4)
    for x in (-w * .62, w * .62):
        m.box("plain", (x - .13, -d - .05, -.01), (x + .13, d + .05, .05), DARK, 5, .01)
        m.box("plain", (x - .13, -d - .05, 0), (x + .13, -d + .02, h + .01), DARK, 5, .02)
        m.box("plain", (x - .19, -d - .1, h - .34), (x + .19, -d, h - .06), GOLD, 5, .03)
    for x in (-w, w):
        for y in (-d, d):
            m.ball((x * .985, y * .97, .12), .16, GOLD, 8, 6)
    # A handle, because Justin carries it everywhere.
    m.tube([(-.42, -d - .02, h * .52), (-.4, -d - .26, h * .52), (.4, -d - .26, h * .52), (.42, -d - .02, h * .52)], .07, DARK, 8)
    return m


def case_lid():
    """It turns around its back edge, which is at (0, 0, 0)."""
    m = Model()
    w, d = 1.5, 1.5
    m.box("plain", (-w, -d, 0), (w, 0, .34), BROWN, 5, .06)
    m.box("plain", (-w + .12, -d + .12, -.03), (w - .12, -.12, .05), (.98, .80, .86), 5, .01)
    for x in (-w * .62, w * .62):
        m.box("plain", (x - .13, -d - .05, -.01), (x + .13, .05, .39), DARK, 5, .02)
    m.box("plain", (-.62, -d + .3, .33), (.62, -.3, .40), WHITE, 5, .02)
    for x in (-w, w):
        for y in (-d, 0):
            m.ball((x * .985, y * .99, .2), .16, GOLD, 8, 6)
    return m


PIECES = {"case": case, "case_lid": case_lid, "cake": cake, "table": table, "frame": frame, "board": board, "balloons": balloons, "weight": weight, "balloon": balloon, "gifts": gifts, "banner": banner, "bunting": bunting,
          "streamer_pink": lambda: streamer(PINK, 9.0), "streamer_blue": lambda: streamer(BLUE, 7.5), "streamer_yellow": lambda: streamer(YELLOW, 10.5)}


def main():
    os.makedirs(OUT, exist_ok=True)
    for name in sys.argv[1:] or PIECES:
        path = os.path.join(OUT, name + ".glb")
        made = PIECES[name]()
        made.folder = PICTURES
        print("%-16s %6d triangles %5d KB" % (name, made.save(path), os.path.getsize(path) // 1024))


if __name__ == "__main__":
    main()
