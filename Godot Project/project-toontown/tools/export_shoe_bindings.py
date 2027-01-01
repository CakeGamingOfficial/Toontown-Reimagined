"""Write how the three kinds of shoes hang on the legs, for every leg size and distance.

Most of the leg clips only hold the feet and the legs, and the far leg models came
without their shoes. All of the shoes are in the original models, bound to the same
ankles, balls and knees as the feet. So nothing has to be stored per frame: this
writes each shoe once, together with how to read those joints back out of the feet
and leg corners of any clip. ToonActor then moves the shoes to fit.

Each file is assets/toons/parts/shoes/legs_<size>[_<lod>].json:
  "source": the leg clips the joints are read from. It is this same model, except for
     the middle long legs, whose own feet do not bend at the ball. The near ones do.
  "sides": the left leg and the right. "corners" is [part (0 feet, 1 legs), corner] for
     each corner used, and "shares" has twelve rows with one share per corner: the
     x, y, z and place of the knee, then of the ankle, then of the ball.
  "meshes": per shoe "groups", as [joint, joint, share of the first], where joints 0 to
     2 are the left knee, ankle and ball and 3 to 5 the right ones; "points",
     as x, y, z sorted by group; "sizes", the points in each group; "uv"; and
     "corners", as [point, uv] for every triangle corner.

Run it with Panda3D's own Python:

    C:/Panda3D-1.11.0-x64/python/python.exe tools/export_shoe_bindings.py
"""
from __future__ import annotations

import json
import sys
import types
from pathlib import Path

_toontown = types.ModuleType("panda3d.toontown")
_toontown.DNAStorage = object
_toontown.loadDNAFile = lambda *_args, **_kwargs: None
sys.modules["panda3d.toontown"] = _toontown
sys.path.insert(0, str(Path(__file__).resolve().parent))

from panda3d.core import Filename, GeomVertexReader, getModelPath, loadPrcFileData

import export_toon_idle as idle
import export_toontown_central as exporter

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "toons" / "parts" / "shoes"
idle.ASSETS = Filename.from_os_specific(
    str(ROOT.parents[1] / "Original Toontown Assets" / "Game Assets")
)
SHOES = ("shoes", "boots_short", "boots_long")
BONES = ("hip", "knee", "ankle", "ball")
WORN = ("knee", "ankle", "ball")
# Enough corners to pin all four joints of a leg down, with some to spare.
PICKED = 26


def corners_of(root, name: str):
    """Every triangle corner of a part in clip order, as (point, uv, {joint: share})."""
    path = root.find("**/" + name)
    if path.isEmpty():
        raise RuntimeError("missing " + name)
    out = []
    node = path.node()
    for index in range(node.getNumGeoms()):
        geom = node.getGeom(index)
        vdata = geom.getVertexData()
        table = vdata.getTransformBlendTable()
        points = exporter.read_column(vdata, "vertex", exporter.copy3)
        uvs = exporter.read_column(vdata, "texcoord", exporter.copy2) if vdata.hasColumn("texcoord") else None
        reader = GeomVertexReader(vdata, "transform_blend")
        shares = []
        for row in range(vdata.getNumRows()):
            reader.setRow(row)
            blend = table.getBlend(reader.getData1i())
            shares.append({
                blend.getTransform(k).getJoint().getName(): blend.getWeight(k)
                for k in range(blend.getNumTransforms())
            })
        for corner in exporter.triangle_indices(geom):
            uv = (uvs[corner][0], 1.0 - uvs[corner][1]) if uvs else (0.0, 0.0)
            out.append((tuple(points[corner]), uv, shares[corner]))
    return out


def solve(matrix, right):
    """Gauss with pivoting. Both are lists of rows, and right may hold many columns."""
    size = len(matrix)
    rows = [list(a) + list(b) for a, b in zip(matrix, right)]
    for at in range(size):
        best = max(range(at, size), key=lambda r: abs(rows[r][at]))
        rows[at], rows[best] = rows[best], rows[at]
        head = rows[at][at]
        rows[at] = [value / head for value in rows[at]]
        for other in range(size):
            if other != at and rows[other][at] != 0.0:
                factor = rows[other][at]
                rows[other] = [a - factor * b for a, b in zip(rows[other], rows[at])]
    return [row[size:] for row in rows]


