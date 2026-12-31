"""Cuts repainted sheets into game pictures and keeps them true to the old ones.

    python trim.py SHEETS_FOLDER LOCAL_FOLDER OUT_FOLDER NAME...

For every sheet NAME it takes sheet-NAME.json, repaint-NAME.png (when there is one) and
NAME.png from LOCAL_FOLDER, which is the old sheet with its edges pulled sharp. The repaint is
used wherever it agrees with the old picture. Where it lost a soft shadow the shadow goes back,
and where it made something up, or left something out, the sharpened old picture shows instead.
Prints one line for each picture: its name and how much of it came from the old one.
"""
import json
import os
import sys
from multiprocessing import Pool

from PIL import Image, ImageChops, ImageFilter, ImageStat

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sheets  # noqa: E402

TIMES = 4
MOST = 1024


def most_of(channels):
    return ImageChops.lighter(ImageChops.lighter(channels[0], channels[1]), channels[2])

# Looked at by eye: the repaint misread these, so the old drawing is sharpened instead.
OLD_DRAWING = ("neighborhoods/donalds_dock/donalds_dock_61.png", "racing/maps/kart3_SideDecal_1.png", "racing/maps/kart3_HoodDecal_1.png", "racing/maps/kart2_SideDecal_1.png", "racing/maps/kart2_HoodDecal_1.png", "racing/tracks/rural_b2_1.png", "toons/accessories/maps/tt_t_chr_avt_acc_sho_athleticBlack.png", "toons/clothes/desat_shorts_1.png", "cog_hq/offices/room_102_18.png", "parties/dance_4.png", "neighborhoods/toontown_central/toontown_central_22.png", "interiors/pet_shop/pet_shop_1000_14.png", "neighborhoods/toontown_central/streets/loopy_lane_70.png", "minigames/gag_tank_2.png", "neighborhoods/donalds_dock/streets/barnacle_boulevard_28.png", "estate/furniture/BanannaSplitShower_2.png", "cog_hq/cashbot_cfo_12.png", "cog_hq/cashbot_cfo_5.png", "minigames/tart_0.png", "toons/parts/torso_ld_1.png", "cog_hq/cashbot_trainyard_19.png", "minigames/gag_tank_0.png",
    "cog_hq/sellbot_factory_15.png", "cog_hq/sellbot_factory_39.png", "cog_hq/sellbot_factory_67.png", "cog_hq/trains/box_car_5.png",
    "cog_hq/mint/room_16_1.png", "cog_hq/courses/room_5_6.png", "cog_hq/courses/room_17_10.png",
    "neighborhoods/donalds_dreamland/donalds_dreamland_6.png", "neighborhoods/donalds_dreamland/streets/lullaby_lane_25.png")
# Too small or too soft for sharp edges, so these are only enlarged.
SMOOTH = ("minigames/treehouse_11.png", "cog_hq/cashbot_trainyard_30.png", "neighborhoods/toontown_central/toontown_central_46.png", "neighborhoods/toontown_central/toontown_central_45.png", "racing/tracks/rural_b2_18.png", "toons/clothes/catalog/CowboyShorts1.png", "toons/parts/torso_ls_250_1.png", "interiors/kart_shop/kart_shop_3.png", "interiors/kart_shop/kart_shop_2.png", "cog_hq/sellbot_factory_exterior_17.png", "racing/tracks/rural_b2_0.png", "toons/clothes/catalog/desat_shorts_3.png", "toons/parts/torso_ld_250_2.png")


def outside(a, b):
    """How far a leaves the range that b has close by."""
    out = []
    for x, y in zip(a.split(), b.split()):
        high = ImageChops.subtract(x, y.filter(ImageFilter.MaxFilter(7)))
        low = ImageChops.subtract(y.filter(ImageFilter.MinFilter(7)), x)
        out.append(ImageChops.lighter(high, low))
    return most_of(out)


def lean(picture, key):
    """How strongly each spot leans to the key colour, as the gap between its main and other channels."""
    main = key.index(max(key))
    parts = picture.split()
    others = [parts[i] for i in range(3) if i != main]
    if max(key) - min(key) < 40:
        return Image.new("RGB", picture.size)
    gap = ImageChops.subtract(parts[main], ImageChops.lighter(*others))
    if sorted(key)[1] > max(key) * .6:
        # Purple and the like: two strong channels against the weak one.
        weak = key.index(min(key))
        gap = ImageChops.subtract(ImageChops.darker(*[parts[i] for i in range(3) if i != weak]), parts[weak])
    return Image.merge("RGB", (gap, gap, gap))


