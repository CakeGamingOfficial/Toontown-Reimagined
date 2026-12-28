"""Draws the little things that float on each playground's water, seen from above.

    python tools/build_water_charms.py

Four pictures to a row, one row for each place. scenes/liquids/liquids.gd says which row is whose.
"""
import math

from PIL import Image, ImageDraw

CELL, BIG = 128, 4
C = CELL * BIG
INK = (38, 70, 96)


def ring(count, far, near=None, turn=0.0, mid=0.5):
    """Points round the middle, going out and in when near is given."""
    out = []
    for index in range(count):
        for step, reach in ((0.0, far),) + (((mid, near),) if near else ()):
            a = math.tau * (index + step) / count + turn
            out.append((C * (0.5 + math.cos(a) * reach), C * (0.5 + math.sin(a) * reach)))
    return out


class Card:
    def __init__(self, edge=INK):
        self.art = Image.new("RGBA", (C, C), edge + (0,))
        self.pen = ImageDraw.Draw(self.art)
        self.edge = edge

    def poly(self, points, color, width=9):
        self.pen.polygon(points, fill=color)
        if width:
            self.pen.line(points + points[:2], fill=self.edge, width=width, joint="curve")

    def oval(self, x, y, rx, ry, color, width=9, turn=0.0):
        self.poly([(C * (x + math.cos(a) * rx * math.cos(turn) - math.sin(a) * ry * math.sin(turn)),
                    C * (y + math.cos(a) * rx * math.sin(turn) + math.sin(a) * ry * math.cos(turn)))
                   for a in (math.tau * i / 60 for i in range(60))], color, width)

    def line(self, points, color, width):
        path = [(C * x, C * y) for x, y in points]
        self.pen.line(path, fill=color, width=width, joint="curve")
        for x, y in path:
            self.pen.ellipse((x - width / 2, y - width / 2, x + width / 2, y + width / 2), fill=color)


def pad(green, light, notch):
    card = Card((24, 92, 62))
    points = [(C * (0.5 + math.cos(a) * 0.42), C * (0.5 + math.sin(a) * 0.42)) for a in (notch + 0.28 + (math.tau - 0.56) * i / 60 for i in range(61))]
    card.poly(points + [(C * 0.5, C * 0.5)], green)
    for i in range(1, 7):
        a = notch + math.tau * i / 7
        card.line([(0.5, 0.5), (0.5 + math.cos(a) * 0.32, 0.5 + math.sin(a) * 0.32)], light, 9)
    return card


def flower(count, color, heart, wide, edge):
    card = Card(edge)
    for i in range(count):
        a = math.tau * i / count
        card.oval(0.5 + math.cos(a) * 0.26, 0.5 + math.sin(a) * 0.26, 0.17, wide, color, 7, a)
    card.oval(0.5, 0.5, 0.12, 0.12, heart, 7)
    return card


def petal(color, light, edge):
    card = Card(edge)
    card.poly([(C * (0.5 + 0.40 * math.cos(a)), C * (0.5 + 0.21 * math.sin(a) * (1.0 + 0.45 * math.cos(a)))) for a in (math.tau * i / 60 for i in range(60))], color, 8)
    card.line([(0.22, 0.5), (0.5, 0.47), (0.7, 0.48)], light, 14)
    return card


