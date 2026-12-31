"""Points models at shared pictures in place of the ones packed inside them.

    python swap.py PLAN.json

The plan is {"folder": "assets/racing/tex", "swaps": {"assets/racing/tracks/urban_a_7.png": "cobbles", ...},
"sources": {"cobbles": "assets/.../loopy_lane_1.png", ...}}. Godot unpacks picture 7 of urban_a.glb as
urban_a_7.png, which is how a picture is named here. The unpacked file goes away once nothing uses it.
"""
import io
import json
import os
import shutil
import struct
import sys
import time

from PIL import Image, ImageChops, ImageFile

# A few old pictures miss their last bytes. The game shows them fine.
ImageFile.LOAD_TRUNCATED_IMAGES = True

GAME = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..").replace("\\", "/") + "/"


def read(path):
    with open(path, "rb") as glb:
        data = glb.read()
    size = struct.unpack("<I", data[12:16])[0]
    doc = json.loads(data[20:20 + size].decode("utf8"))
    start = 20 + size
    return doc, data[start + 8:start + 8 + struct.unpack("<I", data[start:start + 4])[0]]


def patient(what):
    """A virus scanner may be looking at a file, so this tries for half a minute."""
    for go in range(60):
        try:
            return what()
        except OSError:
            time.sleep(.5)
    return what()


def put(path, whole):
    """Written beside the old file first, so a stop halfway never leaves half a file."""
    if os.path.exists(path):
        with open(path, "rb") as now:
            if now.read() == whole:
                return

    def go():
        with open(path + ".tmp", "wb") as out:
            out.write(whole)
        os.replace(path + ".tmp", path)
    patient(go)


def copy(old, new):
    with open(old, "rb") as rows:
        put(new, rows.read())


def write(path, doc, blob):
    text = json.dumps(doc, separators=(",", ":")).encode("utf8")
    text += b" " * (-len(text) % 4)
    blob += b"\0" * (-len(blob) % 4)
    whole = struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob))
    whole += struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + blob
    put(path, whole)


def point(model, swaps, folder):
    """swaps: picture number to shared name, or to the whole path of the picture when there is no folder."""
    doc, blob = read(GAME + model)
    views = doc["bufferViews"]
    gone = set()
    for number, name in swaps.items():
        image = doc["images"][number]
        view = views[image["bufferView"]]
        at = view.get("byteOffset", 0)
        inside = Image.open(io.BytesIO(blob[at:at + view["byteLength"]])).convert("RGBA")
        loose = GAME + "%s_%d.png" % (model[:-4], number)
        if os.path.exists(loose):
            unpacked = Image.open(loose).convert("RGBA")
            assert inside.size == unpacked.size and not ImageChops.difference(inside, unpacked).getbbox(), (model, number)
        gone.add(image["bufferView"])
        doc["images"][number] = {"uri": os.path.relpath(GAME + (folder + "/" + name + ".png" if folder else name), os.path.dirname(GAME + model)).replace("\\", "/")}
    assert not any(use.get("bufferView") in gone for use in doc["accessors"] + doc["images"])
    # The pictures that left are cut out of the file, and what is behind them moves up.
    kept, moved, fresh = [], {}, b""
    for index, view in enumerate(views):
        if index in gone:
            continue
        at = view.get("byteOffset", 0)
        fresh += b"\0" * (-len(fresh) % 4)
        moved[index] = len(kept)
        view = dict(view, byteOffset=len(fresh))
        fresh += blob[at:at + view["byteLength"]]
        kept.append(view)
    doc["bufferViews"] = kept
    for use in doc["accessors"] + doc["images"]:
        if "bufferView" in use:
            use["bufferView"] = moved[use["bufferView"]]
    doc["buffers"][0]["byteLength"] = len(fresh)
    write(GAME + model, doc, fresh)


def main(plan):
    with open(plan) as rows:
        plan = json.load(rows)
    if not os.path.isdir(GAME + plan["folder"]):
        os.makedirs(GAME + plan["folder"])
    for name, source in plan["sources"].items():
        shutil.copyfile(GAME + source, GAME + plan["folder"] + "/" + name + ".png")
    models = {}
    for picture, name in plan["swaps"].items():
        stem, number = picture[:-4].rsplit("_", 1)
        models.setdefault(stem + ".glb", {})[int(number)] = name
    for model in sorted(models):
        before = os.path.getsize(GAME + model)
        point(model, models[model], plan["folder"])
        for number in models[model]:
            for end in (".png", ".png.import"):
                old = GAME + "%s_%d%s" % (model[:-4], number, end)
                if os.path.exists(old):
                    os.remove(old)
        print("%s: %d pictures, %d KB to %d KB" % (model, len(models[model]), before // 1024, os.path.getsize(GAME + model) // 1024))


if __name__ == "__main__":
    main(sys.argv[1])
