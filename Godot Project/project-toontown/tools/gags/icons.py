"""Makes the gag icons from the photographs tools/gags/icons.gd takes of the models.

python tools/gags/icons.py <folder of photographs>
Each one is cropped, given a fat ink line, and saved in assets/gui/tutorial/gags.
"""
import math, os, sys
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "taskicons"))
import make as paint

OUT = os.path.join(HERE, "..", "..", "assets", "gui", "tutorial", "gags")
SIZE, BIG = 128, 512
INK = paint.INK


def trim(image):
    return image.crop(image.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox())


def shorten(image, top, low):
    """Takes the middle out of a long thin gag, so it is not a sliver in a small square."""
    image = trim(image); w, h = image.size
    a, b = image.crop((0, 0, w, int(h * top))), image.crop((0, int(h * (1 - low)), w, h))
    middle = lambda strip: (strip.getchannel("A").getbbox()[0] + strip.getchannel("A").getbbox()[2]) // 2
    shift = middle(a.crop((0, a.height - 4, w, a.height))) - middle(b.crop((0, 0, w, 4)))
    sheet = Image.new("RGBA", (w * 3, a.height + b.height), INK + (0,)); sheet.paste(a, (w, 0)); sheet.paste(b, (w + shift, a.height))
    return trim(sheet)


def lean(image, turn):
    return trim(image.rotate(turn, Image.BICUBIC, True))


def fit(image, reach):
    image = trim(image); k = reach / float(max(image.size))
    return image.resize((max(int(image.width * k), 1), max(int(image.height * k), 1)), Image.LANCZOS)


def lay(parts):
    sheet = Image.new("RGBA", (BIG, BIG), INK + (0,))
    for image, x, y in parts:
        layer = Image.new("RGBA", (BIG, BIG), INK + (0,)); layer.paste(image, (int(x - image.width / 2), int(y - image.height / 2)))
        sheet = Image.alpha_composite(sheet, layer)
    return sheet


def ink(image, wide):
    """A dark line all the way round, a touch heavier underneath."""
    solid = image.getchannel("A")
    edge = solid.point(lambda v: 255 if v > 90 else 0).filter(ImageFilter.MaxFilter(wide * 2 + 1)).filter(ImageFilter.GaussianBlur(wide * 0.35)).point(lambda v: min(255, max(0, (v - 90) * 4)))
    under = Image.new("L", image.size, 0); under.paste(edge, (wide // 4, wide // 3))
    line = Image.new("RGBA", image.size, INK + (255,)); line.putalpha(ImageChops.lighter(edge, under))
    return Image.alpha_composite(line, image)


def save(name, image, wide=13):
    r, g, b, a = image.split()
    rgb = ImageEnhance.Brightness(ImageEnhance.Color(Image.merge("RGB", (r, g, b))).enhance(1.12)).enhance(1.05)
    image = rgb.convert("RGBA"); image.putalpha(a)
    ink(image, wide).resize((SIZE, SIZE), Image.LANCZOS).save(os.path.join(OUT, "inventory_%s.png" % name))


def zap(sheet, points, wide):
    pen = ImageDraw.Draw(sheet)
    for tone, w in ((INK, wide + 16), ((255, 236, 90), wide)):
        pen.line(points, fill=tone + (255,), width=w, joint="curve")
        for x, y in (points[0], points[-1]):
            pen.ellipse([x - w / 2, y - w / 2, x + w / 2, y + w / 2], fill=tone + (255,))


def pixie_dust():
    icon = paint.Icon(0, 0, 0, 1)
    for x, y, r, fill in ((50, 58, 44, "#fffbc0 #ffb81a"), (98, 30, 25, "#fff6ff #ff8fd0"), (100, 94, 27, "#f0ffff #55c3ff"), (24, 106, 17, "#fffbc0 #ffb81a"), (20, 18, 14, "#f0ffff #55c3ff")):
        points = []
        for n in range(11):
            a = math.radians(-90 + n * 36 + 8); k = r if n % 2 == 0 else r * 0.46
            points.append((x + math.cos(a) * k, y + math.sin(a) * k))
        ring = []
        for a, b in zip(points, points[1:]):
            ring += [(a[0] + (b[0] - a[0]) * t / 8.0, a[1] + (b[1] - a[1]) * t / 8.0) for t in range(8)]
        icon.shape([ring + ring[:1]], fill, 5.5)
    icon.sheet.resize((SIZE, SIZE), Image.LANCZOS).save(os.path.join(OUT, "inventory_pixiedust.png"))


def main(folder):
    shot = {name[:-4]: Image.open(os.path.join(folder, name)).convert("RGBA") for name in os.listdir(folder) if name.endswith(".png")}
    full, mid = BIG - 40, BIG // 2
    special = ("ladder", "bamboo_cane", "rake", "juggling_cubes", "small_magnet", "firehose", "hydrant")
    for name in shot:
        if name not in special:
            save(name, lay([(fit(shot[name], full), mid, mid - 4)]))
    save("ladder", lay([(fit(lean(shorten(shot["ladder"], 0.17, 0.175), -14), full), mid, mid)]), 11)
    save("bamboo_cane", lay([(fit(lean(shorten(shot["bamboo_cane"], 0.32, 0.12), -28), full), mid, mid)]))
    save("rake", lay([(fit(lean(shorten(shot["rake"], 0.24, 0.12), -30), full), mid, mid)]), 10)
    # The cubes are caught far apart in the air, so they are gathered up.
    wide = trim(shot["juggling_cubes"]); solid = wide.getchannel("A").resize((wide.width, 1), Image.BOX).load()
    cubes, start = [], None
    for x in range(wide.width + 1):
        on = x < wide.width and solid[x, 0] > 0
        if on and start is None:
            start = x
        elif not on and start is not None:
            cubes.append(trim(wide.crop((start, 0, x, wide.height)))); start = None
    save("juggling_cubes", lay([(fit(cube, 246), x, y) for cube, (x, y) in zip(cubes, ((150, 150), (372, 232), (190, 376)))]))
    magnet = fit(shot["small_magnet"], full)
    save("small_magnet", lay([(fit(magnet, 350), 300, 300)]))
    # Both sizes are the same model, so the big one gets some pull drawn on.
    big = lay([(fit(magnet, 400), 306, 270)])
    zap(big, [(112, 70), (78, 112), (108, 124), (64, 176)], 18); zap(big, [(88, 300), (54, 340), (88, 354), (48, 404)], 18)
    save("big_magnet", big)
    save("firehose", lay([(fit(shot["hydrant"], 430), 196, 236), (fit(shot["firehose"], 330), 330, 344)]))
    pixie_dust()


if __name__ == "__main__":
    main(sys.argv[1])
