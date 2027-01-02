"""Paints the pictures of the Know-How page as PNG files in assets/gui/know_how.

Run it from the project folder: python tools/know_how/icons.py [name ...]
It uses the brushes of tools/taskicons/make.py, so they match the ToonTask icons. Needs Pillow.
"""
import math, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "taskicons"))
sys.argv, NAMES = sys.argv[:1], sys.argv[1:]
import make as P
from make import Icon, gear, ring, toon, STEEL, IRON, DARK, GOLD, WHITE, GLASS, RED, BLUE, GREEN, PURPLE, BROWN, ORANGE, PINK, LIT

P.OUT = os.path.join(HERE, "..", "..", "assets", "gui", "know_how")
TEAL = "#8ff5e6 #12a39a"


def star(x, y, out, turn=-90.0, inn=0.5):
    points = []
    for n in range(11):
        r = out if n % 2 == 0 else out * inn
        a = math.radians(turn + n * 36)
        points.append((x + math.cos(a) * r, y + math.sin(a) * r))
    d = "M%g %g" % points[0] + "".join("L%g %g" % p for p in points[1:]) + "Z"
    return d


def heart(x, y, s):
    return "M%g %gQ%g %g %g %gQ%g %g %g %gQ%g %g %g %gQ%g %g %g %gZ" % (
        x, y + s, x - s * 1.25, y + s * 0.15, x - s * 1.02, y - s * 0.5, x - s * 0.55, y - s * 1.15, x, y - s * 0.42,
        x + s * 0.55, y - s * 1.15, x + s * 1.02, y - s * 0.5, x + s * 1.25, y + s * 0.15, x, y + s)


def know():
    """A light bulb with a bright idea."""
    i = Icon(0.04, 1, 0, 0.98, 1)
    for a in (-160, -125, -90, -55, -20):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        i.rope("M%g %gL%g %g" % (64 + c * 51, 56 + s * 49, 64 + c * 59, 56 + s * 57), "#ffd94a", 4.5)
    i.shape("M64 16Q104 18 102 56Q100 74 88 86Q84 92 83 98H45Q44 92 40 86Q28 74 26 56Q24 18 64 16Z", "#fffbc0 #ffc21a", 6)
    i.eyes(64, 50, 13, (0.05, 0.2), 1.35); i.grin(64, 68, 38, 13, 4, 0.5)
    i.box(44, 96, 40, 11, 5, STEEL, 5); i.box(47, 106, 34, 10, 5, STEEL, 5); i.shine(42, 36, 5, 9); i.save("know")


def bright():
    """A happy sun."""
    i = Icon(0.03, 1); points = []
    for n in range(25):
        a, r = math.radians(n * 15), 61 if n % 2 == 0 else 45
        points.append((64 + math.cos(a) * r, 64 + math.sin(a) * r))
    i.shape("M%g %g" % points[0] + "".join("L%g %g" % p for p in points[1:]) + "Z", ORANGE, 6)
    i.oval(64, 64, 38, 38, "#fff8a8 #ffc21a", 5); i.eyes(64, 54, 12, (0.1, 0.2), 1.35); i.grin(64, 72, 40, 14, 4, 0.5); i.save("bright")


def pockets():
    """A coat pocket with gags in it."""
    i = Icon(0.08, 2, 0, 0.97, 2); i.oval(42, 32, 20, 18, WHITE, 5); i.oval(44, 13, 8, 8, RED, 4); i.shape("M74 50L80 12Q92 6 98 16L96 50Z", "#ffe66a #ff9d1a", 5); i.line("M84 22L92 24M82 34L92 36", 4)
    i.shape("M14 42H114L108 104Q86 122 64 122Q42 122 20 104Z", "#6fd0ff #1f66e0", 6); i.shape("M10 38H118V58Q64 68 10 58Z", "#a5e4ff #3a86ee", 6); i.line("M24 74L28 98Q46 112 64 112Q82 112 100 98L104 74", 3.2, "#dff4ff"); i.oval(64, 54, 8, 8, GOLD, 4.5); i.save("pockets")


