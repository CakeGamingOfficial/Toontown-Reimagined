"""Paints the sun and the moon of the day and night sky: assets/sky/{sun,moon}.png.

Run it from the project folder: python -I tools/sky/sun_and_moon.py
"""
import math
from PIL import Image, ImageDraw, ImageFilter

BIG, SIZE = 1024, 512


def ball(draw, x, y, r, color):
    draw.ellipse((x - r, y - r, x + r, y + r), fill=color)


def sun():
    art = Image.new('RGBA', (BIG, BIG), (255, 214, 92, 0))
    draw = ImageDraw.Draw(art)
    mid = BIG / 2.
    # Fat, curling rays, long and short by turns.
    for long, color in ((1, (255, 170, 44, 255)), (0, (255, 196, 58, 255))):
        for i in range(12):
            if i % 2 == long:
                continue
            turn = i * math.tau / 12
            reach = 470 if i % 2 else 415
            pts = []
            for side in (-1, 1):
                line = []
                for s in range(13):
                    t = s / 12.
                    r = 270 + (reach - 270) * t
                    a = turn + side * .22 * (1 - t) ** .8 + .20 * t * t
                    line.append((mid + math.cos(a) * r, mid + math.sin(a) * r))
                pts += line if side < 0 else line[::-1]
            draw.polygon(pts, fill=color)
    ball(draw, mid, mid, 308, (255, 178, 46, 255))
    ball(draw, mid, mid, 286, (255, 212, 70, 255))
    face = Image.new('RGBA', (BIG, BIG), (255, 246, 170, 0))
    ball(ImageDraw.Draw(face), mid - 40, mid - 46, 190, (255, 247, 176, 235))
    face = face.filter(ImageFilter.GaussianBlur(46))
    art.alpha_composite(face)
    return art


def moon():
    art = Image.new('RGBA', (BIG, BIG), (226, 234, 255, 0))
    draw = ImageDraw.Draw(art)
    mid = BIG / 2.
    ball(draw, mid, mid, 430, (196, 208, 244, 255))
    ball(draw, mid - 12, mid - 14, 410, (250, 246, 222, 255))
    mask = art.split()[3]
    # Soft blue round the lower right, as the town's own balls and balloons are shaded.
    shade = Image.new('L', (BIG, BIG), 150)
    ball(ImageDraw.Draw(shade), mid - 110, mid - 120, 430, 0)
    shade = shade.filter(ImageFilter.GaussianBlur(60))
    art.paste(Image.new('RGBA', (BIG, BIG), (148, 164, 224, 255)), (0, 0), shade)
    art.putalpha(mask)
    draw = ImageDraw.Draw(art)
    for x, y, r in ((370, 340, 78), (610, 300, 46), (690, 520, 92), (420, 610, 58), (560, 740, 66), (250, 520, 40), (520, 470, 30), (300, 690, 30), (780, 370, 30)):
        ball(draw, x + r * .07, y + r * .09, r * 1.08, (255, 253, 238, 255))
        ball(draw, x, y, r, (196, 200, 216, 255))
        ball(draw, x + r * .12, y + r * .14, r * .82, (222, 222, 218, 255))
    return art


if __name__ == '__main__':
    for name, made in (('sun', sun()), ('moon', moon())):
        made.resize((SIZE, SIZE), Image.LANCZOS).save('assets/sky/%s.png' % name, optimize=True)