def note(kind):
    card = Card((52, 38, 110))
    white = (255, 255, 255)
    for color, grow in ((card.edge, 22), (white, 0)):
        stem = 26 + grow
        g = grow / 2.0 / C
        if kind == "beam":
            card.line([(0.33, 0.72), (0.33, 0.24)], color, stem)
            card.line([(0.75, 0.64), (0.75, 0.16)], color, stem)
            card.line([(0.33, 0.24), (0.75, 0.16)], color, 52 + grow)
            card.oval(0.245, 0.74, 0.12 + g, 0.09 + g, color, 0, -0.3)
            card.oval(0.665, 0.66, 0.12 + g, 0.09 + g, color, 0, -0.3)
        elif kind == "clef":
            path = [(0.5 + r * math.cos(a), 0.56 + r * math.sin(a)) for a, r in ((i * 0.16, 0.04 + i * 0.0042) for i in range(42))]
            card.line(path, color, stem)
            card.line([path[-1], (0.6, 0.36), (0.63, 0.2), (0.56, 0.1), (0.49, 0.2), (0.5, 0.45), (0.55, 0.8), (0.47, 0.88), (0.4, 0.82)], color, stem)
        else:
            card.line([(0.58, 0.72), (0.58, 0.16)], color, stem)
            card.oval(0.475, 0.74, 0.14 + g, 0.105 + g, color, 0, -0.3)
            if kind == "flag":
                card.line([(0.58, 0.16), (0.68, 0.28), (0.76, 0.36), (0.73, 0.5)], color, 30 + grow)
    return card


def flake(kind):
    card = Card((86, 160, 210))
    for color, width in ((card.edge, 40), ((255, 255, 255), 22)):
        for i in range(6):
            a = math.tau * i / 6
            def at(r, side=0.0):
                return (0.5 + math.cos(a) * r - math.sin(a) * side, 0.5 + math.sin(a) * r + math.cos(a) * side)
            card.line([(0.5, 0.5), at(0.40)], color, width)
            for r, s in (((0.2, 0.09), (0.3, 0.08)), ((0.25, 0.13),), ((0.14, 0.1), (0.32, 0.05)), ((0.33, 0.1),))[kind]:
                card.line([at(r + s * 0.8, s), at(r), at(r + s * 0.8, -s)], color, width)
    return card


def star(points, color, light, near=0.5, edge=(120, 92, 190)):
    card = Card(edge)
    card.poly(ring(points, 0.42, 0.42 * near, -math.pi / 2), color, 12)
    card.poly(ring(points, 0.22, 0.22 * near, -math.pi / 2), light, 0)
    return card


def moon():
    card = Card((120, 92, 190))
    outer = [(0.52 + 0.40 * math.cos(a), 0.5 + 0.40 * math.sin(a)) for a in (0.75 + (math.tau - 1.5) * i / 50 for i in range(51))]
    inner = [(0.70 + 0.29 * math.cos(a), 0.5 + 0.29 * math.sin(a)) for a in (math.tau - 1.17 - (math.tau - 2.34) * i / 50 for i in range(51))]
    card.poly([(C * x, C * y) for x, y in outer + inner], (255, 236, 150), 12)
    return card


def leaf(kind, color, light):
    card = Card((122, 58, 26))
    if kind == "maple":
        far = [0.40, 0.19, 0.42, 0.19, 0.36, 0.14, 0.26, 0.13, 0.26, 0.14, 0.36, 0.19, 0.42, 0.19]
        card.poly([(C * (0.5 + math.sin(math.tau * i / 14) * r), C * (0.5 - math.cos(math.tau * i / 14) * r)) for i, r in enumerate(far)], color)
    else:
        lobes = 0.055 if kind == "oak" else 0.0
        side = [(0.12 + 0.72 * t, (0.19 + lobes * math.sin(t * 24)) * math.sin(math.pi * t) ** 0.7) for t in (i / 50 for i in range(51))]
        card.poly([(C * (0.5 + w), C * y) for y, w in side] + [(C * (0.5 - w), C * y) for y, w in reversed(side)], color)
    card.line([(0.5, 0.22), (0.5, 0.92)], card.edge, 13)
    for y in (0.4, 0.55):
        card.line([(0.5, y + 0.09), (0.61, y)], light, 9)
        card.line([(0.5, y + 0.09), (0.39, y)], light, 9)
    return card


def acorn():
    card = Card((92, 50, 24))
    card.oval(0.5, 0.58, 0.18, 0.26, (222, 158, 84))
    card.oval(0.5, 0.36, 0.25, 0.14, (146, 88, 46))
    card.line([(0.5, 0.24), (0.53, 0.13)], card.edge, 26)
    card.oval(0.44, 0.6, 0.035, 0.1, (250, 212, 150), 0)
    return card


