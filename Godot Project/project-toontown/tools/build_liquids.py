"""Draws the one small repeating picture every liquid in the game is made from.

    python tools/build_liquids.py

Red is a web of soft cells, green is slow clouds, blue is scattered dots.
"""
import math
import random

from PIL import Image

SIDE = 256
dice = random.Random(7)


def points(count):
    return [[((x + 0.5 + dice.uniform(-0.42, 0.42)), (y + 0.5 + dice.uniform(-0.42, 0.42))) for x in range(count)] for y in range(count)]


def nearest(grid, u, v):
    """Distance to the nearest and second nearest point, wrapping at the edges."""
    count = len(grid)
    x, y = u * count, v * count
    first = second = 9.0
    for row in range(int(y) - 2, int(y) + 3):
        for column in range(int(x) - 2, int(x) + 3):
            px, py = grid[row % count][column % count]
            away = math.hypot(px + column - column % count - x, py + row - row % count - y)
            if away < first:
                first, second = away, first
            elif away < second:
                second = away
    return first, second


def smooth(grid, u, v):
    count = len(grid)
    x, y = u * count, v * count
    ix, iy = int(x), int(y)
    fx, fy = x - ix, y - iy
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    at = lambda a, b: grid[(iy + b) % count][(ix + a) % count]
    return (at(0, 0) * (1 - fx) + at(1, 0) * fx) * (1 - fy) + (at(0, 1) * (1 - fx) + at(1, 1) * fx) * fy


big, small = points(6), points(9)
layers = [([[dice.random() for _ in range(n)] for _ in range(n)], weight) for n, weight in ((3, 1.0), (6, 0.5), (12, 0.25), (24, 0.125))]
rows = []
for j in range(SIDE):
    for i in range(SIDE):
        u, v = i / SIDE, j / SIDE
        first, second = nearest(big, u, v)
        web = min(max(1.0 - (second - first) / 0.42, 0.0), 1.0) ** 1.6
        dot = max(1.0 - nearest(small, u, v)[0] / 0.5, 0.0)
        rows.append([web, sum(smooth(grid, u, v) * weight for grid, weight in layers), dot])
low = min(row[1] for row in rows)
high = max(row[1] for row in rows)
picture = Image.new("RGB", (SIDE, SIDE))
picture.putdata([(round(web * 255), round((cloud - low) / (high - low) * 255), round(dot * 255)) for web, cloud, dot in rows])
picture.save("assets/liquids/ripples.png")
