"""Makes the three-department plaques for the elevators out of the four-department ones.

Two badges go on top and the third one in the middle below them.

    python tools/build_shared_emblems.py
"""
from itertools import combinations
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageStat

HERE = Path(__file__).resolve().parent.parent / "assets/buildings/multi/emblems"
NAMES = ["sellbot", "cashbot", "lawbot", "bossbot", "protobot"]
UNIT = 1536 / 400
HALF = 74
SPOTS = {"left": (122, 104), "right": (279, 104), "low": (200, 256)}
FROM = {"sellbot": ("four-department", (122, 104)), "cashbot": ("four-department", (279, 104)), "lawbot": ("four-department", (121, 256)),
        "bossbot": ("four-department", (278, 256)), "protobot": ("sellbot-cashbot-lawbot-protobot", (278, 256))}


def at(*units):
    return tuple(int(u * UNIT) for u in units)


def art(name):
    return Image.open(HERE / f"{name}-emblem.png").convert("RGBA")


def bare(picture):
    """The plaque with its badges and lines painted over, row by row, from the clean gap in the middle."""
    out = picture.copy()
    for y in range(*at(38, 334)):
        # The line across crosses the gap too, so those rows copy the ones above it.
        row = at(192)[0] if 194 * UNIT < y < 206 * UNIT else y
        ends = Image.new("RGBA", (2, 1))
        for i, x in enumerate((189, 207)):
            box = at(x)[0], row, at(x + 4)[0], row + 1
            ends.putpixel((i, 0), tuple(int(v) for v in ImageStat.Stat(picture.crop(box)).mean))
        # The corners are cut off, so the rows up and down there are shorter.
        inset = 64 if y < 64 * UNIT or y > 300 * UNIT else 49
        left, right = at(inset, 400 - inset)
        out.paste(ends.resize((right - left, 1), Image.BILINEAR), (left, y))
    return out


def badge(name):
    source, (x, y) = FROM[name]
    whole = art(source)
    box = at(x - HALF, y - HALF, x + HALF, y + HALF)
    part, plain = whole.crop(box), bare(whole).crop(box)
    apart = ImageChops.difference(part.convert("RGB"), plain.convert("RGB")).split()
    solid = ImageChops.lighter(ImageChops.lighter(apart[0], apart[1]), apart[2]).point(lambda v: 255 if v > 24 else 0)
    # Close the gaps, drop the thin lines, then fill whatever the rim goes around.
    solid = solid.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MinFilter(9)).filter(ImageFilter.MinFilter(13)).filter(ImageFilter.MaxFilter(13))
    roomy = Image.new("L", (solid.width + 2, solid.height + 2))
    roomy.paste(solid, (1, 1))
    ImageDraw.floodfill(roomy, (0, 0), 128)
    solid = roomy.point(lambda v: 0 if v == 128 else 255).crop((1, 1, solid.width + 1, solid.height + 1))
    part.putalpha(solid.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(1.4)))
    return part


def main():
    whole = art("four-department")
    plate = bare(whole)
    # The line across, and the upper half of the one down the middle.
    plate.paste(whole.crop(at(42, 195, 47, 205)).resize((at(306)[0], at(205)[0] - at(195)[0])), at(47, 195))
    plate.paste(whole.crop(at(195, 49, 206, 53)).resize((at(206)[0] - at(195)[0], at(145)[0])), at(195, 53))
    badges = {name: badge(name) for name in NAMES}
    for three in combinations(NAMES, 3):
        made = plate.copy()
        for name, spot in zip(three, ("left", "right", "low")):
            x, y = SPOTS[spot]
            made.alpha_composite(badges[name], at(x - HALF, y - HALF))
        made.save(HERE / ("-".join(three) + "-emblem.png"))
        print("-".join(three))


if __name__ == "__main__":
    main()
