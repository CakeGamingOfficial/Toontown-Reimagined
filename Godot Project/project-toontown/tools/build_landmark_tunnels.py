"""Builds the three one-of-a-kind tunnels: the Speedway tire, the log cabin
between Acorn Acres and Donald's Dock, and the Chip 'n Dale golf clubhouse.

    python tools/build_landmark_tunnels.py

Writes assets/tunnels/landmark_*.glb and the pictures they add. Each follows the
original's outline, measured from the old model, so it fits the same spot. The
lettering, Goofy, Chip and Dale are still the original cards. Floors stay too.

x is right, y is into the wall and z is up, in the original's own units.
scenes/places/tunnel_gates.gd puts them in place.
"""
import math
import os
import random

import build_tunnels as kit
from build_tunnels import Model, add, cross, mix, mul, smooth, sub, tone, unit

BLACK = (0.0, 0.0, 0.0)


# ---------------------------------------------------------------- helpers
def curve(points, steps=5):
    """A smooth line through every point."""
    out = []
    for i in range(len(points) - 1):
        a, b, c, d = points[max(i - 1, 0)], points[i], points[i + 1], points[min(i + 2, len(points) - 1)]
        for s in range(steps):
            t = s / steps
            out.append(tuple(.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - w) * t * t + (3 * q - p - 3 * r + w) * t ** 3)
                             for p, q, r, w in zip(a, b, c, d)))
    return out + [tuple(points[-1])]


def at_height(points, z):
    """Half a width, read from (width, height) points."""
    for (w0, z0), (w1, z1) in zip(points, points[1:]):
        if z <= z1:
            return w0 + (w1 - w0) * (z - z0) / max(z1 - z0, 1e-6)
    return points[-1][0]


def arc(center, wide, tall, count=36):
    """An arch standing on the ground, from one foot to the other."""
    return [(center - math.cos(math.pi * i / count) * wide, max(math.sin(math.pi * i / count), 0.0) * tall) for i in range(count + 1)]


