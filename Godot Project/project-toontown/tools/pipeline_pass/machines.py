"""Makes the Cogs' machines for Cog Nation ready for the game.

    python tools/pipeline_pass/machines.py <folder with the models as Meshy gave them>

Writes assets/cog_nation/props. Each one stands on the floor at its real size and looks along +Z.
build.py reads SIZE from here to put something solid where each one stands.
"""
import colorsys
import json
import os
import struct
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "assets", "cog_nation", "props")
# how tall, a quarter turn or not, how big the picture is, and how wide and deep it is once it is turned
SIZE = {
    "borer": (30.0, True, 1024, 22.6, 48.6), "cart": (8.2, True, 512, 6.3, 9.6), "pump": (13.0, False, 512, 11.4, 8.4),
    "worklamp": (14.0, False, 512, 6.0, 6.2), "crates": (11.0, False, 512, 15.6, 9.4), "pipes": (13.5, False, 512, 19.4, 5.3),
    "rubble": (7.0, False, 512, 12.0, 12.0),
}


def brown_dirt(picture):
    """Meshy painted the mound under the rubble blood red. Dirt is brown."""
    known, done = {}, []
    for c in picture.getdata():
        if c not in known:
            h, s, v = colorsys.rgb_to_hsv(c[0] / 255, c[1] / 255, c[2] / 255)
            if s > .6 and (h < .035 or h > .985):
                known[c] = tuple(int(q * 255) for q in colorsys.hsv_to_rgb(.075, .48, min(v * 1.02 + .04, 1)))
            else:
                known[c] = c
        done.append(known[c])
    picture.putdata(done)
    return picture


def main():
    sys.path.insert(0, os.path.dirname(HERE))
    import build_meshy_props as kit
    os.makedirs(OUT, exist_ok=True)
    kit.OUT = OUT
    for name, (tall, turned, wide, _, _) in SIZE.items():
        points, uvs, index, picture = kit.unpack(os.path.join(sys.argv[1], name + ".glb"))
        if turned:
            points = [(p[2], p[1], -p[0]) for p in points]
        kit.save(name, points, uvs, index, 35)
        path = os.path.join(OUT, name + ".glb")
        with open(path, "rb") as f:
            blob = f.read()
        size = struct.unpack("<I", blob[12:16])[0]
        tree = json.loads(blob[20:20 + size].decode())
        tree["nodes"][0]["scale"] = [tall] * 3
        text = json.dumps(tree, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        rest = blob[20 + size:]
        with open(path, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 20 + len(text) + len(rest)) + struct.pack("<II", len(text), 0x4E4F534A) + text + rest)
        picture = picture.resize((wide, wide), Image.LANCZOS)
        (brown_dirt(picture) if name == "rubble" else picture).save(os.path.join(OUT, name + ".jpg"), quality=92)


if __name__ == "__main__":
    main()
