"""Draws the chalk WANTED posters of the Bounty Board.

    python tools/build_wanted_posters.py              (everything)
    python tools/build_wanted_posters.py critic vp    (only these bosses)

Writes assets/gui/bounty/chalk/*.png, white chalk on nothing. The names, challenges and
numbers are not in here: scenes/quests/wanted_poster.gd writes those with grain.png over them.
The faces come from assets/gui/quests/icons/bosses/, so run this again when one of those changes.

Every piece is drawn twice. The big ones are for the menu and the small ones for the board in
the playground, where fine strokes would turn to grey.
"""
import math
import os
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont, ImageOps

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FACES = os.path.join(ROOT, "assets", "gui", "quests", "icons", "bosses")
OUT = os.path.join(ROOT, "assets", "gui", "bounty", "chalk")
FONTS = os.path.join(ROOT, "assets", "toons", "fonts")
B = Image.BICUBIC

# The size a poster is drawn at, and how much of that is kept.
SIZES = {"big": ((848, 1488), .75), "small": ((368, 592), 1.0)}
FRAMES = 3
GRAIN = 256
CHALK = (255, 255, 255)
GREEN = (168, 255, 138)
SLATE = (33, 58, 48)

R = random.Random(4)


def lut(im, f):
    return im.point([max(0, min(255, int(round(f(i / 255) * 255)))) for i in range(256)])