def pick(rows, count: int):
    """The corners that say the most about the joints, the most telling one first."""
    left = [list(row) for row in rows]
    chosen = []
    spare = [list(row) for row in rows]
    while len(chosen) < min(count, len(rows)):
        sizes = [sum(v * v for v in row) if i not in chosen else -1.0 for i, row in enumerate(left)]
        best = max(range(len(sizes)), key=lambda i: sizes[i])
        if sizes[best] < 1e-7:
            # Everything is covered once. Go round again for a steadier answer.
            if len(chosen) >= len(rows):
                break
            left = [list(row) for row in spare]
            for index in chosen:
                left[index] = [0.0] * len(left[index])
            if max(sum(v * v for v in row) for row in left) < 1e-7:
                break
            continue
        chosen.append(best)
        length = sizes[best] ** 0.5
        unit = [v / length for v in left[best]]
        for index, row in enumerate(left):
            along = sum(a * b for a, b in zip(row, unit))
            left[index] = [a - along * b for a, b in zip(row, unit)]
    return chosen


def readings(corners, side: str):
    """For each worn joint of one leg, its four rows as shares of feet and leg corners."""
    bones = BONES
    seen = {}
    for point, _uv, share, part, at in corners:
        if any(f"_{side}_" in joint for joint in share):
            seen.setdefault((tuple(round(v, 5) for v in point), tuple(sorted(share.items()))), (point, share, part, at))
    entries = list(seen.values())
    rows = []
    for point, share, _part, _at in entries:
        row = []
        for bone in bones:
            weight = share.get(f"def_{side}_{bone}", 0.0)
            row += [weight * value for value in (*point, 1.0)]
        rows.append(row)
    chosen = pick(rows, PICKED)
    rows = [rows[i] for i in chosen]
    entries = [entries[i] for i in chosen]
    size = len(bones) * 4
    square = [[sum(row[a] * row[b] for row in rows) + (1e-12 if a == b else 0.0) for b in range(size)] for a in range(size)]
    shares = solve(square, [[row[a] for row in rows] for a in range(size)])
    return {
        "corners": [value for entry in entries for value in entry[2:4]],
        "shares": [
            round(value, 7)
            for bone in WORN for row in range(4)
            for value in shares[bones.index(bone) * 4 + row]
        ],
    }


def leg_corners(size: str, lod: str):
    root = idle.load_model(f"phase_3/models/char/tt_a_chr_dg{size}_shorts_legs_{lod}.bam")
    near = []
    for part, name in enumerate(("feet", "legs")):
        near += [(point, uv, share, part, at) for at, (point, uv, share) in enumerate(corners_of(root, name))]
    return root, near


def write(size: str, lod: str) -> None:
    root, near = leg_corners(size, lod)
    source = lod
    if not any("_ball" in joint for _point, _uv, share, _part, _at in near for joint in share):
        source = "1000"
        near = leg_corners(size, source)[1]
    sides = [readings(near, side) for side in ("left", "right")]
    names = [f"def_{side}_{bone}" for side in ("left", "right") for bone in WORN]
    meshes = {}
    for shoe in SHOES:
        corners = corners_of(root, shoe)
        groups = {}
        for point, _uv, share in corners:
            pair = sorted(share.items(), key=lambda item: -item[1])
            first = names.index(pair[0][0])
            second = names.index(pair[1][0]) if len(pair) > 1 else first
            key = (first, second, round(pair[0][1], 5) if len(pair) > 1 else 1.0)
            spot = tuple(round(v, 6) for v in point)
            groups.setdefault(key, {}).setdefault(spot, None)
        places = {}
        points = []
        for key, spots in groups.items():
            for spot in spots:
                places[(key, spot)] = len(places)
                points += spot
        uvs = {}
        wanted = []
        for point, uv, share in corners:
            pair = sorted(share.items(), key=lambda item: -item[1])
            first = names.index(pair[0][0])
            second = names.index(pair[1][0]) if len(pair) > 1 else first
            key = (first, second, round(pair[0][1], 5) if len(pair) > 1 else 1.0)
            wanted += [
                places[(key, tuple(round(v, 6) for v in point))],
                uvs.setdefault(tuple(round(v, 6) for v in uv), len(uvs)),
            ]
        meshes[shoe] = {
            "groups": [list(key) for key in groups],
            "sizes": [len(spots) for spots in groups.values()],
            "points": points,
            "uv": [value for uv in uvs for value in uv],
            "corners": wanted,
        }
    tail = "" if lod == "1000" else f"_{lod}"
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / f"legs_{size}{tail}.json"
    path.write_text(json.dumps({"source": f"legs_{size}" + ("" if source == "1000" else f"_{source}"), "sides": sides, "meshes": meshes}, separators=(",", ":")), encoding="utf-8")
    print("wrote", path.name, path.stat().st_size, {name: len(mesh["corners"]) // 2 for name, mesh in meshes.items()}, flush=True)


def main() -> int:
    loadPrcFileData("", "window-type none")
    loadPrcFileData("", "audio-library-name null")
    getModelPath().prependDirectory(idle.ASSETS)
    for size in ("s", "m", "l"):
        for lod in ("1000", "500", "250"):
            write(size, lod)
    return 0


if __name__ == "__main__":
    sys.exit(main())