def bore(m, line, y0, y1, pivot, deep, far, pic, color, light=1.0):
    """A shaft that goes in, then right, and fades to black."""
    sections = [[(x, y0 + (y1 - y0) * i / 3, z) for x, z in line] for i in range(4)]
    travel = [abs(y1 - y0) * i / 3 for i in range(4)]
    for i in range(1, 11):
        t = math.pi / 2 * i / 10
        sections.append([(pivot - math.cos(t) * (pivot - x), y1 + math.sin(t) * (pivot - x) * deep, z) for x, z in line])
        travel.append(travel[3] + (pivot - line[len(line) // 2][0]) * t)
    if far > pivot:
        sections.append([(far, p[1], p[2]) for p in sections[-1]])
        travel.append(travel[-1] + far - pivot)
    run = [0.0]
    for p, q in zip(line, line[1:]):
        run.append(run[-1] + math.hypot(q[0] - p[0], q[1] - p[1]))
    top = max(z for _, z in line)
    for i in range(len(sections) - 1):
        a, b = sections[i], sections[i + 1]
        glow = [light * max(1.0 - d / travel[-1], 0.0) ** 1.2 for d in (travel[i], travel[i + 1])]
        hub = mul(add(add(a[0], a[-1]), add(b[0], b[-1])), .25)
        for k in range(len(line) - 1):
            p = [a[k], a[k + 1], b[k + 1], b[k]]
            inside = mul(add(add(p[0], p[1]), add(p[2], p[3])), .25)
            n = unit(sub(add(hub, (0, 0, min(inside[2], top * .5))), inside))
            m.quad(pic, p, [n] * 4, [(travel[i] / 8, -run[k] / 8), (travel[i] / 8, -run[k + 1] / 8), (travel[i + 1] / 8, -run[k + 1] / 8), (travel[i + 1] / 8, -run[k] / 8)],
                   [tone(color, glow[0]), tone(color, glow[0]), tone(color, glow[1]), tone(color, glow[1])], False)
    last = sections[-1]
    middle = add(mix(last[0], last[-1], .5), (0, 0, top * .4))
    for k in range(len(last)):
        m.tri("plain", (middle, last[k], last[(k + 1) % len(last)]), ((-1, 0, 0),) * 3, [(0, 0)] * 3, [BLACK] * 3, False)


def sheet(m, low, high, y0, y1, top, face, top_pic="shingle", face_pic="timber", scale=7.0):
    """A curved roof. low and high are matching lines of (x, z)."""
    run = 0.0
    for i in range(len(low) - 1):
        a, b, c, d = low[i], low[i + 1], high[i + 1], high[i]
        long = math.hypot(c[0] - d[0], c[1] - d[1])
        up = unit((d[1] - c[1], 0.0, c[0] - d[0]))
        up = up if up[2] >= 0 else mul(up, -1.0)
        p = [(d[0], y0, d[1]), (c[0], y0, c[1]), (c[0], y1, c[1]), (d[0], y1, d[1])]
        m.quad(top_pic, p, [up] * 4, [(y0 / scale, run / scale), (y0 / scale, (run + long) / scale), (y1 / scale, (run + long) / scale), (y1 / scale, run / scale)], [top] * 4)
        q = [(a[0], y0, a[1]), (b[0], y0, b[1]), (b[0], y1, b[1]), (a[0], y1, a[1])]
        m.quad(face_pic, q, [mul(up, -1.0)] * 4, [(y0 / scale, run / scale), (y0 / scale, (run + long) / scale), (y1 / scale, (run + long) / scale), (y1 / scale, run / scale)], [tone(face, .66)] * 4)
        for y, side in ((y0, -1.0), (y1, 1.0)):
            m.quad(face_pic, [(a[0], y, a[1]), (b[0], y, b[1]), (c[0], y, c[1]), (d[0], y, d[1])], [(0, side, 0)] * 4,
                   [(run / scale, .22), ((run + long) / scale, .22), ((run + long) / scale, 0), (run / scale, 0)], [tone(face, .9), tone(face, .9), face, face])
        run += long
    for a, d, side in ((low[0], high[0], -1.0), (low[-1], high[-1], 1.0)):
        m.flat(face_pic, [(a[0], y0, a[1]), (a[0], y1, a[1]), (d[0], y1, d[1]), (d[0], y0, d[1])], (side, 0, -.2), face, scale)


def log(m, a, b, ra, rb, color, sides=14, caps=(True, True), pic="timber"):
    """A trimmed log with growth rings on its ends."""
    ahead = unit(sub(b, a))
    side = unit(cross(ahead, (0, 0, 1) if abs(ahead[2]) < .9 else (0, 1, 0)))
    up = cross(side, ahead)
    long = math.sqrt(sum(v * v for v in sub(b, a)))
    def circle(at, r): return [add(at, add(mul(side, math.cos(math.tau * k / sides) * r * (1 + .03 * math.sin(k * 2.1))), mul(up, math.sin(math.tau * k / sides) * r))) for k in range(sides)]
    lip = min(.22, long * .1)
    spots = [(0.0, ra - lip), (lip / long, ra)] + [(t, ra + (rb - ra) * t) for t in (.25, .5, .75)] + [(1 - lip / long, rb), (1.0, rb - lip)]
    rows = [(circle(mix(a, b, t), r), mix(a, b, t), t) for t, r in spots]
    for (p, pc, pt), (q, qc, qt) in zip(rows, rows[1:]):
        for k in range(sides):
            l = (k + 1) % sides
            m.quad(pic, [p[k], p[l], q[l], q[k]], [unit(sub(p[k], pc)), unit(sub(p[l], pc)), unit(sub(q[l], qc)), unit(sub(q[k], qc))],
                   [(pt * long / 9, k / sides), (pt * long / 9, (k + 1) / sides), (qt * long / 9, (k + 1) / sides), (qt * long / 9, k / sides)], [color] * 4)
    for (ring, middle, _), n, wanted in ((rows[0], mul(ahead, -1.0), caps[0]), (rows[-1], ahead, caps[1])):
        if wanted:
            for k in range(sides):
                l = (k + 1) % sides
                spot = lambda i: (.5 + .48 * math.cos(math.tau * i / sides), .5 + .48 * math.sin(math.tau * i / sides))
                m.tri("rings", (middle, ring[k], ring[l]), (n,) * 3, ((.5, .5), spot(k), spot(l)), [(.96, .80, .58)] * 3)


def course(m, x0, x1, y, z0, z1, out, color, pic, rnd, round_=True, axis="x", side=-1.0):
    """One board or log of a wall. axis is the way it runs."""
    if x1 - x0 < .05:
        return
    steps = ([(0.0, 0.0), (.12, .55), (.3, .9), (.5, 1.0), (.7, .9), (.88, .55), (1.0, 0.0)] if round_ else [(0.0, 0.0), (0.0, 1.0), (.10, 1.08), (1.0, .28)])
    shift = rnd.random()
    for (ta, ba), (tb, bb) in zip(steps, steps[1:]):
        za, zb = z0 + (z1 - z0) * ta, z0 + (z1 - z0) * tb
        ya, yb = y + side * out * ba, y + side * out * bb
        n = unit((0.0, side * abs(zb - za) + side * 1e-4, (ba - bb) * out))
        if axis == "x":
            p = [(x0, ya, za), (x1, ya, za), (x1, yb, zb), (x0, yb, zb)]
            m.quad(pic, p, [n] * 4, [(x0 / 9 + shift, ta), (x1 / 9 + shift, ta), (x1 / 9 + shift, tb), (x0 / 9 + shift, tb)],
                   [tone(color, .62 + .38 * min(ba + .2, 1)), tone(color, .62 + .38 * min(ba + .2, 1)), tone(color, .62 + .38 * min(bb + .2, 1)), tone(color, .62 + .38 * min(bb + .2, 1))])
        else:
            p = [(ya, x0, za), (ya, x1, za), (yb, x1, zb), (yb, x0, zb)]
            m.quad(pic, p, [(n[1], 0.0, n[2])] * 4, [(x0 / 9 + shift, ta), (x1 / 9 + shift, ta), (x1 / 9 + shift, tb), (x0 / 9 + shift, tb)],
                   [tone(color, .62 + .38 * min(ba + .2, 1)), tone(color, .62 + .38 * min(ba + .2, 1)), tone(color, .62 + .38 * min(bb + .2, 1)), tone(color, .62 + .38 * min(bb + .2, 1))])


def backing(m, wall, center, y0, y1, color, inset=.35):
    """A plain skin behind a wall that leans, so no light comes between the boards."""
    for side in (-1, 1):
        for (w0, z0), (w1, z1) in zip(wall, wall[1:]):
            x0, x1 = center + side * (w0 - inset), center + side * (w1 - inset)
            m.flat("timber", [(x0, y0, z0), (x0, y1, z0), (x1, y1, z1), (x1, y0, z1)], (side, 0, .05), color, 9)


def upright(m, part):
    """Adds a part with its grain running up instead of around."""
    for pic, tris in part.parts.items():
        m.parts.setdefault(pic, []).extend((p, n, (uv[1], uv[0]), c) for p, n, uv, c in tris)


# ---------------------------------------------------------------- Goofy Speedway
def tire(m, at, radius, tube, turn=(0.0, 0.0), seg=28):
    """A kart tire with tread blocks. turn tips it over and spins it."""
    tip, spin = turn
    def place(p):
        x, y, z = p
        y, z = y * math.cos(tip) - z * math.sin(tip), y * math.sin(tip) + z * math.cos(tip)
        x, y = x * math.cos(spin) - y * math.sin(spin), x * math.sin(spin) + y * math.cos(spin)
        return add(at, (x, y, z))
    profile = [(.56, -.30), (.60, -.44), (.70, -.50), (.84, -.48), (.95, -.38), (1.0, -.20), (1.0, .20), (.95, .38), (.84, .48), (.70, .50), (.60, .44), (.56, .30), (.56, -.30)]
    rubber, worn = (.17, .17, .19), (.30, .30, .33)
    for (r0, h0), (r1, h1) in zip(profile, profile[1:]):
        flat_n = unit(((h1 - h0) * tube * 2, 0.0, -(r1 - r0) * radius))
        for i in range(seg):
            a, b = math.tau * i / seg, math.tau * (i + 1) / seg
            p = [place((math.cos(t) * r * radius, math.sin(t) * r * radius, h * tube * 2)) for t, r, h in ((a, r0, h0), (b, r0, h0), (b, r1, h1), (a, r1, h1))]
            n = [sub(place((math.cos(t) * flat_n[0], math.sin(t) * flat_n[0], flat_n[2])), at) for t in (a, b, b, a)]
            tread = r0 > .94 and r1 > .94
            color = worn if tread else rubber
            if .69 < r0 < .86 and .69 < r1 < .86:
                color = (.24, .24, .27)
            m.quad("tread" if tread else "plain", p, n, [(i / 4, h0 + .5), ((i + 1) / 4, h0 + .5), ((i + 1) / 4, h1 + .5), (i / 4, h1 + .5)], [color] * 4)


def speedway():
    """The front faces -y here, so the original is turned half way around."""
    m = Model()
    mid = -.35
    rubber = (.150, .150, .170)
    # (y, half width, height, shade) from the seam behind to the inner lip
    rear = [(18.6, 22.6, 27.0, 1.0), (18.4, 23.3, 27.9, 1.0), (16.1, 24.0, 28.5, 1.1), (10.0, 24.2, 28.7, 1.1), (4.5, 23.8, 28.3, 1.1), (1.2, 22.7, 27.2, .9), (.35, 21.4, 25.8, .4)]
    fore = [(.35, 21.4, 25.8, .4), (.1, 23.0, 27.5, .9), (-2.4, 24.0, 28.5, 1.1), (-8.0, 24.2, 28.7, 1.1), (-13.9, 23.7, 28.3, 1.1), (-16.2, 23.1, 27.7, 1.15),
            (-17.6, 22.2, 26.7, 1.5), (-18.5, 20.9, 25.2, 1.5), (-19.0, 19.2, 23.5, 1.05), (-19.1, 17.4, 21.7, .92), (-19.0, 15.9, 20.2, .8), (-19.7, 15.4, 19.8, 2.2), (-20.2, 14.7, 19.2, 3.9),
            (-20.3, 14.0, 18.5, 4.4), (-20.0, 13.2, 17.8, 3.1), (-19.3, 12.5, 17.1, 1.6), (-18.7, 11.6, 16.2, .8), (-18.2, 10.6, 15.2, .7)]
    for body in (rear, fore):
        smooth_body = curve(body, 2)
        rows = [[(x, y, z) for x, z in arc(mid, w, h, 56)] for y, w, h, _ in smooth_body]
        # The sheen sits up on the shoulders, where the sky would catch it.
        def shade(r, c, body=smooth_body):
            up = math.sin(math.pi * c / 56)
            return tone(rubber, body[r][3] * (.72 + .5 * up ** 2))
        cut = next(i for i, b in enumerate(smooth_body) if body is rear and i == len(smooth_body) - 1 or b[0] <= -14.2) if body is fore else len(rows) - 1
        tread = Model()
        tread.grid("tread", rows[:cut + 1], lambda r, c: tone(shade(r, c), 2.0), (24, 2), False, True, (mid, rows[0][0][1] * .5 + rows[cut][0][1] * .5, 4))
        skin = Model()
        if cut < len(rows) - 1:
            skin.grid("plain", rows[cut:], lambda r, c: shade(r + cut, c), (1, 1), False, True, (mid, -10, 9))
        for part in (tread, skin):
            for pic, tris in part.parts.items():
                m.parts.setdefault(pic, []).extend(tris)
    # Raised rings on the sidewall
    for w, h, y in ((21.0, 25.3, -18.55), (18.2, 22.5, -19.12)):
        path = [(x, y, z) for x, z in arc(mid, w, h, 48)]
        m.tube(path, .22, (.27, .27, .30), 6)
    # The plaster cross, a little left of the sign
    for turn in (.5, 2.0):
        c, s = math.cos(turn), math.sin(turn)
        at = (-13.3, -19.0, 20.6)
        p = [add(at, (c * u - s * v, -.42, s * u + c * v)) for u, v in ((-2.3, -.72), (2.3, -.72), (2.3, .72), (-2.3, .72))]
        q = [add(v, (0, .9, .1)) for v in p]
        m.flat("stucco", p, (0, -1, 0), (.96, .94, .86), 5)
        for i in range(4):
            j = (i + 1) % 4
            m.flat("stucco", [p[i], p[j], q[j], q[i]], sub(mul(add(p[i], p[j]), .5), add(at, (0, -.42, 0))), (.80, .77, .68), 5)
    # Ribs inside the lip, then the shaft
    line = arc(mid, 10.6, 15.2, 40)
    deep = arc(mid, 8.2, 12.7, 40)
    for i in range(40):
        inward = sub((mid, -12.0, 5.0), (line[i][0], -18.2, line[i][1]))
        def spot(at, y, k): return (mid + (at[0] - mid) * k, y, at[1] * k)
        base, bar = (.21, .21, .235), (.085, .085, .10)
        m.flat("plain", [spot(line[i], -18.3, 1), spot(line[i + 1], -18.3, 1), spot(deep[i + 1], -7.0, 1), spot(deep[i], -7.0, 1)], inward, [base, base, tone(base, .6), tone(base, .6)], 6, False)
        if i % 4 > 1:
            continue
        m.flat("plain", [spot(line[i], -17.9, .95), spot(line[i + 1], -17.9, .95), spot(deep[i + 1], -7.0, .95), spot(deep[i], -7.0, .95)], inward, [bar, bar, tone(bar, .6), tone(bar, .6)], 6, False)
        m.flat("plain", [spot(line[i], -18.3, 1), spot(line[i + 1], -18.3, 1), spot(line[i + 1], -17.9, .95), spot(line[i], -17.9, .95)], (0, -1, 0), (.15, .15, .17), 6, False)
        end = i if i % 4 == 0 else i + 1
        x, z = line[end]
        m.flat("plain", [spot(line[end], -18.3, 1), spot(line[end], -17.9, .95), spot(deep[end], -7.0, .95), spot(deep[end], -7.0, 1)],
               (-z, 0, x - mid) if i % 4 == 0 else (z, 0, mid - x), (.13, .13, .15), 6, False)
    bore(m, arc(mid, 8.25, 12.8, 24), -7.2, -6.6, 8.6, 1.0, 17.8, "stucco", (.46, .46, .50), .9)
    # The sign: a chrome plate in a yellow frame, behind the lettering
    oval = [(math.cos(math.tau * i / 48), math.sin(math.tau * i / 48)) for i in range(48)]
    at = (-.55, -20.1, 22.9)
    m.slab(at, [(x * 11.9, z * 4.35) for x, z in oval], .62, (.72, .73, .77))
    for i in range(48):
        a, b = oval[i], oval[(i + 1) % 48]
        glint = .62 + .30 * abs(math.sin((i + 3) / 48 * math.tau * 1.5))
        p = [(at[0], -20.74, 22.9), (at[0] + a[0] * 11.5, -20.74, 22.9 + a[1] * 4.0), (at[0] + b[0] * 11.5, -20.74, 22.9 + b[1] * 4.0)]
        m.tri("plain", p, ((0, -1, 0),) * 3, [(0, 0)] * 3, [(.70, .71, .74), (glint,) * 3, (.62 + .30 * abs(math.sin((i + 4) / 48 * math.tau * 1.5)),) * 3], False)
    m.tube([(at[0] + x * 12.0, -20.55, 22.9 + z * 4.42) for x, z in oval + oval[:1]], .52, (.98, .86, .16), 8)
    m.tube([(at[0] + x * 11.4, -20.80, 22.9 + z * 3.92) for x, z in oval + oval[:1]], .14, (.80, .58, .08), 6)
    # Five piles of tires, where the old ones stood
    for x, y, z, n in ((-11.65, -21.0, .7, 1), (-16.0, -22.3, 7.75, 1), (-21.3, -21.2, .72, 2), (-16.95, -21.6, .72, 5)):
        for i in range(n):
            tire(m, (x + (.18 if i % 2 else -.12), y + (.1 if i % 2 else -.1), z + i * 1.40), 2.05, .70, (0.0, i * .7 + x))
    tire(m, (-12.0, -20.6, 2.9), 1.95, .66, (1.12, 2.55))
    # The valve on top
    m.tube([(17.2, -20.0, 20.4), (17.4, -19.7, 21.2), (16.3, -18.6, 20.6), (15.7, -17.4, 20.0)], .55, (.70, .30, .16), 10)
    m.lathe("plain", (17.3, -20.1, 21.0), [(0, 0), (1.5, .05), (1.6, .35), (1.5, .65), (0, .7)], (.86, .50, .26), 8)
    toolbox(m)
    for side in (-1, 1):
        checkered(m, side)
    return m


def toolbox(m):
    """Red drawers with real tools on the front."""
    spin = math.radians(-28)
    box = Model()
    box.box("plain", (-3.0, -1.35, .35), (3.0, 1.35, 8.5), (.80, .10, .10), 6, .16)
    box.box("plain", (-3.12, -1.47, 8.3), (3.12, 1.47, 8.75), (.92, .20, .17), 6, .12)
    for i, tall in enumerate((1.05, 1.05, 1.3, 1.6, 2.0)):
        z = 7.95 - sum((1.05, 1.05, 1.3, 1.6, 2.0)[:i]) - i * .12
        box.box("plain", (-2.7, -1.58, z - tall), (2.7, -1.3, z), (.90, .15, .13), 6, .09)
        box.box("plain", (-1.0, -1.80, z - tall * .42), (1.0, -1.55, z - tall * .42 + .2), (.86, .87, .90), 6, .05)
    for x in (-2.5, 2.5):
        for y in (-.9, .9):
            box.ring((x, y, .3), .2, .13, (.12, .12, .14), 12, 6)
    steel = (.74, .76, .80)
    # a wrench hung on the front, an oil can and a rag on top
    box.tube([(-1.9, -1.95, 3.0), (-1.2, -1.95, 6.0)], .20, steel, 6)
    box.ring((-1.12, -1.95, 6.45), .42, .17, steel, 14, 6)
    box.ring((-1.98, -1.95, 2.62), .40, .17, steel, 14, 6)
    box.lathe("plain", (1.5, -.2, 8.72), [(0, 0), (.8, 0), (.8, .8), (.25, 1.35), (.12, 1.7), (0, 1.7)], (.95, .74, .16), 14)
    box.tube([(1.5, -.2, 10.3), (1.9, -.5, 10.9), (2.6, -.9, 11.1)], .08, steel, 6)
    cloth = [(-2.2 + .5 * i, -1.62 - .14 * math.sin(i * 1.7), 8.80 if j == 0 else 8.72 - j * .55 - .2 * abs(math.sin(i * 1.3))) for j in range(4) for i in range(5)]
    box.grid("stucco", [cloth[r * 5:r * 5 + 5] for r in range(4)], (.96, .95, .92), (1, 1), False, True, (-1.2, 6, 7))
    for pic, tris in box.parts.items():
        turned = []
        for p, n, uv, c in tris:
            spin_of = lambda v: (v[0] * math.cos(spin) - v[1] * math.sin(spin), v[0] * math.sin(spin) + v[1] * math.cos(spin), v[2])
            turned.append((add(spin_of(p), (15.75, -22.3, 0)), spin_of(n), uv, c))
        m.parts.setdefault(pic, []).extend(turned)


def checkered(m, side):
    """A waving flag, side is the way it leans."""
    foot = (16.8, -21.1, -.4) if side > 0 else (-16.0, -20.9, -.3)
    top = (21.8, -22.6, 17.6) if side > 0 else (-21.2, -22.5, 17.7)
    m.tube([mix(foot, top, i / 4) for i in range(5)], .20, (.86, .62, .34), 8)
    m.ball(top, .42, (.98, .84, .22), 10, 7)
    along = unit(sub(foot, top))
    away = unit((side * 1.0, 0.0, -.30))
    cols, rows = 24, 16
    cloth = []
    for r in range(rows + 1):
        line = []
        for c in range(cols + 1):
            u, v = c / cols, r / rows
            p = add(add(top, mul(along, .5 + v * 4.5)), mul(away, u * 5.4))
            line.append(add(p, (0, math.sin(u * 6.2 + v * 1.4) * .55 * u, -.35 * u * u)))
        cloth.append(line)
    for r in range(rows):
        for c in range(cols):
            dark = (r // 4 + c // 4) % 2 == 0
            p = [cloth[r][c], cloth[r][c + 1], cloth[r + 1][c + 1], cloth[r + 1][c]]
            n = unit(cross(sub(p[1], p[0]), sub(p[3], p[0])))
            for way in (n, mul(n, -1.0)):
                m.quad("plain", p, [way] * 4, [(0, 0)] * 4, [(.10, .10, .12) if dark else (.97, .97, .97)] * 4)


# ---------------------------------------------------------------- the log cabin
def cabin():
    m = Model()
    rnd = random.Random(5)
    honey, dark = (.93, .58, .24), (.50, .30, .18)
    wall = [(14.0, 0.0), (16.5, 4.9), (18.4, 11.6), (19.3, 20.3), (13.9, 23.2), (8.2, 27.3), (3.6, 31.4), (0.0, 35.0)]
    backing(m, wall[:4] + [(19.3, 22.2)], .4, -2.7, 30.0, (.45, .27, .12))
    # The front and back, one log at a time
    z, tall = 0.0, 1.93
    while z < 34.0:
        half = min(at_height(wall, z + .1), at_height(wall, z + tall * .8))
        color = tone(honey, rnd.uniform(.90, 1.06))
        if z < 11.5:
            course(m, .4 - half, -8.9, -2.75, z, z + tall, .78, color, "timber", rnd)
            course(m, 8.8, .4 + half, -2.75, z, z + tall, .78, color, "timber", rnd)
        else:
            course(m, .4 - half, .4 + half, -2.75, z, z + tall, .78, color, "timber", rnd)
        course(m, .4 - half, .6 + half, 30.0, z, z + tall, .6, tone(color, .8), "timber", rnd, True, "x", 1.0)
        if z < 21.5:
            for side in (-1, 1):
                x = at_height(wall[:4], z + tall / 2)
                course(m, -2.7, 30.0, .4 * side + x if side > 0 else -(x - .4), z, z + tall, .7, tone(color, .92), "timber", rnd, True, "y", side)
                log(m, (.4 + side * (x - .5), -4.3, z + tall / 2), (.4 + side * (x - .5), -2.0, z + tall / 2), .92, .92, tone(color, .96), 12, (True, False))
        z += tall
    # The roof keeps its swoop and gains shingles
    top = [(-23.0, 22.4), (-19.8, 23.5), (-15.5, 25.7), (-10.0, 29.6), (-5.5, 33.4), (.2, 37.9)]
    low = [(-22.2, 19.6), (-18.9, 20.6), (-13.6, 23.4), (-7.8, 27.5), (-3.1, 31.6), (.2, 35.3)]
    for side in (1, -1):
        flip = lambda pts: [(.4 + (x - .4) * side, z) for x, z in curve(pts, 4)]
        sheet(m, flip(low), flip(top), -6.1, 33.5, (.74, .38, .26), (.96, .62, .27))
        # A lighter board runs along the gable
        edge = [(x, -6.25, z - .1) for x, z in flip(top)]
        m.tube(edge, .42, (1.0, .72, .36), 8, "timber", (1, 5))
    log(m, (.2, -8.2, 37.6), (.4, 34.9, 37.4), 2.4, 2.2, (.97, .66, .32), 20)
    # The heavy doorway
    log(m, (-8.0, -4.7, -.2), (-8.6, -4.8, 12.2), 1.55, 1.95, dark, 16, (False, True))
    log(m, (7.7, -4.7, -.2), (8.4, -4.8, 12.8), 1.75, 2.05, dark, 16, (False, True))
    log(m, (-10.7, -4.9, 12.4), (10.4, -5.0, 13.2), 2.05, 2.35, tone(dark, 1.10), 18)
    for x, z in ((-8.55, 12.5), (8.35, 13.1)):
        m.ball((x, -7.15, z), (.36, .22, .36), (.36, .36, .40), 10, 7)
    # The shuttered window
    m.box("timber", (-1.9, -4.0, 24.5), (2.8, -3.4, 29.4), (.42, .26, .15), 6)
    for i in range(4):
        x = -1.75 + i * 1.12 + (.06 if i > 1 else 0)
        m.box("timber", (x, -4.35, 24.7), (x + 1.02, -3.9, 29.2), tone((.86, .62, .20), (.95, 1.04, 1.0, .92)[i]), 5, .07)
    for x0, x1 in ((-1.75, .1), (.85, 2.68)):
        for z in (25.5, 28.1):
            m.box("plain", (x0, -4.50, z), (x1, -4.33, z + .42), (.33, .35, .42), 4, .05)
            m.ball((x0 + .3, -4.52, z + .21), .13, (.62, .64, .70), 8, 5)
            m.ball((x1 - .3, -4.52, z + .21), .13, (.62, .64, .70), 8, 5)
    for low_, high_ in (((-2.6, -4.7, 23.7), (3.5, -3.3, 24.6)), ((-2.6, -4.7, 29.3), (3.5, -3.3, 30.2)), ((-2.6, -4.65, 24.4), (-1.75, -3.3, 29.5)), ((2.65, -4.65, 24.4), (3.5, -3.3, 29.5))):
        m.box("timber", low_, high_, (.97, .74, .40), 7, .12)
    # The signboard, tilted like the first one. The lettering hangs just ahead of it.
    tilt = math.atan2(1.4, 28.5)
    hub = (.3, 0.0, 19.45)
    def lean(u, y, v): return (hub[0] + math.cos(tilt) * u - math.sin(tilt) * v, y, hub[2] + math.sin(tilt) * u + math.cos(tilt) * v)
    m.flat("stucco", [lean(-11.8, -3.80, -2.9), lean(11.8, -3.80, -2.9), lean(11.8, -3.80, 2.9), lean(-11.8, -3.80, 2.9)], (0, -1, 0), (.97, .94, .84), 10)
    bark = (.52, .27, .19)
    for v, r in ((3.35, .62), (-3.35, .66)):
        log(m, lean(-13.9, -4.0, v), lean(13.9, -4.0, v), r, r * .95, bark, 12)
    for u in (-12.1, 12.1):
        log(m, lean(u, -4.15, -4.5), lean(u, -4.15, 4.4), .66, .60, tone(bark, 1.12), 12)
    # In past the door
    line = [(-9.0, 0.0), (-9.25, 3.0), (-9.4, 6.0), (-9.45, 9.0), (-9.45, 11.55), (-5.0, 11.6), (0.0, 11.6), (5.0, 11.6), (9.7, 11.55), (9.5, 9.0), (9.3, 6.0), (9.1, 3.0), (8.8, 0.0)]
    bore(m, line, -2.8, 6.3, 18.0, .80, 18.0, "planks", (.86, .56, .30))
    for y, k in ((1.0, .74), (6.0, .56)):
        for side in (-1, 1):
            log(m, (side * 8.9, y, 0), (side * 9.1, y, 11.6), .55, .55, tone(dark, k * 1.2), 8, (False, False))
        log(m, (-9.4, y, 11.2), (9.4, y, 11.2), .6, .6, tone(dark, k * 1.2), 8, (False, False))
    pine(m, (-22.0, 13.6), 1.0, 3)
    pine(m, (22.4, 10.8), .97, 8)
    return m


def pine(m, at, size, seed):
    """Three skirts of branches over a trunk with roots."""
    rnd = random.Random(seed)
    trunk = []
    for z, r, root in ((0.0, 7.6, 2.4), (1.4, 6.6, 1.6), (3.4, 5.9, .9), (6.0, 5.4, .5), (11.0, 4.6, .3), (18.0, 3.5, .2)):
        trunk.append([(at[0] + math.cos(math.tau * i / 30) * (r + root * math.cos(math.tau * i / 6)) * size,
                       at[1] + math.sin(math.tau * i / 30) * (r + root * math.cos(math.tau * i / 6)) * size, z) for i in range(30)])
    part = Model()
    part.grid("timber", trunk, lambda r, c: tone((.66, .46, .32), (.62, .74, .84, .92, .82, .50)[r] * (.92 + .08 * (c % 2))), (3, 2), True, True, (at[0], at[1], 8))
    upright(m, part)
    seg = 56
    for low, wide, high, neck, lobes in ((14.0, 16.4, 27.0, 5.0, 11), (23.6, 14.6, 42.0, 3.4, 9), (39.2, 9.4, 59.5, 0.0, 7)):
        spin, rows, light = rnd.uniform(0, 6), [], []
        steps = (0.0, .05, .14, .28, .46, .66, .84, 1.0)
        for t in steps:
            line = []
            for i in range(seg):
                a = math.tau * i / seg
                tip = abs(math.cos(a * lobes / 2 + spin))
                r = neck + (wide - neck) * (1 - t) ** 1.25
                r *= 1.0 - (1.0 - tip) * .22 * (1 - t) ** 1.5
                sag = -(tip ** 2) * 1.5 * (1 - t) ** 4 + rnd.uniform(-.12, .12) * (1 - t)
                line.append((at[0] + math.cos(a) * r * size, at[1] + math.sin(a) * r * size, low + 1.4 + (high - low - 1.4) * t + sag))
            rows.append(line)
        def green(r, c, steps=steps, lobes=lobes, spin=spin):
            tip = abs(math.cos(math.tau * c / seg * lobes / 2 + spin))
            return tone(mix((.20, .52, .30), (.40, .78, .42), (1 - steps[r]) * .55 + tip * .30), 1.0)
        m.grid("needles", rows, green, (lobes, 2.4 if low < 30 else 3.2), True, True, (at[0], at[1], low + 1))
        under = [[mix((at[0], at[1], low + 5.5), p, k) for p in rows[0]] for k in (.18, 1.0)]
        for i in range(seg):
            j = (i + 1) % seg
            m.quad("needles", [under[0][i], under[0][j], under[1][j], under[1][i]], [(0, 0, -1)] * 4, [(i / 5, 0), ((i + 1) / 5, 0), ((i + 1) / 5, 1), (i / 5, 1)], [(.08, .24, .16)] * 2 + [(.15, .40, .24)] * 2)


# ---------------------------------------------------------------- the golf clubhouse
def clubhouse():
    m = Model()
    rnd = random.Random(9)
    cream, blue, red, orange = (1.0, .90, .68), (.34, .58, .84), (.76, .26, .20), (.96, .58, .28)
    wall = [(22.7, 0.0), (23.0, 7.4), (25.0, 17.3), (28.3, 26.5), (28.3, 30.0)]
    mouth = curve([(-9.7, 0), (-10.4, 7.4), (-10.6, 12.0), (-8.2, 15.3), (-4.4, 17.3), (-.6, 17.8), (3.3, 17.3), (7.2, 15.3), (9.5, 12.0), (9.3, 7.4), (8.5, 0)], 4)
    middle = -.6
    def gap(z):
        """Where the doorway cuts a board."""
        if z >= 17.8:
            return None
        left = min((p for p in mouth if p[0] <= middle), key=lambda p: abs(p[1] - z))[0]
        right = min((p for p in mouth if p[0] >= middle), key=lambda p: abs(p[1] - z))[0]
        return left, right
    backing(m, wall, 0.0, -14.6, 17.9, (.70, .61, .45))
    z, tall = 0.0, 1.62
    while z < 28.4:
        half = at_height(wall, z + tall / 2)
        color = tone(cream, rnd.uniform(.93, 1.03))
        hole = gap(z + tall * .5)
        joint = rnd.uniform(-19, 19)
        pieces = [(-half, hole[0] - .5), (hole[1] + .5, half)] if hole else [(-half, joint), (joint + .08, half)]
        for a, b in pieces:
            course(m, a, b, -14.6, z, z + tall, .40, color, "timber", rnd, False)
        course(m, -half, half, 17.9, z, z + tall, .40, tone(color, .85), "timber", rnd, False, "x", 1.0)
        for side in (-1, 1):
            course(m, -14.6, 17.9, half * side, z, z + tall, .40, tone(color, .93), "timber", rnd, False, "y", side)
        z += tall
    for side in (-1, 1):   # corner boards, bent to the wall
        for (w0, z0), (w1, z1) in zip(wall[:3], wall[1:4]):
            p = [(side * (w0 - 1.0), -15.2, z0), (side * (w0 + .6), -15.2, z0), (side * (w1 + .6), -15.2, z1), (side * (w1 - 1.0), -15.2, z1)]
            m.flat("timber", p, (0, -1, 0), (1.0, .95, .80), 8)
            m.flat("timber", [p[1], (p[1][0], -13.2, z0), (p[2][0], -13.2, z1), p[2]], (side, 0, -.1), (.92, .86, .70), 8)
            m.flat("timber", [p[0], (p[0][0], -14.5, z0), (p[3][0], -14.5, z1), p[3]], (-side, 0, 0), (.76, .70, .56), 8)
    # The doorway: thick wedges around the arch
    def grow(p, k): return (middle + (p[0] - middle) * (1 + k / 10.0), p[1] * (1 + k / 17.8))
    count = len(mouth) - 1
    for i in range(0, count, 2):
        a, b = mouth[i], mouth[i + 2]
        c, d = grow(b, 1.9), grow(a, 1.9)
        shrink = lambda q: mix(q, mix(mix(a, b, .5), mix(c, d, .5), .5), .035)
        face = [(q[0], -15.75, q[1]) for q in (shrink(a), shrink(b), shrink(c), shrink(d))]
        back = [(q[0], -14.4, q[1]) for q in (a, b, c, d)]
        color = tone((1.0, .93, .76), rnd.uniform(.93, 1.02))
        m.flat("timber", face, (0, -1, 0), color, 6)
        hub = mul(add(add(face[0], face[1]), add(face[2], face[3])), .25)
        for k in range(4):
            l = (k + 1) % 4
            m.flat("timber", [face[k], face[l], back[l], back[k]], sub(mul(add(face[k], face[l]), .5), hub), tone(color, .80), 6)
    bore(m, mouth, -14.6, -6.6, 11.4, .75, 21.4, "planks", (.86, .76, .56), .85)
    # Two swooping eaves, and the little attic under the ball
    def eave(points, thick, y0, y1, grow_=1.0):
        line = curve(points, 4)
        sheet(m, [(x * grow_, z - thick) for x, z in line], line, y0, y1, (.76, .36, .28), orange)
    m.box("timber", (-28.0, -14.2, 26.0), (28.0, 17.6, 28.6), (.86, .76, .56), 9)
    eave([(-30.4, 26.6), (-22.9, 29.0), (-16.9, 29.95), (-1, 30.7), (14.9, 29.95), (22.6, 29.0), (30.4, 26.6)], 1.15, -15.9, 18.6)
    m.box("timber", (-26.0, -14.0, 28.0), (26.0, 17.4, 31.2), (.90, .80, .60), 9)
    eave([(-31.8, 29.9), (-23.8, 32.3), (-18.8, 33.4), (-1, 34.2), (14.9, 33.4), (23.1, 32.3), (31.8, 29.9)], 1.2, -15.7, 18.8)
    m.box("timber", (-15.6, -14.4, 32.0), (14.1, 10.5, 35.6), (.92, .82, .62), 9)
    eave([(-20.7, 35.0), (-16.2, 36.6), (-10.6, 37.2), (-.6, 37.7), (9.0, 37.2), (14.2, 36.6), (18.4, 35.0)], 1.05, -15.9, 11.8)
    # The porch gable
    outer = [(-25.4, 21.2), (-19.6, 26.0), (-12.3, 30.7), (-5.3, 34.3), (.1, 36.2)]
    under = [(-24.3, 20.3), (-18.6, 25.1), (-11.3, 29.8), (-4.6, 33.2), (.1, 34.9)]
    inner = [(-21.8, 19.6), (-16.9, 23.7), (-9.8, 28.3), (-3.8, 31.4), (.1, 32.6)]
    both = lambda pts: curve(pts + [(.2 - x, z) for x, z in reversed(pts[:-1])], 4)
    sheet(m, both(under), both(outer), -23.8, -9.3, (.76, .34, .26), orange)
    sheet(m, both(inner), [(x, z - .02) for x, z in both(under)], -21.9, -9.8, blue, blue)
    m.tube([(x, -22.0, z) for x, z in both([mix(a, b, .30) for a, b in zip(inner, under)])], .34, tone(blue, 1.28), 8)
    line = both(inner)
    for a, b in zip(line, line[1:]):
        m.flat("timber", [(a[0], -20.0, 20.4), (b[0], -20.0, 20.4), (b[0], -20.0, b[1] + .6), (a[0], -20.0, a[1] + .6)], (0, -1, 0), (.74, .82, .74), 9)
    z = 20.4
    while z < 32.4:     # pale boards behind the lettering
        spots = [p[0] for p in line if p[1] >= z + .7]
        if spots:
            half = max(abs(min(spots)), 1.0) + .3
            course(m, -half, half, -20.1, z, z + 1.45, .22, tone((.90, .97, .88), rnd.uniform(.95, 1.03)), "timber", rnd, False)
        z += 1.45
    m.flat("timber", [(-21.8, -20.4, 20.35), (22.0, -20.4, 20.35), (22.0, -9.7, 20.35), (-21.8, -9.7, 20.35)], (0, 0, -1), (.54, .50, .48), 8)
    m.box("timber", (-22.0, -21.3, 19.7), (22.2, -19.9, 20.7), blue, 9, .15)
    # The barrel pillars
    for x in (-15.65, 14.8):
        y = -17.65
        m.box("timber", (x - 4.15, y - 3.25, 0), (x + 4.15, y + 3.25, 4.2), red, 8, .28)
        m.box("timber", (x - 3.4, y - 3.42, .9), (x + 3.4, y - 3.1, 3.4), tone(red, 1.14), 8, .12)
        m.box("timber", (x - 5.2, y - 4.35, 4.1), (x + 5.2, y + 4.35, 5.7), tone(red, 1.10), 8, .30)
        rows, seg = [], 80
        shape = curve([(5.6, 3.5), (6.4, 3.6), (7.7, 4.35), (9.9, 4.75), (12.2, 4.55), (15.3, 3.95), (17.2, 3.45)], 3)
        for h, r in shape:
            line_ = []
            for i in range(seg):
                a = math.tau * i / seg
                flute = max(math.cos(a * 10), 0.0) ** .6 * smooth(7.0, 8.4, h) * (1 - smooth(14.6, 15.8, h))
                line_.append((x + math.cos(a) * (r - .38 * flute), y + math.sin(a) * (r * .74 - .32 * flute), h))
            rows.append(line_)
        def paint(r, c, shape=shape):
            h = shape[r][0]
            flute = max(math.cos(math.tau * c / 80 * 10), 0.0) ** .6 * smooth(7.0, 8.4, h) * (1 - smooth(14.6, 15.8, h))
            return tone(blue, 1.06 - .52 * flute)
        part = Model()
        part.grid("stucco", rows, paint, (2, 1.4), True, True, (x, y, 11))
        upright(m, part)
        for h, r in ((5.95, 3.85), (16.85, 3.75)):
            m.tube([(x + math.cos(math.tau * i / 30) * r, y + math.sin(math.tau * i / 30) * r * .76, h) for i in range(31)], .32, tone(blue, 1.2), 7)
        m.box("timber", (x - 4.3, y - 3.55, 17.0), (x + 4.3, y + 3.55, 18.8), blue, 8, .25)
        m.box("timber", (x - 3.0, y - 2.45, 18.6), (x + 3.0, y + 2.45, 20.6), tone(blue, .92), 8, .15)
    golf_ball(m)
    return m


def golf_ball(m):
    """A dimpled ball on a red tee."""
    at = (0.0, -5.6, 53.7)
    m.lathe("plain", (0.0, at[1], 0.0), [(3.1, 36.6), (2.3, 37.3), (1.9, 38.6), (2.1, 40.0), (3.1, 41.2), (5.2, 42.0), (5.9, 42.5), (6.0, 43.2), (5.6, 43.8), (3.0, 43.4), (0, 43.0)],
            lambda r, c: tone((.90, .16, .28), (.72, .80, .86, .92, .84, .82, 1.0, 1.08, 1.0, .8, .7)[r]), 32)
    dots = []
    for i in range(64):
        z = 1 - 2 * (i + .5) / 64
        a = i * math.pi * (3 - math.sqrt(5))
        dots.append((math.cos(a) * math.sqrt(1 - z * z), math.sin(a) * math.sqrt(1 - z * z), z))
    size = (11.4, 6.4, 10.8)
    high, wide = 60, 104
    near, rows = [], []
    for r in range(high + 1):
        lat = math.pi * (r / high - .5)
        line, close = [], []
        for c in range(wide):
            d = (math.cos(lat) * math.cos(math.tau * c / wide), math.cos(lat) * math.sin(math.tau * c / wide), math.sin(lat))
            best = max(d[0] * p[0] + d[1] * p[1] + d[2] * p[2] for p in dots)
            k = 1 - smooth(.095, .150, math.acos(min(best, 1.0)))
            line.append(add(at, tuple(d[i] * size[i] * (1 - .035 * k) for i in range(3))))
            close.append(k)
        rows.append(line)
        near.append(close)
    m.grid("plain", rows, lambda r, c: mix((.98, .98, 1.0), (.36, .60, .86), near[r][c]), (1, 1), True, True, at)


# ---------------------------------------------------------------- pictures
def pictures():
    soft, fine, long = kit.noise(21, 6), kit.noise(22, 40), kit.noise(23, 16)

    def timber(u, v):
        """Grain that runs along u."""
        bend = soft(u, v) * .55 + .14 * long(u, v)
        line = .5 + .5 * math.sin((v * 5 + bend) * math.tau)
        thin = .5 + .5 * math.sin((v * 19 + bend * 2.2) * math.tau)
        value = 1.0 - .15 * line ** 3 - .07 * thin - .06 * fine(u * .25 % 1.0, v)
        for x, y in ((.27, .32), (.74, .71)):
            d = math.hypot((u - x) * 1.0, (v - y) * 2.3)
            value -= .22 * (1 - smooth(.012, .040, d)) + .07 * (1 - smooth(.04, .10, d)) * (.5 + .5 * math.sin(d * 330))
        return (value, value * .985, value * .96)

    rnd = random.Random(3)
    tones = [[rnd.uniform(.80, 1.0) for _ in range(6)] for _ in range(5)]
    def shingle(u, v):
        """Courses run along u, and v goes up the roof."""
        row = int(v * 5) % 5
        f = v * 5 - int(v * 5)
        x = (u * 6 + (.5 if row % 2 else 0.0)) % 6
        k = x - int(x)
        side = smooth(0.0, .055, min(k, 1 - k))
        value = tones[row][int(x)] * (1.0 - .20 * f) - .05 * fine(u, v)
        value *= .55 + .45 * side
        value *= .45 + .55 * smooth(0.0, .10, 1 - f)
        return (value, value * .97, value * .94)

    def tread(u, v):
        """Chevron blocks. v goes across the tire."""
        z = (u * 4 + abs(v % 1.0 - .5) * 2.0) % 1.0
        block = smooth(.0, .10, min(z, 1 - z))
        groove = smooth(.015, .045, abs((v * 4) % 1.0 - .5) / 4)
        value = (.34 + .66 * block) * (.45 + .55 * groove) - .06 * soft(u, v)
        return (value, value, value)

    size = 256
    canvas = [[.36] * size for _ in range(size)]
    for _ in range(1500):
        x, y, turn = rnd.random() * size, rnd.random() * size, rnd.gauss(0, .42)
        reach, light = rnd.uniform(14, 28), rnd.uniform(.50, 1.0)
        for s in range(int(reach * 2)):
            t = s / (reach * 2)
            px, py = x + math.sin(turn) * reach * t, y - math.cos(turn) * reach * t
            for w in ((-1, 0, 1) if t < .7 else (0,)):
                canvas[int(py) % size][int(px + w) % size] = light * (.72 + .28 * (1 - t)) * (1.0 if w == 0 else .88)
    def needles(u, v):
        value = canvas[int(v * size) % size][int(u * size) % size]
        return (value, value, value * .95)

    def rings(u, v):
        d = math.hypot(u - .47, v - .52)
        value = 1.0 - .20 * (.5 + .5 * math.sin((d * 15 + .7 * soft(u, v)) * math.tau)) ** 2 - .05 * fine(u, v)
        value *= 1.0 - .45 * smooth(.44, .49, d)
        return (value, value * .97, value * .92)

    for name, draw in (("timber", timber), ("shingle", shingle), ("tread", tread), ("needles", needles), ("rings", rings)):
        kit.png(os.path.join(kit.OUT, name + ".png"), size, draw)


def main():
    os.makedirs(kit.OUT, exist_ok=True)
    pictures()
    for name, make in (("speedway", speedway), ("cabin", cabin), ("clubhouse", clubhouse)):
        path = os.path.join(kit.OUT, "landmark_%s.glb" % name)
        print("%-12s %5d triangles %4d KB" % (name, make().save(path), os.path.getsize(path) // 1024))


if __name__ == "__main__":
    main()
