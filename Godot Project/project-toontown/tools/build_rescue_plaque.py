"""Builds the plaque a shopkeeper hangs up for each Toon who saved the building.

    python tools/build_rescue_plaque.py

Writes assets/interiors/plaque/rescue_plaque.glb: a carved frame with a sunburst behind the
Toon's head, a plate for the name and a gold star on top. It faces the room and its middle is at
the room's trophy_origin. scenes/interiors/rescue_plaque.gd adds the head and the name.
"""
import math
import os

from build_tunnels import Model, star, tone

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "interiors", "plaque")
WOOD, DEEP = (.66, .36, .20), (.40, .20, .12)
GOLD, CREAM = (1.0, .79, .27), (1.0, .95, .82)
SKY, PALE = (.27, .60, .90), (.55, .82, .99)
TAU = math.tau


def rounded(w, h, r, steps=5):
    """A board with round corners, w and h from its middle."""
    out = []
    for cx, cz, turn in ((w - r, h - r, 0), (r - w, h - r, 1), (r - w, r - h, 2), (w - r, r - h, 3)):
        for i in range(steps + 1):
            a = (turn + i / steps) * math.pi / 2
            out.append((cx + math.cos(a) * r, cz + math.sin(a) * r))
    return out


def rail(m, w, h, r, middle, profile, color):
    """A molding that runs around a board. profile is a list of (how far out, how far forward)."""
    rows = []
    for far, near in profile:
        rows.append([(x, -near, middle + z) for x, z in rounded(w + far, h + far, max(r + far, .02))])
    m.grid("plain", rows, color, (1, 1), True, True, (0, 6.0, middle))


def plaque():
    m = Model()
    # The board, then the molding with a gold bead inside it.
    rail(m, 1.02, 1.50, .22, 0, [(.17, 0), (.18, .10), (.13, .19), (.05, .23), (-.03, .19), (-.08, .11), (-.09, .02)],
         lambda r, c: (DEEP, tone(WOOD, .82), WOOD, tone(WOOD, 1.18), WOOD, tone(WOOD, .78), DEEP)[r])
    m.slab((0, 0, 0), rounded(1.0, 1.48, .2), .05, tone(WOOD, .92))
    # The picture's own window, with the sun coming up behind the Toon.
    w, h, up = .82, .88, .40
    edge = rounded(w, h, .16, 6)
    hub = (0.0, -.075, up - .12)
    rays = 24
    ring = []
    for i in range(rays * 3 + 1):
        a = TAU * i / (rays * 3)
        d = (math.cos(a), math.sin(a))
        far = 9.0
        for (x0, z0), (x1, z1) in zip(edge, edge[1:] + edge[:1]):
            z0, z1, ex, ez = z0 + .12, z1 + .12, x1 - x0, z1 - z0
            low = d[0] * ez - d[1] * ex
            if abs(low) > 1e-9:
                t, s = (x0 * ez - z0 * ex) / low, (x0 * d[1] - z0 * d[0]) / low
                if t > 0 and -1e-6 <= s <= 1.000001:
                    far = min(far, t)
        ring.append((d[0] * far, hub[1], hub[2] + d[1] * far))
    for i in range(rays * 3):
        tint = PALE if (i // 3) % 2 else SKY
        m.tri("plain", (hub, ring[i], ring[i + 1]), ((0, -1, 0),) * 3, [(0, 0)] * 3, [tone(PALE, 1.15), tone(tint, .92), tone(tint, .92)], False)
    rail(m, w, h, .16, up, [(.10, .05), (.09, .12), (.05, .16), (0, .14), (-.03, .075)],
         lambda r, c: (tone(GOLD, .62), tone(GOLD, .88), tone(GOLD, 1.12), GOLD, tone(GOLD, .70))[r])
    # The name plate, held on by two gold studs.
    m.slab((0, -.05, -.98), rounded(.94, .32, .13), .07, tone(GOLD, .92))
    m.slab((0, -.12, -.98), rounded(.87, .25, .09), .02, CREAM)
    for s in (-1, 1):
        m.ball((s * .90, -.13, -.62), .055, GOLD, 10, 7)
    # A gold wreath behind a blue badge with a star on it.
    for s in (-1, 1):
        for i in range(6):
            a = math.radians(-12 + i * 17)
            x, z = s * math.cos(a) * .47, 1.60 + math.sin(a) * .47
            lean = a + math.pi / 2 - .75
            tip = (math.cos(lean) * s, math.sin(lean))
            side = (-tip[1], tip[0])
            leaf = [(tip[0] * .20, tip[1] * .20), (side[0] * .075, side[1] * .075), (-tip[0] * .12, -tip[1] * .12), (-side[0] * .075, -side[1] * .075)]
            m.slab((x, -.14, z), leaf, .03, tone(GOLD, 1.02 if i % 2 else .84), .04)
    m.lathe("plain", (0, 0, 1.60), [(.40, -.06), (.40, -.22), (.33, -.25), (.31, -.21), (0, -.22)],
            lambda r, c: (tone(GOLD, .7), GOLD, tone(GOLD, .9), SKY, tone(SKY, .9))[r], 28, (1, 1), "y")
    star(m, (0, -.22, 1.60), .27, GOLD, thick=.06)
    return m


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, "rescue_plaque.glb")
    print(plaque().save(path), "triangles", os.path.getsize(path) // 1024, "KB")
