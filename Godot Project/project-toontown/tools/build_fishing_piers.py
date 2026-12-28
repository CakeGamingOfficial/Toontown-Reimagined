"""Builds a fishing pier for every playground that only had the plain wooden one.

    python tools/build_fishing_piers.py

Writes one glb a place into assets/fishing_piers. scenes/playgrounds/fishing_shores.gd lays
them over the plain piers. Each keeps that pier's footprint: the deck's top is at 0, a toon
fishes from the origin looking along y, and the bank is the other way.
"""
import math
import os
import random

import build_tunnels as kit
from build_interiors import put
from build_tunnels import Model, tone

OUT = os.path.join(os.path.dirname(kit.OUT), "fishing_piers")
PICTURES = "../tunnels/"
WIDE, END, BACK = 2.04, 2.23, -6.07
POST, FRONT = 2.28, .1      # where the two posts stand
WOOD, HONEY, DARK = (.90, .62, .36), (.96, .76, .48), (.50, .31, .19)
WHITE, CREAM, ROPE = (.99, .98, .96), (1.0, .95, .84), (.96, .88, .68)
RED, BLUE, YELLOW, GREEN = (.92, .27, .25), (.25, .53, .90), (1.0, .82, .24), (.40, .74, .34)
PINK, PURPLE = (.98, .60, .76), (.56, .42, .84)


def both(m, at, draw, flat=1.0):
    """A flat ornament that has to look right from the bank and from the water. The back is
    the front's mirror image, so the two share one outline. flat makes it thinner."""
    part = Model(PICTURES)
    draw(part)
    for pic, tris in part.parts.items():
        near = [((p[0], p[1] * flat, p[2]), n, uv, c) for p, n, uv, c in tris]
        far = [((p[0], -p[1], p[2]), (n[0], -n[1], n[2]), uv, c) for p, n, uv, c in near]
        for i in range(0, len(far), 3):
            far[i + 1], far[i + 2] = far[i + 2], far[i + 1]
        part.parts[pic] = near + far
    put(m, part, at)


def deck(m, colors, count=9, pic="planks", gap=.05, thick=.3, bevel=.05, wobble=0.0, seed=4):
    rnd = random.Random(seed)
    step = (END - BACK) / count
    # What shows through the gaps, and hides the solid deck underneath.
    m.box("plain", (-WIDE + .04, BACK + .04, -.24), (WIDE - .04, END - .08, -.015), tone(colors[0], .62), 5.0)
    for i in range(count):
        y, out = BACK + i * step, rnd.uniform(0, wobble)
        m.box(pic, (-WIDE - out, y, -thick), (WIDE + rnd.uniform(0, wobble), y + step - gap, 0), tone(colors[i % len(colors)], rnd.uniform(.96, 1.04)), 5.0, bevel)


def beams(m, color, pic="timber"):
    """What holds the deck up: one along each side, and one across between the posts."""
    for s in (-1, 1):
        m.tube([(s * 1.6, END - .15, -.5), (s * 1.6, BACK + .3, -.5)], .2, color, 8, pic, (1, 3))
    m.tube([(-POST, FRONT, -.72), (POST, FRONT, -.72)], .23, color, 10, pic, (1, 3))


def posts(m, color, top=1.15, r=.31, pic="timber", stripes=None):
    """Two posts from under the pond to above the deck. stripes is (color, how tall each one is)."""
    for s in (-1, 1):
        at = (s * POST, FRONT, -7.6)
        if stripes is None:
            m.lathe(pic, at, [(r * 1.08, 0), (r, 7.6 + top), (0, 7.64 + top)], color, 14, (2, 2))
            continue
        m.lathe(pic, at, [(r * 1.08, 0), (r, 5.4)], color, 14, (2, 2))
        z, i = -2.2, 0
        while z < top - .01:
            up = min(z + stripes[1], top)
            m.lathe(pic, (s * POST, FRONT, 0), [(r, z), (r, up)], color if i % 2 else stripes[0], 14, (2, .5))
            z, i = up, i + 1
        m.lathe(pic, (s * POST, FRONT, 0), [(r, top), (0, top + .04)], color, 14)


def swag(m, a, b, sag, color, r=.08, sides=6):
    path = []
    for i in range(9):
        t = i / 8
        path.append(tuple(a[k] + (b[k] - a[k]) * t - (sag * 4 * t * (1 - t) if k == 2 else 0) for k in range(3)))
    m.tube(path, r, color, sides)
    return path


