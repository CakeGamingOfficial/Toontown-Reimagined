"""Builds the two cities beside the city race tracks, and what each track is paved with.

    ppython tools/build_race_towns.py [towns] [surfaces]

City Circuit and Blizzard Boulevard were only the road and the grass. The original
put a whole town along each from phase_6/dna/urban_track_town(_B).dna. The DNA
loader is not in this Panda3D, so the few pieces those files use are read here.

Writes to assets/racing/tracks:
  <track>_town.glb   one mesh for each stretch of buildings
  town_cards.glb     the tree tops, lamps and chimneys that turn to face the camera
  town_cards.json    where they stand, by track and stretch
  surfaces.json      every track and wall polygon, sorted by its surface tag
"""
import json
import os
import random
import re
import sys
import types
from pathlib import Path

from panda3d.core import (BillboardEffect, CollisionNode, CollisionPolygon, Filename, GeomNode, Loader, LVecBase3,
                          Mat4, NodePath, TransformState, getModelPath, loadPrcFileData)

_stub = types.ModuleType("panda3d.toontown")
_stub.DNAStorage = object
_stub.loadDNAFile = lambda *_args, **_kwargs: None
sys.modules["panda3d.toontown"] = _stub
sys.path.insert(0, str(Path(__file__).resolve().parent))
import export_toontown_central as exporter

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT.parents[1] / "Original Toontown Assets" / "Game Assets"
OUT = ROOT / "assets" / "racing" / "tracks"
STORES = ("phase_4/dna/storage", "phase_5/dna/storage_town", "phase_4/dna/storage_TT", "phase_5/dna/storage_TT_town",
          "phase_8/dna/storage_BR", "phase_8/dna/storage_BR_town")
TOWNS = (("urban_a", "urban_track_town"), ("urban_b", "urban_track_town_B"))
TRACKS = (("RT_SpeedwayA", "speedway_a"), ("RT_SpeedwayB", "speedway_b"), ("RT_RuralB", "rural_b"),
          ("RT_RuralB2", "rural_b2"), ("RT_UrbanA", "urban_a"), ("RT_UrbanB", "urban_b"))
# This door is only in Donald's Dreamland's storage, which the race never loaded.
SWAP = {"door_double_curvedDL_ur": "door_double_curved_ur"}
# Windows and doors lie on the wall. The original drew them as decals.
PROUD = 0.12
WINDOWS = {1: ((0.5, 0.5),), 2: ((0.33, 0.5), (0.66, 0.5)), 3: ((0.33, 0.66), (0.66, 0.66), (0.5, 0.33)),
           4: ((0.33, 0.33), (0.66, 0.33), (0.33, 0.66), (0.66, 0.66))}
TOKEN = re.compile(r'"[^"]*"|\[|\]|,|[^\s\[\],"]+')

loadPrcFileData("", "window-type none\ndefault-model-extension .bam")
getModelPath().prependDirectory(Filename.fromOsSpecific(str(GAME)))
LOADER = Loader.getGlobalPtr()
store = {}
models = {}
cards = {}
stands = {}


def parse(path):
    """A DNA file as [word, name, [block], ...]."""
    words = TOKEN.findall(re.sub(r"//.*", "", path.read_text(encoding="latin-1")))
    at = [0]

    def block():
        out = []
        while at[0] < len(words):
            word = words[at[0]]
            at[0] += 1
            if word == "]":
                return out
            if word == "[":
                out.append(block())
            elif word != ",":
                out.append(word.strip('"'))
        return out
    return block()


def read_store():
    for name in STORES:
        path = GAME / (name + ".dna")
        if not path.exists():
            continue
        words = parse(path)
        for index, word in enumerate(words[:-2]):
            if word in ("model", "hood_model", "place_model") and isinstance(words[index + 2], list):
                inside = words[index + 2]
                for step, inner in enumerate(inside[:-1]):
                    if inner == "store_node":
                        row = inside[step + 1]
                        store[row[1]] = (words[index + 1], row[2] if len(row) > 2 else row[1])


def piece(code):
    code = SWAP.get(code, code)
    if code not in models:
        found = None
        if code in store:
            file_name, node_name = store[code]
            whole = NodePath(LOADER.loadSync(Filename(file_name + ".bam")))
            found = whole if not node_name else whole.find("**/" + node_name)
        if found is None or found.isEmpty():
            print("no piece called", code)
            found = None
        models[code] = found
    return models[code]


