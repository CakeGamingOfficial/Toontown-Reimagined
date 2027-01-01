"""Paints the ToonTask and prize icons as PNG files in assets/gui/quests/icons.

Run it from the project folder: python tools/taskicons/make.py [name ...]
Every icon is drawn here from scratch on a 128 by 128 sheet. Shapes are bent before they
are painted, so nothing comes out straight, and each one gets a shadow, a shine and a fat
ink line. Needs Pillow.
"""
import math, os, re, sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "gui", "quests", "icons")
S = 6
INK = (44, 26, 74)
STEEL, IRON, DARK = "#fbfcff #a3b2ea", "#cfd7ff #7482c8", "#9087d6 #4a3f8c"
GOLD, WHITE, GLASS = "#fff07a #ff9d0a", "#ffffff #d5daf2", "#e4fbff #5cc3f7"
RED, BLUE, GREEN = "#ff7a5c #d61f2c", "#6fd0ff #1f66e0", "#b4f05a #28a33a"
PURPLE, BROWN, ORANGE, PINK = "#d79bff #7a35d6", "#e9a75f #8d4a1c", "#ffc24a #f06a14", "#ffa3cf #e63888"
LIT = "#fffbc0 #ffc21a"


def rgb(text):
    return tuple(int(text[n:n + 2], 16) for n in (1, 3, 5))


def curve(d):
    """The points along a path. Straight runs are cut short so they can bend."""
    parts, runs, at, k = re.findall(r"[MLHVQZ]|-?[\d.]+", d), [], (0.0, 0.0), 0
    order = ""

    def line(to):
        start, count = runs[-1][-1], max(int(math.hypot(to[0] - at[0], to[1] - at[1]) / 1.5), 1)
        for n in range(1, count + 1):
            runs[-1].append((start[0] + (to[0] - start[0]) * n / count, start[1] + (to[1] - start[1]) * n / count))

    while k < len(parts):
        if parts[k].isalpha():
            order = parts[k]; k += 1
            if order == "Z":
                line(runs[-1][0]); at = runs[-1][0]
                continue
        take = {"M": 2, "L": 2, "H": 1, "V": 1, "Q": 4}[order]
        v = [float(p) for p in parts[k:k + take]]; k += take
        if order == "M":
            at = (v[0], v[1]); runs.append([at]); order = "L"
        elif order == "Q":
            a, b, c = at, (v[0], v[1]), (v[2], v[3])
            for n in range(1, 25):
                t = n / 24.0; u = 1 - t
                runs[-1].append((a[0] * u * u + 2 * b[0] * u * t + c[0] * t * t, a[1] * u * u + 2 * b[1] * u * t + c[1] * t * t))
            at = c
        else:
            to = (v[0], v[1]) if order == "L" else ((v[0], at[1]) if order == "H" else (at[0], v[0]))
            line(to); at = to
    return runs


def ring(x, y, rx, ry):
    return [[(x + math.cos(n * math.pi / 36) * rx, y + math.sin(n * math.pi / 36) * ry) for n in range(73)]]


def gear(x, y, out, inn, teeth, turn=0.0):
    """Fat, rounded teeth, no two quite the same."""
    points = []
    for n in range(361):
        a = math.radians(n)
        wave = math.sin(a * teeth + turn)
        push = max(-1.0, min(1.0, wave * 2.1))
        reach = (out + inn) / 2.0 + (out - inn) / 2.0 * push + math.sin(a * 2 + 1) * out * 0.02
        points.append((x + math.cos(a) * reach, y + math.sin(a) * reach))
    return [points]


