"""The doodle's shape and every clip, from the original TT_pets model.

Each part keeps its points once and a list of triangles, with soft normals, so the
game moves far fewer points than it used to and the doodle looks round. The body,
feet, ears and noses also get one extra level of smoothing. The head, neck and
tail joints go in too, so hats, collars and bows can ride on them.

Run it with Panda's Python from the project folder:
  python tools/doodles/export_doodle_clips.py
Then squeeze the file:  godot --headless --path . -s tools/squeeze_anims.gd
"""
import array
import json
import sys
from pathlib import Path

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
import export_doodle as old  # noqa: E402  Opens Panda, and knows where each clip is.

from direct.actor.Actor import Actor  # noqa: E402
from direct.showbase.ShowBase import ShowBase  # noqa: E402
from panda3d.core import GeomNode, GeomVertexReader, LVecBase3f, Mat4, Point3, TextureAttrib, TexMatrixAttrib, Vec3  # noqa: E402

OUT = TOOLS.parent / "assets" / "pets"
CLIPS = dict(old.ANIM)
CLIPS.update({
    "petIn": "phase_5.5/models/char/TT_pets-petin.bam",
    "petLoop": "phase_5.5/models/char/TT_pets-petloop.bam",
    "petOut": "phase_5.5/models/char/TT_pets-petend.bam",
    "swim": "phase_5.5/models/char/TT_pets-swim.bam",
    "laugh": "phase_5.5/models/char/TT_pets-laugh.bam",
})
STRIDE = dict(old.STRIDE)
STRIDE.update({"petIn": 2, "petLoop": 2, "petOut": 1, "swim": 2, "laugh": 2, "playDead": 3})
# The eyes are pictures laid over each other. They are bent to sit just in front of the
# round head, this far out, or the head would show through them.
EYES = {"eyeWhites": 0.010, "rightPupil": 0.016, "leftPupil": 0.016, "rightHighlight": 0.021, "leftHighlight": 0.021, "rightBrow": 0.021, "leftBrow": 0.021}
# Feathers, horns and bushy tails have sharp ends, so more points would not show.
PLAIN = {"feathers", "birdTail", "catTail", "horns", "antennae", "extra"}
JOINTS = {"head": "joint_neck", "neck": "joint_Backspine2", "tail": "joint_Tailspine1", "mouth": "joint_tongueBase"}


def rows_of(node):
    """Every point of one part, with what moves it, and the triangles."""
    points, uvs, moves, faces = [], [], [], []
    for index in range(node.getNumGeoms()):
        geom = node.getGeom(index)
        data = geom.getVertexData()
        table = data.getTransformBlendTable()
        start = len(points)
        place = GeomVertexReader(data, "vertex")
        paint = GeomVertexReader(data, "texcoord") if data.hasColumn("texcoord") else None
        blend = GeomVertexReader(data, "transform_blend") if table and data.hasColumn("transform_blend") else None
        turn = None
        state = node.getGeomState(index)
        pictures = state.getAttrib(TextureAttrib.getClassSlot())
        if pictures and pictures.getNumOnStages():
            stage = pictures.getOnStage(0)
            moved = state.getAttrib(TexMatrixAttrib.getClassSlot())
            if moved and moved.hasStage(stage):
                turn = moved.getTransform(stage).getMat()
        for _row in range(data.getNumRows()):
            points.append(Point3(*place.getData3f()))
            u, v = tuple(paint.getData2f()) if paint else (0.0, 0.0)
            if turn:
                spun = turn.xform(Vec3(u, v, 1))
                u, v = spun.x, spun.y
            uvs.append((u, 1.0 - v))
            moves.append((table, blend.getData1i()) if blend else None)
        picks = old.exporter.triangle_indices(geom)
        faces.extend(tuple(start + picks[at + step] for step in range(3)) for at in range(0, len(picks), 3))
    used = sorted({row for face in faces for row in face})
    slot = {row: at for at, row in enumerate(used)}
    return [points[r] for r in used], [uvs[r] for r in used], [moves[r] for r in used], [tuple(slot[r] for r in f) for f in faces]


def pose_rows(points, moves):
    found, mats = [], {}
    for point, move in zip(points, moves):
        if move is None:
            posed = point
        else:
            table, pick = move
            key = (id(table), pick)
            if key not in mats:
                mixed = []
                mix = table.getBlend(pick)
                for slot in range(mix.getNumTransforms()):
                    mat = Mat4()
                    mix.getTransform(slot).getMatrix(mat)
                    mixed.append((mat, mix.getWeight(slot)))
                mats[key] = mixed
            posed = Point3(0, 0, 0)
            for mat, weight in mats[key]:
                posed += mat.xformPoint(point) * weight
        found.append((posed.x, posed.z, -posed.y))
    return found


def cross(a, b, c):
    ux, uy, uz = b[0] - a[0], b[1] - a[1], b[2] - a[2]
    vx, vy, vz = c[0] - a[0], c[1] - a[1], c[2] - a[2]
    return uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx


