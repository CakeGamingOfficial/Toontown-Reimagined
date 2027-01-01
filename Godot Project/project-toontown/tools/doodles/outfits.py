"""Hats, collars and tail bows for doodles, made on the doodle's own shape.

Run it in Blender, with the clips from before they are squeezed:
  blender -b -P tools/doodles/outfits.py -- RAW_BIN OUT [WORD ...]
Here the doodle faces -Y and up is +Z. The models are written in the doodle's own space.
"""
import math
import sys
from pathlib import Path

import numpy as np
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "accessories"))
sys.path.insert(0, str(ROOT / "tools" / "doodles"))
import kit  # noqa: E402
from doodle_neck import BODY, HUB, around, neck  # noqa: E402
from kit import add, ball, blob, box, dome, lathe, mix, ring, slab, tube  # noqa: E402

GOLD, GOLD2, INK = "#ffc62e", "#c98512", "#2b2340"
words = sys.argv[sys.argv.index("--") + 1:]
OUT, ONLY = Path(words[1]).resolve(), words[2:]


def strap(paint, high=0.045, thick=0.026, out=0.024, n=64):
    spots = around(out, 0.0, n)
    verts, faces, uvs = [], [], []
    for s in spots:
        o = Vector((s.x - HUB.x, s.y - HUB.y, 0)).normalized()
        for a, b in ((-0.03, -high), (thick * 0.7, -high), (thick, -high * 0.6), (thick, high * 0.6), (thick * 0.7, high), (-0.03, high)):
            verts.append(s + o * a + Vector((0, 0, b)))
    for i in range(n):
        j = (i + 1) % n
        for k in range(5):
            faces.append([i * 6 + k, j * 6 + k, j * 6 + k + 1, i * 6 + k + 1])
            uvs.append([(i / n, k / 5), ((i + 1) / n, k / 5), ((i + 1) / n, (k + 1) / 5), (i / n, (k + 1) / 5)])
    add(verts, faces, paint, uvs)


def chest(out=0.05, down=0.0):
    """Where a tag hangs."""
    spot = neck(0.0)
    hit = BODY.ray_cast(Vector((0, -2, spot.z - down)), Vector((0, 1, 0)), 3.0)
    return Vector((0, (hit[0].y if hit[0] is not None else spot.y) - out, spot.z - down))


def star(r, inner=0.48, tips=5):
    return [(math.sin(math.pi * i / tips) * r * (1 if i % 2 == 0 else inner), math.cos(math.pi * i / tips) * r * (1 if i % 2 == 0 else inner)) for i in range(tips * 2)][::-1]


def heart(r, n=32):
    found = []
    for i in range(n):
        t = -2 * math.pi * i / n
        found.append((r * math.sin(t) ** 3, r * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 16))
    return found


def bone_shape(r):
    found = []
    for hub_x, hub_y, start, end in ((r, r * .32, -60, 190), (-r, r * .32, -10, 240), (-r, -r * .32, 120, 370), (r, -r * .32, 170, 420)):
        for i in range(9):
            a = math.radians(start + (end - start) * i / 8)
            found.append((hub_x + math.cos(a) * r * .42, hub_y + math.sin(a) * r * .42))
    return found


def bow(size, paint, knot, at, rot=(0, 0, 0), tails=True):
    """Two puffed loops and a knot, facing -Y."""
    for side in (-1, 1):
        verts, faces, uvs = [], [], []
        rows, cols = 12, 14
        for i in range(rows + 1):
            t = i / rows
            wide = 0.16 + 0.5 * math.sin(math.pi * min(t * 1.12, 1) * .62) ** 1.3
            deep = 0.10 + 0.24 * math.sin(math.pi * t) ** .8
            if i == rows:
                wide *= .78
                deep = .05
            for c in range(cols):
                a = 2 * math.pi * c / cols
                crease = 1 - .16 * math.exp(-((abs(math.sin(a)) - 0) / .35) ** 2) * (1 - t)
                verts.append((side * (0.1 + t * 1.0) * size, math.cos(a) * deep * size * crease, (math.sin(a) * wide + .08 * t) * size))
        for i in range(rows):
            for c in range(cols):
                d = (c + 1) % cols
                q = [i * cols + c, (i + 1) * cols + c, (i + 1) * cols + d, i * cols + d]
                uv = [(i / rows, c / cols), ((i + 1) / rows, c / cols), ((i + 1) / rows, (c + 1) / cols), (i / rows, (c + 1) / cols)]
                faces.append(q if side < 0 else q[::-1])
                uvs.append(uv if side < 0 else uv[::-1])
        last = [rows * cols + c for c in range(cols)]
        faces.append(last[::-1] if side < 0 else last)
        uvs.append([(1, .5)] * cols)
        add(verts, faces, paint, uvs, at=at, rot=rot)
        if tails:
            o = slab([(-.14 * size, 0), (.0, -.95 * size), (.16 * size, -.78 * size), (.34 * size, -.98 * size), (.16 * size, 0)][::1], .05 * size, paint)
            o.data.transform(Matrix.Rotation(math.radians(90), 4, "X"))
            if side < 0:
                o.data.transform(Matrix.Scale(-1, 4, (1, 0, 0)))
                o.data.flip_normals()
            o.data.transform(Matrix.Translation(at) @ Matrix.Rotation(math.radians(rot[2]), 4, "Z") @ Matrix.Rotation(math.radians(rot[1]), 4, "Y") @ Matrix.Rotation(math.radians(rot[0]), 4, "X") @ Matrix.Rotation(side * .32, 4, "Y") @ Matrix.Translation((.04 * size, 0, -.02 * size)))
    ball((.2 * size, .2 * size, .24 * size), knot, at=at, rot=rot)


