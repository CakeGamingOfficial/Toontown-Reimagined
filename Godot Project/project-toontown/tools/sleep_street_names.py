"""Draws the shop names on Sleep Street, in Donald's Dreamland.

Change a name in NAMES, then run:  python tools/sleep_street_names.py
It needs Pillow. It writes sleep_street_names.png and .json next to the street,
and puts the same names in sleep_street_buildings.json, which is where a Cog
building and the server get them, and in shops.json for the name over the door.

Each row is the building's block, how curved its sign is, and its lines. A line
is the words, the font, the color, and how tall it is next to the other lines.
"""
import json
import math
import re
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
STREET = ROOT / "assets/neighborhoods/donalds_dreamland/streets"
FONTS = ROOT / "assets/gui/catalog/fonts"
J, H, O, C, R, A = "JiggeryPokery", "HastyPudding", "OysterBar", "Comedy", "RedDogSaloon", "AnimGothic"
NAVY, BLUE, PINK, PLUM, TEAL, RED = "#0b3f78", "#1a3fd0", "#c4127c", "#6a1a7a", "#0f6f78", "#8e1434"
GOLD, CREAM, LILAC = "#f2e27a", "#fff6c4", "#cfd2ff"

# box is x, bottom, width, height of the lettering on the sign, in the sign's own space.
NAMES = {
    1: (0.0225, (5.75, 9.40, 8.30, 1.45), [("The Drowsy Duck Inn", J, NAVY, 1)]),
    2: (0.0325, (4.90, 11.05, 5.95, 2.30), [("Power Nap", H, PINK, 1), ("battery store", J, PLUM, 0.8)]),
    4: (0.0500, (2.90, 9.20, 9.45, 2.10), [("Quacked Out Quilts", J, PINK, 1)]),
    5: (0.0175, (1.62, 8.95, 11.40, 1.85), [("Moonbeam Lighting", J, LILAC, 1), ("We Glow All Night!", J, LILAC, 0.85)]),
    7: (0.0575, (4.30, 9.70, 6.75, 2.00), [("Grandma Nod's", H, BLUE, 0.8), ("Naptime Nighties", H, TEAL, 1)]),
    8: (0.0200, (5.00, 11.35, 5.70, 2.45), [("Yawn & Order", J, TEAL, 1), ("law office", J, NAVY, 0.75)]),
    9: (0.0825, (4.42, 9.35, 8.00, 2.25), [("Rest Assured", J, NAVY, 1.05), ("insurance", J, PLUM, 0.75)]),
    13: (0.0050, (6.00, 11.95, 8.60, 2.40), [("now playing", J, NAVY, 0.8), ("Gone with the Wink", J, BLUE, 1)]),
    16: (0.0550, (3.40, 10.15, 7.55, 2.15), [("Good Knight", J, RED, 1.05), ("suits of armor", J, NAVY, 0.8)]),
    17: (0.0450, (1.46, 7.60, 12.10, 2.50), [("Lull-a-Buy Baby Goods", J, GOLD, 1)]),
    19: (0.0500, (5.30, 10.25, 5.30, 2.60), [("Out", R, PINK, 1), ("like a", R, NAVY, 0.7), ("Light", R, PINK, 1)]),
    20: (0.0700, (6.75, 9.15, 6.95, 1.75), [("Sleepwalker Shoes", O, NAVY, 1)]),
    22: (0.0350, (5.55, 9.35, 5.60, 1.60), [("Snooze Button", J, NAVY, 1), ("alarm clocks", J, PLUM, 0.85)]),
    25: (0.0525, (4.75, 9.75, 5.80, 2.05), [("Bed Head", R, PLUM, 1.1), ("hair salon", R, BLUE, 0.75)]),
    26: (0.0200, (1.75, 8.75, 11.70, 1.25), [("Dream Diary Publishers", J, NAVY, 1)]),
    27: (0.0300, (5.60, 9.25, 8.80, 1.55), [("Sleepyhead Hat Shop", J, NAVY, 1)]),
    28: (0.0300, (2.70, 10.35, 10.15, 2.25), [("Catch Some Z's", R, BLUE, 1.1), ("fishing supplies", R, PLUM, 0.75)]),
    29: (0.0450, (1.50, 7.55, 12.30, 2.55), [("Twinkle Twinkle Telescopes", J, CREAM, 1)]),
    30: (0.0425, (2.80, 9.45, 9.65, 2.10), [("Pillowcase Detectives", J, BLUE, 1)]),
    31: (0.0825, (5.35, 9.25, 6.05, 1.85), [("Duck Down", R, TEAL, 1.05), ("comforters", R, NAVY, 0.85)]),
    33: (0.0000, (6.20, 11.15, 10.50, 2.15), [("now playing", R, NAVY, 0.8), ("The Big Sleepover", R, RED, 1)]),
    34: (0.0300, (5.00, 11.10, 6.40, 2.25), [("Sweet Dreams", J, BLUE, 1), ("candy shop", J, PINK, 0.85)]),
    36: (0.0675, (5.00, 9.15, 6.60, 1.60), [("Nightmare Removal", J, PLUM, 1)]),
    39: (0.0400, (4.85, 9.60, 5.80, 2.45), [("Land of Nod", O, PLUM, 1.05), ("tour company", O, BLUE, 0.8)]),
    40: (0.0175, (1.75, 8.65, 11.60, 1.10), [("Warm Milk Midnight Snack Bar", A, "#7fd4ff", 1)]),
    42: (0.0400, (6.50, 9.20, 6.85, 1.80), [("Sleep Like a Log", H, PINK, 1), ("cabin rentals", J, NAVY, 0.8)]),
    43: (0.0475, (3.10, 9.60, 9.30, 2.70), [("Heavy Eyelids", R, NAVY, 1), ("weight room", R, "#5a5a10", 0.8)]),
    44: (0.0475, (3.60, 10.05, 8.10, 1.65), [("Pillow Talk", R, PINK, 1), ("radio station", R, NAVY, 0.85)]),
    45: (0.0675, (5.20, 9.60, 6.30, 2.00), [("The Dozing Donald", R, PLUM, 1), ("diner", R, BLUE, 0.95)]),
    47: (0.0425, (6.80, 9.15, 7.30, 1.85), [("Under the Covers", O, RED, 1), ("book binding", O, BLUE, 0.85)]),
    49: (0.0375, (5.05, 11.05, 5.55, 2.50), [("Nap", R, NAVY, 1), ("till", R, RED, 0.7), ("Noon", R, NAVY, 1)]),
    50: (0.0425, (1.95, 7.75, 11.50, 2.15), [("Early Bird Coffee House", J, CREAM, 1)]),
    51: (0.0600, (2.55, 9.45, 10.20, 2.55), [("Teddy Bear Tuck-Ins", H, PLUM, 1)]),
}
PX = 56  # pixels for each unit of sign
FINE = 4  # drawn this much bigger, then shrunk
PAD = 0.3


