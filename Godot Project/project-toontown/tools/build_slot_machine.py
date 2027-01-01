"""Paints the reels and the sign of the slot machine for Toon houses.

    python tools/build_slot_machine.py

Writes assets/estate/furniture/slot_machine_art.png. tools/casino/cabinet.py puts it on the model.
"""
import math
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "estate", "furniture")
GAGS = os.path.join(ROOT, "assets", "gui", "tutorial", "gags")
QUESTS = os.path.join(ROOT, "assets", "gui", "quests")
TAU = math.tau


def pictures():
    """Three reels on the left and the sign on the right."""
    sheet = Image.new("RGB", (1024, 512), (255, 250, 236))
    pen = ImageDraw.Draw(sheet)
    icons = {
        "cake": os.path.join(GAGS, "inventory_wedding.png"), "bean": os.path.join(QUESTS, "jellybean.png"),
        "pie": os.path.join(GAGS, "inventory_creampie.png"), "flower": os.path.join(GAGS, "inventory_squirt_flower.png"),
        "trolley": os.path.join(QUESTS, "icons", "trolley.png"), "cog": os.path.join(QUESTS, "icons", "cog.png"),
    }
    glow = {"cake": (255, 205, 70), "bean": (165, 225, 110), "pie": (255, 226, 165), "flower": (255, 170, 140), "trolley": (120, 205, 255), "cog": (175, 180, 200)}
    rows = (("bean", "cake", "pie"), ("flower", "cake", "cog"), ("trolley", "cake", "bean"))
    for reel, names in enumerate(rows):
        for row, name in enumerate(names):
            cx, cy = 85 + reel * 171, 256 + (row - 1) * 190
            pen.ellipse((cx - 72, cy - 72, cx + 72, cy + 72), fill=tuple(int(v * .78) for v in glow[name]))
            pen.ellipse((cx - 67, cy - 67, cx + 67, cy + 67), fill=glow[name])
            art = Image.open(icons[name]).convert("RGBA")
            art = art.crop(art.getbbox())
            by = 116 / max(art.size)
            art = art.resize((max(int(art.width * by), 1), max(int(art.height * by), 1)), Image.LANCZOS)
            sheet.paste(art, (cx - art.width // 2, cy - art.height // 2), art)
    # The reels are round, so they are darker at the top and bottom.
    for y in range(512):
        dark = max(abs(y - 256) / 256 - .45, 0) / .55
        if dark > 0:
            line = sheet.crop((0, y, 513, y + 1))
            sheet.paste(Image.blend(line, Image.new("RGB", line.size, (60, 24, 70)), dark * .75), (0, y))
    reels = sheet.crop((0, 0, 513, 512))
    pen.rectangle((513, 0, 1023, 511), fill=(58, 20, 74))
    for i in range(24):
        a, b = TAU * i / 24, TAU * (i + .5) / 24
        pen.polygon([(768, 300), (768 + math.cos(a) * 600, 300 + math.sin(a) * 600), (768 + math.cos(b) * 600, 300 + math.sin(b) * 600)], fill=(104, 34, 116))
    face = os.path.join(ROOT, "assets", "gui", "catalog", "fonts", "BowlbyOneSC-Regular.ttf")
    # The dome of the sign is wide and low, so the letters are drawn tall here. The number goes under them.
    words, font = "JACKPOT", ImageFont.truetype(face, 76)
    wide = pen.textsize(words, font=font)[0]
    layer = Image.new("RGBA", (wide + 40, 110))
    ink = ImageDraw.Draw(layer)
    for turn in range(24):
        ink.text((20 + math.cos(TAU * turn / 24) * 7, 4 + math.sin(TAU * turn / 24) * 4), words, font=font, fill=(150, 16, 44))
    ink.text((20, 4), words, font=font, fill=(255, 218, 74))
    layer = layer.crop(layer.getbbox()).resize((348, 178), Image.LANCZOS)
    sheet.paste(layer, (768 - 174, 128), layer)
    sheet.paste(reels, (0, 0))
    sheet.save(os.path.join(OUT, "slot_machine_art.png"))


if __name__ == "__main__":
    pictures()
