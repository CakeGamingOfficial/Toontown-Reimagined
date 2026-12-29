"""Brings the twelve older firework shows out of FireworkShows.py.

The original wrote one Summer and one New Year show for each playground, in that
playground's own coordinates. They are centred here, with the widest side facing the
toons, so any playground can play any of them.

    python tools/export_classic_fireworks.py "<Original Toontown Assets>/Source Code"
"""
import json
import re
import statistics
import sys
from pathlib import Path

STYLES = ["CIRCLE", "ROCKET", "RING", "CIRCLELARGE", "CIRCLESMALL", "POP", "CIRCLESPRITE"]
COLORS = ["WHITE", "RED", "BLUE", "YELLOW", "GREEN", "PINK", "PURPLE", "CYAN", "PEACH"]
SPRITES = ["SNOWFLAKE", "MUSICNOTE", "FLOWER", "ICECREAM", "STARFISH", "ZZZ"]
# The widest a show may reach to either side, so it fits in one look at the sky.
REACH = 75.0


class Named:
    def __getattr__(self, name):
        return name


class Party:
    FireworkShows = Named()
    FireworksGlobalXOffset = 160.0
    FireworksGlobalYOffset = -20.0


def shows(source: Path) -> dict:
    text = (source / "toontown/effects/FireworkShows.py").read_text(encoding="utf-8")
    text = text[text.index("shows ="):text.index("def getShow")]
    names = {name: name for name in re.findall(r"\b[A-Z][A-Z0-9_]+\b", text)}
    names.update(ToontownGlobals=Named(), PartyGlobals=Party())
    exec(text, names)
    return names["shows"]


def convert(show: list) -> list:
    across, deep = 5, 6
    if statistics.pstdev(shot[6] for shot in show) > statistics.pstdev(shot[5] for shot in show):
        across, deep = 6, 5
    middle = [statistics.mean(shot[axis] for shot in show) for axis in (across, deep)]
    widest = max(abs(shot[across] - middle[0]) for shot in show)
    fit = min(1.0, REACH / widest)
    rows, clock = [], 0.0
    for shot in show:
        clock += shot[0]
        style = STYLES.index(shot[1])
        second = SPRITES.index(shot[3]) if shot[1] == "CIRCLESPRITE" and shot[3] in SPRITES else COLORS.index(shot[3])
        rows.append([
            round(clock, 2), style, COLORS.index(shot[2]), second, round(float(shot[4]), 2),
            round((shot[across] - middle[0]) * fit, 1), round((shot[deep] - middle[1]) * 0.5, 1), round(float(shot[7]), 1),
        ])
    return rows


def main() -> None:
    book_path = Path(__file__).resolve().parent.parent / "scenes/effects/firework_shows.json"
    book = json.loads(book_path.read_text(encoding="utf-8"))
    found = shows(Path(sys.argv[1]))
    for original, ours in (("JULY4_FIREWORKS", "july4"), ("NEWYEARS_FIREWORKS", "newyear")):
        for index, show in enumerate(found[original]):
            book["%s_%d" % (ours, index + 1)] = {"shots": convert(show)}
    book_path.write_text(json.dumps(book, separators=(",", ":")) + "\n", encoding="utf-8", newline="\n")
    print({name: len(show.get("shots", show.get("shells", []))) for name, show in book.items()})


if __name__ == "__main__":
    main()