def along_end(count, inset=.25):
    """Even places across the front edge of the deck."""
    return [-WIDE + inset + (WIDE - inset) * 2 * i / (count - 1) for i in range(count)]


def central():
    """Toontown Central: a sunny fairground pier with striped posts, gold stars and pennants."""
    m = Model(PICTURES)
    deck(m, [HONEY, CREAM])
    beams(m, tone(WOOD, .85))
    posts(m, WHITE, 1.2, stripes=(RED, .42), pic="plain")
    for s in (-1, 1):
        m.lathe("plain", (s * POST, FRONT, 1.2), [(.42, 0), (.46, .08), (.42, .18), (0, .2)], YELLOW, 14)
        both(m, (s * POST, FRONT, 1.88), lambda p: kit.star(p, (0, 0, 0), .6, YELLOW, thick=.14))
        m.box("plain", (min(s * WIDE, s * (WIDE + .1)), BACK, -.34), (max(s * WIDE, s * (WIDE + .1)), END, .02), BLUE, 4, .03)
    m.box("plain", (-WIDE - .1, END, -.34), (WIDE + .1, END + .1, .02), BLUE, 4, .03)
    # Pennants under the front edge, for the toons across the pond.
    for i, x in enumerate(along_end(7, .3)):
        for y, n in ((END + .12, 1), (END + .06, -1)):
            tint = (RED, YELLOW, BLUE, GREEN)[i % 4]
            m.tri("plain", ((x - .28, y, -.3), (x + .28, y, -.3), (x, y, -.95)), ((0, n, 0),) * 3, [(0, 0)] * 3, [tint] * 3)
    return m


def dock():
    """Donald's Dock: sea-worn planks, white pilings bound with rope, a life ring and ship's lamps."""
    m = Model(PICTURES)
    deck(m, [(.62, .74, .84), (.70, .80, .88), (.56, .69, .80)], wobble=.12)
    beams(m, (.44, .53, .62))
    posts(m, WHITE, 1.25, .34, "plain", (BLUE, .5))
    for s in (-1, 1):
        for i in range(4):
            m.lathe("plain", (s * POST, FRONT, .3 + i * .13), [(.34, 0), (.42, .03), (.42, .1), (.34, .13)], tone(ROPE, 1.0 if i % 2 else .9), 14)
        # A little ship's lamp: brass foot, warm glass, brass hat.
        m.lathe("plain", (s * POST, FRONT, 1.25), [(.38, 0), (.38, .1), (.26, .14)], YELLOW, 12)
        m.lathe("plain", (s * POST, FRONT, 1.38), [(.24, 0), (.3, .12), (.3, .42), (.24, .52)], (1.0, .94, .62), 12)
        m.lathe("plain", (s * POST, FRONT, 1.88), [(.36, 0), (.3, .12), (.12, .28), (0, .34)], YELLOW, 12)
        for k in range(4):
            a = math.tau * k / 4 + .4
            m.tube([(s * POST + math.cos(a) * .31, FRONT + math.sin(a) * .31, 1.36), (s * POST + math.cos(a) * .31, FRONT + math.sin(a) * .31, 1.9)], .025, tone(YELLOW, .85), 5)
    # The life ring hangs off the front, over the water.
    both(m, (0, END + .14, -.62), lambda p: p.ring((0, 0, 0), .5, .16, lambda i: RED if i % 6 < 3 else WHITE, 24, 8))
    m.tube([(-.35, END + .1, -.26), (0, END + .16, -.08), (.35, END + .1, -.26)], .05, ROPE, 6)
    return m


