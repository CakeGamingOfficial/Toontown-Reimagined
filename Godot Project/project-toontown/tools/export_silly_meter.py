"""Export the working Silly Meter and the two hand props for Toon Hall.

The meter becomes one glb with its joints and all seven of the original's
clips, the way DistributedToonHallInterior.enterSetup loads them. The joint
uvj_progressBar is exported like any other: its height slides the red fluid up
the tube, which silly_meter.gd reads every frame.

Run it with Panda3D's own python:  ppython tools/export_silly_meter.py [--props]
"""
from __future__ import annotations

import json
import struct
import sys
import types
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from panda3d.core import (
    ColorAttrib, ColorScaleAttrib, Filename, GeomVertexReader, LMatrix4f, Loader, NodePath, TextureAttrib, TransformState,
    TransparencyAttrib, getModelPath, loadPrcFileData,
)

ROOT = Path(__file__).resolve().parents[3]
ASSETS = ROOT / "Original Toontown Assets" / "Game Assets"
OUT = Path(__file__).resolve().parents[1] / "assets" / "interiors" / "toon_hall"
MODEL = "phase_4/models/props/tt_a_ara_ttc_sillyMeter_"
CLIPS = {
    "arrow_tube": "arrowFluid",
    "phase_one": "phaseOne",
    "phase_two": "phaseTwo",
    "phase_three": "phaseThree",
    "phase_four": "phaseFour",
    "phase_four_to_five": "phaseFourToFive",
    "phase_five": "phaseFive",
}
PROPS = (
    ("silly_reader", "phase_4/models/props/tt_m_prp_acs_sillyReader.bam"),
    ("clipboard", "phase_4/models/props/tt_m_prp_acs_clipboard.bam"),
)
FPS = 24.0
# Panda stands on Z, Godot on Y.
UPRIGHT = [1, 0, 0, 0, 0, 0, -1, 0, 0, 1, 0, 0, 0, 0, 0, 1]


