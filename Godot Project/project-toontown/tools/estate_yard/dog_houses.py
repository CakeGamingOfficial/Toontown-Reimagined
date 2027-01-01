"""Gives every Toon's house on the estate a dog house out front. Run it after build.py:

  python tools/estate_yard/dog_houses.py
It uses the walking map that build.py made, so each one stands on open grass that can be
reached, off the paths. The seventh number in a dog house's row is the seat it belongs to.
"""
import json
import math
from pathlib import Path

HERE = Path(__file__).resolve().parent
FILE = HERE.parents[1] / "assets/estate/yard/estate_yard.json"
ground = json.loads((HERE / "ground.json").read_text())
plan = json.loads(FILE.read_text())
walk = plan["walk"]
rows = [list(r) for r in walk["rows"]]
HIGH = ground["high"]
SIZE, BACK = 0.8, 3.0


def height(x, z):
    a, b = (x + 200) / 4, (z + 200) / 4
    i, j = int(a), int(b)
    u, v = a - i, b - j
    return (HIGH[j][i] * (1 - u) + HIGH[j][i + 1] * u) * (1 - v) + (HIGH[j + 1][i] * (1 - u) + HIGH[j + 1][i + 1] * u) * v


def square(x, z):
    i, j = round((x - walk["x"]) / walk["step"]), round((z - walk["z"]) / walk["step"])
    return rows[j][i] if 0 <= j < len(rows) and 0 <= i < len(rows[0]) else "#"


def cells(x, z, reach):
    for j in range(len(rows)):
        for i in range(len(rows[0])):
            u, v = walk["x"] + i * walk["step"], walk["z"] + j * walk["step"]
            far = math.hypot(u - x, v - z)
            if far < reach:
                yield i, j, far


plan["yard"] = [r for r in plan["yard"] if not (r[0] == "doghouse" and len(r) > 6 and r[6] >= 0)]
solid = [r for r in plan["yard"] if r[0] in plan["solid"]]
for seat in range(6):
    home = ground["house"][seat]
    at, front = (home["at"][0], home["at"][2]), (home["front"][0], home["front"][1])
    best = None
    for out in [q * 1.0 for q in range(4, 34)]:
        for side in [q * 1.0 for q in range(-26, 27)]:
            x, z = at[0] + front[0] * out + front[1] * side, at[1] + front[1] * out - front[0] * side
            near = list(cells(x, z, 4.2))
            if len(near) < 10 or any(rows[j][i] != "." for i, j, _ in near):
                continue
            if any(math.hypot(x - d[1], z - d[2]) < 5.5 for d in plan["do"]):
                continue
            if any(math.hypot(x - r[1], z - r[2]) < 4.6 for r in solid):
                continue
            tall = [height(x + a, z + b) for a, b in ((0, 0), (2.5, 0), (-2.5, 0), (0, 2.5), (0, -2.5))]
            # Not where Toons arrive (17 out, 3 over) or by the mailbox (19 out, 4 the other way).
            if math.hypot(out - 17, side - 3) < 9 or math.hypot(out - 19, side + 4) < 8:
                continue
            for turn in range(0, 360, 15):
                f = (math.sin(math.radians(turn)), math.cos(math.radians(turn)))
                # The Toon stands at the door with the camera behind it, so that has to be open.
                if any(square(x + f[0] * d + f[1] * w, z + f[1] * d - f[0] * w) == "#" for d in range(3, 16) for w in (-1.5, 0, 1.5)):
                    continue
                facing = f[0] * front[0] + f[1] * front[1]
                score = abs(out - 16) * 0.6 + abs(abs(side) - 9) * 0.8 + (max(tall) - min(tall)) * 4 + (1 - facing) * 2
                # Inside the picket fence if there is any room.
                score += 6 if abs(side) > 13 else 0
                if best is None or score < best[0]:
                    best = (score, x, z, out, side, turn)
    score, x, z, out, side, yaw = best
    plan["yard"].append(["doghouse", round(x, 2), round(z, 2), yaw, SIZE, round(height(x, z), 1), seat])
    solid.append(plan["yard"][-1])
    for i, j, far in cells(x, z, BACK):
        rows[j][i] = "#"
    print("seat", seat, "out", out, "side", side, "score", round(score, 1), plan["yard"][-1])
walk["rows"] = ["".join(r) for r in rows]
FILE.write_text(json.dumps(plan, separators=(",", ":")))
