"""Author the landing for a toon that comes down from a running jump and keeps running.

The original game has no such clip. leap_zend is a stride taken on the spot, and
the run loop has no weight in it. This one is built on the original skeleton: the
run loop carries on underneath, the hips drop over the leading foot and come back
up, the feet stay on their own path so the knees do the bending, the back leans
in, and the arms swing out for balance. It leaves exactly on a frame of the run
loop, so the run takes over with nothing to blend.

Run it with Panda3D's own Python. It first rebuilds the original leap_zend clips
in memory and stops if they do not match the files the game already uses.

    C:/Panda3D-1.11.0-x64/python/python.exe tools/export_run_landing.py [out folder]
"""
from __future__ import annotations

import math
import struct
import sys
import types
from pathlib import Path

_toontown = types.ModuleType("panda3d.toontown")
_toontown.DNAStorage = object
_toontown.loadDNAFile = lambda *_args, **_kwargs: None
sys.modules["panda3d.toontown"] = _toontown
sys.path.insert(0, str(Path(__file__).resolve().parent))

from panda3d.core import (
    CharacterJoint,
    Filename,
    LMatrix4f,
    LQuaternionf,
    LVector3f,
    TransformState,
    getModelPath,
    loadPrcFileData,
)

import export_toon_idle as idle
from export_toon_salute import read_clip

ROOT = Path(__file__).resolve().parents[1]
ANIMS = ROOT / "assets" / "toons" / "anims"
idle.ASSETS = Filename.from_os_specific(
    str(ROOT.parents[1] / "Original Toontown Assets" / "Game Assets")
)

SUFFIX = "runland"
# Where in the 16 frame run loop the leading leg matches the running jump, and
# how many frames later the run loop takes over. toon_actor.gd needs both.
FIRST = 6
# 18 steps of 24 a second is as long as the standing landing takes in the game.
LENGTH = 19
RUN_FRAMES = 16
# How far the hips drop, as a share of the leg, and the leans in degrees.
DROP = 0.24
LEAN = 15.0
CHIN_UP = 11.0
ARMS_OUT = 24.0
EARS = 0.6

SIZES = (("s", "dgs"), ("m", "dgm"), ("l", "dgl"))
DOGS = {
    "dls": "tt_a_chr_dgm_shorts_head",
    "dss": "tt_a_chr_dgm_skirt_head",
    "dsl": "tt_a_chr_dgs_shorts_head",
    "dll": "tt_a_chr_dgl_shorts_head",
}


def smooth(t: float) -> float:
    t = max(0.0, min(1.0, t))
    return t * t * (3.0 - 2.0 * t)


def weight(frame: float, peak: float) -> float:
    """Down quickly, up slowly, and gone by the last frame."""
    if frame <= peak:
        return smooth(frame / peak)
    return 1.0 - smooth((frame - peak) / (LENGTH - peak))


class Rig:
    """One original model, its clips, and the joints that can be posed by hand."""

    def __init__(self, model: str, stem: str, phase_run: str = "phase_3") -> None:
        self.root = idle.load_model(model)
        if self.root is None:
            raise RuntimeError("missing " + model)
        self.saved = idle.snapshot(self.root)
        self.bundle = self.root.find("**/+Character").node().getBundle(0)
        base = f"/models/char/{stem}"
        self.controls = {
            "run": idle.bind_anim(self.root, "phase_3" + base + "_run.bam")[0],
            "rjump": idle.bind_anim(self.root, "phase_3.5" + base + "_leap_zhang.bam")[0],
            "rland": idle.bind_anim(self.root, "phase_3.5" + base + "_leap_zend.bam")[0],
            "land": idle.bind_anim(self.root, "phase_3.5" + base + "_jump-zend.bam")[0],
        }
        self.parent: dict[str, str | None] = {}
        self._walk(self.bundle, None)

    def _walk(self, part, parent) -> None:
        for child in part.getChildren():
            name = parent
            if isinstance(child, CharacterJoint):
                name = child.getName()
                self.parent[name] = parent
            self._walk(child, name)

    def pose(self, clip: str, frame: int) -> dict[str, LMatrix4f]:
        for name in self.parent:
            self.bundle.releaseJoint(name)
        for name, control in self.controls.items():
            self.bundle.setControlEffect(control, 1.0 if name == clip else 0.0)
        self.controls[clip].pose(frame)
        self.bundle.forceUpdate()
        return {
            name: LMatrix4f(self.bundle.findChild(name).getTransform()) for name in self.parent
        }

    def globals(self, local: dict[str, LMatrix4f]) -> dict[str, LMatrix4f]:
        found: dict[str, LMatrix4f] = {}
        for name in self.parent:  # parents were listed first
            above = self.parent[name]
            found[name] = local[name] * found[above] if above else LMatrix4f(local[name])
        return found

    def bake(self, local: dict[str, LMatrix4f] | None):
        """Surfaces and exposed joints for the pose, or for the clip as it stands."""
        if local is not None:
            for name, matrix in local.items():
                self.bundle.freezeJoint(name, TransformState.makeMat(matrix))
        idle.restore(self.root, self.saved)
        self.bundle.forceUpdate()
        idle.bake_skinning(self.root)
        return idle.collect_named(self.root)


