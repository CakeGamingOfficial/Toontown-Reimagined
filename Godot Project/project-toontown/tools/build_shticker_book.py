"""Builds the Shticker Book a Toon holds, to match the book on the screen.

Two halves hang from the original's joints, so the original animation still opens it.
Run from the project folder: python tools/build_shticker_book.py
"""
import json
import math
import struct
import time
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
FONT = ROOT.parent.parent / "launcher" / "assets" / "LilitaOne.ttf"
OUT = ROOT / "assets" / "props" / "shticker_book.glb"
PICTURE = "shticker_book_0.png"
SIZE = 1024
NAVY = (42, 32, 80, 255)
GOLD = (255, 204, 56, 255)

# How big a half is. X runs from the spine at 0 out to the free edge.
WIDE, HALF_TALL = 0.905, 0.655
PAGE_WIDE, PAGE_TALL = 0.86, 0.61
PAGES, COVER = 0.062, 0.028

# Where each picture sits in the sheet, in its pixels.
FRONT = (4, 4, 484, 694)
BACK = (496, 4, 976, 694)
PAGE = (4, 706, 232, 1020)
EDGE = (244, 706, 564, 766)
RIM = (244, 780, 564, 820)
RIBBON = (580, 706, 640, 946)


def fade(size, top, bottom):
    strip = Image.new("RGB", (1, size[1]))
    for y in range(size[1]):
        t = y / max(size[1] - 1, 1)
        strip.putpixel((0, y), tuple(int(a + (b - a) * t) for a, b in zip(top, bottom)))
    return strip.resize(size).convert("RGBA")


def cover(size, mark):
    k = 3
    w, h = size[0] * k, size[1] * k
    art = fade((w, h), (74, 160, 250), (26, 84, 196))
    draw = ImageDraw.Draw(art)
    # A soft shine across the top.
    shine = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    pen = ImageDraw.Draw(shine)
    pen.polygon([(w * 0.12, h * 0.5), (w * 0.3, h * 0.5), (w * 0.72, 0), (w * 0.54, 0)], fill=(255, 255, 255, 38))
    pen.polygon([(w * 0.36, h * 0.5), (w * 0.41, h * 0.5), (w * 0.83, 0), (w * 0.78, 0)], fill=(255, 255, 255, 38))
    art.alpha_composite(shine)
    if mark:
        box = [w * 0.14, h * 0.2, w * 0.86, h * 0.8]
        draw.ellipse(box, fill=(98, 178, 255, 255), outline=(24, 72, 176, 255), width=int(w * 0.018))
        font = ImageFont.truetype(str(FONT), int(h * 0.5))
        ink = int(w * 0.04)
        x0, y0, x1, y1 = draw.textbbox((0, 0), "?", font=font, stroke_width=ink)
        at = ((w - x0 - x1) / 2, (h - y0 - y1) / 2)
        draw.text(at, "?", font=font, fill=GOLD, stroke_width=ink, stroke_fill=NAVY)
        draw.text((at[0] - w * 0.006, at[1] - w * 0.008), "?", font=font, fill=(255, 224, 98, 255))
    corner, edge = w * 0.24, int(w * 0.02)
    for sx in (0, 1):
        for sy in (0, 1):
            def spot(x, y):
                return (w - x if sx else x, h - y if sy else y)
            draw.polygon([spot(0, 0), spot(corner, 0), spot(0, corner)], fill=GOLD)
            draw.polygon([spot(0, 0), spot(corner * 0.62, 0), spot(0, corner * 0.62)], fill=(255, 230, 130, 255))
            draw.line([spot(corner, 0), spot(0, corner)], fill=NAVY, width=edge)
    draw.rectangle([0, 0, w - 1, h - 1], outline=NAVY, width=int(w * 0.03))
    return art.resize(size, Image.LANCZOS)