def fields(block):
    out = {}
    for index, word in enumerate(block[:-1]):
        if isinstance(word, str) and isinstance(block[index + 1], list) and word not in out:
            out[word] = block[index + 1]
    return out


def children(block):
    """The named things inside a block, and the walls."""
    index = 0
    while index < len(block):
        word = block[index]
        if word in ("node", "group", "flat_building", "landmark_building", "prop") and index + 2 < len(block) and isinstance(block[index + 2], list):
            yield word, block[index + 1], block[index + 2]
            index += 3
        elif word in ("wall", "windows", "cornice", "flat_door", "door", "sign") and index + 1 < len(block) and isinstance(block[index + 1], list):
            yield word, "", block[index + 1]
            index += 2
        else:
            index += 1


def numbers(row, plain):
    return [float(value) for value in row] if row else plain


def placed(parent, name, info):
    node = parent.attachNewNode(name)
    node.setPos(*numbers(info.get("pos"), [0, 0, 0]))
    node.setHpr(*numbers(info.get("nhpr", info.get("hpr")), [0, 0, 0]))
    node.setScale(*numbers(info.get("scale"), [1, 1, 1]))
    return node


def hang(parent, code, color=None):
    source = piece(code)
    if source is None:
        return None
    copy = source.copyTo(parent)
    for solid in copy.findAllMatches("**/+CollisionNode"):
        solid.removeNode()
    if color:
        copy.setColor(*numbers(color, [1, 1, 1, 1]))
    return copy


def build_wall(building, block, width, base, rng):
    info = fields(block)
    height = float(info["height"][0])
    spot = building.attachNewNode("wall")
    spot.setPos(0, 0, base)
    face = hang(spot, info["code"][0], info.get("color"))
    if face is not None:
        face.setPosHprScale(0, 0, 0, 0, 0, 0, width, 1, height)
    for kind, _name, inner in children(block):
        row = fields(inner)
        if kind == "windows":
            # DNAWindows. A wider wall gets slightly bigger windows, and no two are quite alike.
            size = (1.0 if width <= 5.0 else 1.15 if width <= 10.0 else 1.3) + rng.random() * 0.0375
            for across, up in WINDOWS.get(int(row["count"][0]), ()):
                window = hang(spot, row["code"][0], row.get("color"))
                if window is not None:
                    window.setPosHprScale(across * width, -PROUD, up * height, 0, 0, 0, size, size, size)
        elif kind == "flat_door":
            door = hang(spot, row["code"][0], row.get("color"))
            if door is not None:
                door.setPos(0.5 * width, -PROUD, 0)
        elif kind == "cornice":
            top = hang(spot, row["code"][0], row.get("color"))
            if top is not None:
                top.setPosHprScale(0, -PROUD * 0.5, height, 0, 0, 0, width, width, width)
    return height


def build(parent, block, rng):
    for kind, name, inner in children(block):
        info = fields(inner)
        if kind in ("node", "group"):
            build(placed(parent, name, info), inner, rng)
        elif kind == "flat_building":
            here = placed(parent, name, info)
            width = float(info["width"][0])
            tall = 0.0
            for word, _name, wall in children(inner):
                if word == "wall":
                    tall += build_wall(here, wall, width, tall, rng)
            build(here, inner, rng)
        elif kind in ("landmark_building", "prop"):
            here = placed(parent, name, info)
            whole = hang(here, info["code"][0], info.get("color"))
            for word, _name, part in children(inner):
                if word != "door" or whole is None:
                    continue
                row = fields(part)
                origin = whole.find("**/*door_origin")
                door = hang(origin if not origin.isEmpty() else here, row["code"][0], row.get("color"))
                if door is not None:
                    door.setY(-0.02)
                    # The dark gap behind an open door. It is shut here.
                    for gap in door.findAllMatches("**/*_hole_*"):
                        gap.removeNode()
            build(here, inner, rng)


