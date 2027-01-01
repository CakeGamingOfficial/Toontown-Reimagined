"""Makes the collar follow the body under the chin instead of the neck joint.

The neck joint also swings the head, so a collar on it cut into the mouth. This looks at
the ring of body points a collar lies on and finds the turn, stretch and move that fits
them best in every frame. Run it in Blender after export_doodle_clips.py, before squeezing:
  blender -b -P tools/doodles/fit_neck.py -- RAW_BIN
"""
import json
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from doodle_neck import BODY, around  # noqa: E402

META = json.loads((Path(__file__).resolve().parents[2] / "assets/pets/doodle_parts.json").read_text())
RAW = sys.argv[sys.argv.index("--") + 1]
data = np.fromfile(RAW, dtype="<f4")
body = next(p for p in META["parts"] if p["name"] == "body")
count = body["count"]


def frames(clip):
    """Points and normals lie one after the other, frame by frame."""
    at = body["offset"][clip]
    long = META["clips"][clip]
    return data[at:at + long * count * 6].reshape(long, 2, count, 3)[:, 0]


rest = frames("neutral")[0]
faces = np.array(body["tris"]).reshape(-1, 3)
# Spots right on the skin where the collar lies, each held by the triangle it is on.
corners, shares = [], []
for spot in around(0.0, 0.0, 64):
    hit, _normal, at, _far = BODY.find_nearest(spot)
    face = faces[at]
    # Blender's way round is (-x, z, y) here.
    here = np.array((-hit.x, hit.z, hit.y))
    share = np.linalg.lstsq(np.vstack([rest[face].T, np.ones(3)]), np.append(here, 1.0), rcond=None)[0]
    corners.append(face)
    shares.append(share)
corners, shares = np.array(corners), np.array(shares)[:, :, None]


def skin(points):
    return (points[corners] * shares).sum(axis=1)


start = skin(rest)
# The chest counts for more, because that is the side people look at.
heavy = (1.0 + 2.0 * np.clip(-(start[:, 2] + 0.06) / 0.47, 0, 1))[:, None]
mid = (start * heavy).sum(axis=0) / heavy.sum()
# The ring is flat, so it is stretched along its two sides and only turned across them.
flat = np.linalg.svd(start - mid)[2]
side = (start - mid) @ flat[:2].T
worst = 0.0
for clip, long in META["clips"].items():
    for at, points in enumerate(frames(clip)):
        points = skin(points)
        hub = (points * heavy).sum(axis=0) / heavy.sum()
        ways = np.linalg.lstsq(side * np.sqrt(heavy), (points - hub) * np.sqrt(heavy), rcond=None)[0]
        across = np.cross(ways[0], ways[1])
        across *= np.sign(np.linalg.det(flat)) / np.linalg.norm(across)
        turn = flat.T @ np.vstack([ways, across])
        worst = max(worst, float(np.abs((start - mid) @ turn + hub - points).mean()))
        if clip == "neutral":
            gap = ((start - mid) @ turn + hub - points)[[0, 16, 32, 48]].round(3).tolist()
            if at % 20 == 0:
                print("GAP", at, gap, flush=True)
        row = np.concatenate([turn.reshape(-1), hub - mid @ turn])
        spot = META["joints"]["neck"][clip] + at * 12
        data[spot:spot + 12] = row
print("WORST", round(worst, 4), flush=True)
data.astype("<f4").tofile(RAW)