def straw(sticks):
    card = Card((166, 116, 34))
    for a, b in sticks:
        card.line([a, b], card.edge, 32)
        card.line([a, b], (250, 214, 104), 18)
    return card


def feather():
    card = Card((150, 160, 176))
    card.poly([(C * x, C * y) for x, y in ((0.2, 0.82), (0.22, 0.55), (0.4, 0.28), (0.72, 0.12), (0.8, 0.18), (0.74, 0.4), (0.6, 0.5), (0.58, 0.6), (0.4, 0.7))], (255, 255, 255), 10)
    card.line([(0.14, 0.9), (0.4, 0.58), (0.7, 0.24)], card.edge, 12)
    return card


def curl(kind):
    """A bit of sea foam."""
    card = Card((225, 246, 255))
    white = (255, 255, 255)
    if kind == 0:
        card.line([(0.5 + (t - 0.5) * 0.8, 0.5 + (0.12 - 0.3 * math.sin(math.pi * t))) for t in (i / 20 for i in range(21))], white, 34)
        card.line([(0.5 + (t - 0.5) * 0.45, 0.66 + (0.06 - 0.16 * math.sin(math.pi * t))) for t in (i / 20 for i in range(21))], white, 22)
    else:
        for x, y, r in (((0.35, 0.45, 0.13), (0.6, 0.38, 0.09), (0.62, 0.64, 0.15), (0.38, 0.72, 0.07)), ((0.5, 0.5, 0.18), (0.74, 0.34, 0.08), (0.26, 0.3, 0.1), (0.7, 0.72, 0.06)))[kind - 2]:
            card.pen.ellipse((C * (x - r), C * (y - r), C * (x + r), C * (y + r)), outline=white, width=26)
    return card


ROWS = [
    [pad((86, 184, 92), (142, 220, 122), 0.6), flower(8, (255, 176, 208), (255, 226, 110), 0.10, (190, 82, 132)), pad((70, 166, 96), (126, 208, 122), 2.4), flower(8, (255, 250, 246), (255, 214, 92), 0.10, (170, 130, 150))],
    [flower(10, (255, 255, 255), (255, 206, 62), 0.075, (120, 150, 170)), petal((255, 164, 196), (255, 214, 228), (206, 92, 140)), flower(6, (255, 218, 92), (214, 120, 46), 0.12, (196, 132, 30)), petal((196, 164, 250), (230, 214, 255), (124, 92, 194))],
    [note("beam"), note("flag"), note("clef"), note("quarter")],
    [flake(0), flake(1), flake(2), flake(3)],
    [star(5, (255, 226, 112), (255, 246, 196)), moon(), star(4, (255, 255, 255), (255, 255, 255), 0.26), star(5, (196, 226, 255), (240, 250, 255))],
    [leaf("maple", (232, 96, 46), (255, 158, 84)), leaf("oak", (238, 164, 52), (255, 208, 112)), acorn(), leaf("plain", (176, 190, 70), (220, 226, 120))],
    [straw([((0.15, 0.3), (0.85, 0.6)), ((0.3, 0.78), (0.72, 0.2))]), feather(), straw([((0.2, 0.62), (0.82, 0.4))]), flower(5, (150, 214, 96), (110, 180, 76), 0.13, (62, 130, 60))],
    [curl(0), curl(2), curl(0), curl(3)],
]


def main():
    sheet = Image.new("RGBA", (CELL * 4, CELL * len(ROWS)))
    for y, row in enumerate(ROWS):
        for x, card in enumerate(row):
            sheet.paste(card.art.resize((CELL, CELL), Image.LANCZOS), (x * CELL, y * CELL))
    sheet.save("assets/liquids/charms.png")


if __name__ == "__main__":
    main()