def dots(base, dot, n=4, m=10):
    """n rows along the piece and m around it."""
    return lambda u, v: mix(base, ((((u * n) % 1 - .5) ** 2 + ((v * m + (np.floor(u * n) % 2) * .5) % 1 - .5) ** 2) < .07, dot))


def stripes(*colors, n=10, slant=0.0):
    return lambda u, v: mix(colors[0], *[(np.floor((u + v * slant) * n) % len(colors) == i, c) for i, c in enumerate(colors) if i])


def rainbow(u, v):
    return mix("#ff4f5e", *[(u > i / 6, c) for i, c in enumerate(["#ff9a2e", "#ffdf3d", "#4fd06a", "#3fa9ff", "#a66bf0"], 1)])


def plaid(u, v):
    a, b = (u * 5) % 1, (v * 5) % 1
    return mix("#d8353f", (a < .36, "#a8202f"), (b < .36, "#a8202f"), ((a < .36) & (b < .36), "#741428"), (abs(a - .68) < .04, "#ffe08a"), (abs(b - .68) < .04, "#ffe08a"))


# The head comes to a soft point. A hat sits over it between the ears.
SEAT = Vector((0.0, 0.02, 1.80))
LEAN = (4, 0, 0)


def hat(*parts):
    """Hats are made with their brim at the origin."""
    place = Matrix.Translation(SEAT) @ Matrix.Rotation(math.radians(-6), 4, "X")
    for part in kit.PARTS:
        part.data.transform(place)


def party():
    lathe([(.185, -.03), (.19, -.01), (.1, .22), (.0, .46)], lambda u, v: mix("#ff5fa2", (((u * 3 + v * 2) % 1) < .33, "#ffd93b"), ((((u * 3 + v * 2) % 1) > .33) & (((u * 3 + v * 2) % 1) < .66), "#3fb8ff")), 32)
    ring(.187, .022, "#ffffff", 32)
    for i in range(14):
        a = i * 2.4
        ball(.045, ["#ffffff", "#ffe56b", "#ff9fcb"][i % 3], 8, 6, at=(math.cos(a) * .04, math.sin(a) * .04, .45 + (i % 4) * .016))
    hat()


def propeller():
    colors = ["#ff4b4b", "#ffd433", "#3fa9ff", "#4fd06a"]
    dome(.215, .2, lambda u, v: mix(colors[0], *[(np.floor(u * 8) % 4 == i, c) for i, c in enumerate(colors) if i]), 32, z=-.02)
    ring(.213, .018, "#2f62d8", 32, at=(0, 0, -.02))
    slab(blob(28, lambda a: .2), .022, "#2f62d8", at=(0, -.15, -.035), scale=(.95, .9, 1))
    tube([(0, 0, .16), (0, 0, .27)], .014, "#dfe3ee")
    for side in (-1, 1):
        slab([(x * side, y) for x, y in (blob(20, lambda a: .085) if 0 else [(.01 + .1 * (1 - math.cos(t)), .042 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 18, endpoint=False)])][::-side], .014, "#ff4b4b" if side > 0 else "#ffd433", at=(0, 0, .262), rot=(14 * side, 0, 24))
    ball(.026, GOLD, at=(0, 0, .28))
    hat()