class Icon:
    def __init__(self, flare=0.1, sway=2.5, tilt=0.0, size=1.0, down=0.0):
        self.sheet = Image.new("RGBA", (128 * S, 128 * S), INK + (0,))
        self.flare, self.sway, self.tilt, self.size, self.down = flare, sway, math.radians(tilt), size * 0.97, down

    def bend(self, p):
        t = (p[1] - 64) / 64.0
        x = (p[0] - 64) * (1 + self.flare * (t * t - 0.4)) + self.sway * math.sin(t * 2.4)
        y = (p[1] - 64) + (p[0] - 64) ** 2 * self.flare * -0.006
        c, s = math.cos(self.tilt), math.sin(self.tilt)
        return ((64 + (x * c - y * s) * self.size) * S, (64 + (x * s + y * c) * self.size + self.down) * S)

    def shape(self, runs, fill=None, wide=5.5, deep=1.0):
        if isinstance(runs, str):
            runs = curve(runs)
        runs = [[self.bend(p) for p in run] for run in runs]
        if fill:
            for run in runs:
                self._paint(run, fill, deep)
        if wide:
            self._ink(runs, wide, INK)

    def _paint(self, run, fill, deep):
        xs, ys = [p[0] for p in run], [p[1] for p in run]
        pad = 6 * S
        x0, y0 = int(min(xs)) - pad, int(min(ys)) - pad
        w, h = int(max(xs)) + pad - x0, int(max(ys)) + pad - y0
        mask = Image.new("L", (w, h), 0)
        ImageDraw.Draw(mask).polygon([(p[0] - x0, p[1] - y0) for p in run], fill=255)
        tones = [rgb(t) for t in fill.split()]
        top, low = tones[0], tones[-1]
        strip = Image.new("RGB", (1, h))
        span = float(max(h - pad * 2, 1))
        for y in range(h):
            t = max(0.0, min(1.0, (y - pad) / span))
            strip.putpixel((0, y), tuple(int(top[n] + (low[n] - top[n]) * t) for n in range(3)))
        paint = strip.resize((w, h))
        if deep:
            reach = max(2, int(min(w - pad * 2, h - pad * 2, 50 * S) * 0.13))
            for way, tone, much in ((-1, tuple(int(c * 0.55) for c in low), 0.34), (1, (255, 255, 255), 0.7)):
                moved = Image.new("L", (w, h), 0); moved.paste(mask, (way * reach, way * reach))
                edge = ImageChops.subtract(mask, moved).filter(ImageFilter.GaussianBlur(reach * 0.55))
                paint.paste(Image.new("RGB", (w, h), tone), (0, 0), edge.point(lambda v, m=much * deep: int(v * m)))
        self._put(paint, mask, x0, y0)

    def _put(self, paint, mask, x0, y0):
        layer = Image.new("RGBA", self.sheet.size, (0, 0, 0, 0))
        block = paint.convert("RGBA"); block.putalpha(mask); layer.paste(block, (x0, y0))
        self.sheet = Image.alpha_composite(self.sheet, layer)

    def _ink(self, runs, wide, tone, shift=True):
        pen = ImageDraw.Draw(self.sheet)
        for run in runs:
            count = float(max(len(run) - 1, 1))
            for n, p in enumerate(run):
                r = wide * S * 0.38
                # Heavier underneath and to the right, like a brush line.
                offs = ((0, 0), (0.55 * S, 0.75 * S)) if shift and wide > 4 else ((0, 0),)
                q = run[min(n + 1, len(run) - 1)]
                for ox, oy in offs:
                    pen.line([(p[0] + ox, p[1] + oy), (q[0] + ox, q[1] + oy)], fill=tone + (255,), width=int(r * 2))
                    pen.ellipse([p[0] - r + ox, p[1] - r + oy, p[0] + r + ox, p[1] + r + oy], fill=tone + (255,))

    def oval(self, x, y, rx, ry, fill, wide=5.0, deep=1.0):
        self.shape(ring(x, y, rx, ry), fill, wide, deep)

    def box(self, x, y, w, h, r, fill, wide=5.0, deep=1.0):
        r = min(r, w / 2.0, h / 2.0)
        self.shape("M%g %gH%gQ%g %g %g %gV%gQ%g %g %g %gH%gQ%g %g %g %gV%gQ%g %g %g %gZ" % (x + r, y, x + w - r, x + w, y, x + w, y + r, y + h - r, x + w, y + h, x + w - r, y + h, x + r, x, y + h, x, y + h - r, y + r, x, y, x + r, y), fill, wide, deep)

    def line(self, d, wide=5.0, tone=None):
        self._ink([[self.bend(p) for p in run] for run in curve(d)], wide, rgb(tone) if tone else INK, False)

    def rope(self, d, tone, wide):
        """A colored line with ink around it."""
        self.line(d, wide + 7); self.line(d, wide, tone)

    def shine(self, x, y, rx, ry):
        self.oval(x, y, rx, ry, "#ffffff", 0, 0)

    # Faces

    def eyes(self, x, y, r, look=(0.25, 0.25), tall=1.35, tone="#ffffff", lids=None, mood=0.0, gap=0.86):
        """Big round toon eyes that touch in the middle. Lids with a mood above 0 are cross."""
        for side in (-1, 1):
            big = 1.08 if side < 0 else 0.96
            self.oval(x + side * r * gap, y, r * big, r * tall * big, tone, 4.2, 0.5)
        for side in (-1, 1):
            px, py = x + side * r * (gap - 0.22) + look[0] * r, y + look[1] * r
            self.oval(px, py, r * 0.4, r * 0.55, "#26163a", 0, 0); self.shine(px - r * 0.13, py - r * 0.2, r * 0.15, r * 0.18)
        if lids:
            for side in (-1, 1):
                cx = x + side * r * gap
                far, near = y - r * tall * (0.25 + mood * 0.6), y - r * tall * (0.25 - mood * 0.65)
                self.shape("M%g %gQ%g %g %g %gQ%g %g %g %gL%g %gZ" % (cx + side * r * 1.2, far, cx + side * r * 1.2, y - r * tall * 1.3, cx, y - r * tall * 1.3, cx - side * r * 0.95, y - r * tall * 1.25, cx - side * r * 1.0, near, cx + side * r * 1.2, far), lids, 4.2, 0.7)

    def grin(self, x, y, w, h, count, curl=0.35, fill=WHITE):
        """A wide toothy smile, or a scowl when curl is below 0."""
        k = h * curl * 2
        top = lambda t: y - k * (1 - (2 * t - 1) ** 2) * -0.5
        d = "M%g %gQ%g %g %g %gQ%g %g %g %gQ%g %g %g %gQ%g %g %g %gZ" % (x - w / 2, y, x, y + k, x + w / 2, y, x + w / 2 + 3, y + h * 0.6, x + w / 2 - 5, y + h * 0.85, x, y + h + k * 1.1, x - w / 2 + 5, y + h * 0.85, x - w / 2 - 3, y + h * 0.6, x - w / 2, y)
        self.shape(d, fill, 4.6, 0.5)
        for n in range(1, count):
            t = n / float(count); px = x - w / 2 + w * t
            self.line("M%g %gL%g %g" % (px, top(t) + 1, px + (t - 0.5) * -3, top(t) + h * (0.86 + 0.14 * (1 - (2 * t - 1) ** 2)) - 1), 3.0)

    def dollar(self, x, y, h, tone="#fff6b8", wide=6.0):
        w = h * 0.3
        s = "M%g %gQ%g %g %g %gQ%g %g %g %gQ%g %g %g %gQ%g %g %g %gQ%g %g %g %gQ%g %g %g %gM%g %gV%g" % (x + w, y - h * 0.2, x + w * 0.8, y - h * 0.36, x, y - h * 0.36, x - w * 1.2, y - h * 0.36, x - w, y - h * 0.16, x - w * 0.8, y - h * 0.02, x, y, x + w * 1.1, y + h * 0.04, x + w, y + h * 0.2, x + w * 0.9, y + h * 0.37, x, y + h * 0.36, x - w * 0.9, y + h * 0.36, x - w * 1.05, y + h * 0.2, x, y - h * 0.52, y + h * 0.52)
        self.rope(s, tone, wide)

    def save(self, name):
        self.sheet.resize((256, 256), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))


def cog():
    i = Icon(0.04, 1); i.shape(gear(64, 64, 60, 47, 8, 0.5), STEEL, 6); i.oval(64, 65, 38, 37, "#ffffff #aab6e4", 4)
    i.eyes(64, 54, 14, (0.1, 0.35), 1.2, "#fff9d6", IRON, 0.6); i.grin(64, 76, 42, 13, 5, -0.35); i.save("cog")


def dept(name, rim, face, mark):
    i = Icon(0.04, 1); i.shape(gear(64, 64, 61, 50, 9, 0.8), rim, 6); i.oval(64, 64, 42, 41, face, 4.5); mark(i); i.save(name)


def sell(i):
    for n, top in enumerate((74, 62, 50)):
        i.box(34 + n * 19, top, 17, 92 - top, 3, (ORANGE, GOLD, GREEN)[n], 4.5)
    i.rope("M33 60Q46 40 57 50Q68 56 88 32M73 31L90 29L91 46", "#ff4a3a", 5.5)


def cash(i):
    i.dollar(64, 64, 58, "#fff38a", 10)


def law(i):
    i.tilt = math.radians(-38); i.box(58, 54, 13, 50, 6, BROWN, 5); i.box(35, 30, 58, 31, 9, "#f7bd78 #9a4f1c", 5.5); i.box(43, 30, 9, 31, 3, GOLD, 4); i.box(76, 30, 9, 31, 3, GOLD, 4)


def boss(i):
    i.tilt = math.radians(8); i.shape("M54 47L42 86Q52 96 64 104Q78 96 86 86L74 47Z", RED, 5.5); i.line("M50 66L76 56M46 82L82 69M56 94L84 82", 5, "#ffd9a8"); i.shape("M48 28Q64 34 80 28Q84 42 74 50H54Q44 42 48 28Z", RED, 5.5)


def proto(i):
    i.tilt = math.radians(10); i.shape("M54 32V54L36 84Q32 98 48 99H80Q96 98 92 84L74 54V32Z", "#ffffff #d2ecff", 5.5); i.shape("M47 72Q56 66 64 72Q73 78 81 71L89 86Q91 95 80 95H48Q37 95 39 86Z", "#8dffb0 #0fae72", 0); i.box(48, 26, 32, 9, 4, WHITE, 4.5)
    i.oval(56, 84, 5, 5, "#e6fff0", 3, 0); i.oval(72, 86, 3.6, 3.6, "#e6fff0", 2.5, 0); i.oval(66, 17, 4.5, 4.5, "#8dffb0", 3, 0)


def trolley():
    i = Icon(0.16, 4, -5, 0.98, 1); i.box(56, 3, 18, 12, 5, GOLD); i.oval(65, 4, 5, 5, RED, 3.5)
    i.shape("M4 36Q10 10 64 10Q118 10 124 36Q94 30 64 30Q34 30 4 36Z", ORANGE, 6); i.box(14, 32, 100, 44, 5, GLASS, 5, 0.6)
    for x in (13, 44, 75, 106):
        i.box(x, 31, 9, 46, 3, GOLD, 4)
    i.shine(30, 44, 3, 6); i.shine(61, 43, 3, 6); i.shine(92, 44, 3, 6)
    i.shape("M8 70Q64 78 120 70Q124 90 114 106H14Q4 90 8 70Z", RED, 6); i.shape("M9 82Q64 90 119 82L118 91Q64 99 10 91Z", GOLD, 4)
    for x in (34, 94):
        i.oval(x, 106, 18, 17, IRON, 6); i.oval(x, 106, 7, 7, GOLD, 4)
    i.oval(118, 82, 9, 10, LIT, 5); i.save("trolley")