def street():
    """A signpost."""
    i = Icon(0.05, 2, 2, 0.98, 1); i.box(57, 8, 15, 116, 5, BROWN, 5.5); i.shape("M18 18H98L118 36L98 54H18Z", GREEN, 6); i.shape("M110 62H32L12 79L32 96H110Z", ORANGE, 6)
    i.line("M32 36H88M44 79H98", 7, "#ffffff"); i.oval(64, 8, 10, 9, GOLD, 5); i.save("street")


def team():
    i = Icon(0, 0, 0, 0.9, 2); toon(i, 94, 50, 30, "#ffe66a #ff9d1a", "cat", ""); toon(i, 50, 76, 36, "#8fdcff #2b86ea", "dog", "#4f9cf0 #1a4fb8"); i.save("team")


def undercover():
    """A hat and dark glasses, and nobody knows who it is."""
    i = Icon(0.03, 1, -3, 0.97, 1); i.oval(64, 78, 42, 40, "#ffd9a8 #f0a45e", 6); i.shape("M26 42Q28 6 48 8Q64 16 80 8Q100 6 102 42Z", "#b8a2e0 #5f4796", 6); i.shape("M26 34Q64 46 102 34L103 44Q64 54 25 44Z", RED, 4.5)
    i.shape("M4 46Q64 62 124 46Q128 58 108 62Q64 70 20 62Q0 58 4 46Z", "#a48cd6 #513a86", 6)
    i.shape("M28 68H60L58 84Q44 94 32 84Z", "#4a4468 #15112a", 5); i.shape("M68 68H100L96 84Q84 94 70 84Z", "#4a4468 #15112a", 5); i.line("M58 72Q64 69 70 72", 5); i.line("M37 74L44 82M78 74L85 82", 3.5, "#c8d8ff"); i.grin(64, 96, 30, 9, 4, 0.5); i.save("undercover")


def shake():
    """A heart with a plaster on it, feeling better."""
    i = Icon(0.04, 1, -6, 0.98, 2); i.shape(heart(64, 62, 50), "#ff8fae #e3174c", 6); i.shine(34, 38, 7, 10); i.eyes(62, 50, 12, (0.1, 0.2), 1.3); i.grin(60, 68, 34, 12, 4, 0.5)
    i.tilt = math.radians(-38); i.box(72, 74, 48, 20, 10, "#ffe2b8 #eeb06c", 5); i.box(88, 75, 16, 18, 3, "#fff3dc #f6cf9c", 3.5)
    i.save("shake")


def landing():
    """A pie that comes down on a pillow."""
    i = Icon(0.03, 1, 0, 0.98, 2); i.shape("M14 74Q4 66 14 62Q64 78 114 62Q124 66 114 76Q108 94 116 112Q122 122 108 120Q64 110 20 120Q6 122 12 112Q20 94 14 74Z", "#d9c2ff #8f5fe0", 6); i.line("M34 92Q64 100 94 92", 3.5, "#f3eaff")
    i.shape("M30 48H98L88 74Q64 82 40 74Z", "#f7bd78 #b0641f", 5.5); i.shape("M24 48Q22 34 40 32Q46 16 64 18Q82 16 88 32Q106 34 104 48Q96 56 88 50Q78 58 64 51Q50 58 40 50Q32 56 24 48Z", WHITE, 5.5); i.oval(64, 15, 9, 9, RED, 4.5); i.line("M12 34V18M20 44V30M116 34V18M108 44V30", 4.5); i.save("landing")


