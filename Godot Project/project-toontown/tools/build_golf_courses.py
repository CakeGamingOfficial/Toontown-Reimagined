"""Build everything a MiniGolf hole needs besides its picture.

GolfHoleBase and DistributedGolfHole read the tees, the cup, the ground the ball
rolls on, the sliding blocks, and the windmills out of the hole models. The
fly-over cameras are separate files. This writes them all in Godot's Y-up space:

  holes.json     par, swings, tees, cup, first aim, top view, blocks, windmill
  greens.json    every triangle the ball can touch, sorted by kind
  flyovers.json  the camera path that opens each hole

It also exports the windmill, the golf moves for the toons, and the sounds.
Run with "data", "moves", or "sounds" to do one part.
"""
from __future__ import annotations

import importlib.util
import json
import math
import os
import shutil
import sys
import types
from pathlib import Path

if not hasattr(os, "add_dll_directory"):
    os.add_dll_directory = lambda _path: None

_toontown = types.ModuleType("panda3d.toontown")
_toontown.DNAStorage = object
_toontown.loadDNAFile = lambda *_args, **_kwargs: None
sys.modules["panda3d.toontown"] = _toontown
sys.path.insert(0, str(Path(__file__).resolve().parent))

from panda3d.core import (
    Filename, GeomVertexReader, Loader, LoaderOptions, NodePath, Point3, Vec3, getModelPath, loadPrcFileData,
)

ROOT = Path(__file__).resolve().parents[1]
ORIGINAL = ROOT.parents[1] / "Original Toontown Assets"
ASSETS = ORIGINAL / "Game Assets"
GLOBALS = ORIGINAL / "Source Code" / "toontown" / "golf" / "GolfGlobals.py"
OUT = ROOT / "assets" / "minigolf"
GOLF = "phase_6/models/golf/"
BALL = 0.25

# Toon.py Phase6AnimList. bad-putt, loop-putt, and swing-putt were here already.
MOVES = ["rotateL-putt", "rotateR-putt", "look-putt", "lookloop-putt", "badloop-putt", "good-putt"]
SOUNDS = [
    ("phase_6/audio/sfx/Golf_Ball_Goes_In_Loop.ogg", "Golf_Ball_Goes_In_Loop.ogg"),
    ("phase_6/audio/sfx/Golf_Crowd_Applause.ogg", "Golf_Crowd_Applause.ogg"),
    ("phase_6/audio/sfx/Golf_Crowd_Buildup.ogg", "Golf_Crowd_Buildup.ogg"),
    ("phase_6/audio/sfx/Golf_Crowd_Miss.ogg", "Golf_Crowd_Miss.ogg"),
    ("phase_6/audio/sfx/Golf_Sad_Noise_Kicked_Off_Hole.ogg", "Golf_Sad_Noise_Kicked_Off_Hole.ogg"),
    ("phase_6/audio/sfx/Golf_Hit_Barrier_3.ogg", "Golf_Hit_Barrier_3.ogg"),
    ("phase_4/audio/sfx/Golf_Hit_Barrier_1.ogg", "Golf_Hit_Barrier_1.ogg"),
    ("phase_4/audio/sfx/Golf_Hit_Barrier_2.ogg", "Golf_Hit_Barrier_2.ogg"),
    ("phase_6/audio/bgm/GZ_PlayGolf.ogg", "GZ_PlayGolf.ogg"),
]


def load(relative: str) -> NodePath:
    node = Loader.getGlobalPtr().loadSync(Filename(relative), LoaderOptions())
    if node is None:
        raise RuntimeError(f"missing {relative}")
    return NodePath(node)


def globals_module():
    spec = importlib.util.spec_from_file_location("golf_globals", GLOBALS)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def up(point) -> tuple[float, float, float]:
    """Panda is Z-up. Godot is Y-up."""
    return (point[0], point[2], -point[1])


def rounded(values, places: int = 4) -> list[float]:
    return [round(float(value), places) + 0.0 for value in values]


def triangles(path: NodePath, top: NodePath) -> list[tuple]:
    """Every triangle at or under this node, the way OdeTriMeshData gathers them."""
    found = []
    nodes = path.findAllMatches("**/+GeomNode")
    if path.node().isGeomNode():
        nodes.addPath(path)
    seen = set()
    for index in range(nodes.getNumPaths()):
        node = nodes.getPath(index)
        if node.node() in seen:
            continue
        seen.add(node.node())
        mat = node.getMat(top)
        for slot in range(node.node().getNumGeoms()):
            geom = node.node().getGeom(slot).decompose()
            reader = GeomVertexReader(geom.getVertexData(), "vertex")
            for number in range(geom.getNumPrimitives()):
                primitive = geom.getPrimitive(number)
                for first in range(0, primitive.getNumVertices() - 2, 3):
                    corners = []
                    for corner in range(3):
                        reader.setRow(primitive.getVertex(first + corner))
                        corners.append(up(mat.xformPoint(Point3(reader.getData3f()))))
                    found.append(tuple(corners))
    return found