def package():
    i = Icon(-0.14, 2, 5, 0.97, 2); i.shape("M20 56H108Q112 84 104 114Q64 122 24 114Q16 84 20 56Z", "#ffc45e #e0761a", 6); i.shape("M52 56V118Q64 120 76 118V56Z", GREEN, 5)
    i.tilt = math.radians(-5); i.shape("M10 42Q64 32 118 42V62Q64 54 10 62Z", "#ffe08a #f59a2c", 6); i.shape("M51 36V57Q64 55 77 57V36Z", GREEN, 5)
    i.shape("M62 38Q28 48 20 26Q18 4 40 8Q58 14 62 38Z", GREEN, 5.5); i.shape("M66 38Q100 48 108 24Q108 2 86 8Q70 14 66 38Z", GREEN, 5.5); i.line("M36 20Q48 22 56 34M92 19Q80 22 72 34", 4); i.oval(64, 36, 11, 10, "#d6ff7a #3cb83f", 5); i.save("package")


def toon(i, x, y, r, fur, ears, ear_tone):
    for side in (-1, 1):
        if ears == "cat":
            i.shape("M%g %gQ%g %g %g %gQ%g %g %g %gZ" % (x + side * r * 1.0, y - r * 0.1, x + side * r * 1.15, y - r * 1.2, x + side * r * 0.98, y - r * 1.55, x + side * r * 0.4, y - r * 1.3, x + side * r * 0.1, y - r * 0.8), fur)
            i.shape("M%g %gQ%g %g %g %gL%g %gZ" % (x + side * r * 0.86, y - r * 0.6, x + side * r * 0.98, y - r * 1.1, x + side * r * 0.86, y - r * 1.26, x + side * r * 0.42, y - r * 0.85), "#ffb3c8", 0, 0.4)
        else:
            i.shape("M%g %gQ%g %g %g %gQ%g %g %g %gQ%g %g %g %gZ" % (x + side * r * 0.5, y - r * 0.85, x + side * r * 1.5, y - r * 1.35, x + side * r * 1.5, y - r * 0.1, x + side * r * 1.45, y + r * 0.8, x + side * r * 1.05, y + r * 0.5, x + side * r * 0.8, y, x + side * r * 0.5, y - r * 0.85), ear_tone)
    i.oval(x, y, r, r * 0.96, fur, 5.5); i.eyes(x, y - r * 0.36, r * 0.31, (0.1, 0.35), 1.6)
    i.shape("M%g %gQ%g %g %g %gQ%g %g %g %gQ%g %g %g %gZ" % (x - r * 0.4, y + r * 0.52, x, y + r * 1.5, x + r * 0.4, y + r * 0.52, x, y + r * 0.7, x - r * 0.4, y + r * 0.52, x, y + r * 0.6, x - r * 0.4, y + r * 0.52), "#c22745", 3.5, 0)
    i.oval(x, y + r * 0.36, r * 0.66, r * 0.34, "#fffdf2 #ffe3bb", 4, 0.5); i.oval(x, y + r * 0.14, r * 0.24, r * 0.17, "#4a3568 #26163a", 0); i.shine(x - r * 0.08, y + r * 0.08, r * 0.08, r * 0.05)


def friend():
    i = Icon(0, 0); toon(i, 90, 49, 28, "#ffe66a #ff9d1a", "cat", ""); toon(i, 44, 76, 31, "#8fdcff #2b86ea", "dog", "#4f9cf0 #1a4fb8")
    i.shape("M104 120Q82 108 84 95Q90 82 104 93Q116 80 123 93Q126 108 104 120Z", "#ff8fae #e3174c", 5); i.shine(92, 97, 3, 4); i.save("friend")


def phone():
    i = Icon(0.1, 2, 0, 0.97, 4); i.shape("M36 58Q64 48 92 58Q98 88 116 104Q120 118 104 118H24Q8 118 12 104Q30 88 36 58Z", RED, 6)
    i.oval(64, 87, 23, 21, "#fffdf0 #ffd9a0", 5)
    for n in range(8):
        a = n * math.pi / 4 + 0.2; i.oval(64 + math.cos(a) * 14.5, 87 + math.sin(a) * 13, 3.4, 3.2, "#26163a", 0, 0)
    i.oval(64, 87, 5.5, 5, GOLD, 3)
    i.tilt = math.radians(-11); i.shape("M8 40Q4 14 34 20Q64 10 94 20Q124 14 120 40Q120 56 104 54Q88 54 90 38Q64 30 38 38Q40 54 24 54Q8 56 8 40Z", "#ff9a6a #e8302e", 6); i.shine(26, 27, 9, 3.5)
    i.tilt = 0; i.line("M10 66Q4 72 5 80M20 72Q16 77 17 82M118 60Q124 66 123 74M108 66Q112 71 111 76", 5); i.save("phone")


def building():
    i = Icon(0.34, 6, 0, 0.95, 3); i.shape("M26 122L22 34H106L102 122Z", "#c6d0ff #7280cf", 6); i.shape("M10 36Q18 16 28 14H100Q110 16 118 36Q64 44 10 36Z", PURPLE, 6); i.shape(gear(64, 17, 21, 15, 7, 0.4), GOLD, 5); i.oval(64, 17, 6, 6, "#fffbe0", 3.5)
    i.eyes(64, 62, 16, (0.1, 0.3), 1.05, "#fff27a", IRON, 0.55, 1.12); i.shape("M36 88Q64 78 92 88L88 122H40Z", "#3a2148 #1d1030", 5)
    i.shape("M40 87L47 99L53 85L61 98L68 84L75 98L82 85L88 98L90 88Q64 79 40 87Z", WHITE, 3.5, 0.4); i.save("building")


def smoke(i, x, y, s):
    for dx, dy, r in ((-10, 2, 9), (10, 1, 10), (0, -9, 12)):
        i.oval(x + dx * s, y + dy * s, r * s, r * s, "#ffffff #c9cff0", 4.5)
    i.oval(x, y - 1 * s, 10 * s, 9 * s, "#f4f6ff", 0, 0)


def factory():
    i = Icon(0.2, 4, 0, 0.96, 2); smoke(i, 34, 18, 1.0); smoke(i, 78, 15, 0.85)
    i.shape("M20 74Q28 54 23 32H47Q43 54 50 74Z", "#ff9a78 #c42f38", 5.5); i.shape("M62 74Q70 50 66 28H89Q86 50 92 74Z", "#ff9a78 #c42f38", 5.5); i.box(19, 29, 31, 10, 4, WHITE, 4.5); i.box(62, 24, 31, 10, 4, WHITE, 4.5)
    i.shape("M8 120V70L36 54V70L64 54V70L92 54V70L120 58V120Z", "#c891c9 #6c3f7c", 6); i.eyes(64, 84, 12, (0, 0.3), 1.0, "#fff27a", "#8e5a9c #6c3f7c", 0.55, 1.2); i.grin(64, 100, 70, 15, 7, 0.12); i.save("factory")