def unit(v):
    size = (v[0] * v[0] + v[1] * v[1] + v[2] * v[2]) ** 0.5
    return (v[0] / size, v[1] / size, v[2] / size) if size > 1e-9 else (0.0, 1.0, 0.0)


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def neighbors(rest, faces):
    """The triangles that round each point's normal. Two sides of a thin ear stay apart."""
    spots = {}
    for at, p in enumerate(rest):
        spots.setdefault((round(p[0], 3), round(p[1], 3), round(p[2], 3)), []).append(at)
    of = [[] for _ in rest]
    for index, face in enumerate(faces):
        for at in face:
            of[at].append(index)
    flat = [unit(cross(*(rest[i] for i in face))) for face in faces]
    own = [unit(tuple(sum(flat[f][axis] for f in group) for axis in range(3))) for group in of]
    found = [None] * len(rest)
    for group in spots.values():
        shared = sorted({f for at in group for f in of[at]})
        for at in group:
            found[at] = [f for f in shared if dot(flat[f], own[at]) > 0.1] or of[at]
    return found


def normals_of(points, faces, near):
    wide = [cross(*(points[i] for i in face)) for face in faces]
    return [unit(tuple(sum(wide[f][axis] for f in group) for axis in range(3))) for group in near]


def halves(faces):
    """One new point in the middle of every edge."""
    pairs, seen, split = [], {}, []

    def middle(a, b):
        key = (min(a, b), max(a, b))
        if key not in seen:
            seen[key] = len(pairs)
            pairs.append(key)
        return seen[key]
    for a, b, c in faces:
        split.append((a, b, c, middle(a, b), middle(b, c), middle(c, a)))
    return pairs, split


def bulge(points, normals, pairs, much=0.62):
    """Each middle leans out to where the two ends' surfaces point, so it is round."""
    found = []
    for a, b in pairs:
        pa, pb, na, nb = points[a], points[b], normals[a], normals[b]
        m = tuple((pa[i] + pb[i]) * 0.5 for i in range(3))
        da = dot(tuple(m[i] - pa[i] for i in range(3)), na)
        db = dot(tuple(m[i] - pb[i] for i in range(3)), nb)
        found.append(tuple(m[i] - (da * na[i] + db * nb[i]) * 0.5 * much for i in range(3)))
    return found


def finer(count, faces):
    """Each triangle cut in sixteen. A new point is a mix of the old ones."""
    mixes = [{at: 1.0} for at in range(count)]
    for _again in range(2):
        pairs, split = halves(faces)
        base = len(mixes)
        for a, b in pairs:
            mix = {}
            for end in (a, b):
                for at, much in mixes[end].items():
                    mix[at] = mix.get(at, 0.0) + much * 0.5
            mixes.append(mix)
        faces = []
        for a, b, c, ab, bc, ca in split:
            ab, bc, ca = ab + base, bc + base, ca + base
            faces += [(a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca)]
    return mixes, faces


def mixed(rows, mixes):
    wide = range(len(rows[0]))
    return [tuple(sum(rows[at][axis] * much for at, much in mix.items()) for axis in wide) for mix in mixes]


def way_of(points, faces):
    """Where a part looks, on the whole."""
    total = [0.0, 0.0, 0.0]
    for face in faces:
        side = cross(*(points[i] for i in face))
        total = [total[axis] + side[axis] for axis in range(3)]
    return unit(total)


def lifts_of(points, way, skin, skin_faces, gap):
    """How far each point has to come out to clear the head."""
    found = []
    for p in points:
        most = -gap
        for face in skin_faces:
            a, b, c = (skin[i] for i in face)
            side = cross(a, b, c)
            along = dot(side, way)
            if along <= 1e-9:
                continue
            far = dot(tuple(a[i] - p[i] for i in range(3)), side) / along
            if far < most or abs(far) > 0.4:
                continue
            hit = tuple(p[i] + way[i] * far for i in range(3))
            if all(dot(cross(u, v, hit), side) >= -1e-9 for u, v in ((a, b), (b, c), (c, a))):
                most = far
        found.append(most + gap)
    return found


def joint_rows(actor, name):
    mat = actor.exposeJoint(None, "modelRoot", name).getMat(actor)
    x, y, z, o = mat.getRow3(0), mat.getRow3(1), mat.getRow3(2), mat.getRow3(3)

    def up(v):
        return (v[0], v[2], -v[1])
    # Godot's own axes: right, up, back.
    return up(x) + up(z) + tuple(-i for i in up(y)) + up(o)