def top_hat():
    lathe([(.0, 0), (.3, .0), (.315, .012), (.3, .026), (.19, .02), (.172, .06), (.168, .2), (.2, .36), (.195, .378), (.0, .378)], "#3a2f58", 36)
    lathe([(.178, .035), (.181, .04), (.176, .105), (.172, .11)], "#ff4b6b", 36)
    hat()


def crown():
    n = 48
    verts, faces, uvs = [], [], []
    for i in range(n):
        a = 2 * math.pi * i / n
        tall = .12 + .13 * abs(1 - ((i / n * 6) % 1) * 2) ** 1.1
        for r, z in ((.19, -.03), (.2 + tall * .22, tall), (.182 + tall * .22, tall - .004), (.172, -.03)):
            verts.append((math.cos(a) * r, math.sin(a) * r, z))
    for i in range(n):
        j = (i + 1) % n
        for k in range(4):
            faces.append([i * 4 + k, j * 4 + k, j * 4 + (k + 1) % 4, i * 4 + (k + 1) % 4])
            uvs.append([(0, 0)] * 4)
    add(verts, faces, GOLD, uvs)
    ring(.192, .022, GOLD2, 36, at=(0, 0, -.02))
    for i in range(6):
        a = 2 * math.pi * i / 6
        ball(.03, ["#ff3f6c", "#3fa9ff", "#4fd06a"][i % 3], 10, 6, at=(math.cos(a) * .258, math.sin(a) * .258, .262))
        b = a + math.pi / 6
        ball((.03, .03, .04), ["#8b5cf6", "#ff3f6c", "#3fa9ff"][i % 3], 10, 6, at=(math.cos(b) * .215, math.sin(b) * .215, .055))
    dome(.18, .17, "#c22a4a", 28, z=-.01)
    hat()


def straw():
    weave = lambda u, v: mix("#f3cf6d", ((np.floor(u * 60) + np.floor(v * 34)) % 2 == 0, "#e3b64e"))
    lathe([(.0, .01), (.2, .0), (.34, -.035), (.35, -.025), (.34, -.01), (.2, .028), (.182, .05), (.17, .14), (.12, .19), (.0, .2)], weave, 40)
    lathe([(.192, .03), (.194, .035), (.186, .085), (.18, .09)], "#ff5f5f", 36)
    for i in range(5):
        a = 2 * math.pi * i / 5
        ball((.032, .016, .032), "#ffffff", 8, 6, at=(.13 + math.cos(a) * .036, -.145, .07 + math.sin(a) * .036), rot=(0, 0, 40))
    ball(.02, "#ffd433", 8, 6, at=(.136, -.158, .07))
    hat()


def wizard():
    spots = lambda u, v: mix("#5a3fc4", ((((u * 9) % 1 - .5) ** 2 + ((v * 7 + (np.floor(u * 9) % 3) * .37) % 1 - .5) ** 2) < .035, "#ffe56b"))
    lathe([(.0, .0), (.33, -.02), (.34, -.008), (.33, .008), (.2, .02), (.17, .09), (.125, .22), (.075, .34)], spots, 36)
    tube([(0, 0, .32), (0, .012, .41), (0, .05, .48), (0, .11, .51)], [.078, .05, .03, .008], spots, 16)
    lathe([(.196, .024), (.2, .03), (.182, .09), (.176, .094)], GOLD, 36)
    hat()
    ball(.03, GOLD, at=SEAT + Vector((0, .17, .49)))


def cowboy():
    def curl(a, t):
        return 1 + (.16 * abs(math.sin(a)) if 0.12 < t < .5 else 0), 0
    lathe([(.0, .0), (.2, .0), (.33, .0), (.345, .012), (.33, .025), (.2, .025), (.178, .06), (.172, .16), (.15, .215), (.0, .2)], "#b06a34", 40)
    for part in kit.PARTS:
        for v in part.data.vertices:
            far = math.hypot(v.co.x, v.co.y)
            if far > .2:
                v.co.z += (abs(v.co.x) / .345) ** 2 * .13 * (far - .2) / .145 - (abs(v.co.y) / .345) ** 2 * .04 * (far - .2) / .145
            elif v.co.z > .15:
                v.co.z -= .05 * max(0, 1 - abs(v.co.x) / .07)
    lathe([(.186, .032), (.189, .038), (.182, .085), (.178, .09)], "#5d2f1d", 36)
    o = slab(star(.05), .016, GOLD)
    o.data.transform(Matrix.Translation((0, -.186, .068)) @ Matrix.Rotation(math.radians(86), 4, "X"))
    kit.PARTS[-2].data.transform(Matrix.Translation((0, -.186, .068)) @ Matrix.Rotation(math.radians(86), 4, "X"))
    hat()