def laugh():
    """A mask that laughs."""
    i = Icon(0.05, 2, -7, 0.98, 1); i.shape("M14 22Q64 6 114 22Q120 66 98 96Q80 118 64 120Q48 118 30 96Q8 66 14 22Z", "#fff3a0 #ffb01a", 6)
    i.shape("M30 48Q40 34 54 48Q42 44 30 48Z", "#3a2148 #1d1030", 5); i.shape("M74 48Q88 34 98 48Q86 44 74 48Z", "#3a2148 #1d1030", 5)
    i.shape("M28 62Q64 78 100 62Q96 98 64 102Q32 98 28 62Z", "#b01c3c #5e0c26", 5.5); i.shape("M32 64Q64 79 96 64L93 74Q64 86 35 74Z", WHITE, 3.5, 0.4); i.oval(64, 93, 15, 7, "#ff9db0 #e6506e", 0, 0.4); i.shine(28, 34, 5, 8); i.save("laugh")


def waste():
    """An arrow that brings a pie back."""
    i = Icon(0.02, 1, 0, 0.98, 0)
    i.rope("M94 98Q82 112 64 112Q18 108 16 62Q20 16 64 14Q98 16 106 46", "#57d65a", 12); i.shape("M88 46L124 40L112 72Z", GREEN, 5.5)
    i.shape("M36 62H92L84 86Q64 92 44 86Z", "#f7bd78 #b0641f", 5); i.shape("M32 62Q30 50 44 48Q50 36 64 37Q78 36 84 48Q98 50 96 62Q88 69 80 64Q72 70 64 65Q56 70 48 64Q40 69 32 62Z", WHITE, 5); i.oval(64, 35, 7, 7, RED, 4); i.save("waste")


def stash():
    """A chest full of gags."""
    i = Icon(0.05, 2, 0, 0.98, 2); i.shape("M14 54Q12 14 40 12H88Q116 14 114 54Z", "#a05a24 #6a3410", 6); i.oval(42, 48, 17, 15, WHITE, 5); i.oval(42, 33, 7, 7, RED, 4); i.shape("M60 60L66 26Q76 20 82 30L82 60Z", "#ffe66a #ff9d1a", 5); i.oval(96, 50, 12, 12, "#ff9fd0 #e63888", 5)
    i.box(8, 56, 112, 62, 8, "#e9a75f #8d4a1c", 6); i.box(8, 56, 112, 17, 6, "#ffc98a #b86a2c", 5); i.box(22, 56, 12, 62, 2, GOLD, 4); i.box(94, 56, 12, 62, 2, GOLD, 4); i.box(50, 64, 28, 28, 7, GOLD, 5.5); i.oval(64, 75, 4.5, 4.5, "#3a2148", 0, 0); i.line("M64 75V83", 5); i.save("stash")


def feet():
    """A running shoe with a wing."""
    i = Icon(0.03, 1, -6, 0.98, 2); i.shape("M54 52Q40 20 6 22Q10 32 20 34Q12 38 14 46Q20 50 28 47Q24 56 34 60Q44 64 54 60Z", "#ffffff #cfe2ff", 5.5)
    i.shape("M38 44Q52 52 66 40L74 42Q86 66 112 72Q124 78 122 94H24Q20 66 38 44Z", RED, 6); i.shape("M20 92H124Q126 110 112 110H32Q18 110 20 92Z", WHITE, 5.5); i.line("M70 52L60 62M79 62L69 71M90 69L81 78", 5.5, "#ffffff"); i.shape("M94 78Q116 78 121 92H100Z", "#ffe66a #ff9d1a", 4.5); i.line("M4 72H16M2 86H14M6 100H16", 5); i.save("feet")


def eyes():
    """Binoculars with somebody behind them."""
    i = Icon(0.03, 1, 0, 0.98, 0); i.box(50, 34, 28, 30, 6, IRON, 5.5)
    for side in (-1, 1):
        x = 64 + side * 30
        i.shape("M%g 22H%gQ%g 62 %g 84H%gQ%g 62 %g 22Z" % (x - 15, x + 15, x + 21, x + 27, x - 27, x - 21, x - 15), "#8f9ff0 #3b3f9a", 6); i.box(x - 17, 12, 34, 15, 6, GOLD, 5)
        i.oval(x, 90, 29, 28, STEEL, 6); i.oval(x, 90, 20, 19, WHITE, 4.5); i.oval(x + 3, 92, 9, 11, "#26163a", 0, 0); i.shine(x - 1, 87, 3.4, 4.4)
    i.save("eyes")


