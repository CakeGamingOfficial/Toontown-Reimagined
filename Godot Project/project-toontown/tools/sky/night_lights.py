"""Paints the pictures that light Toontown up at night: assets/sky/lit/<name>.png.

Each one lines up with a picture the town already uses. It is clear everywhere but the
window glass and the lamp bulbs, so laying it over the wall lights only those.

Run it from the project folder: python -I tools/sky/night_lights.py
"""
import os
from PIL import Image, ImageFilter

OUT = 'assets/sky/lit'
WARM_TOP, WARM_LOW = (255, 196, 92), (255, 232, 150)


def glass(r, g, b):
    """Dark, bluish window glass."""
    return r + g + b < 430 and b >= r + 5 and b >= g - 12 and g < r + 34


def teal_glass(r, g, b):
    return b > r + 34 and r + g + b < 600


def green_glass(r, g, b):
    return (g > r + 14 and r + g + b < 560) or glass(r, g, b)


def leafy(r, g, b):
    """Glass with leaves in front of it."""
    return glass(r, g, b) and max(r, g, b) - min(r, g, b) < 60


def curtain(r, g, b):
    return glass(r, g, b) or (r > 150 and g > 110 and r > b + 24)


def bulb(r, g, b):
    """Cream and yellow, as every lit bulb in the town is painted."""
    return r > 205 and g > 160 and r >= b and g > b - 14


def amber(r, g, b):
    return r > 170 and g > 120 and r > b + 24 and g > b + 8


def golden(r, g, b):
    return r > 120 and r > b - 12


def pale(r, g, b):
    return r + g + b > 470


A = 'assets/neighborhoods/'
# The picture, its size, and for each window or lamp: left, top, right, bottom, and what is lit.
JOBS = {
    'assets/racing/tex/windows.png': (1024, [(280, 285, 475, 448, curtain), (548, 312, 730, 480, glass), (824, 308, 978, 446, green_glass), (64, 590, 192, 730, glass), (296, 556, 470, 728, glass), (574, 548, 698, 718, glass)]),
    'assets/racing/tex/cornices.png': (1024, [(38, 38, 222, 246, glass)]),
    'assets/racing/tex/windows_snow.png': (1024, [(824, 306, 912, 386, teal_glass), (813, 489, 915, 588, teal_glass), (35, 600, 150, 690, teal_glass)]),
    'assets/racing/tex/props_mixed.png': (1024, [(570, 72, 709, 209, teal_glass)]),
    A + 'toontown_central/hd/toontown_central_83.png': (1024, [(592, 45, 821, 168, glass), (0, 0, 500, 180, bulb)]),
    A + 'the_burrrgh/hd/the_burrrgh_69.png': (1024, [(0, 512, 512, 800, bulb)]),
    A + 'donalds_dreamland/hd/donalds_dreamland_7.png': (1024, [(512, 0, 1024, 200, bulb), (0, 512, 512, 740, bulb)]),
    A + 'donalds_dreamland/donalds_dreamland_25.png': (1024, [(614, 0, 920, 245, amber), (0, 245, 1024, 780, amber)]),
    A + 'donalds_dreamland/donalds_dreamland_8.png': (1024, [(470, 0, 716, 256, amber)]),
    A + 'daisy_gardens/daisy_gardens_34.png': (512, [(314, 68, 460, 200, leafy), (90, 364, 172, 448, leafy)]),
    A + 'daisy_gardens/hd/daisy_gardens_21.png': (1024, [(523, 523, 1024, 1024, bulb)]),
    A + 'minnies_melodyland/hd/minnies_melodyland_69.png': (1024, [(0, 0, 256, 164, bulb)]),
    A + 'goofy_speedway/hd/goofy_speedway_33.png': (1024, [(573, 12, 942, 133, golden)]),
    A + 'donalds_dock/hd/donalds_dock_66.png': (1024, [(934, 608, 988, 638, pale)]),
    'assets/holidays/winter/prop_post_one_light_0.png': (256, [(40, 38, 82, 73, amber), (133, 16, 250, 76, bulb)]),
    'assets/holidays/winter/prop_DL_post_one_light_0.png': (256, [(34, 36, 72, 62, bulb), (150, 14, 200, 60, bulb)]),
    'assets/holidays/winter/prop_MM_flute_lamp_0.png': (256, [(0, 0, 60, 92, curtain), (165, 36, 250, 62, curtain)]),
    'assets/holidays/winter/prop_DG_flower_lamp1_0.png': (256, [(0, 0, 100, 100, bulb), (150, 0, 256, 100, bulb), (0, 128, 76, 256, bulb), (180, 128, 256, 256, bulb)]),
}


def paint(path, size, parts):
    art = Image.open(path).convert('RGBA')
    # Half size is plenty for a glow, and big sheets stay light.
    shrink = 2.0 if art.size[0] > 700 else 1.0
    wide, tall = int(art.size[0] / shrink), int(art.size[1] / shrink)
    shrink = size / float(wide)
    art = art.resize((wide, tall), Image.LANCZOS)
    see = art.load()
    lit = Image.new('L', (wide, tall), 0)
    ink = lit.load()
    color = Image.new('RGB', (wide, tall), WARM_LOW)
    dab = color.load()
    for left, top, right, bottom, test in parts:
        y0, y1 = int(top / shrink), int(bottom / shrink)
        for y in range(y0, min(tall, y1)):
            down = (y - y0) / float(max(1, y1 - y0 - 1))
            for x in range(int(left / shrink), min(wide, int(right / shrink))):
                r, g, b, a = see[x, y]
                if a > 150 and test(r, g, b):
                    ink[x, y] = 255
                if test in (bulb, amber, pale):
                    dab[x, y] = (r, g, b)
                else:
                    # The panes keep a little of the painted shine.
                    glint = min(60, (r + g + b) // 9)
                    dab[x, y] = tuple(min(255, int(WARM_TOP[i] + (WARM_LOW[i] - WARM_TOP[i]) * down) - 26 + glint) for i in range(3))
    # Scratches in the glass close, loose dots go, and the edge softens.
    lit = lit.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MedianFilter(3)).filter(ImageFilter.GaussianBlur(.8))
    made = color.convert('RGBA')
    made.putalpha(lit)
    made.save(os.path.join(OUT, os.path.basename(path)), optimize=True)


if __name__ == '__main__':
    if not os.path.isdir(OUT):
        os.makedirs(OUT)
    for path in sorted(JOBS):
        paint(path, *JOBS[path])
    print(len(JOBS), 'pictures')