def skull(i, y=0, tone=STEEL, glow="#fff27a #ff8a1a", lids=IRON):
    for x in (18, 98):
        i.box(x, 46 + y, 13, 24, 5, IRON, 5)
    i.shape("M24 %gQ22 %g 64 %gQ106 %g 104 %gQ100 %g 90 %gQ94 %g 84 %gH44Q34 %g 38 %gQ28 %g 24 %gZ" % (52 + y, 18 + y, 18 + y, 18 + y, 52 + y, 68 + y, 76 + y, 100 + y, 110 + y, 100 + y, 76 + y, 68 + y, 52 + y), tone, 6)
    i.eyes(64, 53 + y, 16, (0, 0.25), 1.05, glow, lids, 0.6, 1.02); i.shape("M59 %gL64 %gL69 %gZ" % (77 + y, 70 + y, 77 + y), "#26163a", 2, 0); i.grin(64, 84 + y, 46, 17, 5, 0.18)


def aerial(i, fill):
    i.rope("M66 22Q58 16 66 10", "#aab6e4", 3); i.oval(66, 9, 8, 7.5, fill, 4.5)


def skelecog():
    i = Icon(0.06, 2, -4, 0.97, 4); aerial(i, RED); skull(i); i.save("skelecog")


def foreman():
    i = Icon(0.06, 2, 4, 0.95, 2); skull(i, 11); i.shape("M20 46Q20 6 64 4Q108 6 108 46Z", GOLD, 6); i.shape("M52 5Q64 0 76 5L79 44H49Z", "#fff6a0 #ff8a0a", 5); i.shape("M8 48Q64 34 120 48Q122 58 112 58Q64 46 16 58Q6 58 8 48Z", "#ffe45a #f58a0a", 5.5); i.shine(35, 24, 5, 8); i.save("foreman")


def supervisor():
    i = Icon(0.06, 2, -4, 0.95, 2); skull(i, 8); i.shape("M22 40Q26 8 64 8Q102 8 106 40Z", DARK, 6); i.shape("M6 50Q20 30 64 30Q108 30 122 50Q92 44 64 44Q36 44 6 50Z", "#c8ff7a #22a33a", 5.5); i.shine(44, 18, 9, 4)
    i.oval(100, 100, 24, 23, GOLD, 5.5); i.dollar(100, 100, 30, "#fff6b8", 4.5); i.save("supervisor")


def revive():
    i = Icon(0.06, 1, -4, 0.93, 2); aerial(i, BLUE); skull(i, 0, "#ffe9a8 #d98a2a", "#d6fbff #1fa0f5", "#c98a3c #96581c")
    i.tilt = math.radians(-6); i.box(54, 86, 72, 38, 13, BLUE, 6); i.line("M65 99Q68 93 75 94Q83 96 80 104Q76 110 65 116H83", 6.5, "#ffffff"); i.oval(90, 115, 3.6, 3.6, "#ffffff", 0, 0); i.line("M107 94Q98 94 98 105Q98 116 107 116Q116 116 116 105Q116 94 107 94", 6.5, "#ffffff"); i.save("revive")


def mint():
    i = Icon(0.2, 3, 0, 0.97, 1); i.box(16, 48, 96, 58, 4, "#6f8f86 #2f5a52", 5.5)
    for x in (17, 93):
        i.shape("M%d 54H%dQ%d 80 %d 104H%dQ%d 80 %d 54Z" % (x, x + 19, x + 14, x + 21, x - 2, x + 5, x), WHITE, 5)
    i.shape("M4 50Q30 34 64 6Q98 34 124 50Q122 60 112 60H16Q6 60 4 50Z", "#b9f58a #2f9f4a", 6); i.box(6, 104, 116, 16, 6, STEEL, 5.5)
    i.oval(64, 74, 30, 30, GOLD, 6); i.oval(64, 74, 22, 22, "#ffd83e #ff9a10", 3); i.dollar(64, 74, 38, "#fffbd0", 6); i.save("mint")


def part():
    i = Icon(0.08, 3, -3, 0.97); i.shape("M40 18Q14 22 10 44L4 84Q16 94 28 88L34 68L30 116Q64 124 98 116L94 68L102 88Q114 94 124 84L118 44Q114 22 88 18Q64 34 40 18Z", "#8f9ff0 #3b3f9a", 6)
    i.shape("M46 16Q64 28 82 16L66 66H62Z", WHITE, 5); i.shape("M57 27H71L69 38L78 72L64 88L50 72L59 38Z", RED, 5); i.shape("M42 14L26 40L40 46L36 56L62 90L52 46Z", "#a9b6ff #4d52b4", 5); i.shape("M86 14L102 40L88 46L92 56L66 90L76 46Z", "#a9b6ff #4d52b4", 5)
    i.shape(gear(98, 98, 27, 19, 7, 0.4), GOLD, 5.5); i.oval(98, 98, 8, 8, "#fffbe0", 4.5); i.save("part")


def vp():
    i = Icon(0.12, 3, -3, 0.96, 3)
    for side in (-1, 1):
        i.rope("M%g 32Q%g 24 %g 12" % (64 + side * 14, 64 + side * 14, 64 + side * 27), "#c78fc0", 3.5); i.oval(64 + side * 28, 10, 9, 8.5, GOLD, 4.5)
    i.shape("M32 70Q26 24 64 24Q102 24 96 70Z", "#f7c4e6 #a55a9a", 6); i.eyes(64, 45, 17, (0.1, 0.25), 1.05, "#fffbe0", "#c98abc #96508c", 0.45)
    i.shape("M14 76Q10 58 34 62Q64 68 94 62Q118 58 114 76Q118 120 64 122Q10 120 14 76Z", "#ffd0ee #a8569a", 6); i.grin(64, 74, 80, 28, 7, 0.32); i.save("vp")


def cfo():
    i = Icon(0.14, 3, 3, 0.96, 1); i.box(26, 6, 76, 34, 7, "#c6f79a #369a50", 5.5); i.box(35, 14, 30, 13, 4, "#26402c #17301e", 4, 0); i.line("M40 21H46M51 21H59", 4, "#9dff7a"); i.line("M75 13V28M84 13V28M93 13V28", 4.5)
    i.shape("M20 38Q64 30 108 38L116 88H12Z", STEEL, 6); i.eyes(64, 60, 18, (0, 0.25), 1.0, "#fff27a #ff8a1a", IRON, 0.6, 1.05); i.box(4, 82, 120, 40, 12, "#9be88a #2a7d45", 6); i.grin(64, 90, 94, 20, 8, 0.12); i.save("cfo")


def curls(i, side, ys):
    for y in ys:
        i.oval(64 + side * 43, y, 17, 14, "#ffffff #c6cdec", 5); i.line("M%g %gQ%g %g %g %g" % (64 + side * 50, y - 2, 64 + side * 43, y - 9, 64 + side * 38, y + 1), 3.5)


def cj():
    i = Icon(0.05, 2, 0, 0.97, 1); curls(i, -1, (96, 74, 52)); curls(i, 1, (96, 74, 52)); i.shape("M32 44Q34 24 64 24Q94 24 96 44L92 90Q90 118 64 118Q38 118 36 90Z", "#cfe0ff #6680c4", 6)
    for x, y, r in ((36, 32, 17), (92, 32, 17), (50, 19, 16), (78, 19, 16)):
        i.oval(x, y, r, r * 0.9, "#ffffff #c6cdec", 5)
    i.box(26, 46, 76, 22, 9, PURPLE, 5.5); i.shape("M58 66Q50 86 62 88Q76 90 70 66", "#cfe0ff #7f98d6", 5); i.grin(64, 98, 34, 11, 4, -0.4); i.save("cj")