def garden():
    """Daisy Gardens: a garden walk with vines around the posts and a big daisy on each."""
    m, rnd = Model(PICTURES), random.Random(9)
    deck(m, [(.82, .90, .62), (.90, .94, .72)])
    beams(m, (.50, .66, .34))
    posts(m, (.66, .82, .46), 1.15)
    leaf, vine = (.30, .66, .28), (.24, .54, .24)
    for s in (-1, 1):
        path = [(s * POST + math.cos(i * .8) * .37, FRONT + math.sin(i * .8) * .37, -2.6 + i * .135) for i in range(28)]
        m.tube(path, .07, vine, 6)
        for i in range(8, 28, 3):
            m.ball(path[i], (.2, .2, .1), tone(leaf, rnd.uniform(.9, 1.2)), 8, 5)
        m.tube([(s * POST, FRONT, 1.1), (s * POST, FRONT, 1.55)], .08, vine, 6)
        both(m, (s * POST, FRONT, 1.95), lambda p: kit.flower(p, (0, -.06, 0), .62, WHITE if s < 0 else PINK, YELLOW, 8))
        m.lathe("leaves", (s * POST, FRONT, 1.08), [(.32, 0), (.5, .1), (.34, .3), (0, .36)], leaf, 12)
        # Leaves and small blooms spill over the sides of the deck.
        for i in range(9):
            y = BACK + 1.9 + i * .66
            if abs(y - FRONT) < .45:
                continue
            m.ball((s * (WIDE + .08), y, -.2), (.24, .4, .2), tone(leaf, rnd.uniform(.88, 1.18)), 9, 6, "leaves")
            if i % 2 == 0:
                tint = (PINK, YELLOW, WHITE, (.74, .56, .96))[(i // 2 + (s > 0)) % 4]
                for k in range(5):
                    a = math.tau * k / 5
                    m.ball((s * (WIDE + .24), y + math.cos(a) * .13, -.12 + math.sin(a) * .13), (.05, .09, .09), tint, 7, 5)
                m.ball((s * (WIDE + .28), y, -.12), .07, (1.0, .72, .2), 7, 5)
    for i, x in enumerate(along_end(7)):
        m.ball((x, END + .04, -.2), (.36, .2, .2), tone(leaf, 1.0 + .12 * (i % 2)), 9, 6, "leaves")
    return m


def melody():
    """Minnie's Melodyland: a piano to walk on, with a note on each post."""
    m = Model(PICTURES)
    count = 12
    m.box("plain", (-WIDE + .04, BACK + .04, -.22), (WIDE - .04, END - .04, -.015), tone(CREAM, .6), 5)
    step = (END - BACK) / count
    for i in range(count):
        y = BACK + i * step
        m.box("plain", (-WIDE, y, -.24), (WIDE, y + step - .05, 0), tone(CREAM, 1.02 if i % 2 else .99), 5, .05)
        # Black keys come in twos and threes. They are painted on, so nobody trips.
        if i % 7 not in (2, 6) and i < count - 1:
            top = y + step - .025
            m.flat("plain", [(-WIDE + .04, top - .2, .012), (.45, top - .2, .012), (.45, top + .2, .012), (-WIDE + .04, top + .2, .012)], (0, 0, 1), (.17, .13, .22), 5)
            m.flat("plain", [(-WIDE + .1, top - .1, .018), (.36, top - .1, .018), (.36, top + .1, .018), (-WIDE + .1, top + .1, .018)], (0, 0, 1), (.31, .25, .38), 5)
    for s in (-1, 1):
        m.box("plain", (min(s * WIDE, s * (WIDE + .16)), BACK, -.52), (max(s * WIDE, s * (WIDE + .16)), END + .16, .02), PURPLE, 5, .05)
        m.box("plain", (min(s * (WIDE + .15), s * (WIDE + .19)), BACK, -.3), (max(s * (WIDE + .15), s * (WIDE + .19)), END + .16, -.2), YELLOW, 5)
    m.box("plain", (-WIDE - .16, END, -.52), (WIDE + .16, END + .16, .02), PURPLE, 5, .05)
    beams(m, tone(PURPLE, .8), "plain")
    posts(m, (.98, .44, .62), 1.1, .3, "plain", (WHITE, .55))
    for s, tint in ((-1, YELLOW), (1, (.36, .78, .96))):
        m.lathe("plain", (s * POST, FRONT, 1.1), [(.4, 0), (.44, .08), (.4, .16), (0, .18)], YELLOW, 14)
        both(m, (s * POST, FRONT, 1.86), lambda p: kit.note(p, (0, .05, 0), .62, tint), .3)
    # Five lines of music run across the front.
    for k in range(3):
        m.box("plain", (-WIDE, END + .15, -.42 + k * .13), (WIDE, END + .175, -.39 + k * .13), WHITE, 5)
    return m


def brrrgh():
    """The Brrrgh: blue ice under a snowy edge, candy-cane posts with snowballs, and icicles."""
    m, rnd = Model(PICTURES), random.Random(3)
    deck(m, [(.72, .90, 1.0), (.80, .94, 1.0)], 6, "ice", .06, .4, .08)
    beams(m, (.60, .80, .94), "ice")
    posts(m, WHITE, 1.1, .32, "plain", ((.36, .66, .94), .34))
    snow = (.97, .99, 1.0)
    for s in (-1, 1):
        m.ball((s * POST, FRONT, 1.42), (.5, .5, .44), snow, 14, 9)
        both(m, (s * POST, FRONT, 2.24), lambda p: kit.snowflake(p, (0, 0, 0), .66, (.62, .86, 1.0)), .22)
        y = BACK + 1.5
        while y < END:
            if abs(y - FRONT) > .5:
                m.ball((s * (WIDE + .04), y, -.12), (.24, rnd.uniform(.34, .46), rnd.uniform(.16, .21)), snow, 10, 7)
                m.lathe("plain", (s * (WIDE + .1), y, -.25), [(.09, 0), (.05, -rnd.uniform(.25, .4)), (0, -rnd.uniform(.5, .85))], (.74, .92, 1.0), 7)
            y += .5
    for x in along_end(9, .15):
        m.ball((x, END + .02, -.12), (.32, .22, .19), snow, 10, 7)
        m.lathe("plain", (x, END + .1, -.25), [(.1, 0), (.06, -rnd.uniform(.25, .4)), (0, -rnd.uniform(.55, 1.0))], (.74, .92, 1.0), 7)
    return m


def dream():
    """Donald's Dreamland: a bed over the water, quilt and all, with a moon and a star on its posts."""
    m = Model(PICTURES)
    night, lilac = (.44, .40, .78), (.76, .68, .98)
    m.box("timber", (-WIDE, BACK, -.42), (WIDE, END, -.012), tone(night, .9), 5)
    # The quilt is flat on top and rolls over the sides.
    m.flat("quilt", [(-WIDE, BACK, 0), (WIDE, BACK, 0), (WIDE, END - .95, 0), (-WIDE, END - .95, 0)], (0, 0, 1), lilac, 4.0)
    m.flat("plain", [(-WIDE, END - .95, 0), (WIDE, END - .95, 0), (WIDE, END, 0), (-WIDE, END, 0)], (0, 0, 1), CREAM, 4.0)
    m.flat("plain", [(-WIDE, END - 1.12, .008), (WIDE, END - 1.12, .008), (WIDE, END - .95, .008), (-WIDE, END - .95, .008)], (0, 0, 1), YELLOW, 4.0)
    for s in (-1, 1):
        rows = []
        for k in range(6):
            a = math.pi / 2 * k / 5
            x, z = s * (WIDE + math.sin(a) * .16), -.16 + math.cos(a) * .16
            rows.append([(x, BACK, z), (x, END - .95, z)])
        rows.append([(s * (WIDE + .16), BACK, -.55), (s * (WIDE + .16), END - .95, -.55)])
        m.grid("quilt", rows, lilac, (2.0, .25), center=(0, -2, -.3))
        for i in range(13):
            m.ball((s * (WIDE + .16), BACK + .3 + i * .55, -.58), (.09, .27, .1), YELLOW, 7, 5)
        # The turned-down sheet, which hangs over the side a little.
        m.box("plain", (min(s * WIDE, s * (WIDE + .1)), END - .95, -.4), (max(s * WIDE, s * (WIDE + .1)), END, 0), CREAM, 4, .04)
    m.box("plain", (-WIDE, END, -.4), (WIDE, END + .1, 0), CREAM, 4, .04)
    beams(m, tone(night, .8))
    posts(m, night, .7, .3)
    for s in (-1, 1):
        m.lathe("plain", (s * POST, FRONT, .7), [(.3, 0), (.44, .1), (.3, .22), (.22, .32), (.36, .46), (.22, .6), (0, .64)], tone(night, 1.25), 14)
    both(m, (-POST, FRONT, 1.86), lambda p: kit.moon(p, (0, 0, 0), .62, YELLOW), .4)
    both(m, (POST, FRONT, 1.86), lambda p: kit.star(p, (0, 0, 0), .62, YELLOW, thick=.14))
    return m


def estate():
    """The Toon Estate: a cottage pier with a birdhouse on one post and a pot of flowers on the other."""
    m = Model(PICTURES)
    deck(m, [HONEY, tone(HONEY, .94), tone(HONEY, 1.05)], 10)
    beams(m, tone(WOOD, .8))
    posts(m, WHITE, .95, .29, "plain")
    # White scalloped trim, like the garden fences.
    for s in (-1, 1):
        m.box("plain", (min(s * WIDE, s * (WIDE + .09)), BACK, -.36), (max(s * WIDE, s * (WIDE + .09)), END + .09, .015), WHITE, 5, .03)
        for i in range(15):
            m.ball((s * (WIDE + .05), BACK + .3 + i * .55, -.36), (.05, .26, .2), WHITE, 9, 6)
    m.box("plain", (-WIDE - .09, END, -.36), (WIDE + .09, END + .09, .015), WHITE, 5, .03)
    for x in along_end(8, .22):
        m.ball((x, END + .05, -.36), (.27, .05, .2), WHITE, 9, 6)
    # The birdhouse.
    x = -POST
    m.box("plain", (x - .5, FRONT - .45, .95), (x + .5, FRONT + .45, 1.05), WHITE, 5, .03)
    m.box("planks", (x - .38, FRONT - .34, 1.05), (x + .38, FRONT + .34, 1.75), (.98, .82, .42), 3, .03)
    for y, n in ((FRONT - .34, -1), (FRONT + .34, 1)):
        m.tri("plain", ((x - .38, y, 1.75), (x + .38, y, 1.75), (x, y, 2.16)), ((0, n, 0),) * 3, [(0, 0)] * 3, [(.98, .82, .42)] * 3)
        m.ball((x, y, 1.45), (.16, .03, .16), DARK, 12, 7)
        m.tube([(x, y, 1.2), (x, y + n * .22, 1.2)], .035, DARK, 6)
    for s in (-1, 1):
        a, b = (x, 2.24), (x + s * .56, 1.62)
        for lift, sign in ((0, 1), (-.09, -1)):
            m.flat("plain", [(a[0], FRONT - .5, a[1] + lift), (a[0], FRONT + .5, a[1] + lift), (b[0], FRONT + .5, b[1] + lift), (b[0], FRONT - .5, b[1] + lift)], (s * .7 * sign, 0, .7 * sign), RED, 3)
        for y, n in ((FRONT - .5, -1), (FRONT + .5, 1)):
            m.flat("plain", [(a[0], y, a[1] - .09), (a[0], y, a[1]), (b[0], y, b[1]), (b[0], y, b[1] - .09)], (0, n, 0), tone(RED, .85), 3)
        m.flat("plain", [(b[0], FRONT - .5, b[1] - .09), (b[0], FRONT + .5, b[1] - .09), (b[0], FRONT + .5, b[1]), (b[0], FRONT - .5, b[1])], (s, 0, 0), tone(RED, .85), 3)
    # The pot.
    x = POST
    m.lathe("plain", (x, FRONT, .95), [(.3, 0), (.42, .5), (.5, .52), (.5, .68), (.4, .68), (.36, .6), (0, .6)], (.90, .50, .34), 16)
    m.ball((x, FRONT, 1.62), (.4, .4, .2), (.34, .68, .30), 10, 6, "leaves")
    for i, tint in enumerate((RED, YELLOW, PINK, (.74, .56, .96), WHITE)):
        a = math.tau * i / 5 + .5
        at = (x + math.cos(a) * .3, FRONT + math.sin(a) * .3, 1.92 + .12 * (i % 2))
        m.tube([(x + math.cos(a) * .1, FRONT + math.sin(a) * .1, 1.6), at], .035, (.28, .58, .26), 5)
        for k in range(5):
            b = math.tau * k / 5
            m.ball((at[0] + math.cos(b) * .13, at[1] + math.sin(b) * .13, at[2]), (.11, .11, .06), tint, 7, 5)
        m.ball((at[0], at[1], at[2] + .04), .08, (1.0, .72, .2) if tint != YELLOW else (.98, .52, .18), 7, 5)
    return m


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, model in (("toontown_central", central()), ("donalds_dock", dock()), ("daisy_gardens", garden()), ("minnies_melodyland", melody()),
                        ("the_brrrgh", brrrgh()), ("donalds_dreamland", dream()), ("toon_estate", estate())):
        path = os.path.join(OUT, name + ".glb")
        print("%s %d triangles %d KB" % (name, model.save(path), os.path.getsize(path) // 1024))


if __name__ == "__main__":
    main()
