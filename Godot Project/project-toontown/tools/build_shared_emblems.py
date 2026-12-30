"""Makes the map's pictures of the elevator plaques, from the plaque model and the department badges.

The model says where each badge goes and how big it is, for one to five departments.

    python tools/build_shared_emblems.py
"""
import io
import json
import struct
from itertools import combinations
from pathlib import Path

from PIL import Image

ASSETS = Path(__file__).resolve().parent.parent / "assets"
OUT = ASSETS / "buildings/multi/emblems"
# The order the badges go in, the same as _BADGE_ORDER in street_buildings.gd.
ICONS = {"sellbot": "SalesIcon", "cashbot": "MoneyIcon", "lawbot": "LegalIcon", "bossbot": "CorpIcon", "protobot": "ProtoIcon"}
NAMED = {("sellbot", "cashbot", "lawbot", "bossbot"): "four-department", tuple(ICONS): "five-department"}
WIDE = 768


def read(path):
    data = path.read_bytes()
    length = struct.unpack("<I", data[12:16])[0]
    about, rest = json.loads(data[20:20 + length]), data[28 + length:]
    view = about["bufferViews"][about["images"][0]["bufferView"]]
    start = view.get("byteOffset", 0)
    return about, Image.open(io.BytesIO(rest[start:start + view["byteLength"]])).convert("RGBA")


def main():
    about, art = read(ASSETS / "buildings/cog/cog-department-plaque.glb")
    nodes = {node["name"]: node for node in about["nodes"]}
    corner = about["accessors"][about["meshes"][0]["primitives"][0]["attributes"]["POSITION"]]["max"]
    unit = WIDE / (corner[0] * 2)
    high = round(corner[1] * 2 * unit)
    wide, tall = art.width // 3, art.height // 2
    for count in range(2, 6):
        extras = nodes[f"Layout{count}"]["extras"]
        # The plaque's own face is the lower left one, and the others are counted from it.
        left = round(extras["uv_offset_from_default"][0] * 3) * wide
        top = tall + round(extras["uv_offset_from_default"][1] * 2) * tall
        # The model leaves out a thin edge around each face.
        face = art.crop((left + 8, top + 8, left + wide - 8, top + tall - 8)).resize((WIDE, high), Image.LANCZOS)
        size = round(extras["badge_size"] * unit)
        for names in combinations(ICONS, count):
            made = face.copy()
            for index, name in enumerate(names):
                x, y, _ = nodes[f"Layout{count}_DepartmentSocket_{index + 1}"]["translation"]
                badge = Image.open(ASSETS / f"gui/cogs/{ICONS[name]}.png").convert("RGBA").resize((size, size), Image.LANCZOS)
                made.alpha_composite(badge, (round(WIDE / 2 + x * unit - size / 2), round(high / 2 - y * unit - size / 2)))
            title = NAMED.get(names, "-".join(names))
            made.save(OUT / f"{title}-emblem.png")
            print(title)


if __name__ == "__main__":
    main()