def ceo():
    i = Icon(0.08, 3, 4, 0.96, 2); i.shape("M26 52Q30 40 64 40Q98 40 102 52Q104 92 92 108Q64 126 36 108Q24 92 26 52Z", "#ffd9a0 #b0682e", 6); i.eyes(64, 65, 16, (0.05, 0.25), 1.08, "#fffbe0", "#d9a062 #9c5a26", 0.6); i.oval(79, 66, 18, 19, None, 5)
    i._ink([[i.bend(p) for p in ring(79, 66, 18, 19)[0]]], 3, (255, 196, 40), False); i.rope("M95 76Q106 90 100 106", "#ffc428", 2); i.grin(63, 90, 50, 17, 6, 0.3)
    i.shape("M34 44Q42 22 34 4Q64 -2 94 4Q86 22 94 44Z", DARK, 6); i.shape("M36 30Q64 36 92 30L94 44H34Z", RED, 5); i.shape("M10 44Q64 32 118 44Q120 56 108 56Q64 44 20 56Q8 56 10 44Z", DARK, 5.5); i.save("ceo")


def office():
    i = Icon(0.04, 2, 0, 0.96); i.shape("M36 120Q40 96 56 94L59 30H69L72 94Q88 96 92 120Z", GOLD, 6)
    i.tilt = math.radians(-7); i.rope("M20 36Q42 22 64 30Q86 38 108 26", "#ffc428", 6)
    for x, y in ((21, 38), (107, 28)):
        i.line("M%d %dL%d %dM%d %dL%d %d" % (x, y, x - 17, y + 36, x, y, x + 17, y + 36), 4); i.shape("M%d %dQ%d %d %d %dQ%d %d %d %dQ%d %d %d %dZ" % (x - 22, y + 35, x, y + 41, x + 22, y + 35, x + 20, y + 58, x, y + 58, x - 20, y + 58, x - 22, y + 35), BLUE, 5.5)
    i.tilt = 0; i.oval(64, 25, 13, 13, GOLD, 5.5); i.shine(60, 21, 3.5, 3); i.save("office")


def flag(i):
    i.rope("M66 100Q70 56 63 12", "#ffffff", 5); i.shape("M66 10Q84 2 96 12Q108 18 122 10Q112 30 122 48Q106 56 94 48Q82 42 68 50Z", RED, 5.5); i.shape(gear(93, 29, 14, 9.5, 7, 0.4), GOLD, 4); i.oval(93, 29, 3.5, 3.5, "#26163a", 0, 0)


def course():
    i = Icon(0, 0, 0, 0.97, 1); i.shape("M4 106Q16 78 60 78Q110 76 124 104Q112 124 64 124Q16 124 4 106Z", GREEN, 6); i.oval(68, 100, 17, 7, "#26163a", 0, 0); flag(i)
    i.oval(32, 86, 22, 21, "#ffffff #eef1ff", 5.5, 0.45); i.eyes(33, 81, 7, (0.3, 0.2), 1.4); i.line("M22 93Q33 102 43 92", 4); i.save("course")


def field():
    i = Icon(0.22, 4, 0, 0.92, 2); i.rope("M64 30V12", "#aab6e4", 4); i.line("M50 18Q64 4 78 18M40 22Q64 -10 88 22", 5); i.oval(64, 20, 7, 7, RED, 4.5)
    i.box(4, 76, 42, 46, 5, IRON, 5.5); i.box(82, 70, 42, 52, 5, IRON, 5.5); i.shape("M34 122L42 36H86L94 122Z", "#ff9a8a #b8303c", 6); i.box(32, 28, 64, 15, 6, STEEL, 5.5)
    i.eyes(64, 62, 13, (0.05, 0.3), 1.05, "#fff27a", "#d95a55 #a82a36", 0.55, 1.0); i.shape("M48 122V98Q64 80 80 98V122Z", "#3a2148 #1d1030", 5); i.shape("M49 97L56 107L64 90L72 107L79 97Q64 80 49 97Z", WHITE, 3.5, 0.4)
    i.box(13, 88, 18, 15, 3, LIT, 4.5); i.box(98, 82, 18, 15, 3, LIT, 4.5); i.save("field")


def fish():
    i = Icon(0, 0, -6, 0.98); i.shape("M84 62Q104 26 122 32Q112 62 124 96Q104 100 84 72Z", ORANGE, 6); i.shape("M40 38Q50 8 84 20Q88 32 80 46Z", ORANGE, 5.5); i.shape("M8 68Q14 28 56 30Q92 34 96 66Q92 104 54 106Q12 106 8 68Z", "#9ff0ff #1b7fe6", 6)
    i.shape("M60 74Q80 70 84 86Q72 100 58 88Z", ORANGE, 5); i.line("M72 50Q79 55 77 62M62 46Q69 51 67 58", 4, "#1a5fc0"); i.eyes(36, 50, 13, (-0.1, 0.3), 1.35); i.shape("M8 78Q28 90 50 76Q46 98 28 96Q12 94 8 78Z", "#c22745 #8d1432", 5, 0.4); i.shape("M15 81Q28 88 43 80L41 87Q28 92 17 87Z", "#ffffff", 0, 0)
    i.oval(16, 22, 8, 8, "#f0fdff #a5e4ff", 4); i.oval(30, 9, 5, 5, "#f0fdff #a5e4ff", 3.5); i.save("fish")


def kart():
    i = Icon(0, 0, -7, 0.97, 1); i.shape("M86 62L90 34Q88 22 100 22H122Q126 34 118 42L108 44L106 70Z", GOLD, 5.5); i.rope("M46 60L36 34", "#aab6e4", 4); i.rope("M26 40Q36 30 48 30", "#5a4a90", 5)
    i.shape("M4 88Q2 62 34 60Q48 38 70 40Q84 42 86 60Q120 56 122 82Q122 98 108 100H16Q4 100 4 88Z", RED, 6); i.shape("M56 60Q60 46 70 47Q78 48 78 60Z", DARK, 4.5); i.oval(64, 80, 14, 13, WHITE, 4.5); i.line("M59 76L65 72V88", 5.5)
    for x, r in ((28, 25), (100, 22)):
        i.oval(x, 98, r, r, "#7a6fa8 #2a2050", 6); i.oval(x, 98, r * 0.5, r * 0.5, GOLD, 4.5)
    i.line("M2 40H16M-1 52H11", 5); i.save("kart")


def golf():
    i = Icon(0, 0, 0, 0.97); i.rope("M104 12Q86 50 58 88", "#cfd8ff", 5); i.rope("M105 10Q100 24 91 38", "#ff4a9a", 9); i.shape("M66 80Q76 96 68 110Q54 122 24 116Q4 110 10 96Q36 100 52 78Z", STEEL, 6)
    i.oval(90, 86, 31, 30, "#ffffff #eef1ff", 6, 0.45); i.eyes(88, 78, 10, (-0.35, 0.2), 1.4); i.shape("M70 92Q88 104 108 90Q104 110 88 109Q74 108 70 92Z", "#c22745 #8d1432", 4.5, 0.3)
    for x, y in ((108, 72), (113, 82), (104, 62)):
        i.oval(x, y, 2.4, 2.4, "#a4aed8", 0, 0)
    i.save("golf")


# The prizes, for the ribbon along the bottom of a task