def pirate():
    dome(.19, .21, "#2f2a45", 32, z=-.01)
    for paint, out, high in ((GOLD, .0, .235), ("#3b3558", .012, .212)):
        for side in (-1, 1):
            verts, faces, uvs = [], [], []
            n = 20
            for i in range(n + 1):
                x = -1 + 2 * i / n
                tall = high * (.45 + .55 * math.cos(x * math.pi * .5) ** .8)
                y = side * (.235 * math.sqrt(max(0, 1 - (x * .98) ** 2)) + .005 + out)
                verts += [(x * .31, y * .86, -.035), (x * .33, y * 1.06, tall - .035), (x * .30, y * .83, -.035), (x * .32, y * 1.03, tall - .035)]
            for i in range(n):
                a, b = i * 4, i * 4 + 4
                front_side, back_side, top_side = [a, b, b + 1, a + 1], [a + 3, b + 3, b + 2, a + 2], [a + 1, b + 1, b + 3, a + 3]
                faces += [q if side < 0 else q[::-1] for q in (front_side, back_side, top_side)]
                uvs += [[(i / n, 0), ((i + 1) / n, 0), ((i + 1) / n, 1), (i / n, 1)]] * 3
            add(verts, faces, paint, uvs)
    front = Vector((0, -.262, .065))
    ball((.05, .02, .046), "#ffffff", 14, 8, at=front)
    ball((.028, .018, .022), "#ffffff", 10, 6, at=front + Vector((0, -.002, -.042)))
    for side in (-1, 1):
        ball(.013, INK, 8, 6, at=front + Vector((side * .019, -.019, -.004)))
        tube([front + Vector((side * .065, .004, -.085)), front + Vector((-side * .065, .004, -.035))], .009, "#ffffff", 6)
    hat()


def flowers():
    tube([(math.cos(a) * .195, math.sin(a) * .195, .012 * math.sin(a * 5)) for a in np.linspace(0, 2 * math.pi, 41)], .02, "#4f9f3c", 8, caps=False)
    for i in range(10):
        a = 2 * math.pi * i / 10 - math.pi / 2
        hub = Vector((math.cos(a) * .208, math.sin(a) * .208, .018))
        out = Vector((math.cos(a), math.sin(a), .5)).normalized()
        turn = out.to_track_quat("Z", "Y").to_matrix().to_4x4()
        before = len(kit.PARTS)
        big = 1.0 if i % 2 == 0 else .74
        for p in range(5):
            b = 2 * math.pi * p / 5
            ball((.03 * big, .024 * big, .014), ["#ff8fc0", "#ffffff", "#ffd95c", "#b58cff", "#ff9d5c"][i % 5], 8, 6, at=(math.cos(b) * .036 * big, math.sin(b) * .036 * big, 0), rot=(0, 0, math.degrees(b)))
        ball(.02 * big, "#ffb31a" if i % 5 != 2 else "#ff7a3d", 8, 6, at=(0, 0, .012))
        for part in kit.PARTS[before:]:
            part.data.transform(Matrix.Translation(hub) @ turn)
    hat()


def head_bow():
    bow(.2, dots("#ff5fa2", "#ffffff"), "#e0397f", (0, 0, 0), tails=False)
    for part in kit.PARTS:
        part.data.transform(Matrix.Translation((.0, -.035, 1.925)) @ Matrix.Rotation(math.radians(-22), 4, "X"))


def buckle(tag=True):
    spot = neck(math.pi) + Vector((0, .03, 0))
    box(.1, .02, .1, GOLD, .02, at=spot)
    box(.055, .026, .055, INK, .0, at=spot)
    if tag:
        ring(.022, .006, GOLD2, 14, 6, at=chest(.05, .05), rot=(90, 0, 0))


def hang(outline, paint, thick=.022, down=.12, edge=None):
    at = chest(.04, down)
    before = len(kit.PARTS)
    slab(outline, thick, paint, .12, edge)
    for part in kit.PARTS[before:]:
        part.data.transform(Matrix.Translation(at) @ Matrix.Rotation(math.radians(82), 4, "X"))


def red_collar():
    strap("#e83a3a")
    buckle()
    hang(blob(28, lambda a: .068), GOLD, edge=GOLD2)
    hang(star(.038), "#fff3b8", .034)