def turned(matrix: LMatrix4f, turn: LQuaternionf, about: LVector3f) -> LMatrix4f:
    """matrix swung around a point, both in the model's space."""
    spin = LMatrix4f()
    turn.extractToMatrix(spin)
    return matrix * LMatrix4f.translateMat(-about) * spin * LMatrix4f.translateMat(about)


def between(old: LVector3f, new: LVector3f) -> LQuaternionf:
    a, b = LVector3f(old), LVector3f(new)
    a.normalize()
    b.normalize()
    axis = a.cross(b)
    if axis.length() < 1e-6:
        return LQuaternionf.identQuat()
    angle = math.degrees(math.atan2(axis.length(), a.dot(b)))
    axis.normalize()
    turn = LQuaternionf()
    turn.setFromAxisAngle(angle, axis)
    return turn


def spun(degrees: float, axis: LVector3f) -> LQuaternionf:
    turn = LQuaternionf()
    turn.setFromAxisAngle(degrees, axis)
    return turn


def swing(rig: Rig, world: dict[str, LMatrix4f], joint: str, turn: LQuaternionf, about: LVector3f) -> None:
    """Turn a joint and everything hanging from it."""
    below = {joint}
    for name, above in rig.parent.items():
        if above in below:
            below.add(name)
    for name in below:
        world[name] = turned(world[name], turn, about)


def locals_of(rig: Rig, world: dict[str, LMatrix4f]) -> dict[str, LMatrix4f]:
    found = {}
    for name, above in rig.parent.items():
        if above is None:
            found[name] = world[name]
            continue
        inverse = LMatrix4f()
        inverse.invertFrom(world[above])
        found[name] = world[name] * inverse
    return found


def pose_legs(rig: Rig, frame: int):
    """The run, with the hips dropped and each foot left where the run had it."""
    world = rig.globals(rig.pose("run", (FIRST + frame) % RUN_FRAMES))
    amount = weight(frame, 5.5)
    thighs = {}
    for side in ("left", "right"):
        hip, knee, ankle = (f"def_{side}_{part}" for part in ("hip", "knee", "ankle"))
        old_hip = world[hip].getRow3(3)
        old_knee = world[knee].getRow3(3)
        foot = LMatrix4f(world[ankle])
        ball = LMatrix4f(world[f"def_{side}_ball"])
        goal = foot.getRow3(3)
        upper = (old_knee - old_hip).length()
        lower = (goal - old_knee).length()
        new_hip = old_hip - LVector3f(0, 0, DROP * (upper + lower) * amount)
        # Two bones and a target. The knee stays on the side it already bent to.
        reach = goal - new_hip
        length = min(max(reach.length(), abs(upper - lower) + 0.01), (upper + lower) * 0.999)
        reach.normalize()
        ahead = old_knee - (old_hip + goal) * 0.5 + LVector3f(0, 0.35 * upper, 0)
        ahead -= reach * ahead.dot(reach)
        ahead.normalize()
        along = (upper * upper - lower * lower + length * length) / (2.0 * length)
        out = math.sqrt(max(upper * upper - along * along, 0.0))
        bent = new_hip + reach * along + ahead * out
        # Fade the solved leg in, so the first and last frames are the run itself.
        plain = old_knee + (new_hip - old_hip)
        share = smooth(amount * 3.0)
        new_knee = plain + (bent - plain) * share
        thigh = between(old_knee - old_hip, new_knee - new_hip)
        thighs[side] = thigh
        shift = LMatrix4f.translateMat(new_hip - old_hip)
        swing(rig, world, hip, thigh, old_hip)
        below = {hip}
        for name, above in rig.parent.items():
            if above in below:
                below.add(name)
        for name in below:
            world[name] = world[name] * shift
        knee_at = world[knee].getRow3(3)
        swing(rig, world, knee, between(world[ankle].getRow3(3) - knee_at, goal - knee_at), knee_at)
        # The foot keeps the angle the run gave it.
        moved = world[ankle].getRow3(3) - goal
        world[ankle] = foot * LMatrix4f.translateMat(moved)
        world[f"def_{side}_ball"] = ball * LMatrix4f.translateMat(moved)
        if side == "left":
            world["joint_hips"] = world["joint_hips"] * shift
    return locals_of(rig, world), thighs