def bean_at(i, x, y, r, fill):
    i.shape("M%g %gQ%g %g %g %gQ%g %g %g %gQ%g %g %g %gQ%g %g %g %gQ%g %g %g %gQ%g %g %g %gZ" % (x - r, y - r * 0.3, x - r * 0.9, y - r * 0.95, x - r * 0.3, y - r * 0.8, x, y - r * 0.7, x + r * 0.25, y - r * 0.4, x + r * 0.5, y - r * 0.25, x + r * 0.8, y - r * 0.3, x + r * 1.35, y - r * 0.2, x + r * 1.1, y + r * 0.35, x + r * 0.8, y + r * 0.95, x, y + r * 0.7, x - r * 0.95, y + r * 0.45, x - r, y - r * 0.3), fill, 6)
    i.shine(x - r * 0.55, y - r * 0.42, r * 0.16, r * 0.13); i.shine(x - r * 0.28, y - r * 0.5, r * 0.07, r * 0.06)


def bean():
    i = Icon(0, 0, 0, 1); bean_at(i, 58, 68, 50, "#ff7ab0 #e0205e"); i.save("bean")


def jar():
    i = Icon(0.05, 2, 5, 0.98); i.shape("M26 34Q10 46 14 72L20 108Q22 122 64 122Q106 122 108 108L114 72Q118 46 102 34Z", "#f2fdff #a4dcfa", 6)
    for x, y, fill in ((38, 96, "#ff7ab0 #e0205e"), (70, 102, "#c6f76a #2fa53a"), (92, 88, "#ffd85a #f58a0a"), (62, 78, "#7fd0ff #1f66e0"), (36, 70, "#d79bff #7a35d6"), (86, 64, "#ff7ab0 #e0205e")):
        i.oval(x, y, 15, 11, fill, 4.5); i.shine(x - 6, y - 4, 3, 2)
    i.box(24, 12, 80, 24, 8, GOLD, 6); i.shine(26, 58, 3.5, 11); i.save("jar")


def laff():
    i = Icon(0, 0, -5, 0.98, 2); i.shape("M64 118Q4 78 8 42Q14 6 44 10Q58 14 64 28Q72 10 90 10Q118 10 120 42Q122 80 64 118Z", "#ff8a8a #e0143c", 6.5); i.shine(27, 32, 7, 9)
    i.eyes(64, 48, 11, (0, 0.3), 1.45); i.shape("M36 66Q64 84 92 66Q88 98 64 100Q40 98 36 66Z", "#8d1432 #5a0a22", 5, 0.3); i.shape("M39 69Q64 85 89 69L87 77Q64 91 41 77Z", "#ffffff", 0, 0); i.save("laff")


def bag():
    i = Icon(0.05, 2, -4, 0.98, 1); i.shape("M66 26Q74 2 100 12Q112 20 100 34Z", BROWN, 5); i.oval(44, 28, 20, 17, "#fffdf2 #ffdca6", 5); i.shape("M24 34Q44 18 66 34L58 42H30Z", "#ffcf7a #d97e22", 4.5); i.oval(44, 13, 6.5, 6.5, RED, 4)
    i.shape("M16 44Q64 34 112 44Q124 84 110 112Q64 128 18 112Q4 84 16 44Z", "#7fd0ff #2458d0", 6); i.shape("M12 40Q64 28 116 40Q120 62 104 72Q64 86 24 72Q8 62 12 40Z", "#b5e8ff #3f86ea", 5.5); i.box(52, 66, 24, 24, 6, GOLD, 5); i.line("M64 74V82", 5); i.save("bag")


def hole():
    i = Icon(0, 0, 0, 0.99); i.shape("M4 90Q8 68 64 68Q120 68 124 90Q120 116 64 116Q8 116 4 90Z", "#6a4aa8 #2c1650", 6); i.oval(64, 90, 44, 15, "#140a28 #2a1548", 0, 0)
    i.shape("M50 92V46H30L64 6L98 46H78V92Q64 100 50 92Z", "#c6ff6a #28a83a", 6); i.shine(60, 26, 3.5, 5)
    for x, y, r in ((16, 44, 8), (112, 34, 9), (104, 60, 6)):
        i.shape("M%g %gQ%g %g %g %gQ%g %g %g %gQ%g %g %g %gQ%g %g %g %gZ" % (x, y - r * 1.3, x, y, x + r, y, x, y, x, y + r * 1.3, x, y, x - r, y, x, y, x, y - r * 1.3), "#fff27a", 3.5, 0)
    i.save("hole")


def scroll():
    i = Icon(0.06, 3, 6, 0.98); i.shape("M24 24H104L100 106H28Z", "#fffdf0 #ffe3a6", 6); i.box(10, 8, 108, 24, 12, ORANGE, 6); i.box(12, 98, 104, 24, 12, ORANGE, 6)
    i.line("M42 46H86M42 60H88", 6, "#8a78b8"); i.rope("M44 80L56 92L86 68", "#5fd04a", 8); i.save("scroll")


def film():
    i = Icon(0.04, 2, -8, 0.98); i.box(6, 22, 116, 84, 8, "#7a6fb8 #372a6a", 6)
    for n in range(5):
        for y in (28, 88):
            i.box(13 + n * 22, y, 13, 11, 3, WHITE, 3, 0)
    i.box(18, 44, 92, 40, 5, "#fff6c0 #ffcc4a", 5); i.shape("M54 50L82 64L54 78Z", RED, 5); i.save("film")


def ticket():
    i = Icon(0.03, 1, 0, 0.98)
    for tilt, y, fill in ((-16, 12, "#ff9d7a #e0402c"), (8, -6, "#fff07a #ff9d0a")):
        i.tilt = math.radians(tilt)
        i.shape("M8 %gH120V%gQ106 %g 120 %gV%gH8V%gQ22 %g 8 %gZ" % (40 + y, 58 + y, 67 + y, 76 + y, 94 + y, 76 + y, 67 + y, 58 + y), fill, 6)
    i.line("M88 40V48M88 55V63M88 70V78", 4.5, "#b8560a"); i.box(24, 46, 54, 30, 5, WHITE, 0, 0.4)
    for x in range(3):
        for y in range(2):
            i.box(24 + x * 18 + y * 9, 46 + y * 15, 9, 15, 0.5, "#3a2a58", 0, 0)
    i.save("ticket")


# A cheesy effect is a piece of cheese, with stars around it

def cheese():
    i = Icon(0.04, 1, -5, 0.98, 2); i.shape("M8 72L88 28Q116 34 122 72Z", "#fff6a0 #ffd23a", 6); i.shape("M8 72H122V104Q66 112 8 104Z", "#ffcf3a #ff960a", 6)
    for x, y, rx, ry in ((36, 88, 9, 8), (68, 95, 7, 6), (98, 86, 11, 10), (84, 52, 10, 6)):
        i.oval(x, y, rx, ry, "#e07a08 #ffb52a", 4, 0.3)
    for x, y, r in ((34, 24, 17), (112, 14, 11)):
        i.shape("M%g %gQ%g %g %g %gQ%g %g %g %gQ%g %g %g %gQ%g %g %g %gZ" % (x, y - r, x, y, x + r, y, x, y, x, y + r, x, y, x - r, y, x, y, x, y - r), PINK if r > 12 else BLUE, 4.5)
    i.save("cheese")


def pie():
    i = Icon(0.04, 1, -7, 0.98, 1); i.shape("M8 74H120L104 108Q64 122 24 108Z", "#ffd98a #d9822a", 6); i.line("M36 82L42 110M54 84L57 114M74 84L72 114M92 82L87 110", 4, "#a85a18")
    for x, y, r in ((28, 64, 20), (100, 64, 20), (50, 52, 23), (80, 52, 23), (64, 40, 20)):
        i.oval(x, y, r, r * 0.86, "#ffffff #f3dcc0", 5.5)
    i.oval(64, 58, 38, 17, "#ffffff #fff3e2", 0, 0); i.shape("M4 74Q20 62 36 74Q50 62 64 74Q80 62 94 74Q110 62 124 74Q122 86 108 82Q64 90 20 82Q6 86 4 74Z", "#ffc668 #e08a24", 5.5); i.oval(66, 20, 12, 12, RED, 5); i.shine(62, 16, 3, 3); i.line("M68 9Q74 2 82 4", 4.5); i.save("pie")