def take_cards(town, group, slug, name):
    """Anything that turns to the camera leaves the mesh and is stood up in the game."""
    facing = [path for path in group.findAllMatches("**") if path.node().hasEffect(BillboardEffect.getClassType())]
    for path in facing:
        shapes = path.findAllMatches("**/+GeomNode")
        if path.node().isOfType(GeomNode.getClassType()):
            shapes.addPath(path)
        if not shapes.getNumPaths():
            continue
        look = []
        for shape in shapes:
            for index in range(shape.node().getNumGeoms()):
                data = shape.node().getGeom(index).getVertexData()
                reader = exporter.read_column(data, "vertex", exporter.copy3)
                look.append(str([tuple(round(value, 2) for value in row) for row in reader]) + str(shape.node().getGeomState(index).getAttrib(exporter.TextureAttrib)))
        key = "|".join(look)
        if key not in cards:
            copy = NodePath("card_%d" % len(cards))
            path.copyTo(copy).setTransform(TransformState.makeIdentity())
            copy.getChild(0).node().clearEffects()
            cards[key] = copy
        spot = path.getPos(town)
        size = path.getScale(town)
        stands.setdefault(slug, {}).setdefault(name, []).append(
            [cards[key].getName(), round(spot.x, 2), round(spot.z, 2), round(-spot.y, 2), round(size.z, 3)])
        path.removeNode()


def write(root, path, name):
    writer = exporter.GltfWriter()
    writer.add_node(root, None)
    path.write_bytes(writer.pack(name))
    print("wrote", path.name, "%.2f MB" % (path.stat().st_size / 1048576.0), "meshes", writer.mesh_count, "triangles", writer.tri_count)


def towns():
    read_store()
    for slug, file_name in TOWNS:
        rng = random.Random(slug)
        town = NodePath("town")
        build(town, parse(GAME / "phase_6" / "dna" / (file_name + ".dna")), rng)
        root = NodePath(slug + "_town")
        root.setMat(exporter.Z_UP_TO_Y_UP)
        groups = [path for path in town.findAllMatches("**/Buildings_*") if "Buildings_" not in str(path.getParent())]
        for index, group in enumerate(groups):
            take_cards(town, group, slug, "stretch_%d" % index)
            flat = NodePath("stretch_%d" % index)
            copy = group.copyTo(flat)
            copy.setMat(group.getMat(town))
            for model in copy.findAllMatches("**/+ModelNode"):
                model.node().setPreserveTransform(0)
            flat.clearModelNodes()
            flat.flattenStrong()
            # One mesh for a whole stretch, so its pictures are its only parts.
            holder = root.attachNewNode("stretch_%d" % index)
            shapes = [(shape, shape.getMat(flat)) for shape in flat.findAllMatches("**/+GeomNode")]
            for shape, place in shapes:
                shape.reparentTo(holder)
                shape.setMat(place)
            holder.flattenStrong()
        left = town.findAllMatches("**/+GeomNode").getNumPaths() - sum(group.findAllMatches("**/+GeomNode").getNumPaths() for group in groups)
        print(slug, "stretches", len(groups), "pieces outside them", left)
        low, high = root.getTightBounds()
        print(slug, "from", low, "to", high)
        write(root, OUT / (slug + "_town.glb"), slug + "_town")
    root = NodePath("town_cards")
    root.setMat(exporter.Z_UP_TO_Y_UP)
    for card in cards.values():
        card.flattenLight()
        card.reparentTo(root)
    write(root, OUT / "town_cards.glb", "town_cards")
    (OUT / "town_cards.json").write_text(json.dumps(stands, separators=(",", ":")), encoding="utf-8")


def surfaces():
    book = {}
    for bam_name, slug in TRACKS:
        track = NodePath(LOADER.loadSync(Filename("phase_6/models/karting/%s.bam" % bam_name)))
        kinds = {}
        for path in track.findAllMatches("**/+CollisionNode"):
            node = path.node()
            floor = node.getIntoCollideMask().getBit(1)
            kind = (path.getNetTag("surface") or "plain") if floor else "wall"
            place = path.getMat(track)
            for index in range(node.getNumSolids()):
                solid = node.getSolid(index)
                if not isinstance(solid, CollisionPolygon):
                    print(slug, "has a", type(solid).__name__)
                    continue
                points = [place.xformPoint(solid.getPoint(step)) for step in range(solid.getNumPoints())]
                for step in range(1, len(points) - 1):
                    for point in (points[0], points[step], points[step + 1]):
                        kinds.setdefault(kind, []).extend((round(point.x, 3), round(point.z, 3), round(-point.y, 3)))
        book[slug] = kinds
        print(slug, {kind: len(row) // 9 for kind, row in kinds.items()})
    (OUT / "surfaces.json").write_text(json.dumps(book, separators=(",", ":")), encoding="utf-8")


if __name__ == "__main__":
    wanted = sys.argv[1:] or ["towns", "surfaces"]
    if "surfaces" in wanted:
        surfaces()
    if "towns" in wanted:
        towns()
