"""Bring over what a round of golf needs besides the holes.

The camera flight over each hole, the putting animations with both hands, the
crowd and barrier sounds, and the course music. Run from anywhere:

    python.exe tools/export_golf_course.py [flights|sounds|windmill|anims [clip]]
"""
from __future__ import annotations

import json
import shutil
import sys
import types
from pathlib import Path

_toontown = types.ModuleType("panda3d.toontown")
_toontown.DNAStorage = object
_toontown.loadDNAFile = lambda *_args, **_kwargs: None
sys.modules["panda3d.toontown"] = _toontown

from panda3d.core import Filename, Vec3, getModelPath, loadPrcFileData

GAME = Path(__file__).resolve().parents[1]
ASSETS = GAME.parents[1] / "Original Toontown Assets" / "Game Assets"
GOLF = GAME / "assets" / "minigolf"

SOUNDS = [
    ("phase_6/audio/sfx/Golf_Crowd_Applause.ogg", "audio"),
    ("phase_6/audio/sfx/Golf_Crowd_Buildup.ogg", "audio"),
    ("phase_6/audio/sfx/Golf_Crowd_Miss.ogg", "audio"),
    ("phase_6/audio/sfx/Golf_Hit_Barrier_3.ogg", "audio"),
    ("phase_4/audio/sfx/Golf_Hit_Barrier_2.ogg", "audio"),
    ("phase_4/audio/sfx/Golf_Hit_Barrier_1.ogg", "audio"),
    ("phase_6/audio/sfx/Golf_Ball_Goes_In_Loop.ogg", "audio"),
    ("phase_6/audio/sfx/Golf_Sad_Noise_Kicked_Off_Hole.ogg", "audio"),
    ("phase_6/audio/bgm/GZ_PlayGolf.ogg", "audio"),
    ("phase_6/audio/sfx/Golf_Windmill_Loop.ogg", "audio"),
]
CLIPS = ["look-putt", "lookloop-putt", "good-putt", "rotateL-putt", "rotateR-putt"]
HANDS = ("def_head", "def_joint_right_hold", "def_joint_left_hold")


def flights() -> None:
    """One key every eighth of a second: where the camera is, and how it is turned."""
    from direct.actor.Actor import Actor
    from panda3d.core import NodePath

    out = {}
    world = NodePath("world")
    for hole in range(1, 19):
        base = "phase_6/models/golf/hole%d" % hole
        actor = Actor(base + "_cammodel.bam", {"camera": base + "_camera.bam"})
        actor.reparentTo(world)
        joint = actor.find("**/camera1")
        keys = []
        count = actor.getNumFrames("camera")
        for frame in list(range(0, count - 1, 3)) + [count - 1]:
            actor.pose("camera", frame)
            actor.update(force=True) if hasattr(actor, "update") else None
            spot = joint.getPos(world)
            ahead = world.getRelativeVector(joint, Vec3(0, 1, 0))
            above = world.getRelativeVector(joint, Vec3(0, 0, 1))
            ahead.normalize()
            above.normalize()
            keys.append([round(v, 3) for v in (
                frame / 24.0,
                spot.x, spot.z, -spot.y,
                ahead.x, ahead.z, -ahead.y,
                above.x, above.z, -above.y,
            )])
        out["hole%d" % hole] = keys
        actor.cleanup()
    (GOLF / "flights.json").write_text(json.dumps(out, separators=(",", ":")), encoding="utf-8", newline="\n")
    print("flights", len(out), out["hole1"][0], out["hole1"][-1])


def sounds() -> None:
    for source, folder in SOUNDS:
        found = ASSETS / source
        if not found.exists():
            print("missing", source)
            continue
        shutil.copyfile(found, GOLF / folder / found.name)
        print("copied", found.name)


def windmill() -> None:
    """The gloved hand with the wheel of five clubs, as PhysicsWorldBase loads it."""
    import export_minigolf as golf

    golf.SOURCE = ASSETS
    golf.OUT = GOLF
    golf.export_one("phase_6/models/golf/golf_windmill_b.bam", "golf_windmill_b.glb", "golf_windmill_b")


def anims() -> None:
    import export_dog_ears as ears
    import export_toon_idle as idle

    # The older tools point at the drive they were first written on.
    idle.ASSETS = Filename.fromOsSpecific(str(ASSETS))
    which = sys.argv[2:] or CLIPS
    idle.joint_names = lambda part: ("joint_hips",) if part.startswith("legs_") else HANDS
    for clip in which:
        for name, model, _neutral in idle.PARTS:
            try:
                idle.export_part(name, model, idle.anim_path(model, "phase_6", "_%s.bam" % clip), clip)
            except RuntimeError as error:
                print("skip", name, clip, error, flush=True)
        for code, prefix in ears.HEADS.items():
            try:
                ears.export_ears(code, prefix, clip, "phase_6", "_%s.bam" % clip)
            except RuntimeError as error:
                print("skip", code, clip, error, flush=True)


if __name__ == "__main__":
    loadPrcFileData("", "window-type none")
    loadPrcFileData("", "audio-library-name null")
    getModelPath().prependDirectory(Filename.fromOsSpecific(str(ASSETS)))
    what = sys.argv[1] if len(sys.argv) > 1 else ""
    if what in ("", "flights"):
        flights()
    if what in ("", "sounds"):
        sounds()
    if what in ("", "windmill"):
        windmill()
    if what in ("", "anims"):
        anims()