def sheet():
    art = Image.new("RGBA", (SIZE, SIZE), (42, 100, 210, 255))

    def put(box, picture):
        # The edges run over a little, so far-off sizes do not bleed.
        x, y, x1, y1 = box
        art.paste(picture.resize((x1 - x + 8, y1 - y + 8)), (x - 4, y - 4))
        art.paste(picture, (x, y))

    put(FRONT, cover((FRONT[2] - FRONT[0], FRONT[3] - FRONT[1]), True))
    put(BACK, cover((BACK[2] - BACK[0], BACK[3] - BACK[1]), False))
    size = (PAGE[2] - PAGE[0], PAGE[3] - PAGE[1])
    page = fade(size, (255, 253, 246), (255, 246, 224))
    pen = ImageDraw.Draw(page)
    # Darker by the spine, which is on the right.
    for x in range(size[0]):
        near = max(0.0, 1.0 - (size[0] - x) / (size[0] * 0.28)) ** 2
        for y in (0,):
            pen.line([(x, 0), (x, size[1])], fill=tuple(int(c * (1 - 0.18 * near)) for c in (255, 250, 236)) + (255,))
    put(PAGE, page)
    size = (EDGE[2] - EDGE[0], EDGE[3] - EDGE[1])
    edge = Image.new("RGBA", size, (255, 248, 228, 255))
    pen = ImageDraw.Draw(edge)
    for y in range(6, size[1], 12):
        pen.line([(0, y), (size[0], y)], fill=(206, 192, 164, 255), width=3)
    put(EDGE, edge)
    put(RIM, Image.new("RGBA", (RIM[2] - RIM[0], RIM[3] - RIM[1]), NAVY))
    size = (RIBBON[2] - RIBBON[0], RIBBON[3] - RIBBON[1])
    ribbon = Image.new("RGBA", size, (232, 60, 66, 255))
    pen = ImageDraw.Draw(ribbon)
    pen.rectangle([size[0] * 0.12, 0, size[0] * 0.4, size[1]], fill=(255, 112, 108, 255))
    put(RIBBON, ribbon)
    return art.convert("RGB")


class Shape:
    def __init__(self):
        self.points, self.normals, self.uvs = [], [], []

    def quad(self, corners, box, turned=False):
        """Corners go around the face the way it is seen: top left, top right, bottom right, bottom left."""
        a, b, c, d = corners
        across = [b[i] - a[i] for i in range(3)]
        down = [d[i] - a[i] for i in range(3)]
        n = [down[1] * across[2] - down[2] * across[1], down[2] * across[0] - down[0] * across[2], down[0] * across[1] - down[1] * across[0]]
        size = math.sqrt(sum(v * v for v in n))
        n = tuple(v / size for v in n)
        x0, y0, x1, y1 = [v / SIZE for v in box]
        uv = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
        # Counterclockwise from outside.
        for i in (0, 3, 2, 0, 2, 1):
            self.points.append(corners[i])
            self.normals.append(n)
            self.uvs.append(uv[i])

    def tri(self, corners, box):
        self.quad([corners[0], corners[1], corners[2], corners[2]], box)


