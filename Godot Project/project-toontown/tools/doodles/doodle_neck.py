"""The doodle's body, and the line round its neck that a collar lies on. Needs Blender."""
import array
import json
import math
import sys
from pathlib import Path

from mathutils import Vector
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[2]
RAW = sys.argv[sys.argv.index("--") + 1]


def doodle_body():
    meta = json.loads((ROOT / "assets/pets/doodle_parts.json").read_text())
    data = array.array("f")
    data.frombytes(Path(RAW).read_bytes())
    part = next(p for p in meta["parts"] if p["name"] == "body")
    at = part["offset"]["neutral"]
    points = [Vector((-data[at + i * 3], data[at + i * 3 + 2], data[at + i * 3 + 1])) for i in range(part["count"])]
    tris = part["tris"]
    return BVHTree.FromPolygons(points, [tris[i:i + 3] for i in range(0, len(tris), 3)])


BODY = doodle_body()
HUB = Vector((0.0, -0.06, 1.175))


def neck(turn, out=0.0, drop=0.0):
    """A point on the neck. 0 is the front, and turn goes round. It is low under the chin
    and higher at the back. Felt for from outside, because the mouth is open inside."""
    way = Vector((math.sin(turn), -math.cos(turn), -0.30 * math.cos(turn)))
    hub = HUB - Vector((0, 0, drop))
    far = None
    spot = hub + way.normalized() * 0.9
    hit = BODY.ray_cast(hub + way.normalized() * 0.75, -way.normalized(), 0.75)
    if hit[0] is not None:
        spot, far = hit[0], 0.75 - hit[3]
    if far is None or far > 0.6:
        spot = hub + way.normalized() * 0.47
    return spot + way.normalized() * out


def around(out=0.0, drop=0.0, n=64):
    spots = [neck(2 * math.pi * i / n, 0.0, drop) for i in range(n)]
    # Smoothed a little, because a strap does not follow every dent.
    for _ in range(6):
        spots = [(spots[i - 1] + spots[i] * 2 + spots[(i + 1) % n]) / 4 for i in range(n)]
    hub = HUB - Vector((0, 0, drop))
    return [s + Vector((s.x - hub.x, s.y - hub.y, 0)).normalized() * out for s in spots]
