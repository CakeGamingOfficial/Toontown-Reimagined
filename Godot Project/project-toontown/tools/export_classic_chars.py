"""Bake the playground Disney characters the same way as Mickey.

Each character gets a Y-up glb in the wait pose and TWALK3 banks for
wait and walk. Joints such as ears and pupils are recorded so they
follow the baked body.
"""
from __future__ import annotations

import os
import sys
import types
from pathlib import Path

os.add_dll_directory = lambda _path: None
stub = types.ModuleType("panda3d.toontown")
stub.DNAStorage = object
stub.loadDNAFile = lambda *_args, **_kwargs: None
sys.modules["panda3d.toontown"] = stub
sys.path.insert(0, str(Path(__file__).resolve().parent))

from panda3d.core import GeomNode, NodePath, getModelPath, loadPrcFileData

import export_make_a_toon as toon_export
import export_toon_walk as walk_export
import export_toontown_central as exporter

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "chars"

CHARS = (
    ("minnie", "phase_3/models/char/minnie-1200.bam", (
        ("wait", "phase_3/models/char/minnie-wait.bam"),
        ("walk", "phase_3/models/char/minnie-walk.bam"),
    )),
    ("daisy", "phase_4/models/char/daisyduck_1600.bam", (
        ("wait", "phase_4/models/char/daisyduck_idle.bam"),
        ("walk", "phase_4/models/char/daisyduck_walk.bam"),
    )),
    ("donald", "phase_6/models/char/DL_donald-1000.bam", (
        ("wait", "phase_6/models/char/DL_donald-neutral.bam"),
        ("walk", "phase_6/models/char/DL_donald-walk.bam"),
    )),
    ("pluto", "phase_6/models/char/pluto-1000.bam", (
        ("wait", "phase_6/models/char/pluto-neutral.bam"),
        ("walk", "phase_6/models/char/pluto-walk.bam"),
    )),
    ("goofy", "phase_6/models/char/TT_G-1500.bam", (
        ("wait", "phase_6/models/char/TT_GWait.bam"),
        ("walk", "phase_6/models/char/TT_GWalk.bam"),
    )),
    ("chip", "phase_6/models/char/chip_1000.bam", (
        ("wait", "phase_6/models/char/chip_idle.bam"),
        ("walk", "phase_6/models/char/chip_walk.bam"),
    )),
    ("dale", "phase_6/models/char/dale_1000.bam", (
        ("wait", "phase_6/models/char/dale_idle.bam"),
        ("walk", "phase_6/models/char/dale_walk.bam"),
    )),
)


def name_parts(model: NodePath) -> None:
    seen: dict[str, int] = {}
    for path in model.findAllMatches("**/+GeomNode"):
        parent = path.getParent().getName()
        name = path.getName()
        if not name:
            name = parent or "mesh"
        if "pupil" in parent.lower():
            name = parent.replace("joint_", "")
        elif "sphere" in parent.lower():
            name = "ears"
        name = exporter.sanitize(name)
        count = seen.get(name, 0)
        seen[name] = count + 1
        if count:
            name = f"{name}_{count}"
        path.setName(name)


def joint_list(model: NodePath) -> tuple[str, ...]:
    names: list[str] = []
    for path in model.findAllMatches("**"):
        if path.node().isOfType(GeomNode.getClassType()):
            continue
        name = path.getName()
        low = name.lower()
        if "joint" in low or "pupil" in low or "sphere" in low or low.startswith("def_"):
            names.append(name)
    unique: list[str] = []
    for name in names:
        if name not in unique and not model.find("**/" + name).isEmpty():
            unique.append(name)
    return tuple(unique)