class Points:
    """Shared corners, kept as tenths of a millimetre so the file stays small."""

    def __init__(self) -> None:
        self.flat: list[int] = []
        self.known: dict[tuple, int] = {}

    def add(self, rows: list[tuple]) -> list[int]:
        out = []
        for corners in rows:
            for corner in corners:
                key = tuple(int(round(value * 10000.0)) for value in corner)
                if key not in self.known:
                    self.known[key] = len(self.known)
                    self.flat.extend(key)
                out.append(self.known[key])
        return out


def aim_of(heading: float) -> float:
    """A Panda heading of zero looks along +Y, which is -Z here."""
    x = -math.sin(math.radians(heading))
    y = math.cos(math.radians(heading))
    return math.atan2(-y, x)


def axes_of(hpr) -> list[float]:
    node = NodePath("axes")
    node.setHpr(hpr)
    cells: list[float] = []
    for axis in (Vec3(1, 0, 0), Vec3(0, 1, 0), Vec3(0, 0, 1)):
        cells.extend(up(node.getMat().xformVec(axis)))
    return rounded(cells, 6)


def mover_of(path: NodePath) -> dict | None:
    """fillLocator reads the size and the travel out of the name: X1_Y3_d2p6."""
    name = path.getName()
    if "windmillLocator" in name:
        return {"kind": "mill", "origin": rounded(up(path.getPos())), "axes": axes_of(path.getHpr())}
    size_x = size_y = travel = 0.0
    for piece in name.split("_"):
        value = piece[1:].replace("p", ".")
        if piece[:1] == "X":
            size_x = float(value)
        elif piece[:1] == "Y":
            size_y = float(value)
        elif piece[:1] == "d":
            travel = float(value)
    if "mover" not in name or not (size_x and size_y and travel):
        return None
    return {
        "kind": "slide", "origin": rounded(up(path.getPos())), "axes": axes_of(path.getHpr()),
        "size": [size_x, size_y], "travel": travel,
    }


def movers_of(model: NodePath, wanted: tuple) -> list[dict]:
    found = []
    optional = model.findAllMatches("**/optional*")
    for number in wanted:
        for index in range(optional.getNumPaths()):
            if f"optional_mover_{number}" in optional.getPath(index).getName():
                found.append(mover_of(optional.getPath(index)))
                break
    required = model.findAllMatches("**/required*")
    for index in range(required.getNumPaths()):
        found.append(mover_of(required.getPath(index)))
    return [record for record in found if record is not None]


def fly_over(model: str) -> list[float]:
    """The camera joint, every second frame. Position, then a quaternion."""
    import export_toon_walk as walk_export
    from panda3d.core import Mat3, Quat
    root = load(f"{GOLF}{model}_cammodel.bam")
    control = walk_export.bind_anim(root, f"{GOLF}{model}_camera.bam")
    joint = root.find("**/camera1")
    bundle = root.find("**/+Character").node().getBundle(0)
    out: list[float] = []
    last = control.getNumFrames() - 1
    for frame in list(range(0, last, 2)) + [last]:
        control.pose(frame)
        bundle.forceUpdate()
        mat = joint.getMat(root)
        right = Vec3(*up(mat.xformVec(Vec3(1, 0, 0))))
        above = Vec3(*up(mat.xformVec(Vec3(0, 0, 1))))
        ahead = Vec3(*up(mat.xformVec(Vec3(0, 1, 0))))
        for axis in (right, above, ahead):
            axis.normalize()
        spin = Quat()
        spin.setFromMatrix(Mat3(*right, *above, *(-ahead)))
        out.extend(rounded(up(mat.getRow3(3)), 3))
        out.extend(rounded((spin.getI(), spin.getJ(), spin.getK(), spin.getR()), 5))
    return out