def shirt():
    i = Icon(0.05, 2, 5, 0.97); i.shape("M42 14L8 38L22 66L34 58L32 114Q64 122 96 114L94 58L106 66L120 38L86 14Q64 34 42 14Z", "#a8f06a #22a04a", 6); i.shape("M42 14Q64 42 86 14L78 12Q64 24 50 12Z", GOLD, 5)
    i.shape("M64 52L70 66L86 67L74 77L78 92L64 84L50 92L54 77L42 67L58 66Z", GOLD, 5); i.save("shirt")


# Things to do away from the Cogs

def bloom(i, x, y, r, fill):
    for n in range(6):
        a = n * math.pi / 3 + 0.3; i.oval(x + math.cos(a) * r * 0.72, y + math.sin(a) * r * 0.72, r * 0.46, r * 0.46, fill, 4.8)
    i.oval(x, y, r * 0.55, r * 0.55, GOLD, 4.5)


def leaf(i, x, y, side, long):
    i.shape("M%g %gQ%g %g %g %gQ%g %g %g %gZ" % (x, y, x + side * long * 0.35, y - long * 0.75, x + side * long, y - long * 0.5, x + side * long * 0.75, y + long * 0.2, x, y), GREEN, 5)


def flower():
    i = Icon(0.04, 4, 4, 0.92, 4); i.rope("M64 122Q58 92 64 60", "#4fbf3f", 6); leaf(i, 62, 108, -1, 42); leaf(i, 64, 98, 1, 42); bloom(i, 64, 42, 40, PINK); i.eyes(64, 38, 7, (0, 0.25), 1.4); i.line("M55 50Q64 58 73 50", 4); i.save("flower")


def sprout():
    i = Icon(0, 0, 0, 0.98, 1); i.shape("M6 112Q18 84 64 82Q110 84 122 112Q110 124 64 124Q18 124 6 112Z", "#b8773f #6a3714", 6); i.rope("M64 92Q58 66 66 44", "#4fbf3f", 7); leaf(i, 65, 52, -1, 48); leaf(i, 66, 48, 1, 48)
    for x, y in ((30, 106), (52, 112), (84, 108), (102, 112)):
        i.oval(x, y, 4, 3, "#e0a468", 0, 0)
    i.save("sprout")


def can():
    i = Icon(0.03, 2, -8, 0.96, 4); i.rope("M88 44Q122 34 116 70Q112 92 90 96", "#3f86ea", 8); i.shape("M40 74L14 42L24 34L52 62Z", BLUE, 5.5); i.shape("M4 40Q14 22 34 22L30 38Q18 38 12 48Z", GOLD, 5); i.shape("M42 50H94L100 112Q68 122 38 112Z", BLUE, 6); i.oval(68, 50, 27, 9, "#1c3f94 #2f6fd0", 5); bloom(i, 69, 86, 17, PINK)
    for x, y in ((8, 64), (20, 78), (6, 90)):
        i.shape("M%g %gQ%g %g %g %gQ%g %g %g %gQ%g %g %g %gZ" % (x, y - 9, x + 9, y + 4, x, y + 8, x - 9, y + 4, x, y - 9, x, y - 9, x, y - 9), "#d6f8ff #3fb4f5", 3.8, 0.5)
    i.save("can")


def doodle():
    i = Icon(0, 0, 0, 0.97, 4); i.rope("M44 28Q34 14 24 10", "#ffb02a", 5); i.rope("M84 28Q94 14 104 10", "#ffb02a", 5); i.oval(22, 10, 9, 9, PINK, 4.5); i.oval(106, 10, 9, 9, PINK, 4.5)
    for side in (-1, 1):
        x = lambda v: 64 + side * v
        i.shape("M%g 38Q%g 22 %g 50Q%g 92 %g 94Q%g 88 %g 60Z" % (x(34), x(62), x(60), x(60), x(48), x(34), x(36)), "#7fd0ff #2c6fe0", 5.5)
    i.oval(64, 66, 45, 43, "#ffe97a #ff9d1a", 6); i.eyes(64, 52, 14, (0, 0.3), 1.4); i.oval(64, 88, 29, 19, "#fffdf2 #ffe3bb", 4.5, 0.5); i.shape("M54 94Q64 100 74 94V108Q74 118 64 118Q54 118 54 108Z", "#ff9ab4 #e8406c", 4.5); i.oval(64, 77, 11, 7.5, "#4a3568 #26163a", 0); i.shine(60, 74, 3.5, 2); i.save("doodle")


def treat():
    i = Icon(0, 0, 7, 0.98, 1); i.shape("M36 62H92L66 124Q64 127 62 124Z", "#ffd98a #d9822a", 6); i.line("M46 70L72 106M62 68L78 90M82 70L58 106M66 68L50 90", 3.5, "#a85a18"); i.oval(64, 42, 36, 32, "#ffc6e0 #f0609c", 6); i.shape("M26 54Q36 48 44 58Q54 72 62 58Q72 74 80 58Q92 48 102 54Q104 72 92 68Q82 62 80 74Q70 88 62 70Q54 80 46 68Q26 74 26 54Z", "#ffb0d2 #ee5a98", 5)
    i.oval(66, 10, 9, 9, RED, 4.5); i.shine(48, 28, 6, 8)
    for x, y, fill in ((78, 26, "#7fd0ff"), (88, 42, "#fff27a"), (60, 34, "#b4f05a"), (44, 46, "#fff27a")):
        i.oval(x, y, 3.4, 3.4, fill, 0, 0)
    i.save("treat")


def boat():
    i = Icon(0, 0, -4, 0.9, 0); i.box(58, 6, 22, 34, 5, RED, 5.5); i.box(55, 14, 28, 9, 3, WHITE, 4); i.box(28, 38, 72, 34, 6, "#ffffff #d5daf2", 5.5)
    for x in (44, 64, 84):
        i.oval(x, 54, 7, 7, GLASS, 4)
    i.shape("M4 66Q64 78 124 66Q118 106 100 112H26Q8 104 4 66Z", BLUE, 6); i.shape("M6 74Q64 86 122 74L120 84Q64 96 9 84Z", GOLD, 4)
    i.shape("M0 104Q14 94 26 104Q38 114 52 104Q64 94 78 104Q90 114 102 104Q114 94 128 104V122Q64 132 0 122Z", "#c4f4ff #3f9ff0", 5.5); i.save("boat")


def mazeflower():
    i = Icon(0, 0, 0, 0.98, 2); i.rope("M64 126V92", "#4fbf3f", 9); leaf(i, 60, 122, -1, 40); leaf(i, 68, 122, 1, 40)
    for x, y in ((64, 66), (32, 70), (96, 70), (23, 85), (105, 85), (38, 100), (90, 100), (64, 104)):
        i.oval(x, y, 19, 13, "#fffcd6 #f7d54a", 5)
    i.oval(64, 84, 34, 15, "#ffc24a #b8661c", 5); toon(i, 64, 46, 29, "#8fdcff #2b86ea", "dog", "#4f9cf0 #1a4fb8"); i.save("mazeflower")