def bake_clip(model, saved, relative: str, controls: list, joints: tuple[str, ...]):
    control = walk_export.bind_anim(model, relative)
    controls.append(control)
    frame_count = control.getNumFrames()
    character = model.find("**/+Character")
    bundle = character.node().getBundle(0)
    for other in controls:
        bundle.setControlEffect(other, 1.0 if other == control else 0.0)
    posed = []
    joint_frames = {name: [] for name in joints}
    present = [name for name in joints if not model.find("**/" + name).isEmpty()]
    for frame in range(frame_count):
        if frame % 10 == 0:
            print(f"  frame {frame}/{frame_count}", flush=True)
        walk_export.restore(model, saved)
        bundle.setControlEffect(control, 1.0)
        control.pose(frame)
        bundle.forceUpdate()
        toon_export.bake_skinning(model)
        posed.append(walk_export.collect_named(model))
        for joint_name, matrix in walk_export.joint_matrices(model, tuple(present)):
            joint_frames[joint_name].append(matrix)
    walk_export.restore(model, saved)
    bundle = model.find("**/+Character").node().getBundle(0)
    bundle.setControlEffect(control, 1.0)
    control.pose(0)
    bundle.forceUpdate()
    bind = {}
    for joint_name, matrix in walk_export.joint_matrices(model, tuple(present)):
        bind[joint_name] = matrix
    if not posed or not posed[0]:
        raise RuntimeError(relative + " produced no surfaces")
    nodes = []
    for node_index, (node_name, surfaces) in enumerate(posed[0]):
        packed = []
        for surface_index, (_base, uvs) in enumerate(surfaces):
            frames = []
            for frame in posed:
                _name, frame_surfaces = frame[node_index]
                posed_points, _uv = frame_surfaces[surface_index]
                frames.append(posed_points)
            packed.append((uvs, frames))
        nodes.append((node_name, packed))
    joint_rows = [(name, bind[name], joint_frames[name]) for name in present]
    return frame_count, nodes, joint_rows


def export_one(slug: str, model_path: str, clips: tuple) -> None:
    print("loading", slug, model_path, flush=True)
    model = toon_export.load_model(model_path)
    if model is None:
        raise RuntimeError("missing " + model_path)
    name_parts(model)
    joints = joint_list(model)
    print(" joints", joints, flush=True)
    saved = walk_export.snapshot(model)
    wait = walk_export.bind_anim(model, clips[0][1])
    character = model.find("**/+Character")
    bundle = character.node().getBundle(0)
    bundle.setControlEffect(wait, 1.0)
    wait.pose(0)
    bundle.forceUpdate()
    toon_export.bake_skinning(model)
    holder = NodePath(slug)
    holder.setMat(exporter.Z_UP_TO_Y_UP)
    model.reparentTo(holder)
    writer = exporter.GltfWriter()
    writer.add_node(holder, None)
    glb = OUT / f"{slug}.glb"
    glb.write_bytes(writer.pack(slug))
    print(f"wrote {glb.name} meshes={writer.mesh_count}", flush=True)
    model.detachNode()
    walk_export.restore(model, saved)
    controls = [wait]
    for clip_name, relative in clips:
        print(" baking", slug, clip_name, flush=True)
        frame_count, nodes, joint_rows = bake_clip(model, saved, relative, controls, joints)
        path = OUT / f"{slug}.{clip_name}"
        walk_export.write_walk(path, frame_count, nodes, joint_rows)
        print(
            f"wrote {path.name} frames={frame_count} nodes={len(nodes)} joints={len(joint_rows)} bytes={path.stat().st_size}",
            flush=True,
        )


def main() -> int:
    loadPrcFileData("", "window-type none")
    loadPrcFileData("", "audio-library-name null")
    getModelPath().prependDirectory(toon_export.ASSETS)
    OUT.mkdir(parents=True, exist_ok=True)
    wanted = set(sys.argv[1:])
    for slug, model_path, clips in CHARS:
        if wanted and slug not in wanted:
            continue
        export_one(slug, model_path, clips)
    return 0


if __name__ == "__main__":
    sys.exit(main())
