"""Sculpt the playground treasures: ice cream, starfish, flower, music note,
snowflake, Zzz and acorn. Funny Farm's corn has its own tool.

The original treasures are flat pictures about fifty pixels wide. These are the
same designs as solid models, so they stay smooth from every side. Most are a
distance field turned into a mesh. The ice cream and the acorn are turned on a
lathe. All colour and shading is in the vertices, so no picture is needed.

    python tools/build_treasures.py [name ...] [--out folder]
"""
from __future__ import annotations

import json
import math
import struct
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

HOODS = Path(__file__).resolve().parents[1] / "assets" / "neighborhoods"
TAU = math.tau


# ---- small maths

def mix(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def clamp(v, low=0.0, high=1.0):
    return low if v < low else high if v > high else v


def ramp(low, high, v):
    t = clamp((v - low) / (high - low))
    return t * t * (3.0 - 2.0 * t)


def unit(v):
    size = math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]) or 1.0
    return (v[0] / size, v[1] / size, v[2] / size)


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def blend(a, b, k):
    """Two shapes run together with a fillet about k wide."""
    h = max(k - abs(a - b), 0.0) / k
    return min(a, b) - h * h * k * 0.25


def segment(x, y, ax, ay, bx, by):
    """Distance to a line, and how far along it."""
    dx, dy = bx - ax, by - ay
    t = clamp(((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy))
    return math.hypot(x - ax - dx * t, y - ay - dy * t), t


def slab(x, y, ax, ay, bx, by, half):
    """A flat bar with square ends."""
    dx, dy = bx - ax, by - ay
    size = math.hypot(dx, dy)
    dx, dy = dx / size, dy / size
    px, py = x - (ax + bx) * 0.5, y - (ay + by) * 0.5
    u, v = abs(px * dx + py * dy) - size * 0.5, abs(px * dy - py * dx) - half
    return min(max(u, v), 0.0) + math.hypot(max(u, 0.0), max(v, 0.0))


def thick(flat, z, half, rim):
    """Give a flat outline depth, with rounded edges rim wide."""
    u, v = flat + rim, abs(z) - half + rim
    return min(max(u, v), 0.0) + math.hypot(max(u, 0.0), max(v, 0.0)) - rim


def egg(x, y, z, rx, ry, rz):
    a = math.sqrt((x / rx) ** 2 + (y / ry) ** 2 + (z / rz) ** 2)
    b = math.sqrt((x / rx / rx) ** 2 + (y / ry / ry) ** 2 + (z / rz / rz) ** 2)
    return a * (a - 1.0) / b if b > 1e-6 else -min(rx, ry, rz)


def fold(x, y, count):
    """Turn a point into the slice of a star that points up."""
    step = TAU / count
    angle = math.atan2(x, y)
    turn = round(angle / step)
    angle -= turn * step
    reach = math.hypot(x, y)
    return reach * math.sin(angle), reach * math.cos(angle), int(turn) % count


# ---- light

def lit(colour, normal, shade=1.0, gloss=0.35, tight=26.0):
    """The game draws treasures without lights, so the light is painted on. It
    comes from above and matches front and back, because they spin."""
    x, y, z = normal
    sky = 0.5 + 0.5 * y
    light = (0.60 + 0.46 * sky + 0.13 * abs(z)) * (0.58 + 0.42 * shade)
    # Shadows keep their colour instead of going grey.
    out = tuple((c / 255.0) * light ** (1.0 + 0.35 * (1.0 - c / 255.0)) for c in colour)
    shine = max(x * -0.34 + y * 0.70 + abs(z) * 0.63, 0.0) ** tight * gloss
    return tuple(clamp(c + (1.0 - c) * shine) for c in out)


# ---- distance field to mesh

def net(field, low, high, cell, block=5):
    """Surface nets, looking only at blocks that can hold the surface."""
    size = [int(math.ceil((h - l) / cell)) + 1 for l, h in zip(low, high)]
    known = {}

    def at(i, j, k):
        key = (i, j, k)
        if key not in known:
            known[key] = field(low[0] + i * cell, low[1] + j * cell, low[2] + k * cell)
        return known[key]

    reach = block * cell * 0.87 * 1.7
    points, index = [], {}
    corners = [(a, b, c) for a in (0, 1) for b in (0, 1) for c in (0, 1)]
    edges = [(p, q) for p in range(8) for q in range(p + 1, 8)
             if sum(abs(corners[p][n] - corners[q][n]) for n in range(3)) == 1]
    half = block * cell * 0.5
    for bi in range(0, size[0], block):
        for bj in range(0, size[1], block):
            for bk in range(0, size[2], block):
                if abs(field(low[0] + bi * cell + half, low[1] + bj * cell + half, low[2] + bk * cell + half)) > reach:
                    continue
                for i in range(bi, bi + block):
                    for j in range(bj, bj + block):
                        for k in range(bk, bk + block):
                            v = [at(i + a, j + b, k + c) for a, b, c in corners]
                            inside = sum(1 for d in v if d < 0.0)
                            if inside in (0, 8):
                                continue
                            sx = sy = sz = n = 0.0
                            for p, q in edges:
                                if (v[p] < 0.0) != (v[q] < 0.0):
                                    t = v[p] / (v[p] - v[q])
                                    a, b = corners[p], corners[q]
                                    sx += a[0] + (b[0] - a[0]) * t
                                    sy += a[1] + (b[1] - a[1]) * t
                                    sz += a[2] + (b[2] - a[2]) * t
                                    n += 1.0
                            index[(i, j, k)] = len(points)
                            points.append((low[0] + (i + sx / n) * cell, low[1] + (j + sy / n) * cell, low[2] + (k + sz / n) * cell))
    faces = []
    for (i, j, k) in index:
        here = at(i, j, k) < 0.0
        for axis in range(3):
            step = [0, 0, 0]
            step[axis] = 1
            if here == (at(i + step[0], j + step[1], k + step[2]) < 0.0):
                continue
            u, w = [0, 0, 0], [0, 0, 0]
            u[(axis + 1) % 3] = 1
            w[(axis + 2) % 3] = 1
            ring = [index.get((i - u[0] * a - w[0] * b, j - u[1] * a - w[1] * b, k - u[2] * a - w[2] * b)) for a, b in ((0, 0), (1, 0), (1, 1), (0, 1))]
            if None in ring:
                raise RuntimeError("the surface has a gap near (%.2f, %.2f, %.2f)" % tuple(l + n * cell for l, n in zip(low, (i, j, k))))
            if not here:
                ring.reverse()
            faces += [(ring[0], ring[1], ring[2]), (ring[0], ring[2], ring[3])]
    return points, faces


def slope(field, p, e=0.004):
    x, y, z = p
    return (field(x + e, y, z) - field(x - e, y, z), field(x, y + e, z) - field(x, y - e, z), field(x, y, z + e) - field(x, y, z - e))


def sculpt(field, paint, low, high, cell):
    points, faces = net(field, low, high, cell)
    placed, normals, colours = [], [], []
    for p in points:
        for _ in range(2):
            # The net is close. This sets each point right on the surface.
            g = slope(field, p)
            steep = (g[0] ** 2 + g[1] ** 2 + g[2] ** 2) / (0.008 ** 2)
            if steep > 0.05:
                away = clamp(field(*p) / steep / 0.008, -cell / 0.008, cell / 0.008)
                p = (p[0] - g[0] * away, p[1] - g[1] * away, p[2] - g[2] * away)
        n = unit(slope(field, p, 0.008))
        # Creases are darker: the field a little way out is closer than it should be.
        open_sky = 0.0
        for far, share in ((0.08, 0.5), (0.24, 0.5)):
            open_sky += share * clamp(field(p[0] + n[0] * far, p[1] + n[1] * far, p[2] + n[2] * far) / far)
        placed.append(p)
        normals.append(n)
        colours.append(paint(p, n, open_sky))
    return placed, normals, colours, faces


# ---- lathe

def turned(profile, rows, around, shape, paint):
    """profile(t) gives radius and height. shape(t, angle) pushes the surface out."""
    def spot(t, angle):
        t = clamp(t)
        r, y = profile(t)
        r2, y2 = profile(min(t + 0.002, 1.0))
        r1, y1 = profile(max(t - 0.002, 0.0))
        size = math.hypot(r2 - r1, y2 - y1) or 1.0
        push = shape(t, angle)
        r = max(r + (y1 - y2) / size * -push, 0.0)
        y = y + (r1 - r2) / size * push
        return (r * math.sin(angle), y, r * math.cos(angle))

    points, normals, colours, faces = [], [], [], []
    for row in range(rows + 1):
        t = row / rows
        for col in range(around):
            angle = TAU * col / around
            inside = clamp(t, 0.004, 0.996)
            a, b = spot(inside - 0.003, angle), spot(inside + 0.003, angle)
            c, d = spot(inside, angle - 0.008), spot(inside, angle + 0.008)
            n = unit(cross(tuple(q - p for p, q in zip(c, d)), tuple(q - p for p, q in zip(a, b))))
            points.append(spot(t, angle))
            normals.append(n)
            colours.append(paint(t, angle, points[-1], n))
    for row in range(rows):
        for col in range(around):
            a, b = row * around + col, row * around + (col + 1) % around
            c, d = a + around, b + around
            faces += [(a, b, d), (a, d, c)]
    # A point where the lathe closes has one normal.
    for row, up in ((0, None), (rows, None)):
        ring = range(row * around, (row + 1) * around)
        if math.hypot(points[ring[0]][0], points[ring[0]][2]) < 1e-3:
            total = unit(tuple(sum(normals[i][k] for i in ring) for k in range(3)))
            for i in ring:
                normals[i] = total
    return points, normals, colours, faces


def through(knots):
    """A smooth line through (radius, height) knots."""
    count = len(knots) - 1

    def at(t):
        t = clamp(t) * count
        i = min(int(t), count - 1)
        f = t - i
        p = [knots[max(min(i + k, count), 0)] for k in (-1, 0, 1, 2)]
        return tuple(0.5 * (2 * p[1][n] + (p[2][n] - p[0][n]) * f + (2 * p[0][n] - 5 * p[1][n] + 4 * p[2][n] - p[3][n]) * f * f
                            + (3 * p[1][n] - p[0][n] - 3 * p[2][n] + p[3][n]) * f ** 3) for n in (0, 1))
    return at


def joined(*pieces):
    out = ([], [], [], [])
    for points, normals, colours, faces in pieces:
        base = len(out[0])
        out[0].extend(points)
        out[1].extend(normals)
        out[2].extend(colours)
        out[3].extend(tuple(i + base for i in f) for f in faces)
    return out


# ---- the treasures

def icecream():
    cone_line = through([(0.0, 0.05), (0.07, 0.07), (0.13, 0.17), (0.27, 0.48), (0.41, 0.79), (0.55, 1.10), (0.68, 1.40), (0.70, 1.52)])

    def weave(t, angle):
        """0 in a waffle square, 1 on a ridge."""
        r, y = cone_line(t)
        a, b = angle * 7 / TAU, y * 3.6
        near = min(abs((a + b) % 1.0 - 0.5), abs((a - b) % 1.0 - 0.5))
        return (1.0 - ramp(0.05, 0.17, near)) * ramp(0.2, 0.5, y)

    def cone_paint(t, angle, p, n):
        ridge = weave(t, angle)
        colour = mix((176, 112, 58), (240, 190, 120), ridge)
        colour = mix(colour, (205, 142, 80), 1.0 - ramp(0.1, 0.45, p[1]))
        return lit(colour, n, (0.72 + 0.28 * ridge) * (1.0 - 0.6 * ramp(1.15, 1.5, p[1])), 0.12, 14)

    def skirt(angle):
        return 0.055 * math.sin(angle * 7 + 0.6) + 0.030 * math.sin(angle * 4 + 2.0)

    scoop_line = through([(0.0, 1.50), (0.42, 1.48), (0.74, 1.45), (0.91, 1.47), (0.955, 1.58), (0.90, 1.70), (0.83, 1.80), (0.845, 2.0), (0.81, 2.25), (0.70, 2.50), (0.52, 2.72), (0.28, 2.86), (0.0, 2.90)])

    def scoop_shape(t, angle):
        low = ramp(0.14, 0.30, t) * (1.0 - ramp(0.42, 0.56, t))
        dome = ramp(0.45, 0.65, t) * (1.0 - ramp(0.9, 1.0, t))
        # Faint strokes left by the scoop.
        churn = math.sin(t * 46 + 2.2 * math.sin(angle * 2)) * math.sin(angle * 5 + t * 9)
        return skirt(angle) * low + 0.010 * churn * dome

    def scoop_paint(t, angle, p, n):
        colour = mix((226, 212, 104), (252, 246, 164), ramp(1.5, 2.7, p[1]))
        crease = 1.0 - 0.45 * math.exp(-((p[1] - 1.80) / 0.09) ** 2)
        under = ramp(0.10, 0.28, t)
        return lit(colour, n, crease * (0.35 + 0.65 * under), 0.55, 24)

    return joined(turned(cone_line, 110, 140, lambda t, a: 0.030 * weave(t, a), cone_paint),
                  turned(scoop_line, 90, 120, scoop_shape, scoop_paint))


def acorn():
    nut_line = through([(0.0, 0.10), (0.035, 0.13), (0.07, 0.20), (0.24, 0.27), (0.44, 0.42), (0.57, 0.64), (0.62, 0.88), (0.61, 1.12), (0.52, 1.22)])
    cap_line = through([(0.50, 1.10), (0.64, 1.07), (0.745, 1.11), (0.765, 1.22), (0.72, 1.38), (0.60, 1.53), (0.42, 1.64), (0.20, 1.70), (0.115, 1.74), (0.105, 1.82), (0.12, 1.89), (0.07, 1.915), (0.0, 1.91)])

    def nut_paint(t, angle, p, n):
        colour = mix((132, 66, 24), (190, 114, 54), ramp(0.2, 0.95, p[1]))
        grain = 0.5 + 0.5 * math.sin(angle * 22 + math.sin(p[1] * 5) * 1.5)
        colour = mix(colour, (120, 60, 22), 0.09 * grain * ramp(0.3, 0.5, p[1]))
        return lit(colour, n, 1.0 - 0.65 * ramp(0.92, 1.10, p[1]), 0.5, 30)

    def scale(t, angle):
        """How far up its own scale this spot is, from the groove to the middle."""
        cover = ramp(0.08, 0.16, t) * (1.0 - ramp(0.54, 0.62, t))
        a, b = angle * 16 / TAU, t * 15
        u, v = abs((a + b) % 1.0 - 0.5), abs((a - b) % 1.0 - 0.5)
        return (1.0 - ramp(0.22, 0.5, max(u, v))) * cover, cover

    def cap_paint(t, angle, p, n):
        high, cover = scale(t, angle)
        colour = mix((56, 30, 15), (150, 104, 64), high)
        colour = mix((92, 54, 28), colour, cover)
        return lit(colour, n, 0.62 + 0.38 * max(high, 1.0 - cover), 0.14, 14)

    return joined(turned(nut_line, 60, 96, lambda t, a: 0.0, nut_paint),
                  turned(cap_line, 120, 160, lambda t, a: 0.034 * scale(t, a)[0], cap_paint))


def starfish():
    middle = 1.40

    def field(x, y, z):
        u, v, _arm = fold(x, y - middle, 5)
        reach, t = segment(u, v, 0.0, 0.0, 0.0, 1.30)
        wide = 0.53 - 0.32 * t
        # Flatter than it is wide, with a soft ridge down each arm.
        body = (math.hypot(reach, z * 1.55) - wide) * 0.72
        body = blend(body, egg(x, y - middle, z, 0.60, 0.60, 0.40), 0.18)
        ridge = math.hypot(reach, abs(z) - (0.35 - 0.24 * t)) - 0.07
        return blend(body, ridge, 0.16)

    spots = []
    for arm in range(5):
        for n in range(17):
            along = 0.16 + n * 0.073
            side = ((n * 0.618 + arm * 0.27) % 1.0 - 0.5) * 2.0
            across = side * (0.47 - 0.33 * along / 1.3)
            angle = arm * TAU / 5
            spots.append((across * math.cos(angle) + along * math.sin(angle), along * math.cos(angle) - across * math.sin(angle) + middle, 0.017 + 0.009 * ((n * 7 + arm) % 3) / 2.0))

    def paint(p, n, sky):
        u, v, _arm = fold(p[0], p[1] - middle, 5)
        crest = (1.0 - ramp(0.03, 0.22, abs(u))) * ramp(0.25, 0.7, abs(n[2]))
        colour = mix((236, 206, 40), (255, 246, 166), crest)
        colour = mix(colour, (200, 160, 24), 0.6 * (1.0 - ramp(0.0, 0.5, abs(n[2]))))
        dot = min(math.hypot(p[0] - x, p[1] - y) / r for x, y, r in spots)
        colour = mix(colour, (150, 118, 30), 0.75 * (1.0 - ramp(0.75, 1.5, dot)) * ramp(0.1, 0.4, abs(n[2])))
        return lit(colour, n, sky, 0.35, 22)

    return sculpt(field, paint, (-1.62, -0.14, -0.55), (1.62, 3.06, 0.55), 0.027)


def flower():
    middle = 1.50

    def heart(x, y, z):
        return egg(x, y - middle, z, 0.56, 0.54, 0.40)

    def petals(x, y, z):
        u, v, _petal = fold(x, y - middle, 6)
        step = TAU / 6
        nearest = 9.0
        for turn in (0.0, step if u > 0.0 else -step):
            s, c = math.sin(turn), math.cos(turn)
            pu, pv = u * c - v * s, u * s + v * c
            leaf = egg(pu, pv - 0.88, z, 0.50, 0.55, 0.27)
            # A shallow dip down the middle of each petal.
            leaf += 0.035 * math.exp(-(pu / 0.10) ** 2) * (1.0 - ramp(0.95, 1.3, pv))
            nearest = min(nearest, leaf) if nearest == 9.0 else blend(nearest, leaf, 0.05)
        return nearest

    def field(x, y, z):
        core = heart(x, y, z)
        if abs(core) < 0.1:
            # Little florets, set out in a sunflower spiral.
            core -= 0.020 * floret(x, y)
        return min(core, petals(x, y, z))

    seeds = [(0.058 * math.sqrt(n + 0.4) * math.sin(n * 2.39996), 0.058 * math.sqrt(n + 0.4) * math.cos(n * 2.39996)) for n in range(88)]

    def floret(x, y):
        near = min((x - a) ** 2 + (y - middle - b) ** 2 for a, b in seeds)
        return 1.0 - ramp(0.0, 0.052, math.sqrt(near))

    def paint(p, n, sky):
        out = math.hypot(p[0], p[1] - middle)
        if heart(*p) < petals(*p):
            colour = mix((255, 190, 44), (232, 96, 22), ramp(0.10, 0.46, out))
            colour = mix(colour, (204, 78, 16), 0.45 * (1.0 - floret(p[0], p[1])))
            return lit(colour, n, sky, 0.25, 20)
        u, v, _petal = fold(p[0], p[1] - middle, 6)
        colour = mix((214, 214, 160), (255, 253, 240), ramp(0.45, 0.95, out))
        vein = 0.5 + 0.5 * math.cos(u / max(v, 0.2) * 34)
        colour = mix(colour, (222, 220, 188), 0.35 * vein * (1.0 - ramp(0.7, 1.2, v)))
        return lit(colour, n, sky, 0.3, 20)

    return sculpt(field, paint, (-1.56, -0.06, -0.52), (1.56, 3.06, 0.52), 0.027)


def music():
    def head(x, y, z, cx, cy):
        s, c = math.sin(0.20), math.cos(0.20)
        u, v = x - cx, y - cy
        return egg(u * c + v * s, v * c - u * s, z, 0.49, 0.31, 0.30)

    def flat(x, y):
        stems = min(slab(x, y, -0.20, 1.32, -0.20, 2.80, 0.105), slab(x, y, 1.00, 0.42, 1.00, 2.02, 0.105))
        beams = min(slab(x, y, -0.20, 2.70, 1.06, 1.89, 0.115), slab(x, y, -0.18, 2.36, 1.04, 1.575, 0.09))
        return blend(stems, beams, 0.05)

    def field(x, y, z):
        frame = thick(flat(x, y), z, 0.17, 0.07)
        return blend(frame, min(head(x, y, z, -0.575, 1.24), head(x, y, z, 0.625, 0.34)), 0.16)

    def paint(p, n, sky):
        colour = mix((92, 100, 214), (166, 176, 255), ramp(0.3, 0.98, abs(n[2])))
        return lit(colour, n, sky, 0.75, 22)

    return sculpt(field, paint, (-1.25, -0.10, -0.40), (1.30, 3.02, 0.40), 0.024)


def snowflake():
    middle = 1.465

    def flat(x, y):
        u, v, _arm = fold(x, y - middle, 6)
        u = abs(u)
        return min(slab(u, v, 0.0, 0.0, 0.0, 1.46, 0.150), slab(u, v, 0.0, 0.69, 0.52, 1.03, 0.130), math.hypot(u, v) - 0.30)

    def field(x, y, z):
        outline = flat(x, y)
        # The middle of every bar stands a little proud, like cut ice.
        return thick(outline, z, 0.20 + 0.05 * ramp(0.02, 0.10, -outline), 0.05) * 0.86

    def paint(p, n, sky):
        inside = ramp(0.015, 0.075, -flat(p[0], p[1])) * ramp(0.45, 0.85, abs(n[2]))
        colour = mix((150, 152, 236), (248, 250, 255), inside)
        return lit(colour, n, sky, 0.45, 20)

    return sculpt(field, paint, (-1.50, -0.10, -0.36), (1.50, 3.04, 0.36), 0.024)


def zzz():
    letters = [(-0.94, 0.58, 7.0, 0.96), (0.03, 0.84, -5.0, 0.96), (0.96, 0.69, -6.0, 0.92)]

    shape = [(-0.47, 0.54), (0.49, 0.54), (0.49, 0.23), (0.03, -0.23), (0.47, -0.23), (0.47, -0.54), (-0.49, -0.54), (-0.49, -0.23), (-0.03, 0.23), (-0.47, 0.23)]

    def letter(x, y):
        """Distance to the outline of a Z, all in one piece."""
        near, inside = 9.0, False
        for (ax, ay), (bx, by) in zip(shape, shape[1:] + shape[:1]):
            near = min(near, segment(x, y, ax, ay, bx, by)[0])
            if (ay > y) != (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax:
                inside = not inside
        return -near if inside else near

    def flat(x, y):
        near = 9.0
        for cx, cy, turn, size in letters:
            s, c = math.sin(math.radians(turn)), math.cos(math.radians(turn))
            u, v = (x - cx) / size, (y - cy) / size
            near = min(near, letter(u * c + v * s, v * c - u * s) * size)
        return near

    def field(x, y, z):
        outline = flat(x, y)
        return thick(outline, z, 0.24 + 0.045 * ramp(0.02, 0.11, -outline), 0.065) * 0.88

    def paint(p, n, sky):
        inside = ramp(0.02, 0.085, -flat(p[0], p[1])) * ramp(0.5, 0.88, abs(n[2]))
        colour = mix((212, 158, 14), (255, 230, 70), inside)
        return lit(colour, n, sky, 0.5, 22)

    return sculpt(field, paint, (-1.64, -0.12, -0.40), (1.64, 1.62, 0.40), 0.023)


TREASURES = {
    "icecream": (icecream, "toontown_central/props/icecream_solid.glb"),
    "starfish": (starfish, "donalds_dock/props/starfish_treasure_solid.glb"),
    "flower": (flower, "daisy_gardens/props/flower_treasure_solid.glb"),
    "music": (music, "minnies_melodyland/props/music_treasure_solid.glb"),
    "snowflake": (snowflake, "the_burrrgh/props/snowflake_treasure_solid.glb"),
    "zzz": (zzz, "donalds_dreamland/props/zzz_treasure_solid.glb"),
    "acorn": (acorn, "acorn_acres/props/acorn_treasure_solid.glb"),
}


def write(path, mesh):
    # The Compatibility renderer shows these colours just as they are stored.
    points, normals, colours, faces = mesh
    wide = len(points) > 65535
    chunks = [
        (b"".join(struct.pack("<3f", *p) for p in points), 34962, 5126, "VEC3", len(points)),
        (b"".join(struct.pack("<3f", *n) for n in normals), 34962, 5126, "VEC3", len(points)),
        (b"".join(struct.pack("<4H", *(round(c * 65535) for c in v), 65535) for v in colours), 34962, 5123, "VEC4", len(points)),
        (b"".join(struct.pack("<3I" if wide else "<3H", *f) for f in faces), 34963, 5125 if wide else 5123, "SCALAR", len(faces) * 3),
    ]
    blob, views, accessors = bytearray(), [], []
    for index, (data, target, kind, shape, count) in enumerate(chunks):
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data), "target": target})
        accessors.append({"bufferView": index, "componentType": kind, "count": count, "type": shape})
        blob += data + b"\0" * (-len(data) % 4)
    accessors[2]["normalized"] = True
    accessors[0]["min"] = [min(p[k] for p in points) for k in range(3)]
    accessors[0]["max"] = [max(p[k] for p in points) for k in range(3)]
    text = json.dumps({
        "asset": {"version": "2.0", "generator": "build_treasures.py"},
        "scene": 0, "scenes": [{"nodes": [0]}],
        "nodes": [{"name": "treasure", "mesh": 0}],
        "meshes": [{"name": "treasure", "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2}, "indices": 3, "material": 0}]}],
        "materials": [{"name": "treasure", "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 1.0}, "extensions": {"KHR_materials_unlit": {}}}],
        "extensionsUsed": ["KHR_materials_unlit"],
        "buffers": [{"byteLength": len(blob)}], "bufferViews": views, "accessors": accessors,
    }, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob))
                     + struct.pack("<I4s", len(text), b"JSON") + text
                     + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))
    return accessors[0]["min"], accessors[0]["max"]


def build(job):
    name, folder = job
    maker, place = TREASURES[name]
    mesh = maker()
    path = Path(folder) / Path(place).name if folder else HOODS / place
    low, high = write(path, mesh)
    # Every face has to look outward or the game will not draw it.
    points, normals, _colours, faces = mesh
    wrong = 0
    for a, b, c in faces:
        n = cross(tuple(q - p for p, q in zip(points[a], points[b])), tuple(q - p for p, q in zip(points[a], points[c])))
        wrong += sum(x * y for x, y in zip(n, normals[a])) < -1e-9
    return f"{name}: {len(faces)} triangles, {path.stat().st_size // 1024} KB, {[round(v, 2) for v in low]} to {[round(v, 2) for v in high]}, {wrong} faces inside out"


def main() -> int:
    args = sys.argv[1:]
    folder = ""
    if "--out" in args:
        at = args.index("--out")
        folder = args[at + 1]
        del args[at:at + 2]
    with ProcessPoolExecutor(max_workers=4) as pool:
        for line in pool.map(build, [(name, folder) for name in (args or TREASURES)]):
            print(line, flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