def geyser():
    i = Icon(0, 0, 0, 0.98, 2); i.shape("M44 112Q52 84 46 60H82Q76 84 84 112Z", "#e8fcff #4fb4f5", 5.5); i.line("M58 74V104M70 70V98", 4, "#ffffff")
    for x, y, r in ((30, 70, 13), (98, 70, 13), (44, 62, 14), (84, 62, 14), (64, 66, 15)):
        i.oval(x, y, r, r * 0.9, "#ffffff #b4e8ff", 4.8)
    toon(i, 64, 41, 24, "#ffe66a #ff9d1a", "cat", "")
    for x, y in ((14, 88), (112, 90), (10, 52), (118, 52)):
        i.oval(x, y, 5, 7, "#d6f8ff #3fb4f5", 3.8)
    for x, y, rx in ((24, 114, 18), (104, 114, 18), (64, 118, 24)):
        i.oval(x, y, rx, 11, "#d9c3a4 #8b6a4c", 5)
    i.save("geyser")


# The badges on clothes: every Toon on the account may wear it, or only the one who earned it

def badge(rim, face):
    i = Icon(0, 0, 0, 1.0); i.shape(ring(64, 64, 59, 59), rim, 6); i.shape(ring(64, 64, 47, 47), face, 0, 0.6); return i


def line_story():
    i = Icon(0.03, 1.5, -5, 1.0)
    i.shape("M6 34Q34 22 64 36Q94 22 122 34V108Q94 98 64 114Q34 98 6 108Z", "#b06bff #5a22b8", 6)
    i.shape("M14 26Q42 14 64 32V102Q42 86 14 96Z", "#fffdf2 #ffe3ae", 5.5); i.shape("M114 26Q86 14 64 32V102Q86 86 114 96Z", "#fffef6 #ffd995", 5.5)
    for y in (42, 55, 68):
        i.line("M24 %dQ42 %d 55 %d" % (y, y - 7, y + 3), 5, "#c79a5c")
    i.shape("M90 34L95 47L109 48L98 57L102 71L90 63L78 71L82 57L71 48L85 47Z", GOLD, 5); i.shape("M58 98H70V124L64 117L58 124Z", RED, 4.5); i.save("line_story")


def line_hq():
    i = Icon(0, 0, 0, 1.0)
    i.shape(gear(64, 64, 61, 45, 8, 0.4), "#eef1ff #7f8ad0", 6.5); i.oval(64, 64, 33, 33, "#8b95d8 #cfd7ff", 5); i.oval(64, 64, 17, 17, "#4a3f8c #26163a", 5.5)
    i.shine(42, 30, 8, 5); i.save("line_hq")


def line_silly():
    i = Icon(0.03, 2, 5, 1.0)
    i.box(45, 2, 38, 84, 19, GLASS, 6); i.box(54, 34, 20, 60, 8, "#ff9ad0 #ff2f6e", 0, 0)
    for y in (22, 36, 50):
        i.line("M%d %dH83" % (70, y), 4.5)
    i.oval(64, 92, 35, 32, "#ff8fc4 #e31f5c", 6); i.eyes(64, 84, 11, (0, 0.2), 1.35); i.shape("M44 98Q64 108 84 98Q80 117 64 117Q48 117 44 98Z", "#ffffff #ffd9e6", 4.5, 0.3)
    i.shape("M20 20L25 31L36 34L26 40L24 52L16 43L4 44L10 33L6 22L16 27Z", GOLD, 4.5); i.shape("M106 34L110 44L120 47L111 53L109 63L101 55L91 56L96 46L92 37L101 41Z", "#9ff0ff #2f9df0", 4.5); i.save("line_silly")


def flame(i, x, y, k):
    """The Hard Mode flame, around a middle point."""
    at = lambda px, py: "%.1f %.1f" % (x + px * k, y + py * k)
    i.shape("M%s Q%s %s Q%s %s Q%s %s Q%s %s Q%s %s Q%s %s Z" % (at(2, -50), at(8, -28), at(24, -16), at(28, -26), at(25, -36), at(46, -8), at(40, 20), at(32, 46), at(0, 47), at(-36, 46), at(-40, 14), at(-40, -14), at(2, -50)), "#ffb01f #e0190b", 6.5 * max(k, 0.7))
    i.shape("M%s Q%s %s Q%s %s Q%s %s Q%s %s Z" % (at(2, -8), at(22, 8), at(21, 24), at(18, 41), at(0, 41), at(-20, 40), at(-20, 22), at(-16, 6), at(2, -8)), "#fff7a8 #ffc21c", 0, 0)


def hard():
    i = Icon(0.03, 1.5, 0, 1.0); flame(i, 64, 66, 1.15); i.save("hard")


def with_flame(name):
    """A taskline's own picture, with the flame in the corner."""
    from PIL import Image
    over = Image.open(os.path.join(OUT, "hard.png")).convert("RGBA"); base = Image.open(os.path.join(OUT, name + ".png")).convert("RGBA")
    small = over.resize((int(base.width * 0.6), int(base.height * 0.6)), Image.LANCZOS)
    base.alpha_composite(small, (base.width - small.width, base.height - small.height)); base.save(os.path.join(OUT, name + "_hard.png"))


def line_hard():
    for name in ("line_story", "line_hq", "line_silly"):
        with_flame(name)


def account_bound():
    i = badge("#7fd4ff #1f5fd0", "#f4fdff #a9defc"); toon(i, 88, 56, 25, "#ffe66a #ff9d1a", "cat", ""); toon(i, 46, 74, 29, "#8fdcff #2b86ea", "dog", "#4f9cf0 #1a4fb8"); i.save("../../wardrobe/account_bound")


def toon_bound():
    i = badge("#ffd75a #f0700c", "#fffbe6 #ffd98c"); toon(i, 60, 62, 36, "#e2b0ff #8a42dc", "cat", "")
    i.rope("M82 94Q82 74 96 74Q110 74 110 94", "#cfd7ff", 5); i.box(76, 90, 40, 32, 7, "#ff8fae #e3174c", 5.5); i.oval(96, 103, 4.5, 4.5, "#fffbe0", 0, 0); i.line("M96 104V113", 4.5, "#fffbe0"); i.save("../../wardrobe/toon_bound")


DEPTS = {
    "sell": ("#ffa0b8 #cf2f62", "#fff6f6 #ffbccb", sell),
    "cash": ("#c0f76a #1f9440", "#7be87a #1f8f48", cash),
    "law": ("#8fd4ff #1f5fcf", "#f4fbff #a9d2ff", law),
    "boss": ("#ffc874 #b05f1c", "#fffbea #ffd592", boss),
    "proto": ("#dca6ff #6f2fd0", "#fbf2ff #cfa8fb", proto),
}
ICONS = [line_story, line_hq, line_silly, hard, line_hard, cog, trolley, package, friend, phone, building, factory, skelecog, foreman, supervisor, revive, mint, part, vp, cfo, cj, ceo, office, course, field, fish, kart, golf, bean, jar, laff, bag, hole, scroll, film, ticket, cheese, pie, shirt, flower, sprout, can, doodle, treat, boat, mazeflower, geyser, account_bound, toon_bound]

if __name__ == "__main__":
    for folder in (OUT, os.path.join(OUT, "..", "..", "wardrobe")):
        os.makedirs(folder, exist_ok=True)
    want = sys.argv[1:]
    for name in DEPTS:
        if not want or name in want:
            dept(name, *DEPTS[name])
    for draw in ICONS:
        if not want or draw.__name__ in want:
            draw()