def twice():
    """A Cog, and then the same one again."""
    i = Icon(0.03, 1, 0, 0.98, 0); i.shape(gear(80, 46, 42, 32, 8, 0.3), "#cfd7ff #7482c8", 5.5); i.shape(gear(48, 70, 48, 37, 8, 0.7), STEEL, 6); i.oval(48, 71, 30, 29, "#ffffff #aab6e4", 4); i.eyes(48, 62, 11, (0.1, 0.35), 1.2, "#fff9d6", IRON, 0.6); i.grin(48, 79, 32, 10, 4, -0.35)
    i.oval(98, 96, 28, 27, RED, 6); i.line("M84 88L95 104M95 88L84 104", 7, "#ffffff"); i.line("M101 91Q103 86 108 86Q115 88 113 95Q110 101 101 106H115", 6.5, "#ffffff"); i.save("twice")


def hero():
    """A street sign with a star, and a hole to come out of."""
    i = Icon(0.03, 1, 0, 0.98, 2); i.oval(64, 110, 56, 14, "#3a2148 #0e0718", 5.5); i.box(57, 44, 14, 66, 5, STEEL, 5.5); i.shape("M8 14H120Q124 32 120 52H8Q4 32 8 14Z", GREEN, 6); i.line("M18 22H110M18 44H110", 3, "#eaffd8"); i.shape(star(64, 32, 22), "#fff07a #ffb01a", 5); i.save("hero")


def company():
    """Two gloves that shake."""
    i = Icon(0.02, 1, 0, 0.98, 2); i.shape("M2 40L30 30L44 82L14 92Z", BLUE, 6); i.shape("M126 40L98 30L84 82L114 92Z", RED, 6)
    i.shape("M34 38Q56 28 72 38Q94 34 98 42L92 76Q80 94 66 96Q50 92 38 78Z", WHITE, 6); i.line("M58 52Q66 42 76 48L96 66", 5); i.line("M50 84L62 72M62 92L74 78M74 90L84 77", 5)
    for a in (-120, -90, -60):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); i.rope("M%g %gL%g %g" % (64 + c * 38, 52 + s * 34, 64 + c * 50, 52 + s * 46), "#ffd94a", 4.5)
    i.save("company")


def cheer():
    """A megaphone with a heart."""
    i = Icon(0.03, 1, -8, 0.98, 2); i.shape("M36 74L44 112Q54 120 62 110L56 76Z", "#ffe66a #ff9d1a", 5.5); i.shape("M12 46H36L84 14Q96 52 84 94L36 78H12Q2 62 12 46Z", RED, 6); i.oval(86, 54, 13, 41, WHITE, 5.5); i.oval(88, 55, 6, 24, "#ffb3a0 #d8402c", 0, 0.4)
    i.shape(heart(114, 30, 13), "#ff8fae #e3174c", 4.5); i.shape(heart(117, 72, 10), "#ff8fae #e3174c", 4.5); i.save("cheer")


def friends():
    """An SOS card that comes back."""
    i = Icon(0.02, 1, 0, 0.98, 0); i.tilt = math.radians(-14); i.box(16, 18, 62, 88, 9, PURPLE, 6); i.tilt = math.radians(8); i.box(40, 22, 66, 90, 9, WHITE, 6); i.box(48, 30, 50, 46, 5, "#8fdcff #2b86ea", 4); i.shape(star(73, 53, 20), GOLD, 4.5)
    i.line("M56 92H90M62 102H84", 5, "#b06ae0"); i.save("friends")


def rally():
    """A flag that waves."""
    i = Icon(0.02, 1, 0, 0.98, 1); i.box(18, 10, 11, 112, 5, BROWN, 5.5); i.oval(23, 10, 9, 9, GOLD, 5); i.shape("M30 20Q56 6 78 20Q100 32 122 18L114 50L122 80Q98 92 76 80Q54 68 30 82Z", PINK, 6); i.shape(star(74, 50, 22), "#fff07a #ffb01a", 5); i.save("rally")