def background(card, clear):
    """The colour the repaint really has behind the picture."""
    small = card.resize((64, 64), Image.NEAREST)
    gone = clear.filter(ImageFilter.MaxFilter(3)).resize((64, 64), Image.NEAREST)
    dots = [c for c, a in zip(small.getdata(), gone.getdata()) if a < 8]
    if len(dots) < 6:
        return None
    return tuple(sorted(d[i] for d in dots)[len(dots) // 2] for i in range(3))


def one(old, card, local, letters):
    times = TIMES
    while max(old.size) * times > MOST and times > 1:
        times //= 2
    size = (old.size[0] * times, old.size[1] * times)
    clear = old.split()[3]
    holes = clear.getextrema()[0] < 250
    local = local.resize(size, Image.LANCZOS)
    plain = old.convert("RGBa").resize(size, Image.BICUBIC).convert("RGBA").convert("RGB")
    if max(old.size) <= 128 and not letters:
        # Pulling edges tight makes the smallest pictures ragged, so those get half of it.
        sure = clear.filter(ImageFilter.MinFilter(3)).resize(size, Image.BICUBIC).point(lambda v: v // 2)
        local = Image.composite(plain, local, sure)
    soft = clear.resize(size, Image.BICUBIC)
    # The old outline, only tighter. Glass and soft shadows stay as see-through as they were.
    tight = soft.filter(ImageFilter.GaussianBlur(times * .35)).point(lambda v: max(0, min(255, int((v - 128) * 2.4 + 128))))
    glass = clear.point(lambda v: 255 if 8 < v < 244 else 0).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MaxFilter(5))
    glass = glass.resize(size, Image.BICUBIC).filter(ImageFilter.GaussianBlur(times * .5))
    if not letters:
        tight = Image.composite(soft, tight, glass)
    if letters:
        new = Image.new("RGB", size, (255, 255, 255))
        return new, tight, 1.0
    alpha = tight if holes else Image.new("L", size, 255)
    back = 1.0
    if card is None:
        new = local
    else:
        new = card.resize(size, Image.LANCZOS)
        inside = Image.new("L", size, 255)
        key = None
        if holes:
            key = background(card, clear)
            grown = tight.filter(ImageFilter.MaxFilter(times + 1 | 1))
            shrunk = tight.filter(ImageFilter.MinFilter(times + 1 | 1))
            if key:
                far = most_of(ImageChops.difference(new, Image.new("RGB", size, key)).split())
                seen = far.point(lambda v: max(0, min(255, (v - 24) * 4)))
                alpha = ImageChops.lighter(shrunk, ImageChops.darker(grown, seen))
                alpha = Image.composite(soft, alpha, glass)
            inside = alpha.filter(ImageFilter.MinFilter(5)).point(lambda v: 255 if v > 70 else 0)
            inside = inside.filter(ImageFilter.GaussianBlur(.8))
        if key and holes:
            # Paint that took on some of the colour behind the picture. Only near an edge.
            edge = ImageChops.invert(tight.filter(ImageFilter.MinFilter(2 * times + 1)))
            toward = most_of(ImageChops.subtract(lean(new, key), lean(local, key)).split())
            edge = ImageChops.multiply(edge, toward.point(lambda v: max(0, min(255, (v - 5) * 25))).filter(ImageFilter.MaxFilter(3)))
            inside = ImageChops.darker(inside, ImageChops.invert(edge.filter(ImageFilter.GaussianBlur(1))))
        # The outermost row was painted right against its neighbours on the sheet.
        rim = Image.new("L", size, 0)
        wide = max(2, times)
        if min(size) > 6 * wide:
            rim.paste(255, (wide, wide, size[0] - wide, size[1] - wide))
            inside = ImageChops.darker(inside, rim.filter(ImageFilter.GaussianBlur(1)))
        new = Image.composite(new, local, inside)
        # Soft shadows and overall colour as they were.
        q = (max(8, size[0] // 8), max(8, size[1] // 8))
        a = local.resize(q, Image.BOX).filter(ImageFilter.GaussianBlur(max(q) / 24.0))
        b = new.resize(q, Image.BOX).filter(ImageFilter.GaussianBlur(max(q) / 24.0))
        up = ImageChops.subtract(a, b).resize(size, Image.BICUBIC)
        down = ImageChops.subtract(b, a).resize(size, Image.BICUBIC)
        new = ImageChops.subtract(ImageChops.add(new, up), down)
        # Anything made up or left out.
        q = (max(8, size[0] * 2 // times), max(8, size[1] * 2 // times))
        a = local.resize(q, Image.BOX).filter(ImageFilter.GaussianBlur(1.6))
        b = new.resize(q, Image.BOX).filter(ImageFilter.GaussianBlur(1.6))
        wrong = ImageChops.lighter(outside(b, a), outside(a, b)).filter(ImageFilter.GaussianBlur(1.5))
        wrong = wrong.point(lambda v: 255 if v > 13 else 0).filter(ImageFilter.MaxFilter(13)).filter(ImageFilter.GaussianBlur(3))
        back = ImageStat.Stat(wrong).mean[0] / 255.0
        if back > .4:
            new, back = local, 1.0
            if holes:
                alpha = tight
        else:
            new = Image.composite(local, new, wrong.resize(size, Image.BICUBIC))
            if holes:
                alpha = Image.composite(tight, alpha, wrong.resize(size, Image.BICUBIC))
    if holes:
        # Glass so clear that it all but vanished on the sheet keeps its own colour.
        thin = soft.point(lambda v: max(0, min(255, (90 - v) * 8)) if v > 3 else 0)
        new = Image.composite(plain, new, ImageChops.multiply(thin, glass))
    flat = old.convert("RGB").split()
    spread = ImageChops.lighter(ImageChops.difference(flat[0], flat[1]), ImageChops.difference(flat[2], flat[1]))
    if ImageStat.Stat(spread).mean[0] < 1.0 and sum(spread.histogram()[9:]) * 400 < old.size[0] * old.size[1]:
        new = new.convert("L").convert("RGB")
    if min(size) >= 32:
        for across in (True, False):
            if sheets.repeats(old.convert("RGB"), across):
                sheets.meet(new, across)
    return new, alpha, back


def hidden(old, new, alpha, worn):
    """Under the see-through parts lies a colour too, and what Toons wear shows it. That stays as it was."""
    raw = old.convert("RGB").resize(new.size, Image.BICUBIC)
    solid = alpha.point(lambda v: 255 if v > (127 if worn else 7) else 0)
    if not worn:
        solid = solid.filter(ImageFilter.MaxFilter(9))
    return Image.composite(new, raw, solid.filter(ImageFilter.GaussianBlur(.7)))


def sheet(job):
    folder, painted, out, name = job
    with open("%s/sheet-%s.json" % (folder, name)) as rows:
        rows = json.load(rows)
    local = Image.open("%s/%s.png" % (painted, name)).convert("RGB")
    repaint = "%s/repaint-%s.png" % (folder, name)
    repaint = Image.open(repaint).convert("RGB") if os.path.exists(repaint) else None
    lines = []
    for row in rows["pictures"]:
        old = Image.open("%s/originals/%s" % (folder, row["name"])).convert("RGBA")
        cards = []
        for source in (repaint, local):
            if source is None:
                cards.append(None)
                continue
            k = source.size[0] / float(rows["side"])
            cards.append(source.crop(tuple(int(round(v * k)) for v in (row["x"], row["y"], row["x"] + row["w"], row["y"] + row["h"]))))
        if row["name"] in SMOOTH:
            big = old.convert("RGBa").resize((old.size[0] * TIMES, old.size[1] * TIMES), Image.BICUBIC).convert("RGBA")
            new, alpha, back = big.convert("RGB"), big.split()[3], 1.0
        else:
            card = None if row["name"] in OLD_DRAWING else cards[0]
            new, alpha, back = one(old, card, cards[1], name.startswith("letters"))
        if old.split()[3].getextrema()[0] < 250:
            if not name.startswith("letters"):
                new = hidden(old, new, alpha, row["name"].startswith("toons/"))
            new.putalpha(alpha)
        path = os.path.join(out, row["name"])
        try:
            os.makedirs(os.path.dirname(path))
        except OSError:
            pass
        new.save(path)
        lines.append("%s\t%s\t%.2f" % (name, row["name"], back))
    return lines


if __name__ == "__main__":
    pool = Pool(12)
    for lines in pool.imap_unordered(sheet, [tuple(sys.argv[1:4]) + (n,) for n in sys.argv[4:]]):
        print("\n".join(lines))