def bone_collar():
    strap(dots("#2f86e8", "#ffffff", 26, 2))
    buckle()
    hang(bone_shape(.062), "#ffffff", .03, edge="#d5dbe8")


def bell():
    strap("#2fa65a")
    buckle(False)
    at = chest(.075, .1)
    ball(.072, GOLD, 20, 12, at=at)
    ring(.072, .009, GOLD2, 20, 6, at=at)
    ball(.018, INK, 8, 6, at=at + Vector((0, -.058, -.036)))
    ring(.024, .008, GOLD2, 12, 6, at=at + Vector((0, .01, .076)), rot=(90, 0, 0))


def studs():
    strap("#33294a", .05)
    buckle(False)
    spots = around(.032, 0, 48)
    for i, s in enumerate(spots):
        if i % 4 == 0 and i != 24:
            o = Vector((s.x - HUB.x, s.y - HUB.y, 0)).normalized()
            quat = o.to_track_quat("Z", "Y")
            part = lathe([(.03, 0), (.022, .03), (.0, .062)], "#e7ebf5", 10)
            part.data.transform(Matrix.Translation(s) @ quat.to_matrix().to_4x4())


def heart_collar():
    strap("#ff86b8")
    buckle()
    hang(heart(.07), "#ff2f5e", .032, .125, edge="#c21843")


def star_collar():
    strap(lambda u, v: mix("#3a2a86", ((((u * 26) % 1 - .5) ** 2 + ((v * 2 + (np.floor(u * 26) % 2) * .5) % 1 - .5) ** 2) < .05, "#ffe56b")))
    buckle()
    hang(star(.088, .5), GOLD, .034, .13, edge=GOLD2)


def bandana():
    print_of = lambda u, v: mix("#e23b3b", ((((u * 8) % 1 - .5) ** 2 + ((v * 8) % 1 - .5) ** 2) < .05, "#ffffff"))
    strap("#e23b3b", .04)
    n, rows = 24, 8
    verts, faces, uvs = [], [], []
    for r in range(rows + 1):
        t = r / rows
        for i in range(n + 1):
            x = (i / n * 2 - 1) * (1 - t)
            z_low = .3 * t
            spot = neck(x * .95)
            hit = BODY.ray_cast(Vector((spot.x * (1 - .05 * t), -2, spot.z - z_low + .03)), Vector((0, 1, 0)), 4.0)
            y = (hit[0].y if hit[0] is not None else spot.y) - .035 - .02 * t
            verts.append((spot.x, min(y, spot.y + .0), spot.z - z_low + .03))
    for r in range(rows):
        for i in range(n):
            q = [r * (n + 1) + i, (r + 1) * (n + 1) + i, (r + 1) * (n + 1) + i + 1, r * (n + 1) + i + 1]
            uv = [(.5 + (verts[k][0]) * 1.2, .5 + (verts[k][2] - 1.1) * 1.2) for k in q]
            faces.append(q)
            uvs.append(uv)
    add(verts, faces, print_of, uvs)
    knot = neck(math.pi) + Vector((0, .04, 0))
    ball(.05, "#c42d2d", at=knot)
    for side in (-1, 1):
        ball((.085, .022, .04), print_of, at=knot + Vector((side * .09, .01, -.03)), rot=(0, side * 25, 0))