class Glb:
    def __init__(self) -> None:
        self.blob = bytearray()
        self.data: dict = {
            "asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [], "meshes": [],
            "materials": [], "textures": [], "images": [], "samplers": [{"wrapS": 10497, "wrapT": 10497}],
            "accessors": [], "bufferViews": [], "skins": [], "animations": [],
        }

    def view(self, raw: bytes) -> int:
        while len(self.blob) % 4:
            self.blob.append(0)
        self.data["bufferViews"].append({"buffer": 0, "byteOffset": len(self.blob), "byteLength": len(raw)})
        self.blob += raw
        return len(self.data["bufferViews"]) - 1

    def accessor(self, rows: list, kind: str, code: str = "f") -> int:
        flat = [value for row in rows for value in (row if isinstance(row, (tuple, list)) else (row,))]
        entry = {
            "bufferView": self.view(struct.pack("<%d%s" % (len(flat), code), *flat)),
            "componentType": {"f": 5126, "B": 5121, "I": 5125}[code], "count": len(rows), "type": kind,
        }
        if kind == "VEC3" or (kind == "SCALAR" and code == "f"):
            wide = 3 if kind == "VEC3" else 1
            entry["min"] = [min(flat[i::wide]) for i in range(wide)]
            entry["max"] = [max(flat[i::wide]) for i in range(wide)]
        self.data["accessors"].append(entry)
        return len(self.data["accessors"]) - 1

    def pack(self) -> bytes:
        while len(self.blob) % 4:
            self.blob.append(0)
        self.data["buffers"] = [{"byteLength": len(self.blob)}]
        text = json.dumps(self.data, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        size = 12 + 8 + len(text) + 8 + len(self.blob)
        return (struct.pack("<4sII", b"glTF", 2, size) + struct.pack("<I4s", len(text), b"JSON") + text
                + struct.pack("<I4s", len(self.blob), b"BIN\0") + bytes(self.blob))


def parts(matrix) -> tuple:
    state = TransformState.makeMat(matrix)
    shear = state.getShear()
    if max(abs(shear[0]), abs(shear[1]), abs(shear[2])) > 0.01:
        parts.sheared += 1
    pos, turn, scale = state.getPos(), state.getQuat(), state.getScale()
    return tuple(pos), (turn.getI(), turn.getJ(), turn.getK(), turn.getR()), tuple(scale)


parts.sheared = 0


def paint(glb: Glb, seen: dict, state) -> int:
    texture = state.getAttrib(TextureAttrib.getClassType())
    picture = texture.getTexture() if texture is not None and texture.getNumOnStages() else None
    color = [1.0, 1.0, 1.0, 1.0]
    flat = state.getAttrib(ColorAttrib.getClassType())
    if flat is not None and flat.getColorType() == ColorAttrib.TFlat:
        color = list(flat.getColor())
    scale = state.getAttrib(ColorScaleAttrib.getClassType())
    if scale is not None:
        color = [a * b for a, b in zip(color, scale.getScale())]
    clear = state.getAttrib(TransparencyAttrib.getClassType())
    blend = clear is not None and clear.getMode() != TransparencyAttrib.MNone
    key = (picture.getName() if picture else "", tuple(round(c, 4) for c in color), blend)
    if key in seen:
        return seen[key]
    look: dict = {"baseColorFactor": color, "metallicFactor": 0.0, "roughnessFactor": 1.0}
    if picture is not None:
        images = seen.setdefault("images", {})
        if key[0] not in images:
            path = Path(picture.getFullpath().toOsSpecific())
            glb.data["images"].append({"bufferView": glb.view(path.read_bytes()), "mimeType": "image/png"})
            images[key[0]] = len(images)
            glb.data["textures"].append({"sampler": 0, "source": images[key[0]]})
        look["baseColorTexture"] = {"index": images[key[0]]}
    glb.data["materials"].append({
        "name": "mat_%d" % len(glb.data["materials"]), "alphaMode": "BLEND" if blend else "OPAQUE",
        "pbrMetallicRoughness": look, "extensions": {"KHR_materials_unlit": {}},
    })
    glb.data["extensionsUsed"] = ["KHR_materials_unlit"]
    seen[key] = len(glb.data["materials"]) - 1
    return seen[key]


def pulled_by(transform) -> str:
    # The stand and other parts that never move hang from a plain transform, not a joint.
    if hasattr(transform, "getJoint"):
        return transform.getJoint().getName()
    held = LMatrix4f()
    transform.getMatrix(held)
    pulled_by.still.add((transform.getName(), str(TransformState.makeMat(held))))
    return "still"


pulled_by.still = set()


def read_mesh(glb: Glb, seen: dict, geom_path: NodePath, order: dict, model: NodePath) -> int:
    place = geom_path.getMat(model)
    node = geom_path.node()
    prims = []
    for index in range(node.getNumGeoms()):
        geom = node.getGeom(index).decompose()
        data = geom.getVertexData()
        table = data.getTransformBlendTable()
        point, side, spot = (GeomVertexReader(data, name) for name in ("vertex", "normal", "texcoord"))
        tint = GeomVertexReader(data, "color") if data.hasColumn("color") else None
        blend = GeomVertexReader(data, "transform_blend") if table is not None else None
        points, sides, spots, tints, joints, weights = [], [], [], [], [], []
        while not point.isAtEnd():
            points.append(tuple(place.xformPoint(point.getData3())))
            normal = place.xformVec(side.getData3()) if data.hasColumn("normal") else None
            if normal is not None:
                normal.normalize()
                sides.append(tuple(normal))
            uv = spot.getData2() if data.hasColumn("texcoord") else (0.0, 0.0)
            spots.append((uv[0], 1.0 - uv[1]))
            if tint is not None:
                tints.append(tuple(tint.getData4()))
            pull = []
            if blend is not None:
                mix = table.getBlend(blend.getData1i())
                for slot in range(mix.getNumTransforms()):
                    pull.append((mix.getWeight(slot), order[pulled_by(mix.getTransform(slot))]))
            pull = sorted(pull, reverse=True)[:4] or [(1.0, order["still"])]
            total = sum(weight for weight, _joint in pull) or 1.0
            pull += [(0.0, 0)] * (4 - len(pull))
            joints.append(tuple(joint for _weight, joint in pull))
            weights.append(tuple(weight / total for weight, _joint in pull))
        corners = []
        for piece in range(geom.getNumPrimitives()):
            prim = geom.getPrimitive(piece)
            corners += [prim.getVertex(i) for i in range(prim.getNumVertices())]
        looks = {
            "POSITION": glb.accessor(points, "VEC3"), "TEXCOORD_0": glb.accessor(spots, "VEC2"),
            "JOINTS_0": glb.accessor(joints, "VEC4", "B"), "WEIGHTS_0": glb.accessor(weights, "VEC4"),
        }
        if sides:
            looks["NORMAL"] = glb.accessor(sides, "VEC3")
        state = geom_path.getNetState().compose(node.getGeomState(index))
        flat = state.getAttrib(ColorAttrib.getClassType())
        if tints and (flat is None or flat.getColorType() == ColorAttrib.TVertex):
            looks["COLOR_0"] = glb.accessor(tints, "VEC4")
        prims.append({"attributes": looks, "indices": glb.accessor(corners, "SCALAR", "I"), "material": paint(glb, seen, state)})
    glb.data["meshes"].append({"name": geom_path.getName(), "primitives": prims})
    return len(glb.data["meshes"]) - 1


def write_meter() -> None:
    from direct.actor.Actor import Actor

    base = Filename.fromOsSpecific(str(ASSETS / MODEL)).getFullpath()
    actor = Actor(base + "default.bam", {name: base + clip + ".bam" for name, clip in CLIPS.items()})
    bundle = actor.getPartBundle("modelRoot")
    joints: list = []

    def walk(part, parent: int) -> None:
        for index in range(part.getNumChildren()):
            child = part.getChild(index)
            here = parent
            if child.getType().getName() == "CharacterJoint":
                joints.append((child, parent))
                here = len(joints) - 1
            walk(child, here)

    walk(bundle, -1)
    order = {joint.getName(): index for index, (joint, _parent) in enumerate(joints)}
    order["still"] = len(joints)
    glb = Glb()
    nodes = glb.data["nodes"]
    nodes.append({"name": "silly_meter", "matrix": UPRIGHT, "children": []})
    nets, binds = [], []
    for joint, parent in joints:
        local = joint.getDefaultValue()
        net = local * nets[parent] if parent >= 0 else local
        nets.append(net)
        back = type(net)(net)
        back.invertInPlace()
        binds.append(tuple(back.getCell(r, c) for r in range(4) for c in range(4)))
        pos, turn, scale = parts(local)
        nodes.append({"name": joint.getName(), "translation": pos, "rotation": turn, "scale": scale})
        nodes[parent + 1].setdefault("children", []).append(len(nodes) - 1)
    nodes.append({"name": "still"})
    nodes[0]["children"].append(len(nodes) - 1)
    binds.append((1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1))
    glb.data["skins"].append({"joints": list(range(1, len(joints) + 2)), "inverseBindMatrices": glb.accessor(binds, "MAT4")})
    seen: dict = {}
    model = actor.getGeomNode()
    # The shadow goes last, which keeps the pictures numbered the way Godot saved them.
    for geom_path in sorted(model.findAllMatches("**/+GeomNode"), key=lambda item: (item.getName() == "dropShadow", item.getName())):
        nodes.append({"name": geom_path.getName(), "mesh": read_mesh(glb, seen, geom_path, order, model), "skin": 0})
        nodes[0]["children"].append(len(nodes) - 1)
    for clip in CLIPS:
        count = actor.getNumFrames(clip)
        rows: list = [[] for _joint in joints]
        for frame in range(count):
            actor.pose(clip, frame)
            actor.update(force=True)
            for index, (joint, _parent) in enumerate(joints):
                rows[index].append(parts(joint.getTransform()))
        times = glb.accessor([frame / FPS for frame in range(count)], "SCALAR")
        entry: dict = {"name": clip, "channels": [], "samplers": []}
        for index in range(len(joints)):
            for slot, (path, kind) in enumerate((("translation", "VEC3"), ("rotation", "VEC4"), ("scale", "VEC3"))):
                keys = [row[slot] for row in rows[index]]
                if path == "rotation":
                    for at in range(1, count):
                        if sum(a * b for a, b in zip(keys[at], keys[at - 1])) < 0.0:
                            keys[at] = tuple(-value for value in keys[at])
                entry["samplers"].append({"input": times, "output": glb.accessor(keys, kind), "interpolation": "LINEAR"})
                entry["channels"].append({"sampler": len(entry["samplers"]) - 1, "target": {"node": index + 1, "path": path}})
        glb.data["animations"].append(entry)
        print(clip, count, "frames", flush=True)
    print("held still by", pulled_by.still)
    raw = glb.pack()
    (OUT / "silly_meter.glb").write_bytes(raw)
    print("silly_meter.glb", len(joints), "joints", len(glb.data["meshes"]), "meshes", "sheared keys", parts.sheared, len(raw), "bytes")


def write_props() -> None:
    stub = types.ModuleType("panda3d.toontown")
    stub.DNAStorage = object
    stub.loadDNAFile = lambda *_args, **_kwargs: None
    sys.modules["panda3d.toontown"] = stub
    from export_toontown_central import GltfWriter, Z_UP_TO_Y_UP

    for name, relative in PROPS:
        model = NodePath(Loader.getGlobalPtr().loadSync(Filename.fromOsSpecific(str(ASSETS / relative))))
        for piece in model.findAllMatches("**/*collision*"):
            piece.detachNode()
        root = NodePath(name)
        root.setMat(Z_UP_TO_Y_UP)
        model.reparentTo(root)
        writer = GltfWriter()
        writer.add_node(root, None)
        (OUT / f"{name}.glb").write_bytes(writer.pack(name))
        print("wrote", name)


def main() -> int:
    loadPrcFileData("", "window-type none\naudio-library-name null\nmodel-cache-dir")
    getModelPath().prependDirectory(Filename.fromOsSpecific(str(ASSETS)))
    for folder in sorted(ASSETS.glob("phase_*")):
        getModelPath().appendDirectory(Filename.fromOsSpecific(str(folder)))
    write_meter()
    if "--props" in sys.argv:
        write_props()
    return 0


if __name__ == "__main__":
    sys.exit(main())