def main():
    ShowBase()
    actor = Actor("phase_4/models/char/TT_pets-mod.bam", CLIPS)
    character = actor.find("**/+Character")
    actor.pose("neutral", 0)
    character.node().forceUpdate()
    hands = {key: actor.exposeJoint(None, "modelRoot", name) for key, name in JOINTS.items()}
    parts = []
    for path in actor.findAllMatches("**/+GeomNode"):
        name = old.part_name(path)
        if "shadow" in name.lower() or path.node().getNumGeoms() == 0:
            continue
        points, uvs, moves, faces = rows_of(path.node())
        rest = pose_rows(points, moves)
        near = neighbors(rest, faces)
        part = {"name": name, "points": points, "moves": moves, "faces": faces, "near": near, "pairs": []}
        if name in EYES:
            part["mixes"], faces = finer(len(points), faces)
            uvs = mixed(uvs, part["mixes"])
            part["rest"] = rest
        elif name not in PLAIN:
            pairs, split = halves(faces)
            part["pairs"] = pairs
            base = len(points)
            uvs = uvs + [((uvs[a][0] + uvs[b][0]) * 0.5, (uvs[a][1] + uvs[b][1]) * 0.5) for a, b in pairs]
            faces = []
            for a, b, c, ab, bc, ca in split:
                ab, bc, ca = ab + base, bc + base, ca + base
                faces += [(a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca)]
            round_rest = rest + bulge(rest, normals_of(rest, part["faces"], near), pairs)
            part["near_all"] = neighbors(round_rest, faces)
            if name == "body":
                skin = (round_rest, faces)
        part["tris"] = faces
        part["uv"] = uvs
        part["clips"] = {}
        parts.append(part)
        print(name, "points", len(uvs), "triangles", len(faces))
    white = next(part for part in parts if part["name"] == "eyeWhites")
    look = way_of(white["rest"], white["faces"])
    for part in parts:
        if part["name"] in EYES:
            part["lifts"] = lifts_of(mixed(part["rest"], part["mixes"]), look, skin[0], skin[1], EYES[part["name"]])
            print(part["name"], "comes out", round(min(part["lifts"]), 3), "to", round(max(part["lifts"]), 3), flush=True)
    low = 1000.0
    joints = {}
    for clip in CLIPS:
        control = actor.getAnimControl(clip)
        used = list(range(0, control.getNumFrames(), STRIDE[clip]))
        joints[clip] = {key: [] for key in JOINTS}
        for frame in used:
            control.pose(frame)
            character.node().forceUpdate()
            actor.update()
            for key in JOINTS:
                mat = hands[key].getMat(actor)
                row = []
                for at, sign in ((0, 1.0), (2, 1.0), (1, -1.0)):
                    v = unit(tuple(mat.getRow3(at)))
                    row += [sign * v[0], sign * v[2], -sign * v[1]]
                spot = mat.getRow3(3)
                joints[clip][key].append(row + [spot[0], spot[2], -spot[1]])
            look = way_of(pose_rows(white["points"], white["moves"]), white["faces"])
            for part in parts:
                posed = pose_rows(part["points"], part["moves"])
                if part["name"] in EYES:
                    bent = [tuple(p[i] + look[i] * lift for i in range(3)) for p, lift in zip(mixed(posed, part["mixes"]), part["lifts"])]
                    part["clips"].setdefault(clip, []).append((bent, [look] * len(bent)))
                    continue
                soft = normals_of(posed, part["faces"], part["near"])
                if part["pairs"]:
                    posed = posed + bulge(posed, soft, part["pairs"])
                    soft = normals_of(posed, part["tris"], part["near_all"])
                part["clips"].setdefault(clip, []).append((posed, soft))
                if clip == "neutral" and part["name"] in ("leftFoot", "rightFoot"):
                    low = min(low, min(p[1] for p in posed))
        print(clip, len(used), "of", control.getNumFrames(), flush=True)
    meta = {"clips": {clip: len(joints[clip]["head"]) for clip in CLIPS}, "parts": [], "joints": {}}
    blob = array.array("f")
    for key in JOINTS:
        meta["joints"][key] = {}
        for clip in CLIPS:
            meta["joints"][key][clip] = len(blob)
            for row in joints[clip][key]:
                row = list(row)
                row[10] -= low
                blob.extend(row)
    for part in parts:
        entry = {
            "name": part["name"], "count": len(part["uv"]),
            "uv": [round(v, 5) for uv in part["uv"] for v in uv],
            # Godot faces a triangle the other way round.
            "tris": [i for a, b, c in part["tris"] for i in (a, c, b)],
            "offset": {},
        }
        for clip in CLIPS:
            entry["offset"][clip] = len(blob)
            for posed, soft in part["clips"][clip]:
                for p in posed:
                    blob.extend(round(v * 1024.0) / 1024.0 for v in (p[0], p[1] - low, p[2]))
                for n in soft:
                    blob.extend(round(v * 64.0) / 64.0 for v in n)
        meta["parts"].append(entry)
    (OUT / "doodle_parts.json").write_text(json.dumps(meta, separators=(",", ":")), encoding="utf-8")
    (OUT / "doodle_clips.bin").write_bytes(blob.tobytes())
    print("floats", len(blob), "feet", low)


main()
