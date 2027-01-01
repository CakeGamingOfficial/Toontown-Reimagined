"""The doodles' eyes, drawn smooth at the size and place of the original pictures.

  python tools/doodles/eyes.py assets/pets/maps
The closed eyes are nearly white, because the game gives the lids the color of the fur.
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

UP = 2
SIDE = 1024 * UP
EYES = ((332, 652, 160, 318), (680, 660, 153, 312))
LINE = 30


def egg(cx, cy, rx, ry, grow=0.0):
    """Wider near the bottom, with the top leaning a little to the nose."""
    lean = 1 if cx < 512 else -1
    found = []
    for i in range(180):
        t = 2 * math.pi * i / 180
        x, y = math.cos(t), math.sin(t)
        found.append(((cx + lean * 20 * max(-y, 0) ** 1.5 + (rx * (1 + 0.1 * y - 0.06 * y * y) + grow) * x) * UP, (cy + (ry + grow) * y) * UP))
    return found


def stroke(draw, points, wide):
    """A lash: thick at the eye and thin at the tip."""
    (ax, ay), (bx, by), (cx, cy) = points
    for i in range(121):
        t = i / 120
        x = (1 - t) ** 2 * ax + 2 * t * (1 - t) * bx + t * t * cx
        y = (1 - t) ** 2 * ay + 2 * t * (1 - t) * by + t * t * cy
        r = wide * (1 - 0.72 * t) / 2
        draw.ellipse([(x - r) * UP, (y - r) * UP, (x + r) * UP, (y + r) * UP], fill=255)


def eye_picture(girl, shut):
    edge = Image.new("L", (SIDE, SIDE), 0)
    white = Image.new("L", (SIDE, SIDE), 0)
    d, w = ImageDraw.Draw(edge), ImageDraw.Draw(white)
    for eye in EYES:
        d.polygon(egg(*eye, grow=LINE), fill=255)
        w.polygon(egg(*eye), fill=255)
    if girl:
        lashes = [((262, 372), (190, 300), (138, 192)), ((205, 440), (118, 372), (56, 290)), ((178, 530), (98, 484), (36, 402))]
        if shut:
            lashes = [((196, 742), (120, 776), (62, 838)), ((232, 760), (172, 826), (140, 898)), ((180, 712), (100, 712), (30, 742))]
        for lash in lashes:
            stroke(d, lash, 40)
            stroke(d, tuple((1014 - x, y) for x, y in lash), 40)
    # A soft shade under the top of the eye, as if the lid leans over it.
    shade = Image.new("L", (SIDE, SIDE), 190)
    s = ImageDraw.Draw(shade)
    for cx, cy, rx, ry in EYES:
        s.polygon(egg(cx, cy + 46, rx - 10, ry - 22), fill=255)
    shade = shade.filter(ImageFilter.GaussianBlur(26 * UP))
    if shut:
        line = ImageDraw.Draw(white)
        for cx, cy, rx, _ry in EYES:
            for i in range(200):
                t = i / 199 * 2 - 1
                x, y = cx + t * (rx + 12), 742 - 46 * (1 - t * t)
                line.ellipse([(x - 15) * UP, (y - 15) * UP, (x + 15) * UP, (y + 15) * UP], fill=0)
    color = Image.composite(shade, Image.new("L", (SIDE, SIDE), 0), white)
    found = Image.merge("RGBA", (color, color, color, edge))
    return found.resize((1024, 1024), Image.LANCZOS)


out = Path(sys.argv[1])
eye_picture(False, False).save(str(out / "BeanEyeBoys2.png"))
eye_picture(False, True).save(str(out / "BeanEyeBoysBlink.png"))
eye_picture(True, False).save(str(out / "BeanEyeGirls2.png"))
eye_picture(True, False).save(str(out / "BeanEyeGirlsNew.png"))
eye_picture(True, True).save(str(out / "BeanEyeGirlsBlinkNew.png"))