def half(side, front):
    """side is which way along Z the cover lies. The pages open at Z 0."""
    s = Shape()
    w, t = WIDE, HALF_TALL
    inner, outer = PAGES * side, (PAGES + COVER) * side

    def face(z, x0, x1, y0, y1, box, out):
        # Seen from the out side of Z, with +Y up.
        left, right = (x0, x1) if out > 0 else (x1, x0)
        s.quad([(left, y1, z), (right, y1, z), (right, y0, z), (left, y0, z)], box)

    # In the hand, -Y is up. The cover is turned to match.
    art = FRONT if front else BACK
    face(outer, -w, 0.0, -t, t, (art[2], art[3], art[0], art[1]), side)
    face(inner, -w, 0.0, -t, t, RIM, -side)
    face(0.0, -PAGE_WIDE, 0.0, -PAGE_TALL, PAGE_TALL, (PAGE[0], PAGE[3], PAGE[2], PAGE[1]) if side > 0 else (PAGE[2], PAGE[3], PAGE[0], PAGE[1]), -side)

    def wall(x0, y0, x1, y1, za, zb, box, out):
        # A strip from one point to another, standing between two depths.
        quad = [(x0, y0, zb), (x1, y1, zb), (x1, y1, za), (x0, y0, za)]
        across = (x1 - x0, y1 - y0)
        tall = za - zb
        n = (-across[1] * -tall, across[0] * -tall)
        if n[0] * out[0] + n[1] * out[1] > 0:
            quad = [quad[1], quad[0], quad[3], quad[2]]
        s.quad(quad, box)

    around = [((-w, -t), (0, -t), (0, -1)), ((-w, t), (0, t), (0, 1)), ((-w, -t), (-w, t), (-1, 0)), ((0, -t), (0, t), (1, 0))]
    for a, b, out in around:
        wall(a[0], a[1], b[0], b[1], inner, outer, RIM, out)
    pw, pt = PAGE_WIDE, PAGE_TALL
    around = [((-pw, -pt), (0, -pt), (0, -1)), ((-pw, pt), (0, pt), (0, 1)), ((-pw, -pt), (-pw, pt), (-1, 0))]
    for a, b, out in around:
        wall(a[0], a[1], b[0], b[1], 0.0, inner, EDGE, out)
    # The spine, a little rounder than the pages.
    wall(0.0, -t, 0.0, t, 0.0, inner, (BACK[0] + 200, BACK[1] + 300, BACK[0] + 230, BACK[1] + 330), (1, 0))
    if not front:
        # The ribbon hangs out of the bottom, with a notch cut in its end.
        z, x, r = side * 0.004 - side * 0.012, -0.3, 0.05
        low, end = HALF_TALL + 0.16, PAGE_TALL - 0.35
        for out in (1, -1):
            for x0, x1 in ((x - r, x), (x, x + r)):
                tip0, tip1 = (low, low - 0.06) if x0 < x - 1e-6 else (low - 0.06, low)
                left, right = ((x0, tip0), (x1, tip1)) if out < 0 else ((x1, tip1), (x0, tip0))
                u0 = RIBBON[0] if x0 < x - 1e-6 else (RIBBON[0] + RIBBON[2]) // 2
                box = (u0, RIBBON[1], u0 + 30, RIBBON[3])
                if out < 0:
                    box = (box[2], box[1], box[0], box[3])
                s.quad([(left[0], end, z), (right[0], end, z), (right[0], right[1], z), (left[0], left[1], z)], box)
    return s


def write(shapes):
    blob, views, accessors, meshes, nodes = b"", [], [], [], [{"name": "book", "children": []}]
    for name, s in shapes:
        ids = []
        for rows, kind in ((s.points, "VEC3"), (s.normals, "VEC3"), (s.uvs, "VEC2")):
            data = b"".join(struct.pack("<%df" % len(r), *r) for r in rows)
            views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data), "target": 34962})
            entry = {"bufferView": len(views) - 1, "componentType": 5126, "count": len(rows), "type": kind}
            if rows is s.points:
                entry["min"] = [min(p[i] for p in rows) for i in range(3)]
                entry["max"] = [max(p[i] for p in rows) for i in range(3)]
            accessors.append(entry)
            ids.append(len(accessors) - 1)
            blob += data
        meshes.append({"name": name + "_mesh", "primitives": [{"attributes": {"POSITION": ids[0], "NORMAL": ids[1], "TEXCOORD_0": ids[2]}, "material": 0}]})
        nodes[0]["children"].append(len(nodes))
        nodes.append({"name": name, "children": [len(nodes) + 1]})
        nodes.append({"name": name + "_half", "mesh": len(meshes) - 1})
    document = {
        "asset": {"version": "2.0", "generator": "build_shticker_book.py"}, "scene": 0,
        "scenes": [{"name": "ShtickerBook", "nodes": [0]}], "nodes": nodes, "meshes": meshes,
        "materials": [{"name": "book", "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0.0, "roughnessFactor": 1.0}}],
        "textures": [{"sampler": 0, "source": 0}], "images": [{"uri": PICTURE}],
        "samplers": [{"magFilter": 9729, "minFilter": 9987, "wrapS": 33071, "wrapT": 33071}],
        "buffers": [{"byteLength": len(blob)}], "bufferViews": views, "accessors": accessors,
    }
    text = json.dumps(document, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    whole = (struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(blob)) + struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(blob), 0x004E4942) + blob)
    # The editor can have the file open for a moment.
    for attempt in range(20):
        try:
            with open(OUT, "r+b" if OUT.exists() else "wb") as file:
                file.write(whole)
                file.truncate()
            return
        except OSError:
            time.sleep(0.25)
    raise RuntimeError("could not write " + OUT.name)


sheet().save(OUT.parent / PICTURE, optimize=True)
write([("joint_front_page", half(1, True)), ("joint_back_page", half(-1, False))])
print("built", OUT.name)