def lei():
    spots = around(.03, .01, 48)
    for i, s in enumerate(spots):
        if i % 2:
            continue
        o = Vector((s.x - HUB.x, s.y - HUB.y, 0)).normalized()
        turn = (o + Vector((0, 0, .25 if i % 4 else -.25))).to_track_quat("Z", "Y").to_matrix().to_4x4()
        before = len(kit.PARTS)
        color = ["#ff6fae", "#ffd43b", "#ffffff", "#ff8a3d"][(i // 2) % 4]
        for p in range(5):
            b = 2 * math.pi * p / 5
            ball((.04, .03, .016), color, 8, 5, at=(math.cos(b) * .042, math.sin(b) * .042, 0), rot=(0, 0, math.degrees(b)))
        ball(.022, "#ffb31a" if color != "#ffd43b" else "#ff7a3d", 8, 5, at=(0, 0, .014))
        for part in kit.PARTS[before:]:
            part.data.transform(Matrix.Translation(s) @ turn)


def bow_tie():
    strap("#ffffff", .03)
    at = chest(.075, .02)
    bow(.17, stripes("#3f6fe8", "#ffffff", n=8, slant=.0), "#2a4fc0", at, tails=False)


def dealer():
    """The card dealer's visor. Only the slot machine gives it."""
    ring(.205, .03, "#26232f", 36, 8, at=(0, 0, .06), scale=(1, 1, 1.7))
    ring(.212, .018, GOLD, 36, 6, at=(0, 0, .012), scale=(1, 1, .8))
    n, verts, faces, uvs = 20, [], [], []
    for lift in (0, .016):
        for i in range(n + 1):
            t = math.pi + math.pi * i / n
            verts += [(.25 * math.cos(t), .02 + .40 * math.sin(t), lift + .03 + .05 * math.sin(t)), (.205 * math.cos(t), .02 + .205 * math.sin(t), lift + .05)]
    m = 2 * (n + 1)
    for i in range(n):
        a = 2 * i
        faces += [[m + a, m + a + 2, m + a + 3, m + a + 1], [a, a + 1, a + 3, a + 2], [a, a + 2, m + a + 2, m + a]]
        uvs += [[(0, 0), (0, 0), (1, 1), (1, 1)]] * 2 + [[(0, 0)] * 4]
    add(verts, faces, lambda u, v: mix("#2fae62", (v > .9, "#1d8748"), (v < .08, "#1d8748"), ((v > .3) & (v < .42), "#6fdc94")), uvs)
    before = len(kit.PARTS)
    lathe([(0, 0), (.062, 0), (.064, .006), (.064, .018), (.062, .024), (0, .024)], lambda u, v: mix("#e5343f", ((u * 8 % 1) < .35, "#ffffff")), 24)
    for part in kit.PARTS[before:]:
        part.data.transform(Matrix.Translation((0, -.225, .085)) @ Matrix.Rotation(math.pi / 2, 4, "X"))
    hat()


def chip_collar():
    """Also only from the slot machine."""
    strap("#26232f")
    buckle()
    hang(blob(28, lambda a: .092), lambda u, v: mix("#e5343f", ((np.arctan2(v - .5, u - .5) / (2 * math.pi) * 8 % 1) < .4, "#ffffff"), (np.hypot(u - .5, v - .5) < .34, "#a3162a"), (np.hypot(u - .5, v - .5) < .29, "#fff6e0")), .03, .14, edge="#c52535")
    hang(heart(.034), "#e5343f", .042, .14)


def tail_bow(paint, knot, size=.25):
    bow(size, paint, knot, (0, 0, 0))
    hit = BODY.ray_cast(Vector((0, .70, 3)), Vector((0, 0, -1)), 4.0)
    top = hit[0] if hit[0] is not None else Vector((0, .7, 1.2))
    # It faces back and up, so it shows from behind and from above.
    for part in kit.PARTS:
        part.data.transform(Matrix.Translation(top + Vector((0, .03, -.005))) @ Matrix.Rotation(math.pi, 4, "Z") @ Matrix.Rotation(math.radians(-38), 4, "X"))


THINGS = {
    "hat_party": party, "hat_bow": head_bow, "hat_straw": straw, "hat_flowers": flowers, "hat_propeller": propeller,
    "hat_cowboy": cowboy, "hat_top": top_hat, "hat_pirate": pirate, "hat_wizard": wizard, "hat_crown": crown,
    "collar_red": red_collar, "collar_bone": bone_collar, "collar_bell": bell, "collar_bow_tie": bow_tie,
    "collar_bandana": bandana, "collar_heart": heart_collar, "collar_studs": studs, "collar_lei": lei, "collar_star": star_collar,
    "bow_pink": lambda: tail_bow("#ff86b8", "#e85494"), "bow_dots": lambda: tail_bow(dots("#3fa9ff", "#ffffff"), "#1f7fd8"),
    "bow_stripes": lambda: tail_bow(stripes("#ffd43b", "#ff8a3d", n=10), "#e86a1f"), "bow_plaid": lambda: tail_bow(plaid, "#a8202f"),
    "bow_rainbow": lambda: tail_bow(rainbow, "#a66bf0"), "bow_gold": lambda: tail_bow(GOLD, GOLD2, .28),
    "hat_dealer": dealer, "collar_chip": chip_collar,
}
OUT.mkdir(parents=True, exist_ok=True)
for name, make in THINGS.items():
    if ONLY and name not in ONLY:
        continue
    kit.start()
    make()
    # To the doodle's own space: it faces -Z and up is +Y.
    for part in kit.PARTS:
        part.data.transform(Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1))))
    kit.finish(name, str(OUT), 256, sun=(.35, .8, -.55))