def noise(w, h, s):
    """Soft specks about s pixels wide."""
    a, b = max(2, w // s + 2), max(2, h // s + 2)
    im = Image.frombytes("L", (a, b), bytes(int(max(0, min(255, R.gauss(128, 70)))) for _ in range(a * b)))
    return ImageOps.autocontrast(im.resize((w, h), B), cutoff=1)


def specks(v):
    return 1 if v < .62 else max(.45, 1 - (v - .62) * 4)


def fine(m):
    return ImageChops.multiply(lut(m, lambda v: v * 1.3), lut(noise(*m.size, 3), specks))


def rough(m):
    w, h = m.size
    keep = lut(Image.blend(noise(w, h, 2), noise(w, h, 5), .45), lambda v: 1 if v < .54 else max(.22, 1 - (v - .54) * 7))
    soft = lut(noise(w, h, 3), lambda v: .74 + .26 * v)
    return ImageChops.multiply(ImageChops.multiply(lut(m, lambda v: v * 1.35), keep), soft)


def face(path, room):
    """The boss as somebody would draw him in chalk: the dark parts stay slate, the middle tones
    are strokes and the light parts are rubbed in."""
    im = Image.open(path).convert("RGBA")
    k = min(room[0] / im.width, room[1] / im.height)
    im = im.resize((int(im.width * k), int(im.height * k)), Image.LANCZOS)
    p = 8
    c = Image.new("RGBA", (im.width + 2 * p, im.height + 2 * p))
    c.paste(im, (p, p))
    a = c.split()[3]
    w, h = c.size
    flat = Image.new("RGB", c.size)
    flat.paste(c.convert("RGB"), mask=a)
    gray = flat.convert("L").filter(ImageFilter.GaussianBlur(1.0))
    px = sorted(v for v, q in zip(gray.tobytes(), a.tobytes()) if q > 128)
    lo, hi = px[len(px) * 7 // 100] / 255, px[len(px) * 94 // 100] / 255
    light = ImageChops.multiply(lut(gray, lambda v: max(0, min(1, (v - lo) / (hi - lo))) ** 1.1), a)
    edge = lut(ImageOps.autocontrast(gray).filter(ImageFilter.GaussianBlur(.8)).filter(ImageFilter.FIND_EDGES), lambda v: v * 4.2 - .28)
    edge = ImageChops.multiply(edge, a)
    ImageDraw.Draw(edge).rectangle((0, 0, w - 1, 2), fill=0)
    rim = ImageChops.subtract(a.filter(ImageFilter.MaxFilter(5)), a.filter(ImageFilter.MinFilter(3))).filter(ImageFilter.GaussianBlur(.8))
    hatch = Image.new("L", (w, h))
    d = ImageDraw.Draw(hatch)
    x = -h
    while x < w + h:
        d.line([(x + h * t / 12 * .95 + R.uniform(-.8, .8), h * t / 12) for t in range(13)], fill=255, width=5)
        x += 9 + R.uniform(-.9, .9)
    hatch = hatch.filter(ImageFilter.GaussianBlur(.8))
    fill = ImageChops.multiply(lut(light, lambda v: v ** .8 * .9), ImageChops.lighter(hatch, lut(light, lambda v: max(0, (v - .45) * 1.7))))
    return ImageChops.lighter(ImageChops.lighter(fill, lut(rim, lambda v: v * .95)), lut(edge, lambda v: v * .8))


def wobbly(p, q, amp):
    n = max(6, int(math.dist(p, q) / 14))
    o = [R.gauss(0, amp) for _ in range(n + 4)]
    o = [sum(o[i:i + 5]) / 5 for i in range(n)]
    dx, dy = q[0] - p[0], q[1] - p[1]
    long = math.hypot(dx, dy) or 1
    return [(p[0] + dx * i / (n - 1) - dy / long * o[i], p[1] + dy * i / (n - 1) + dx / long * o[i]) for i in range(n)]


class Layer:
    def __init__(self, w, h):
        self.im = Image.new("L", (w, h))
        self.d = ImageDraw.Draw(self.im)

    def line(self, p, q, wide=4, amp=2.2):
        path = wobbly(p, q, amp)
        self.d.line(path, fill=255, width=wide, joint="curve")
        if wide > 5:
            for x, y in (path[0], path[-1]):
                self.d.ellipse((x - wide / 2, y - wide / 2, x + wide / 2, y + wide / 2), fill=255)

    def out(self):
        return self.im.filter(ImageFilter.GaussianBlur(.7))


# The letters as strokes on a 5 by 7 grid, and where the Western feet go.
GLYPHS = {
    "W": [(0, 0, 1.3, 7), (1.3, 7, 2.5, 2.2), (2.5, 2.2, 3.7, 7), (3.7, 7, 5, 0)],
    "A": [(.3, 7, 2.5, 0), (2.5, 0, 4.7, 7), (1.2, 4.6, 3.8, 4.6)],
    "N": [(.6, 7, .6, 0), (.6, 0, 4.4, 7), (4.4, 7, 4.4, 0)],
    "T": [(2.5, 0, 2.5, 7), (.1, .2, 4.9, .2)],
    "E": [(.8, 0, .8, 7), (.8, .2, 4.5, .2), (.8, 3.5, 3.6, 3.5), (.8, 6.8, 4.6, 6.8)],
    "D": [(.8, 0, .8, 7), (.8, .2, 2.8, .2), (2.8, .2, 4.5, 1.9), (4.5, 1.9, 4.5, 5.1), (4.5, 5.1, 2.8, 6.8), (2.8, 6.8, .8, 6.8)],
    "C": [(4.5, 1.6, 3.2, .2), (3.2, .2, 1.8, .2), (1.8, .2, .5, 1.8), (.5, 1.8, .5, 5.2), (.5, 5.2, 1.8, 6.8), (1.8, 6.8, 3.2, 6.8), (3.2, 6.8, 4.5, 5.4)],
    "U": [(.7, 0, .7, 5.4), (.7, 5.4, 1.8, 6.8), (1.8, 6.8, 3.2, 6.8), (3.2, 6.8, 4.3, 5.4), (4.3, 5.4, 4.3, 0)],
    "H": [(.7, 0, .7, 7), (4.3, 0, 4.3, 7), (.7, 3.5, 4.3, 3.5)],
    "G": [(4.5, 1.6, 3.2, .2), (3.2, .2, 1.8, .2), (1.8, .2, .5, 1.8), (.5, 1.8, .5, 5.2), (.5, 5.2, 1.8, 6.8), (1.8, 6.8, 3.4, 6.8), (3.4, 6.8, 4.4, 5.8), (4.4, 5.8, 4.4, 3.9), (4.4, 3.9, 3, 3.9)],
    "!": [(2.5, 0, 2.5, 4.4), (2.5, 6.4, 2.5, 6.9)],
}
FEET = {"W": [(0, 0), (5, 0)], "A": [(.3, 7), (4.7, 7)], "N": [(.6, 0), (.6, 7), (4.4, 0)], "T": [(2.5, 7)], "H": [(.7, 0), (.7, 7), (4.3, 0), (4.3, 7)], "U": [(.7, 0), (4.3, 0)]}


def slab(layer, word, cx, y, h, wide, gap=6.2):
    u = h / 7
    step = u * gap
    x = cx - step * len(word) / 2 + u * .6
    for c in word:
        j = R.gauss(0, 1.2)
        for a, b, p, q in GLYPHS[c]:
            layer.line((x + a * u, y + b * u + j), (x + p * u, y + q * u + j), wide, 1.0)
        for a, b in FEET.get(c, []):
            layer.line((x + (a - .8) * u, y + b * u + j), (x + (a + .8) * u, y + b * u + j), max(3, int(wide * .7)), .6)
        x += step


def frame(w, h):
    """The crooked double frame with two curled corners, and WANTED across the top. The top
    stops where the label above it ends."""
    t, m, b, c = int(h * .075), int(w * .055), h - int(h * .02), w * .10
    layer = Layer(w, h)
    path = [(m, t), (w - m - c, t + 2), (w - m, t + c), (w - m + 1, b), (m + c * .8, b + 1), (m - 1, b - c * .8)]
    for i in range(6):
        layer.line(path[i], path[(i + 1) % 6], max(3, w // 85))
    e = max(2, w // 110)
    layer.line((w - m - c, t + 2), (w - m - c + 3, t + c - 2), e)
    layer.line((w - m - c + 3, t + c - 2), (w - m, t + c), e)
    layer.line((m + c * .8, b), (m + c * .75, b - c * .72), e)
    layer.line((m + c * .75, b - c * .72), (m, b - c * .8), e)
    outer = rough(layer.out())
    layer = Layer(w, h)
    i = w * .035
    path = [(m + i, t + i), (w - m - c - i * .4, t + i), (w - m - i, t + c + i * .5), (w - m - i, b - i), (m + c * .8 + i * .4, b - i), (m + i, b - c * .8 - i * .4)]
    for k in range(6):
        layer.line(path[k], path[(k + 1) % 6], 2, 1.5)
    inner = lut(rough(layer.out()), lambda v: v * .7)
    layer = Layer(w, h)
    slab(layer, "WANTED", w / 2, t + h * .05, h * .085, max(4, int(w * .024)))
    return ImageChops.lighter(ImageChops.lighter(outer, inner), rough(layer.out()))


def smudge(w, h):
    layer = Layer(w, h)
    layer.d.rounded_rectangle((w * .08, h * .12, w * .92, h * .95), 40, fill=255)
    return lut(ImageChops.multiply(layer.im.filter(ImageFilter.GaussianBlur(24)), noise(w, h, 46)), lambda v: v * .15)


def words(layer, said, cx, y, size, room, name="LilitaOne-Regular.ttf"):
    path = os.path.join(FONTS, name)
    while size > 11 and ImageFont.truetype(path, size).getlength(said) > room:
        size -= 1
    font = ImageFont.truetype(path, size)
    layer.d.text((cx - font.getlength(said) / 2, y), said, font=font, fill=255)


def question(w, h):
    layer = Layer(w, h)
    words(layer, "?", w / 2, h * .25, int(h * .31), w)
    return rough(layer.out())


def reward(w, h):
    layer = Layer(w, h)
    words(layer, "REWARD", w / 2, h * .782, int(h * .05), w * .8, "vtRemingtonPortable.ttf")
    for s in (-1, 1):
        layer.line((w / 2 + s * w * .19, h * .81), (w / 2 + s * w * .36, h * .81), 2, 1)
    return fine(layer.out())


def caught(w, h):
    """In green over the face, with the chalk under it wiped away."""
    layer = Layer(w, h)
    slab(layer, "CAUGHT!", w / 2, h * .445, h * .092, max(7, int(w * .034)), 6.0)
    im = layer.im.rotate(15, resample=B, center=(w / 2, h * .49)).filter(ImageFilter.GaussianBlur(.7))
    halo = lut(im.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(5)), lambda v: min(.72, v * 1.2))
    top = Image.merge("RGBA", [*Image.new("RGB", (w, h), GREEN).split(), rough(im)])
    return Image.alpha_composite(Image.merge("RGBA", [*Image.new("RGB", (w, h), SLATE).split(), halo]), top)


def grain():
    """The specks that the game's own writing goes through. It repeats, so its edges are blended."""
    n, m = GRAIN, 32
    a = noise(n + m, n + m, 3)
    ramp = Image.linear_gradient("L").resize((n + m, m))
    a.paste(Image.composite(a.crop((0, 0, n + m, m)), a.crop((0, n, n + m, n + m)), ramp), (0, 0))
    ramp = Image.linear_gradient("L").rotate(90).resize((m, n + m))
    a.paste(Image.composite(a.crop((0, 0, m, n + m)), a.crop((n, 0, n + m, n + m)), ramp), (0, 0))
    return lut(a.crop((0, 0, n, n)), specks)


IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://assets/gui/bounty/%s"

[params]

compress/mode=0
compress/high_quality=false
compress/lossy_quality=0.7
compress/normal_map=0
mipmaps/generate=true
mipmaps/limit=-1
process/fix_alpha_border=false
process/size_limit=0
detect_3d/compress_to=0
"""


def import_note(name):
    """These are shown much smaller than they are, so they need their small copies. The editor
    keeps what this says when it brings the picture in for the first time."""
    path = os.path.join(ROOT, "assets", "gui", "bounty", name + ".import")
    if not os.path.exists(path):
        with open(path, "w", newline="\n") as out:
            out.write(IMPORT % name)


def keep(im, name, scale=1.0):
    if scale != 1.0:
        im = im.resize((round(im.width * scale), round(im.height * scale)), Image.LANCZOS)
    if im.mode == "L" and name != "grain":
        im = Image.merge("LA", [Image.new("L", im.size, 255), im])
    import_note("chalk/%s.png" % name)
    im.save(os.path.join(OUT, name + ".png"), optimize=True)


def main():
    os.makedirs(OUT, exist_ok=True)
    asked = sys.argv[1:]
    bosses = sorted(n[5:-4] for n in os.listdir(FACES) if n.startswith("boss_") and n.endswith(".png"))
    for size, ((w, h), scale) in SIZES.items():
        for boss in bosses:
            if asked and boss not in asked:
                continue
            R.seed(boss)
            f = face(os.path.join(FACES, "boss_%s.png" % boss), (int(w * .74), int(h * .375)))
            keep(rough(f), "%s_%s" % (boss, size), scale)
        if asked:
            continue
        for i in range(FRAMES):
            R.seed(40 + i)
            keep(frame(w, h), "frame_%d_%s" % (i, size), scale)
        for name, draw in (("smudge", smudge), ("question", question), ("reward", reward), ("caught", caught)):
            R.seed(name)
            # The smudge is a blur, so it does not need to be sharp.
            keep(draw(w, h), "%s_%s" % (name, size), .25 if name == "smudge" else scale)
    if not asked:
        R.seed("grain")
        keep(grain(), "grain")
    print("%d bosses, %d pictures" % (len(bosses), len([n for n in os.listdir(OUT) if n.endswith(".png")])))


if __name__ == "__main__":
    main()
