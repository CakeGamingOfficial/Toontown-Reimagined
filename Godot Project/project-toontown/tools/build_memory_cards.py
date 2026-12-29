"""Draws the cards for the Toon Memory Game: one back, and a front for each gag track.
The game puts the gag itself on the front, since it is a different one every time.

Run from the project folder: python tools/build_memory_cards.py
"""
import math
import os

from PIL import Image, ImageDraw, ImageFilter

OUT = "assets/minigames/memory_cards"
LOGO = "assets/gui/loading/toontown_logo.png"
# Drawn at twice the size, then shrunk, so every edge comes out smooth.
W, H = 1024, 744
INK = (44, 30, 84)
CREAM = (255, 251, 236)
# ToonLoadout.TRACK_COLORS, in the same order.
TRACKS = [
    ("toonup", (211, 148, 255)),
    ("trap", (249, 235, 60)),
    ("lure", (79, 190, 76)),
    ("sound", (93, 108, 239)),
    ("throw", (255, 145, 66)),
    ("squirt", (255, 65, 199)),
    ("drop", (67, 223, 245)),
]
# These tracks can be on two different cards at once. The second one is darker.
TWICE = ("toonup", "throw", "drop")


def mix(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def shade(size, top, bottom):
    strip = Image.new("RGB", (1, size[1]))
    for y in range(size[1]):
        strip.putpixel((0, y), mix(top, bottom, y / (size[1] - 1)))
    return strip.resize(size)


def rays(size, dark, light, count):
    """A sunburst with its middle in the middle of the card."""
    art = Image.new("RGB", size, dark)
    draw = ImageDraw.Draw(art)
    cx, cy = size[0] / 2, size[1] / 2
    for i in range(count):
        a, b = (2 * math.pi * (i + side) / count for side in (0.0, 0.5))
        draw.polygon([(cx, cy), (cx + 2000 * math.cos(a), cy + 2000 * math.sin(a)),
                      (cx + 2000 * math.cos(b), cy + 2000 * math.sin(b))], fill=light)
    return art


def panel(card, art, inset, radius):
    mask = Image.new("L", card.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((inset, inset, W - inset - 1, H - inset - 1), radius, fill=255)
    card.paste(art, (0, 0), mask)


def star(draw, x, y, r, fill):
    points = []
    for i in range(10):
        reach = r if i % 2 == 0 else r * 0.48
        turn = math.pi * i / 5 - math.pi / 2
        points.append((x + reach * math.cos(turn), y + reach * math.sin(turn)))
    draw.polygon(points, fill=fill, outline=INK, width=6)


def drop(card, picture, dy):
    """The picture in the middle, over its own soft shadow."""
    at = ((W - picture.width) // 2, (H - picture.height) // 2 + dy)
    under = Image.new("L", card.size, 0)
    under.paste(picture.getchannel("A").point(lambda v: v * 110 // 255), (at[0] + 10, at[1] + 18))
    card.paste(Image.new("RGB", card.size, INK), (0, 0), under.filter(ImageFilter.GaussianBlur(12)))
    card.paste(picture, at, picture)


def picture(path, wide, tall):
    art = Image.open(path).convert("RGBA")
    art = art.crop(art.getbbox())
    scale = min(wide / art.width, tall / art.height)
    return art.resize((round(art.width * scale), round(art.height * scale)), Image.LANCZOS)


def front(color):
    card = Image.new("RGB", (W, H), INK)
    panel(card, shade((W, H), mix(color, (255, 255, 255), 0.3), mix(color, INK, 0.18)), 20, 92)
    panel(card, Image.new("RGB", (W, H), INK), 74, 62)
    panel(card, rays((W, H), CREAM, mix(CREAM, color, 0.35), 18), 86, 52)
    draw = ImageDraw.Draw(card)
    for x in (98, W - 98):
        for y in (98, H - 98):
            draw.ellipse((x - 58, y - 58, x + 58, y + 58), fill=INK)
            draw.ellipse((x - 47, y - 47, x + 47, y + 47), fill=color)
            star(draw, x, y + 2, 36, (255, 248, 200))
    return card


def back():
    card = Image.new("RGB", (W, H), INK)
    panel(card, shade((W, H), (255, 236, 120), (246, 160, 30)), 20, 92)
    panel(card, Image.new("RGB", (W, H), INK), 58, 70)
    panel(card, rays((W, H), (36, 92, 206), (58, 134, 238), 20), 70, 60)
    draw = ImageDraw.Draw(card)
    for x in (142, W - 142):
        for y in (142, H - 142):
            star(draw, x, y, 46, (255, 222, 70))
    drop(card, picture(LOGO, 800, 560), 0)
    return card


def main():
    os.makedirs(OUT, exist_ok=True)
    cards = {"back": back()}
    for name, color in TRACKS:
        cards[name] = front(color)
        if name in TWICE:
            cards[name + "_2"] = front(mix(color, INK, 0.5))
    for name, card in cards.items():
        card.resize((W // 2, H // 2), Image.LANCZOS).save("%s/%s.png" % (OUT, name), optimize=True)


if __name__ == "__main__":
    main()