def pose_torso(rig: Rig, frame: int, thighs, hip_offsets):
    world = rig.globals(rig.pose("run", (FIRST + frame) % RUN_FRAMES))
    side_axis = LVector3f(1, 0, 0)
    # The back follows the hips down, and the arms follow the back.
    lean = weight(frame, 6.0)
    arms = weight(frame, 6.5)
    swing(rig, world, "def_spineB", spun(-LEAN * lean, side_axis), world["def_spineB"].getRow3(3))
    swing(rig, world, "def_neck", spun(CHIN_UP * lean, side_axis), world["def_neck"].getRow3(3))
    for side, sign in (("left", 1.0), ("right", -1.0)):
        joint = f"def_{side}_shoulder"
        swing(rig, world, joint, spun(sign * ARMS_OUT * arms, LVector3f(0, 1, 0)), world[joint].getRow3(3))
        # The shorts and the skirt go with the thigh inside them.
        for part, share in (("top", 0.55), ("bottom", 0.9)):
            name = f"def_{side}_pant_{part}"
            if name not in world:
                continue
            turn = LQuaternionf.identQuat() * (1.0 - share) + thighs[side] * share
            turn.normalize()
            world[name] = turned(world[name], turn, hip_offsets[side])
    return locals_of(rig, world)


def pose_ears(rig: Rig, frame: int):
    """The run's ears, flung up the way the standing landing flings them."""
    run = rig.pose("run", (FIRST + frame) % RUN_FRAMES)
    land = rig.pose("land", min(3 + frame, 21))
    amount = EARS * weight(frame, 6.5)
    mixed = {}
    for name, matrix in run.items():
        a, b = LQuaternionf(), LQuaternionf()
        a.setFromMatrix(matrix.getUpper3())
        b.setFromMatrix(land[name].getUpper3())
        if a.dot(b) < 0.0:
            b = -b
        turn = a * (1.0 - amount) + b * amount
        turn.normalize()
        out = LMatrix4f()
        turn.extractToMatrix(out)
        out.setRow(3, matrix.getRow3(3) * (1.0 - amount) + land[name].getRow3(3) * amount)
        mixed[name] = out
    rig.pose("run", 0)
    return mixed


def flatten(points) -> list[float]:
    return [value for point in points for value in point]


def matching(posed, parts, stem: str):
    """The baked surfaces in the order, and with the parts, of the shipped clip."""
    left = list(posed)
    found = []
    for name, surfaces in parts:
        for index, (other, baked) in enumerate(left):
            if other == name and [len(s[0]) for s in baked] == [s[0] for s in surfaces]:
                found.append(baked)
                left.pop(index)
                break
        else:
            raise RuntimeError(f"{stem} has no {name} like the shipped clip")
    return found


def check(rig: Rig, stem: str, parts, joints) -> float:
    worst = 0.0
    for frame in (0, 8, 16):
        rig.pose("rland", frame)
        baked = matching(rig.bake(None), parts, stem)
        for (_name, surfaces), ours in zip(parts, baked):
            for (count, _has_uv, _uvs, raw), (points, _uv) in zip(surfaces, ours):
                theirs = struct.unpack_from("<%df" % (count * 3), raw, frame * count * 12)
                worst = max(worst, max(abs(a - b) for a, b in zip(theirs, flatten(points))))
        for (name, _bind, raw), (_n, matrix) in zip(joints, idle.joint_matrices(rig.root, tuple(j[0] for j in joints))):
            theirs = struct.unpack_from("<16f", raw, frame * 64)
            worst = max(worst, max(abs(a - b) for a, b in zip(theirs, matrix)))
    return worst