def draw(curve, box, lines):
    _x, _z, wide, tall = box
    scale = PX * FINE
    full = (int((wide + PAD * 2) * scale), int((tall + PAD * 2) * scale))
    image = Image.new("RGBA", full, (0, 0, 0, 0))
    half = wide / 2
    fonts = [FONTS / (font + ".ttf") for _text, font, _color, _size in lines]
    # Room under each line. The tail of a g or y needs more.
    gaps = [0.32 if re.search("[gjpqy]", text) else 0.14 for text, font, _c, _s in lines[:-1]] + [0]
    unit = tall
    while True:
        size_of = [unit * size for _t, _f, _c, size in lines]
        widths = []
        for (text, _f, _c, _s), path, size in zip(lines, fonts, size_of):
            widths.append(length(path, size, text))
        sag = max(curve * (w / 2) ** 2 for w in widths)
        if max(widths) <= wide and sum(z * (1 + g) for z, g in zip(size_of, gaps)) + sag <= tall:
            break
        unit *= 0.98
    used = sum(z * (1 + g) for z, g in zip(size_of, gaps)) + sag
    top = (tall - used) / 2
    for (text, _f, color, _s), path, size, w, gap in zip(lines, fonts, size_of, widths, gaps):
        middle = top + size / 2
        line(image, path, size, text, color, curve, half, middle, w, scale)
        top += size * (1 + gap)
    small = image.resize((full[0] // FINE, full[1] // FINE), Image.LANCZOS)
    return small


def fitted(path, size):
    """The font whose capitals stand this tall, in units."""
    probe = ImageFont.truetype(str(path), 1000)
    left, up, right, down = probe.getbbox("H")
    return ImageFont.truetype(str(path), max(int(size * PX * FINE * 1000 / (down - up)), 8))


def length(path, size, text):
    return fitted(path, size).getlength(text) / (PX * FINE)


def line(image, path, size, text, color, curve, half, middle, width, scale):
    font = fitted(path, size)
    _l, up, _r, down = font.getbbox("H")
    for index, letter in enumerate(text):
        if letter == " ":
            continue
        before = font.getlength(text[: index + 1]) - font.getlength(letter)
        advance = font.getlength(letter)
        x = -width / 2 + (before + advance / 2) / scale
        drop = curve * x * x
        side = int(font.size * 3)
        tile = Image.new("RGBA", (side, side), color + "00")
        ImageDraw.Draw(tile).text((side / 2 - advance / 2, side / 2 - (up + down) / 2), letter, font=font, fill=color)
        tile = tile.rotate(-math.degrees(math.atan(2 * curve * x)), Image.BICUBIC)
        at = (int((half + PAD + x) * scale - side / 2), int((PAD + middle + drop) * scale - side / 2))
        layer = Image.new("RGBA", image.size, (0, 0, 0, 0))
        layer.paste(tile, at)
        image.alpha_composite(layer)


def title(lines):
    """The name without the marquee line or the slogan."""
    text = " ".join(text for text, _f, _c, _s in lines if text not in ("now playing", "We Glow All Night!"))
    small = ("a", "of", "the", "with", "like", "till")
    return " ".join(w if w in small else w[0].upper() + w[1:] for w in text.split(" "))


def main():
    pictures = {block: draw(*row) for block, row in NAMES.items()}
    order = sorted(pictures, key=lambda b: -pictures[b].height)
    side, x, y, shelf = 2048, 2, 2, 0
    spots = {}
    for block in order:
        w, h = pictures[block].size
        if x + w + 2 > side:
            x, y, shelf = 2, y + shelf + 4, 0
        spots[block] = (x, y)
        x += w + 4
        shelf = max(shelf, h)
    tall = 1 << (y + shelf + 2).bit_length()
    atlas = Image.new("RGBA", (side, tall), (0, 0, 0, 0))
    rows = {}
    for block, (left, top) in sorted(spots.items()):
        picture = pictures[block]
        atlas.paste(picture, (left, top))
        bx, bz, wide, high = NAMES[block][1]
        rows[str(block)] = {
            "title": title(NAMES[block][2]),
            "rect": [round(v, 4) for v in (bx - PAD, bz - PAD, wide + PAD * 2, high + PAD * 2)],
            "uv": [left / side, top / tall, picture.width / side, picture.height / tall],
        }
    atlas.save(STREET / "sleep_street_names.png")
    (STREET / "sleep_street_names.json").write_text(json.dumps(rows, indent=1) + "\n", encoding="utf-8", newline="\n")
    path = STREET / "sleep_street_buildings.json"
    text = path.read_text(encoding="utf-8")
    data = json.loads(text)
    for block in data["blocks"]:
        row = rows.get(str(block["block"]))
        if row:
            block["title"] = row["title"]
    path.write_text(json.dumps(data, indent=1) + ("\n" if text.endswith("\n") else ""), encoding="utf-8", newline="\n")
    # The name over the door, and the name shown inside.
    path = ROOT / "assets/interiors/shops/shops.json"
    shops = json.loads(path.read_text(encoding="utf-8"))
    for block, row in rows.items():
        shop = shops.setdefault(str(9800 + int(block)), {"street": 9300, "block": int(block), "title": "", "npcs": []})
        shop["title"] = row["title"]
    path.write_text(json.dumps(shops, indent=1), encoding="utf-8", newline="\n")
    print(len(rows), "names,", atlas.size)
    for block, row in rows.items():
        print(block, row["title"])


if __name__ == "__main__":
    main()
