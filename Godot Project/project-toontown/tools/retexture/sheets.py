"""Packs old pictures onto sheets for a repaint, and cuts the repainted sheets up again.

    python sheets.py make OUT_FOLDER            writes the three trial sheets and a .json with where everything is
    python sheets.py pack LIST.json OUT_FOLDER  the same for any list of {"sheet", "key", "pictures": [[name, x, y, longest]]},
                                                names counted from the assets folder
    python sheets.py cut SHEET.json REPAINT.png OUT_FOLDER

The repaint may come back in another size, as long as the sheet is still square and nothing
has moved. See-through parts are flat green on the sheet and are cut out again afterwards.
"""
import json
import os
import shutil
import sys

from PIL import Image, ImageChops, ImageFilter, ImageStat

ASSETS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets").replace("\\", "/") + "/"
RACING = ASSETS + "racing/"
SIDE = 2048
GREEN = (0, 200, 60)
PINK = (230, 0, 230)
EDGE = 12


def grid(names, across, cell, gap, left=None, top=None):
    left = gap if left is None else left
    top = gap if top is None else top
    return [(n, left + (i % across) * (cell + gap), top + (i // across) * (cell + gap), cell) for i, n in enumerate(names)]


# Picture, left, top, and how wide its longest side is on the sheet.
SHEETS = {
    "1-track": [
        ("tracks/speedway_a_16.png", 24, 24, 2000),
        ("tracks/speedway_a_13.png", 24, 1048, 960),
        ("tracks/speedway_a_15.png", 24, 1552, 960),
        ("tracks/speedway_a_14.png", 1032, 1048, 640),
        ("tracks/speedway_a_11.png", 1032, 1712, 624),
    ],
    "2-kart": [
        ("karts/kart_0_1.png", 24, 24, 984),
        ("karts/kart_0_5.png", 1040, 24, 984),
        ("karts/kart_1_3.png", 24, 1040, 984),
        ("karts/kart_0_3.png", 1040, 1040, 960),
        ("karts/kart_0_4.png", 1040, 1546, 960),
    ],
    "3-decals-and-wheels": grid(
        ["maps/kart1_SideDecal_%d.png" % n for n in range(1, 11)]
        + ["maps/kart1_HoodDecal_%d.png" % n for n in range(1, 11)]
        + ["maps/kart_Rim_%d.png" % n for n in (1, 4, 6, 10, 15)], 5, 376, 28),
}


def shape(size, longest):
    scale = longest / float(max(size))
    return int(round(size[0] * scale)), int(round(size[1] * scale))


def pad(picture, edge):
    """Its own outermost pixels go on a little way, so nothing bleeds in from next door."""
    w, h = picture.size
    out = Image.new("RGB", (w + edge * 2, h + edge * 2))
    out.paste(picture.crop((0, 0, 1, h)).resize((edge, h)), (0, edge))
    out.paste(picture.crop((w - 1, 0, w, h)).resize((edge, h)), (w + edge, edge))
    out.paste(picture, (edge, edge))
    out.paste(out.crop((0, edge, w + edge * 2, edge + 1)).resize((w + edge * 2, edge)), (0, 0))
    out.paste(out.crop((0, h + edge - 1, w + edge * 2, h + edge)).resize((w + edge * 2, edge)), (0, h + edge))
    return out


def pack(jobs, folder):
    with open(jobs) as rows:
        for job in json.load(rows):
            lay(job["sheet"], job["pictures"], folder, ASSETS, PINK if job["key"] == "pink" else GREEN)


def make(folder):
    for title, places in SHEETS.items():
        lay(title, places, folder, RACING, GREEN)


def lay(title, places, folder, base, key):
    if True:
        sheet = Image.new("RGB", (SIDE, SIDE), key)
        rows = []
        for name, x, y, longest in places:
            old = Image.open(base + name).convert("RGBA")
            size = shape(old.size, longest)
            assert x + size[0] + EDGE <= SIDE and y + size[1] + EDGE <= SIDE, name
            # Colours that are partly see-through go on solid. How see-through they are comes
            # from the old picture again when the sheet is cut.
            solid = old.split()[3].resize(size, Image.BICUBIC).point(lambda v: max(0, min(255, (v - 12) * 6)))
            card = Image.new("RGB", size, key)
            # Weighed by how solid each spot is, or hidden colours leak into the edges.
            card.paste(old.convert("RGBa").resize(size, Image.BICUBIC).convert("RGBA").convert("RGB"), (0, 0), solid)
            # Decals and wheels stand alone. Everything else runs on to its edges.
            if old.split()[3].getextrema()[0] < 250:
                sheet.paste(card, (x, y))
            else:
                sheet.paste(pad(card, EDGE), (x - EDGE, y - EDGE))
            # Swapping takes the old picture out of the game, and cutting still needs it.
            keep = os.path.join(folder, "originals", name)
            if not os.path.isdir(os.path.dirname(keep)):
                os.makedirs(os.path.dirname(keep))
            shutil.copyfile(base + name, keep)
            rows.append({"name": name, "x": x, "y": y, "w": size[0], "h": size[1]})
        for a in rows:
            for b in rows:
                assert a is b or a["x"] + a["w"] + EDGE * 2 <= b["x"] or b["x"] + b["w"] + EDGE * 2 <= a["x"] or a["y"] + a["h"] + EDGE * 2 <= b["y"] or b["y"] + b["h"] + EDGE * 2 <= a["y"], (a, b)
        sheet.save(os.path.join(folder, "sheet-%s.png" % title))
        with open(os.path.join(folder, "sheet-%s.json" % title), "w") as out:
            json.dump({"side": SIDE, "key": list(key), "pictures": rows}, out, indent=1)


def repeats(old, across):
    """Whether the old picture meets itself, left to right or top to bottom."""
    w, h = old.size
    a = old.crop((0, 0, 1, h) if across else (0, 0, w, 1))
    b = old.crop((w - 1, 0, w, h) if across else (0, h - 1, w, h))
    return sum(ImageStat.Stat(ImageChops.difference(a, b)).mean[:3]) / 3 < 8


def meet(new, across):
    """Both edges lean to the colour halfway between them, so the picture repeats without a line."""
    w, h = new.size
    long, wide = (h, w) if across else (w, h)
    band = wide // 10
    dots = new.load()
    for i in range(long):
        a = dots[(0, i) if across else (i, 0)]
        b = dots[(wide - 1, i) if across else (i, wide - 1)]
        half = [(b[c] - a[c]) / 2.0 for c in range(3)]
        # Something that starts right on the edge, like a dash on a road, is left as it is.
        most = max(abs(c) for c in half)
        half = [c * max(0.0, min(1.0, (30 - most) / 15.0)) for c in half]
        for j in range(band):
            t = 1.0 - j / float(band)
            t = t * t * (3 - 2 * t)
            for at, sign in ((j, 1), (wide - 1 - j, -1)):
                spot = (at, i) if across else (i, at)
                dot = dots[spot]
                dots[spot] = tuple(max(0, min(255, int(round(dot[c] + sign * half[c] * t)))) for c in range(3))


# Places where the repaint made something up: the old picture shows there instead.
# Left, top, right and bottom, as parts of the whole.
PUT_BACK = {"tracks/speedway_a_15.png": (.93, 0, 1, 1)}


def cut(plan, repaint, folder):
    originals = os.path.join(os.path.dirname(os.path.abspath(plan)), "originals")
    with open(plan) as rows:
        rows = json.load(rows)
    sheet = Image.open(repaint).convert("RGB")
    assert abs(sheet.size[0] - sheet.size[1]) <= 2, "The repaint is not square: %s" % (sheet.size,)
    k = sheet.size[0] / float(rows["side"])
    for row in rows["pictures"]:
        old = Image.open(os.path.join(originals, row["name"])).convert("RGBA")
        times = 8
        while max(old.size) * times > 1024:
            times //= 2
        size = (old.size[0] * times, old.size[1] * times)
        box = (int(round(row["x"] * k)), int(round(row["y"] * k)), int(round((row["x"] + row["w"]) * k)), int(round((row["y"] + row["h"]) * k)))
        new = sheet.crop(box).resize(size, Image.LANCZOS)
        if row["name"] in PUT_BACK:
            part = PUT_BACK[row["name"]]
            mask = Image.new("L", size, 0)
            mask.paste(255, tuple(int(round(part[i] * size[i % 2])) for i in range(4)))
            mask = ImageChops.lighter(mask.filter(ImageFilter.GaussianBlur(size[0] // 100)), mask)
            new.paste(old.convert("RGB").resize(size, Image.BICUBIC), (0, 0), mask)
        for across in (True, False):
            if repeats(old.convert("RGB"), across):
                meet(new, across)
        clear = old.split()[3]
        if clear.getextrema()[0] < 250:
            r, g, b = new.split()
            pink = tuple(rows.get("key", GREEN)) == PINK
            green = ImageChops.subtract(ImageChops.darker(r, b), g) if pink else ImageChops.subtract(g, ImageChops.lighter(r, b))
            most = PINK[0] if pink else GREEN[1] - max(GREEN[0], GREEN[2])
            key = green.point(lambda v: max(0, min(255, int(255 - (v - most * .25) * 255 / (most * .55)))))
            soft = clear.resize(size, Image.BICUBIC).filter(ImageFilter.MaxFilter(times + 1 if times % 2 == 0 else times))
            # Something that was green all along is not background.
            red, was, blue = old.convert("RGB").split()
            like = ImageChops.subtract(ImageChops.darker(red, blue), was) if pink else ImageChops.subtract(was, ImageChops.lighter(red, blue))
            own = ImageChops.darker(like.point(lambda v: 255 if v > 24 else 0), clear.point(lambda v: 255 if v > 24 else 0))
            own = own.resize(size, Image.BICUBIC)
            alpha = ImageChops.darker(ImageChops.lighter(key, own), soft)
            # Green that crept into the edges comes out.
            if pink:
                over = ImageChops.subtract(ImageChops.darker(r, b), g)
                clean = Image.merge("RGB", (ImageChops.subtract(r, over), g, ImageChops.subtract(b, over)))
            else:
                clean = Image.merge("RGB", (r, ImageChops.darker(g, ImageChops.lighter(r, b)), b))
            edge = alpha.filter(ImageFilter.MinFilter(5)).point(lambda v: 0 if v > 250 else 255)
            new.paste(clean, (0, 0), ImageChops.subtract(edge, own))
        else:
            alpha = Image.new("L", size, 255)
        new = new.convert("RGBA")
        new.putalpha(alpha)
        path = os.path.join(folder, row["name"])
        if not os.path.isdir(os.path.dirname(path)):
            os.makedirs(os.path.dirname(path))
        new.save(path)
    print("cut %d pictures" % len(rows["pictures"]))


if __name__ == "__main__":
    if sys.argv[1] == "make":
        make(sys.argv[2])
    elif sys.argv[1] == "pack":
        pack(sys.argv[2], sys.argv[3])
    else:
        cut(*sys.argv[2:5])