def export(out: Path, stem: str, model: str, clip_stem: str, poser) -> None:
    magic, _frames, parts, joints = read_clip(str(ANIMS / f"{stem}.rland"))
    rig = Rig(model, clip_stem)
    # Every part the shipped clip has, worn shoes included.
    names = {name for name, _surfaces in parts}
    for hidden in ("shoes", "boots_short", "boots_long"):
        found = rig.root.findAllMatches("**/" + hidden)
        for index in range(found.getNumPaths()):
            if hidden in names:
                found.getPath(index).show()
            else:
                found.getPath(index).hide()
    error = check(rig, stem, parts, joints)
    if error > 0.002:
        raise RuntimeError(f"{stem} does not rebuild the original clip, off by {error:.4f}")
    joint_names = tuple(name for name, _bind, _raw in joints)
    frames = []
    joint_frames: dict[str, list[bytes]] = {name: [] for name in joint_names}
    for frame in range(LENGTH):
        frames.append(matching(rig.bake(poser(rig, frame)), parts, stem))
        for name, matrix in idle.joint_matrices(rig.root, joint_names):
            joint_frames[name].append(struct.pack("<16f", *matrix))
    blob = bytearray(magic) + struct.pack("<II", LENGTH, len(parts))
    for part_index, (name, surfaces) in enumerate(parts):
        encoded = name.encode("utf-8")
        blob += struct.pack("<H", len(encoded)) + encoded + struct.pack("<I", len(surfaces))
        for surface_index, (count, has_uv, uvs, _raw) in enumerate(surfaces):
            blob += struct.pack("<IB", count, has_uv) + uvs
            for baked in frames:
                blob += struct.pack("<%df" % (count * 3), *flatten(baked[part_index][surface_index][0]))
    blob += struct.pack("<I", len(joints))
    for name, bind, _raw in joints:
        encoded = name.encode("utf-8")
        blob += struct.pack("<H", len(encoded)) + encoded + bind + b"".join(joint_frames[name])
    (out / f"{stem}.{SUFFIX}").write_bytes(blob)
    print(f"wrote {stem}.{SUFFIX} original rebuilt within {error:.5f}", flush=True)


def best_first(rig: Rig) -> int:
    """The run frame whose legs are nearest the end of the running jump."""
    jump = rig.globals(rig.pose("rjump", 8))
    names = [n for n in rig.parent if n.endswith(("knee", "ankle"))]
    gaps = []
    for frame in range(RUN_FRAMES):
        run = rig.globals(rig.pose("run", frame))
        gaps.append(sum((run[n].getRow3(3) - jump[n].getRow3(3)).lengthSquared() for n in names))
    return gaps.index(min(gaps))


def main() -> int:
    loadPrcFileData("", "window-type none")
    loadPrcFileData("", "audio-library-name null")
    getModelPath().prependDirectory(idle.ASSETS)
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else ANIMS
    char = "phase_3/models/char/"
    for size, code in SIZES:
        legs = Rig(f"{char}tt_a_chr_{code}_shorts_legs_1000.bam", f"tt_a_chr_{code}_shorts_legs")
        print(size, "running jump is nearest run frame", best_first(legs), flush=True)
        bends = []
        offsets = []
        for frame in range(LENGTH):
            _local, thighs = pose_legs(legs, frame)
            world = legs.globals(legs.pose("run", (FIRST + frame) % RUN_FRAMES))
            hips = world["joint_hips"].getRow3(3)
            bends.append(thighs)
            offsets.append({
                side: world[f"def_{side}_hip"].getRow3(3) - hips for side in ("left", "right")
            })
        for lod in ("1000", "500", "250"):
            tail = "" if lod == "1000" else f"_{lod}"
            export(out, f"legs_{size}{tail}", f"{char}tt_a_chr_{code}_shorts_legs_{lod}.bam",
                   f"tt_a_chr_{code}_shorts_legs", lambda rig, frame: pose_legs(rig, frame)[0])
            for letter, clothes in (("s", "shorts"), ("d", "skirt")):
                export(out, f"torso_{size}{letter}{tail}", f"{char}tt_a_chr_{code}_{clothes}_torso_{lod}.bam",
                       f"tt_a_chr_{code}_{clothes}_torso",
                       lambda rig, frame: pose_torso(rig, frame, bends[frame], offsets[frame]))
    for code, stem in DOGS.items():
        for lod in ("1000", "500", "250"):
            tail = "" if lod == "1000" else f"_{lod}"
            export(out, f"{code}{tail}", f"{char}{stem}_{lod}.bam", stem, pose_ears)
    return 0


if __name__ == "__main__":
    sys.exit(main())
