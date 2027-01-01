"""Makes the Flunky's "push_walk" for the Bossbot Field Office mail carts.

It is the original suit C walk with both hands held on the cart's handle. The
legs, body and head are untouched. Run it from the game folder with Panda3D's Python:
    C:/Panda3D-1.11.0-x64/python/python.exe tools/export_cart_push.py
Then squeeze it with "tools/squeeze_anims.gd", like every other clip.
"""
from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))

import export_street_cogs as street
import export_make_a_toon as toon_export
import export_toon_walk as walk_export
from panda3d.core import Filename, Loader, Mat4, NodePath, Point3, Quat, TransformState, Vec3, getModelPath

GAME = ROOT.parents[1] / "Original Toontown Assets" / "Game Assets"
# Where a wrist goes, in the suit's own units: out to the side, in front of the
# feet, and up. The cart's handle posts are there when it is 4.3 in front of him.
HOLD = (1.42, 1.22, 3.92)
SIDES = {
    "L": {"sign": -1.0, "shoulder": "Lshoulder_arm", "upper": "Luparm", "elbow": "jnt26_2", "wrist": "Lh_wrist", "sleeve": "Lsleeve_trans"},
    "R": {"sign": 1.0, "shoulder": "Rshoulder_arm", "upper": "Ruparm", "elbow": "jnt27_2", "wrist": "Rh_wrist", "sleeve": "cons_Rwrist"},
}


def load_game(relative: str) -> NodePath:
    return NodePath(Loader.getGlobalPtr().loadSync(Filename.from_os_specific(str(GAME / relative))))


def net(bundle, name: str) -> Mat4:
    out = Mat4()
    bundle.findChild(name).getNetTransform(out)
    return out


def turn(start: Vec3, end: Vec3) -> Mat4:
    """The shortest turn from one direction to another."""
    a, b = Vec3(start), Vec3(end)
    a.normalize()
    b.normalize()
    axis = a.cross(b)
    spin = Quat(1.0 + a.dot(b), axis.x, axis.y, axis.z)
    spin.normalize()
    out = Mat4()
    spin.extractToMatrix(out)
    return out


def moved(was: Mat4, about: Point3, spin: Mat4, to: Point3) -> Mat4:
    return was * Mat4.translateMat(-Vec3(about)) * spin * Mat4.translateMat(Vec3(to))


def put(bundle, name: str, parent: Mat4, wanted: Mat4) -> None:
    back = Mat4()
    back.invertFrom(parent)
    bundle.freezeJoint(name, TransformState.makeMat(wanted * back))


def let_go(bundle) -> None:
    for side in SIDES.values():
        for key in ("shoulder", "upper", "elbow", "wrist", "sleeve"):
            bundle.releaseJoint(side[key])


def hold_handle(bundle) -> None:
    let_go(bundle)
    bundle.forceUpdate()
    root = net(bundle, "suitC")
    for side in SIDES.values():
        was = {key: net(bundle, side[key]) for key in ("shoulder", "upper", "elbow", "wrist", "sleeve")}
        at = {key: Point3(was[key].getRow3(3)) for key in was}
        shoulder, hand = at["shoulder"], Point3(side["sign"] * HOLD[0], HOLD[1], HOLD[2])
        long_a, long_b = (at["elbow"] - shoulder).length(), (at["wrist"] - at["elbow"]).length()
        reach = hand - shoulder
        far = min(reach.length(), (long_a + long_b) * 0.995)
        reach.normalize()
        hand = shoulder + reach * far
        # The elbow bends down and a little outward.
        along = (long_a ** 2 - long_b ** 2 + far ** 2) / (2.0 * far)
        down = Vec3(side["sign"] * 0.45, 0.0, -1.0)
        down -= reach * down.dot(reach)
        down.normalize()
        elbow = shoulder + reach * along + down * max(long_a ** 2 - along ** 2, 0.0) ** 0.5
        upper = turn(at["elbow"] - shoulder, elbow - shoulder)
        fore = turn(at["wrist"] - at["elbow"], hand - elbow)
        new = {
            "shoulder": moved(was["shoulder"], shoulder, upper, shoulder),
            "upper": moved(was["upper"], shoulder, upper, shoulder),
            "elbow": moved(was["elbow"], at["elbow"], fore, elbow),
            "wrist": moved(was["wrist"], at["wrist"], fore, hand),
            "sleeve": moved(was["sleeve"], at["wrist"], fore, hand),
        }
        for key in ("shoulder", "upper", "elbow", "wrist"):
            put(bundle, side[key], root, new[key])
        put(bundle, side["sleeve"], new["shoulder"], new["sleeve"])
    bundle.forceUpdate()


def main() -> int:
    getModelPath().prependDirectory(Filename.from_os_specific(str(GAME)))
    street.ASSETS = GAME
    street.load_model = toon_export.load_model = load_game
    mod, _heads, neutral, _phase = street.BODIES["c"]
    model = load_game(mod)
    saved, control = street.pose_neutral(model, neutral)
    street.BODIES_NEUTRAL["c"] = control
    model.setTag("suit_body", "c")
    bundle = model.find("**/+Character").node().getBundle(0)
    bake = toon_export.bake_skinning

    def held(root: NodePath) -> None:
        hold_handle(bundle)
        bake(root)

    toon_export.bake_skinning = held
    dest = street.ANIMS / "c" / "push_walk.walk"
    print(dest, street.bake_clip(model, saved, street.anim_path("c", "walk", 0), dest))
    return 0


if __name__ == "__main__":
    sys.exit(main())