def build_data() -> None:
    info = globals_module()
    holes: dict[str, dict] = {}
    greens: dict[str, dict] = {}
    flights: dict[str, list[float]] = {}
    for hole_id in sorted(info.HoleInfo):
        record = info.HoleInfo[hole_id]
        name = Path(record["terrainModel"]).stem
        model = load(record["terrainModel"])
        soft = model.find("**/softSurface")
        hard = model.find("**/hardSurface")
        # loadBlockers keeps the listed bumpers and throws the rest away.
        slot = 1
        while True:
            locator = hard.find(f"**/locator{slot}")
            if locator.isEmpty():
                break
            if slot not in record["blockers"]:
                locator.removeNode()
            slot += 1
        points = Points()
        kinds = {"grass": [], "slick": []}
        for kind, rows in kinds.items():
            matches = soft.findAllMatches(f"**/{kind}*")
            for index in range(matches.getNumPaths()):
                rows.extend(triangles(matches.getPath(index), model))
        cup_mesh = triangles(soft.find("**/hole*"), model)
        hard_rows = triangles(hard, model)
        greens[str(hole_id)] = {
            "points": points.flat,
            "grass": points.add(kinds["grass"]),
            "slick": points.add(kinds["slick"]),
            "cup": points.add(cup_mesh),
            "hard": points.add(hard_rows),
        }
        tees = []
        while True:
            tee = model.find(f"**/tee{len(tees)}")
            if tee.isEmpty():
                break
            spot = up(tee.getPos())
            tees.append(rounded((spot[0], spot[1] + BALL, spot[2])))
        low, high = Point3(), Point3()
        hard.calcTightBounds(low, high)
        middle = ((low[0] + high[0]) / 2.0, (low[1] + high[1]) / 2.0)
        height = max((middle[0] - low[0]) / math.tan(math.radians(23)), (middle[1] - low[1]) / math.tan(math.radians(18)))
        holes[str(hole_id)] = {
            "par": record["par"],
            "swings": record["maxSwing"],
            "model": f"res://assets/minigolf/{name}.glb",
            "tees": tees,
            "cup": rounded(up(model.find("**/holebottom0").getPos())),
            "aim": round(aim_of(model.find("**/tee0").getH()), 5),
            "top": rounded(up((middle[0], middle[1], height)), 3),
            "blockers": list(record["blockers"]),
            "movers": movers_of(model, record.get("optionalMovers", ())),
        }
        if name not in flights:
            flights[name] = fly_over(name)
        print(hole_id, name, {kind: len(rows) // 3 for kind, rows in greens[str(hole_id)].items()},
              "movers", len(holes[str(hole_id)]["movers"]), flush=True)
    for title, table in (("holes", holes), ("greens", greens), ("flyovers", flights)):
        path = OUT / f"{title}.json"
        text = json.dumps(table, indent=1 if title == "holes" else None, separators=None if title == "holes" else (",", ":"))
        path.write_bytes(text.encode("utf-8") + b"\n")
        print("wrote", path.name, path.stat().st_size, flush=True)


def build_windmill() -> None:
    """golf_windmill_b is the one with golf clubs for sails."""
    import export_toontown_central as exporter
    mill = load(f"{GOLF}golf_windmill_b.bam")
    mill.find("**/+CollisionNode").removeNode()
    # The base stands where it is. The sails turn about the middle of the pinwheel.
    base = NodePath("golf_windmill")
    base.setMat(exporter.Z_UP_TO_Y_UP)
    mill.find("**/windmillBase0").copyTo(base)
    fan = NodePath("golf_windmill_fan")
    fan.setMat(exporter.Z_UP_TO_Y_UP)
    sails = mill.find("**/windmillFan0").copyTo(fan)
    sails.setHpr(0, 0, 90)
    sails.setPos(-4.6, -0.5, -0.25)
    for root, name in ((base, "golf_windmill"), (fan, "golf_windmill_fan")):
        writer = exporter.GltfWriter()
        writer.add_node(root, None)
        (OUT / f"{name}.glb").write_bytes(writer.pack(name))
        print(name, "meshes", writer.mesh_count, flush=True)
    arm = load(f"{GOLF}golf_windmill_b.bam")
    post = arm.find("**/arm")
    arm.find("**/rod").wrtReparentTo(post)
    points = Points()
    index = points.add(triangles(post, arm))
    (OUT / "windmill.json").write_bytes(json.dumps({"points": points.flat, "tris": index}, separators=(",", ":")).encode("utf-8") + b"\n")
    print("windmill triangles", len(index) // 3, flush=True)


def build_moves() -> None:
    import export_battle
    import export_toon_walk as walk_export
    for suffix in MOVES:
        for part, model, _neutral, _walk in walk_export.PARTS:
            export_battle.export_toon_anim(part, model, suffix, "phase_6", suffix)


def build_sounds() -> None:
    folder = OUT / "audio"
    folder.mkdir(parents=True, exist_ok=True)
    for source, name in SOUNDS:
        shutil.copyfile(ASSETS / source, folder / name)
        print("sound", name, flush=True)


def main() -> int:
    loadPrcFileData("", "window-type none")
    loadPrcFileData("", "audio-library-name null")
    loadPrcFileData("", "model-cache-dir")
    getModelPath().prependDirectory(Filename.fromOsSpecific(str(ASSETS)))
    parts = sys.argv[1:] or ["data", "windmill", "moves", "sounds"]
    if "data" in parts:
        build_data()
    if "windmill" in parts:
        build_windmill()
    if "moves" in parts:
        build_moves()
    if "sounds" in parts:
        build_sounds()
    return 0


if __name__ == "__main__":
    sys.exit(main())
