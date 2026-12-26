"""Export the Lawbot Chief Justice from the shared boss body and his own head and torso."""
from __future__ import annotations

import os
import sys
import types
from pathlib import Path

PANDA = Path(r"C:\Panda3D-1.10.16-x64")
os.environ["PATH"] = str(PANDA / "bin") + os.pathsep + os.environ.get("PATH", "")
if not hasattr(os, "add_dll_directory"):
    os.add_dll_directory = lambda _path: None

sys.path.insert(0, str(Path(__file__).resolve().parent))

_toontown = types.ModuleType("panda3d.toontown")
_toontown.DNAStorage = object
_toontown.loadDNAFile = lambda *_args, **_kwargs: None
sys.modules["panda3d.toontown"] = _toontown

from panda3d.core import Filename, Loader, NodePath, getModelPath, loadPrcFileData

import export_make_a_toon as toon_export
import export_sellbot_vp as vp
import export_toontown_central as exporter

RESOURCES = Path(r"C:\Users\fukuy\Downloads\resources-master\TTO Resource files")
GAME = Path(r"G:\Toontown-Reimagined\Original Toontown Assets\Game Assets")
OUT = Path(__file__).resolve().parents[1] / "assets" / "cogs" / "bosses" / "lawbot_cj.glb"

loadPrcFileData("", "model-cache-dir")
for root in (RESOURCES, GAME):
    if root.exists():
        getModelPath().prependDirectory(Filename.from_os_specific(str(root)))


def load(relative: str) -> NodePath:
    for root in (RESOURCES, GAME):
        path = root / relative
        if not path.exists():
            continue
        node = Loader.getGlobalPtr().loadSync(Filename.from_os_specific(str(path)))
        if node is not None:
            return NodePath(node)
    raise RuntimeError("missing " + relative)


def try_pose(model: NodePath, relative: str) -> None:
    try:
        vp.pose(model, relative)
    except Exception as exc:
        print("pose skipped", relative, exc)


# The shared anims/*.walk files were baked from the Sellbot VP. Playing them on
# the Chief Justice swaps in that mesh. These two are baked from his own body.
# Ff_neutral is the raised idle. Fb_jump is the contempt stomp.
CJ_CLIPS = (
    ("Ff_neutral", "Cj_Ff_neutral"),
    ("Ff_speech", "Cj_Ff_speech"),
    ("Ff_lookRt", "Cj_Ff_lookRt"),
    ("Fb_jump", "Cj_Fb_jump"),
)


def _assemble() -> tuple:
    # Same build as the standing glb, before the skin is baked.
    legs = load("phase_9/models/char/bossCog-legs-zero.bam")
    torso = load("phase_11/models/char/lawbotBoss-torso-zero.bam")
    head = load("phase_11/models/char/lawbotBoss-head-zero.bam")
    treads = load("phase_9/models/char/bossCog-treads.bam")
    pelvis = legs.find("**/joint_pelvis")
    neck = torso.find("**/joint34")
    axle = legs.find("**/joint_axle")
    if pelvis.isEmpty() or neck.isEmpty() or axle.isEmpty():
        raise RuntimeError("missing pelvis, joint34, or axle")
    torso.reparentTo(pelvis)
    head.reparentTo(neck)
    treads.reparentTo(axle)
    legs.setH(180)
    vp._hinge(legs, "joint_doorFront", "DoorFront", (0, 0, -80))
    vp._hinge(legs, "joint_doorRear", "DoorRear", (0, 0, 80))
    root = NodePath("LawbotCJ")
    legs.reparentTo(root)
    return root, legs, torso, head