def fine():
    """A contract under a magnifying glass."""
    i = Icon(0.03, 1, 0, 0.98, 1); i.shape("M18 10H88Q96 10 96 20V112Q96 120 86 120H18Q10 120 10 110V20Q10 10 18 10Z", "#fffdf0 #ffdf9e", 6); i.line("M24 28H80M24 42H80M24 56H56M24 70H48M24 84H44", 5, "#9a6a3c"); i.line("M24 102Q32 90 38 102Q44 110 52 100", 4.5, "#2b66e0")
    i.rope("M100 98L116 116", "#e9a75f", 9); i.oval(80, 74, 30, 30, GOLD, 6); i.oval(80, 74, 20, 20, GLASS, 4.5); i.line("M72 74L79 82L90 66", 7, "#22a33a"); i.save("fine")


def barrel():
    i = Icon(0.0, 0, 0, 0.98, 0); i.shape("M26 12Q64 4 102 12Q122 64 102 116Q64 124 26 116Q6 64 26 12Z", "#f0b26a #9a4f1c", 6); i.line("M46 10Q36 64 46 118M82 10Q92 64 82 118", 3.5)
    i.shape("M20 26Q64 36 108 26L112 40Q64 50 16 40Z", STEEL, 5); i.shape("M16 88Q64 98 112 88L108 102Q64 112 20 102Z", STEEL, 5); i.eyes(64, 60, 12, (0.1, 0.2), 1.3); i.grin(64, 75, 34, 11, 4, 0.5); i.save("barrel")


def tip():
    """A map with a cross on it."""
    i = Icon(0.02, 1, -4, 0.98, 1); i.shape("M8 24L44 12L84 26L120 14V104L84 116L44 102L8 114Z", "#fff6c8 #f2c05a", 6); i.line("M44 12V102M84 26V116", 4)
    i.line("M22 92Q24 70 40 72", 5.5, "#e0461e"); i.line("M52 64L60 58M68 54L76 52", 5.5, "#e0461e"); i.line("M90 40L108 60M108 40L90 60", 9); i.line("M90 40L108 60M108 40L90 60", 5.5, "#ff3a2a"); i.box(54, 78, 20, 14, 3, BLUE, 4); i.box(16, 32, 18, 14, 3, GREEN, 4); i.save("tip")


def badge():
    """A Cog's badge, with a Toon on it."""
    i = Icon(0.02, 1, 4, 0.98, 1); i.shape("M44 0L60 26H68L84 0H98L78 34H50L30 0Z", RED, 5); i.box(20, 30, 88, 92, 11, STEEL, 6); i.box(48, 24, 32, 15, 6, GOLD, 5); i.box(28, 48, 72, 42, 5, "#8fdcff #2b86ea", 4.5)
    i.oval(48, 62, 9, 10, "#4f3a2a", 4); i.oval(80, 62, 9, 10, "#4f3a2a", 4); i.oval(64, 72, 16, 15, "#e9a75f #a8602a", 4.5); i.oval(64, 77, 9, 5.5, "#fffdf2 #ffe3bb", 3); i.oval(58, 67, 2.6, 3.6, "#26163a", 0, 0); i.oval(70, 67, 2.6, 3.6, "#26163a", 0, 0); i.oval(64, 74, 3, 2.4, "#26163a", 0, 0)
    i.shape("M28 86H100V90H28Z", "#8fdcff #2b86ea", 0); i.line("M34 102H94M34 112H72", 5.5, "#7a86c8"); i.save("badge")


if __name__ == "__main__":
    os.makedirs(P.OUT, exist_ok=True)
    every = [know, bright, pockets, street, team, undercover, shake, landing, laugh, waste, stash, feet, eyes, twice, hero, company, cheer, friends, rally, fine, barrel, tip, badge]
    for paint in every:
        if not NAMES or paint.__name__ in NAMES:
            paint()
