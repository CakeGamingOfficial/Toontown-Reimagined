"""Draws the finished blueprint for the party in Toon Hall.

    python tools/build_ending_blueprint.py

Writes assets/ending/blueprint_front.png, blueprint_back.png and signature.png. The
signature is white on nothing, so the game can light it up one piece at a time.
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..")
OUT = os.path.join(ROOT, "assets", "ending")
TYPE = os.path.join(ROOT, "assets", "toons", "fonts", "vtRemingtonPortable.ttf")
PEN = "C:/Windows/Fonts/segoescb.ttf"
W, H, Z = 1536, 1024, 2
INK = (226, 243, 255)
rnd = random.Random(8)


def paper(blue, worn):
    im = Image.new("RGB", (W * Z, H * Z), blue)
    d = ImageDraw.Draw(im)
    pale = tuple(int(b + (255 - b) * .16) for b in blue)
    for i in range(0, W, 48):
        d.line([(i * Z, 0), (i * Z, H * Z)], pale, 3 if i % 192 else 5)
    for i in range(16, H, 48):
        d.line([(0, i * Z), (W * Z, i * Z)], pale, 3 if (i - 16) % 192 else 5)
    # Folded, carried around in a pocket, and sat on.
    stain = Image.new("L", im.size, 0)
    s = ImageDraw.Draw(stain)
    for _ in range(26):
        x, y, r = rnd.randrange(W * Z), rnd.randrange(H * Z), rnd.randrange(80, 380)
        s.ellipse([x - r, y - r, x + r, y + r], fill=rnd.randrange(8, worn))
    stain = stain.filter(ImageFilter.GaussianBlur(70))
    return Image.composite(Image.new("RGB", im.size, tuple(int(b * .55) for b in blue)), im, stain)


class Pen:
    def __init__(self, im):
        self.d = ImageDraw.Draw(im)

    def line(self, pts, w=5):
        pts = [(x * Z, y * Z) for x, y in pts]
        self.d.line(pts, INK, w * Z // 2 + 1, joint="curve")
        r = w * Z / 4
        for x, y in (pts[0], pts[-1]):
            self.d.ellipse([x - r, y - r, x + r, y + r], INK)

    def ring(self, x, y, rx, ry=None, w=5, a=0, b=360):
        ry = ry or rx
        n = max(int((b - a) / 5), 8)
        self.line([(x + math.cos(math.radians(a + (b - a) * i / n)) * rx, y + math.sin(math.radians(a + (b - a) * i / n)) * ry) for i in range(n + 1)], w)

    def box(self, x0, y0, x1, y1, w=5):
        self.line([(x0, y0), (x1, y0), (x1, y1), (x0, y1), (x0, y0)], w)

    def gear(self, x, y, r, teeth, w=5):
        pts = []
        for i in range(teeth):
            for k, q in ((0, .8), (.22, 1), (.5, 1), (.72, .8)):
                a = math.tau * (i + k) / teeth
                pts.append((x + math.cos(a) * r * q, y + math.sin(a) * r * q))
        self.line(pts + pts[:1], w)
        self.ring(x, y, r * .5, w=w - 1)
        self.ring(x, y, r * .15, w=w - 1)

    def words(self, x, y, text, size=30, mid=False):
        f = ImageFont.truetype(TYPE, size * Z)
        wide = f.getlength(text)
        self.d.text(((x * Z - wide / 2) if mid else x * Z, y * Z), text, INK, f)

    def arrow(self, a, b, w=4):
        self.line([a, b], w)
        g = math.atan2(b[1] - a[1], b[0] - a[0])
        for s in (2.6, -2.6):
            self.line([b, (b[0] + math.cos(g + s) * 20, b[1] + math.sin(g + s) * 20)], w)


def front():
    im = paper((38, 92, 178), 150)
    p = Pen(im)
    p.box(22, 22, W - 22, H - 22, 7)
    p.box(36, 36, W - 36, H - 36, 3)
    # The machine: a big round head with two horns for ears.
    cx, cy = 768, 430
    p.ring(cx, cy, 210, 190, 8)
    for s in (-1, 1):
        p.line([(cx + s * 196, cy - 60), (cx + s * 262, cy - 96), (cx + s * 420, cy - 262)], 8)
        p.line([(cx + s * 206, cy - 10), (cx + s * 280, cy - 20), (cx + s * 490, cy - 60)], 8)
        p.ring(cx + s * 456, cy - 162, 44, 108, 8)
        p.ring(cx + s * 456, cy - 162, 26, 74, 4)
        for r in (70, 100, 130):
            a = (-28, 28) if s > 0 else (152, 208)
            p.ring(cx + s * 440, cy - 162, r, r, 4, *a)
        # Goggles, looking at the page.
        p.ring(cx + s * 78, cy - 40, 58, w=7)
        p.ring(cx + s * 78, cy - 40, 40, w=4)
        p.gear(cx + s * 78, cy - 40, 24, 8, 4)
        p.line([(cx + s * 134, cy - 120), (cx + s * 40, cy - 104)], 8)
    p.line([(cx - 22, cy - 40), (cx + 22, cy - 40)], 7)
    # A mouth full of tape, trying to smile.
    p.box(cx - 104, cy + 50, cx + 104, cy + 118, 6)
    for i in range(1, 8):
        p.line([(cx - 104 + i * 26, cy + 50), (cx - 104 + i * 26, cy + 118)], 4)
    p.words(cx, cy + 66, "HA HA HA", 34, True)
    p.line([(cx - 18, cy - 190), (cx - 26, cy - 262), (cx + 26, cy - 262), (cx + 18, cy - 190)], 6)
    p.ring(cx, cy - 306, 44, w=6)
    p.line([(cx - 14, cy - 270), (cx - 18, cy - 308), (cx, cy - 292), (cx + 18, cy - 308), (cx + 14, cy - 270)], 4)
    for i in range(7):
        a = math.radians(200 + i * 23.3)
        p.line([(cx + math.cos(a) * 58, cy - 306 + math.sin(a) * 58), (cx + math.cos(a) * 80, cy - 306 + math.sin(a) * 80)], 4)
    # The body, with a dial and two reels.
    p.line([(cx - 150, cy + 190), (cx - 230, cy + 420), (cx + 230, cy + 420), (cx + 150, cy + 190)], 8)
    p.gear(cx - 92, cy + 300, 62, 10)
    p.gear(cx + 92, cy + 300, 62, 10)
    p.ring(cx, cy + 276, 40, w=5, a=180, b=360)
    p.line([(cx - 40, cy + 276), (cx + 40, cy + 276)], 5)
    p.arrow((cx, cy + 276), (cx + 22, cy + 246))
    p.words(cx, cy + 372, "GIGGLES PER MINUTE", 20, True)
    # From the Dock: a crate of punchlines on a belt.
    p.line([(80, 742), (520, 742)], 6)
    p.line([(80, 786), (520, 786)], 6)
    for i in range(6):
        p.ring(104 + i * 78, 764, 20, w=4)
    p.box(120, 620, 250, 738, 6)
    p.line([(120, 620), (250, 738)], 4)
    p.line([(250, 620), (120, 738)], 4)
    p.words(126, 594, "FRAGILE", 22)
    p.box(320, 650, 420, 738, 6)
    p.words(370, 676, "PUN", 28, True)
    p.arrow((440, 700), (520, 700))
    p.words(86, 806, "JOKES GO IN", 30)
    # From the farm: a carrot with a plug, and a wire.
    p.line([(1420, 700), (1370, 860), (1320, 700)], 6)
    p.ring(1370, 700, 50, 20, 6)
    for x in (1345, 1370, 1395):
        p.line([(1370, 684), (x, 628)], 5)
    p.line([(1370, 860), (1370, 900), (1290, 924), (1180, 880), (1090, 910), (1000, 852)], 6)
    p.box(1340, 730, 1400, 762, 4)
    p.words(1200, 940, "POWER (VEGETABLES)", 26)
    # From Acorn Acres: an acorn that ticks.
    p.line([(1180, 640), (1184, 720), (1224, 772), (1264, 720), (1268, 640)], 6)
    p.ring(1224, 636, 58, 24, 6)
    p.line([(1224, 612), (1230, 584)], 6)
    p.gear(1224, 692, 26, 8, 4)
    p.words(1166, 790, "TICKS", 24)
    # From Dreamland: the telephone, listening.
    p.line([(90, 420), (110, 380), (230, 380), (250, 420)], 7)
    p.ring(100, 434, 26, 18, 6)
    p.ring(240, 434, 26, 18, 6)
    p.box(110, 446, 230, 520, 6)
    p.ring(170, 482, 26, w=5)
    p.words(76, 534, "HEARS SNORES", 26)
    p.line([(230, 490), (420, 500), (470, 440), (560, 440)], 5)
    # From the Brrrgh: an icicle, to keep it cool.
    for i, tall in enumerate((90, 130, 70, 110)):
        x = 1240 + i * 44
        p.line([(x, 410), (x + 22, 410 + tall), (x + 44, 410)], 6)
    p.line([(1220, 410), (1436, 410)], 6)
    p.words(1290, 530, "KEEP COOL", 26)
    p.line([(1244, 430), (1100, 470), (976, 446)], 5)
    # The labels.
    p.words(74, 60, "THE JOKE MACHINE", 54)
    p.words(76, 124, "It will learn every joke in Toontown.", 27)
    p.words(1130, 66, "EARS (EXTRA LARGE)", 27)
    p.arrow((1260, 104), (1262, 170))
    p.words(552, 902, "KEEP FEET OFF", 24)
    im = im.resize((W, H), Image.LANCZOS)
    im.save(os.path.join(OUT, "blueprint_front.png"))


def back():
    im = paper((132, 172, 214), 120)
    im = im.resize((W, H), Image.LANCZOS)
    im.save(os.path.join(OUT, "blueprint_back.png"))
    ink = Image.new("L", (W * Z, H * Z), 0)
    d = ImageDraw.Draw(ink)
    small, big = ImageFont.truetype(PEN, 100 * Z), ImageFont.truetype(PEN, 196 * Z)
    def line(text, f, y, x):
        d.text((x * Z, y * Z), text, 255, f)
    line("Approved by", small, 60, 110)
    line("The Grand", big, 210, 250)
    line("Chairman.", big, 500, 290)
    # One long, pleased flourish underneath.
    pts = []
    for i in range(241):
        t = i / 240
        x = 210 + 1130 * t if t < .8 else 1114 + math.sin((t - .8) / .2 * math.pi * 1.6) * 190
        y = 862 + 26 * math.sin(t * 7) - (60 * math.sin((t - .8) / .2 * math.pi * 1.6 + .4) - 23 if t >= .8 else 0)
        pts.append((x, y, 5 + 9 * math.sin(math.pi * t)))
    for (x0, y0, r0), (x1, y1, r1) in zip(pts, pts[1:]):
        for k in range(8):
            u = k / 8
            x, y, r = (x0 + (x1 - x0) * u) * Z, (y0 + (y1 - y0) * u) * Z, (r0 + (r1 - r0) * u) * Z
            d.ellipse([x - r, y - r, x + r, y + r], 255)
    ink = ink.resize((W, H), Image.LANCZOS)
    out = Image.new("RGBA", (W, H), (255, 255, 255, 0))
    out.putalpha(ink)
    out.save(os.path.join(OUT, "signature.png"))


os.makedirs(OUT, exist_ok=True)
front()
back()
