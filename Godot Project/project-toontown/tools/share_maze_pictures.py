"""Makes the nine pieces of the Sellbot maze share one set of pictures.

Every piece is painted with the same seven sheets. Kept inside each file they are loaded
nine times, which takes 250 MB and freezes the game as Toons board. This keeps them in
piece 1 only, and points the other eight at the copies Godot saves next to it. Run it
again after new art for these pieces:

    python tools/share_maze_pictures.py
"""
import hashlib
import json
import struct
from pathlib import Path

HOME = Path(__file__).resolve().parent.parent / "assets/buildings/field_office"


def read(path):
    data = path.read_bytes()
    size = struct.unpack("<I", data[12:16])[0]
    return json.loads(data[20:20 + size]), data[20 + size + 8:]


def picture(gltf, blob, image):
    view = gltf["bufferViews"][image["bufferView"]]
    start = view.get("byteOffset", 0)
    return hashlib.md5(blob[start:start + view["byteLength"]]).hexdigest()


def write(path, gltf, blob):
    text = json.dumps(gltf, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    blob += b"\0" * (-len(blob) % 4)
    size = 12 + 8 + len(text) + 8 + len(blob)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, size) + struct.pack("<I4s", len(text), b"JSON") + text
        + struct.pack("<I4s", len(blob), b"BIN\0") + blob)


def main():
    first, first_blob = read(HOME / "field_maze_quadrant1.glb")
    sheets = {}
    for index, image in enumerate(first["images"]):
        saved = "field_maze_quadrant1_%d.png" % index
        if not (HOME / saved).exists():
            raise SystemExit("Missing " + saved + ". Let Godot import piece 1 first.")
        sheets[picture(first, first_blob, image)] = saved
    for number in range(2, 10):
        path = HOME / ("field_maze_quadrant%d.glb" % number)
        gltf, blob = read(path)
        inside = [image for image in gltf["images"] if "bufferView" in image]
        if not inside:
            print(path.name, "already shares them")
            continue
        names = [sheets[picture(gltf, blob, image)] for image in inside]
        dropped = {image["bufferView"] for image in inside}
        views, moved, out = [], {}, b""
        for index, view in enumerate(gltf["bufferViews"]):
            if index in dropped:
                continue
            start = view.get("byteOffset", 0)
            out += b"\0" * (-len(out) % 4)
            moved[index] = len(views)
            views.append({**view, "byteOffset": len(out)})
            out += blob[start:start + view["byteLength"]]
        for accessor in gltf["accessors"]:
            if "sparse" in accessor:
                raise SystemExit("Sparse data is not handled")
            if "bufferView" in accessor:
                accessor["bufferView"] = moved[accessor["bufferView"]]
        for image, name in zip(inside, names):
            image.clear()
            image["uri"] = name
        gltf["bufferViews"] = views
        gltf["buffers"][0]["byteLength"] = len(out)
        write(path, gltf, out)
        print(path.name, "now shares", len(names), "pictures,", path.stat().st_size // 1024, "KB")


main()