def export_clips() -> None:
    import json

    from export_toon_walk import collect_named, restore, snapshot, write_walk

    root, legs, torso, head = _assemble()
    saved = snapshot(root)
    parts = (("legs", legs), ("torso", torso), ("head", head))
    # The glb rest pose is Ff_neutral, so rigid pieces move relative to that.
    neutral_controls = []
    neutral_bundles = []
    for part_name, part in parts:
        control, bundle = vp._bind_part(part, part_name, "Ff_neutral")
        neutral_controls.append(control)
        neutral_bundles.append(bundle)
    vp._pose_controls(neutral_controls, neutral_bundles, 0)
    found = root.findAllMatches("**/+GeomNode")
    paths = [found.getPath(index) for index in range(found.getNumPaths())]
    binds = [path.getTransform(root).getMat() for path in paths]
    for control, bundle in zip(neutral_controls, neutral_bundles):
        bundle.setControlEffect(control, 0.0)
    dest_dir = OUT.parent / "anims"
    dest_dir.mkdir(parents=True, exist_ok=True)
    timing = {}
    sidecar = dest_dir / "clips.json"
    if sidecar.exists():
        timing = json.loads(sidecar.read_text(encoding="utf-8"))
    for clip, out_name in CJ_CLIPS:
        path = dest_dir / f"{out_name}.walk"
        controls = []
        bundles = []
        for part_name, part in parts:
            control, bundle = vp._bind_part(part, part_name, clip)
            controls.append(control)
            bundles.append(bundle)
        frame_count = max(control.getNumFrames() for control in controls)
        rate = float(controls[0].getFrameRate() or 24.0)
        stride = 1
        if frame_count > 72:
            stride = max(1, (frame_count + 71) // 72)
        frames = list(range(0, frame_count, stride))
        if frames[-1] != frame_count - 1:
            frames.append(frame_count - 1)
        print(f"bake {out_name} source={frame_count} kept={len(frames)} rate={rate}", flush=True)
        walked = []
        for index, frame in enumerate(frames):
            if index % 12 == 0:
                print(f"  {out_name} {index}/{len(frames)}", flush=True)
            restore(root, saved)
            vp._pose_controls(controls, bundles, frame)
            toon_export.bake_skinning(root)
            vp._apply_motion(paths, binds, root)
            walked.append(collect_named(root))
        nodes = []
        for node_index, (node_name, surfaces) in enumerate(walked[0]):
            packed = []
            for surface_index, (_base, uvs) in enumerate(surfaces):
                samples = []
                for frame in walked:
                    _name, frame_surfaces = frame[node_index]
                    posed, _uv = frame_surfaces[surface_index]
                    samples.append(posed)
                packed.append((uvs, samples))
            nodes.append((node_name, packed))
        write_walk(path, len(frames), nodes, [])
        span = max(frame_count - 1, 1) / rate
        played = max(len(frames) - 1, 1) / span
        timing[out_name] = {"frames": len(frames), "fps": round(played, 3)}
        print(f"wrote {out_name} frames={len(frames)} fps={timing[out_name]['fps']} bytes={path.stat().st_size}", flush=True)
        for control, bundle in zip(controls, bundles):
            bundle.setControlEffect(control, 0.0)
    sidecar.write_text(json.dumps(timing), encoding="utf-8")
    print("wrote", sidecar, flush=True)


def main() -> None:
    legs = load("phase_9/models/char/bossCog-legs-zero.bam")
    torso = load("phase_11/models/char/lawbotBoss-torso-zero.bam")
    head = load("phase_11/models/char/lawbotBoss-head-zero.bam")
    treads = load("phase_9/models/char/bossCog-treads.bam")
    try_pose(legs, "phase_9/models/char/bossCog-legs-Ff_neutral.bam")
    try_pose(torso, "phase_9/models/char/bossCog-torso-Ff_neutral.bam")
    try_pose(head, "phase_9/models/char/bossCog-head-Ff_neutral.bam")
    pelvis = legs.find("**/joint_pelvis")
    neck = torso.find("**/joint34")
    axle = legs.find("**/joint_axle")
    if pelvis.isEmpty() or neck.isEmpty() or axle.isEmpty():
        raise RuntimeError("missing pelvis, joint34, or axle")
    torso.reparentTo(pelvis)
    head.reparentTo(neck)
    treads.reparentTo(axle)
    legs.setH(180)
    vp._hinge(legs, "joint_doorFront", "DoorFront", (0, 0, -80))
    vp._hinge(legs, "joint_doorRear", "DoorRear", (0, 0, 80))
    toon_export.bake_skinning(legs)
    root = NodePath("LawbotCJ")
    legs.reparentTo(root)
    writer = exporter.GltfWriter()
    writer.add_node(root, None)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(writer.pack("LawbotCJ"))
    print("wrote", OUT, "meshes", writer.mesh_count, "bytes", OUT.stat().st_size)


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "clips":
        export_clips()
    else:
        main()
