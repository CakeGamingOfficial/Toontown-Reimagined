"""Shows a painted glove on the game's own hands, without Godot. For the artist, not part of the game.

    python docs/glove-guide/preview.py <glove folder> <picture to write.png> [--main R,G,B] [--trim R,G,B] [--all-bodies]
    python docs/glove-guide/preview.py --emblem <round icon.png> <emblem.png to write>

The first one checks the files, then draws both hands large, and again at game size.
The second one makes a first emblem.png from a round icon, squeezed and turned to fit both boxes.
It needs Python 3 and Pillow, and nothing else. Keep the pictures it writes out of the repo.
"""
import json
import math
import struct
import sys
from pathlib import Path

from PIL import Image, ImageDraw

PARTS = Path(__file__).resolve().parents[2] / "Godot Project/project-toontown/assets/toons/parts"
WIDE, TALL = 256, 512
# Left, top, right, bottom in a 256 x 512 picture. The same boxes are drawn in the guide.
PALM_BOX = (80, 118, 176, 214)
BACK_BOX = (90, 384, 164, 480)
# All that a tall Toon in shorts shows of the picture from far away.
FAR_PATCH = (213, 259, 243, 317)
BEHIND = (92, 112, 134)


def read_hands(path):
    """Every triangle of both hands: three points, then three places in the picture."""
    data = path.read_bytes()
    length = struct.unpack_from("<I", data, 12)[0]
    about, rest = json.loads(data[20:20 + length]), data[28 + length:]

    def rows(index):
        info = about["accessors"][index]
        view = about["bufferViews"][info["bufferView"]]
        shape = "<" + {5123: "H", 5125: "I", 5126: "f"}[info["componentType"]] * {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[info["type"]]
        start = view.get("byteOffset", 0) + info.get("byteOffset", 0)
        step = view.get("byteStride") or struct.calcsize(shape)
        return [struct.unpack_from(shape, rest, start + step * row) for row in range(info["count"])]

    found = []
    for node in about["nodes"]:
        if "mesh" not in node or not node.get("name", "").startswith("hands"):
            continue
        for piece in about["meshes"][node["mesh"]]["primitives"]:
            points, places = rows(piece["attributes"]["POSITION"]), rows(piece["attributes"]["TEXCOORD_0"])
            order = [row[0] for row in rows(piece["indices"])] if "indices" in piece else range(len(points))
            order = list(order)
            for at in range(0, len(order), 3):
                corner = order[at:at + 3]
                found.append(([points[i] for i in corner], [places[i] for i in corner]))
    return found


def take(a, b):
    return [x - y for x, y in zip(a, b)]


def dot(a, b):
    return sum(x * y for x, y in zip(a, b))


def cross(a, b):
    return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]


def unit(a):
    long = math.sqrt(dot(a, a))
    return [x / long for x in a]


def middle(hand, wanted):
    points = [point for corners, places in hand for point, place in zip(corners, places) if wanted(*place)]
    return [sum(axis) / len(points) for axis in zip(*points)]


def draw(hand, picture, palm, fingers_up, size, reach):
    """One hand, seen straight on from the palm side or from the back."""
    fingers = unit(take(middle(hand, lambda u, v: u > 0.85), middle(hand, lambda u, v: u < 0.12)))
    faces = unit(take(middle(hand, lambda u, v: 0.2 < u < 0.95 and 0.2 < v < 0.45), middle(hand, lambda u, v: 0.2 < u < 0.95 and 0.72 < v < 0.96)))
    toward = faces if palm else [-x for x in faces]
    right = unit(cross(fingers if fingers_up else [-x for x in fingers], toward))
    up = cross(toward, right)
    center = [(min(axis) + max(axis)) / 2 for axis in zip(*[point for corners, _ in hand for point in corners])]
    scale = size / 2 / reach
    out = Image.new("RGB", (size, size), BEHIND)
    put, look, depth = out.load(), picture.load(), {}
    for corners, places in hand:
        (ax, ay, az), (bx, by, bz), (cx, cy, cz) = [
            (size / 2 + dot(take(p, center), right) * scale, size / 2 - dot(take(p, center), up) * scale, dot(p, toward)) for p in corners]
        area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
        if abs(area) < 1e-6:
            continue
        for y in range(max(0, int(min(ay, by, cy))), min(size, int(max(ay, by, cy)) + 2)):
            for x in range(max(0, int(min(ax, bx, cx))), min(size, int(max(ax, bx, cx)) + 2)):
                b = ((x - ax) * (cy - ay) - (cx - ax) * (y - ay)) / area
                c = ((bx - ax) * (y - ay) - (x - ax) * (by - ay)) / area
                a = 1 - b - c
                if min(a, b, c) < -0.001:
                    continue
                near = a * az + b * bz + c * cz
                if near <= depth.get((x, y), -1e9):
                    continue
                depth[x, y] = near
                u = a * places[0][0] + b * places[1][0] + c * places[2][0]
                v = a * places[0][1] + b * places[1][1] + c * places[2][1]
                put[x, y] = look[min(WIDE - 1, max(0, int(u * WIDE))), min(TALL - 1, max(0, int(v * TALL)))]
    return out


def colored(paint, mask, main, trim):
    """The same sum the game does: red parts take the main color, green parts the trim color, the rest stays."""
    out = paint.copy()
    put, about = out.load(), mask.load()
    for y in range(TALL):
        for x in range(WIDE):
            red, green, _ = about[x, y]
            put[x, y] = tuple(max(0, min(255, round(put[x, y][i] * (1 + red / 255 * (main[i] / 255 - 1) + green / 255 * (trim[i] / 255 - 1))))) for i in range(3))
    return out


def with_emblem(glove, emblem, right_hand):
    """The back already reads the right way on the right hand, and the palm on the left. The other one is turned."""
    if emblem is None:
        return glove
    sheet = emblem.copy()
    box = PALM_BOX if right_hand else BACK_BOX
    sheet.paste(emblem.crop(box).transpose(Image.Transpose.FLIP_TOP_BOTTOM), box[:2])
    out = glove.convert("RGBA")
    out.alpha_composite(sheet)
    return out.convert("RGB")


def check(folder):
    """What is wrong with the files, in plain words."""
    wrong, files = [], {}
    for name in ("paint", "mask", "emblem"):
        path = folder / f"{name}.png"
        if not path.exists():
            if name != "emblem" or folder.resolve().name.endswith("_emblem"):
                wrong.append(f"{name}.png is missing")
            continue
        art = Image.open(path)
        files[name] = art.convert("RGBA" if name == "emblem" else "RGB")
        if art.size != (WIDE, TALL):
            wrong.append(f"{name}.png is {art.size[0]} x {art.size[1]}, not {WIDE} x {TALL}")
        if name != "emblem" and "A" in art.getbands() and art.getchannel("A").getextrema()[0] < 255:
            wrong.append(f"{name}.png has see-through parts")
    if any(art.size != (WIDE, TALL) for art in files.values()):
        return wrong, files
    if "mask" in files:
        red, green, _ = files["mask"].split()
        for name, channel in (("main color (red)", red), ("trim color (green)", green)):
            if sum(channel.histogram()[128:]) < 1500:
                wrong.append(f"mask.png has next to no {name}")
        if sum(1 for r, g in zip(red.tobytes(), green.tobytes()) if r + g > 300):
            wrong.append("mask.png has red and green on top of each other")
        if red.crop(FAR_PATCH).getextrema()[0] < 235 or green.crop(FAR_PATCH).getextrema()[1] > 20:
            wrong.append("the far-away spot of mask.png is not plain red")
    if "paint" in files:
        for channel in files["paint"].crop(FAR_PATCH).split():
            low, _ = channel.getextrema()
            if low < 235:
                wrong.append("the far-away spot of paint.png is not plain white")
                break
    if "emblem" in files:
        rest = files["emblem"].getchannel("A").copy()
        for box in (PALM_BOX, BACK_BOX):
            if rest.crop(box).getextrema()[1] < 128:
                wrong.append("emblem.png has an empty box")
            rest.paste(0, box)
        if rest.getextrema()[1] > 0:
            wrong.append("emblem.png has paint outside its two boxes")
    return wrong, files


def make_emblem(icon, target):
    icon = Image.open(icon).convert("RGBA")
    icon = icon.crop(icon.getchannel("A").getbbox())
    out = Image.new("RGBA", (WIDE, TALL), (0, 0, 0, 0))
    # On the palm its top points to the fingertips, on the back to the cuff.
    for box, turn in ((PALM_BOX, Image.Transpose.ROTATE_270), (BACK_BOX, Image.Transpose.ROTATE_90)):
        out.paste(icon.transpose(turn).resize((box[2] - box[0], box[3] - box[1]), Image.Resampling.LANCZOS), box[:2])
    Path(target).parent.mkdir(parents=True, exist_ok=True)
    out.save(target)


def option(name, normal):
    return tuple(int(x) for x in sys.argv[sys.argv.index(name) + 1].split(",")) if name in sys.argv else normal


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    if sys.argv[1] == "--emblem":
        make_emblem(sys.argv[2], sys.argv[3])
        return
    wrong, files = check(Path(sys.argv[1]))
    print("\n".join("Fix: " + line for line in wrong) if wrong else "The files are fine.")
    if any(name not in files for name in ("paint", "mask")) or any(art.size != (WIDE, TALL) for art in files.values()):
        sys.exit(1)
    glove = colored(files["paint"], files["mask"], option("--main", (255, 255, 255)), option("--trim", (178, 178, 204)))
    bodies = ["ss", "ms", "ls", "sd", "md", "ld"] if "--all-bodies" in sys.argv else ["ms"]
    big = 300
    sheet = Image.new("RGB", (WIDE + big * 4, max(TALL, (big + 90) * len(bodies))), BEHIND)
    sheet.paste(glove, (0, 0))
    write = ImageDraw.Draw(sheet)
    for row, body in enumerate(bodies):
        hands = read_hands(PARTS / f"torso_{body}.glb")
        top = row * (big + 90)
        for column, (right_hand, palm) in enumerate(((True, False), (True, True), (False, False), (False, True))):
            hand = [part for part in hands if (sum(point[0] for point in part[0]) > 0) == right_hand]
            picture = with_emblem(glove, files.get("emblem"), right_hand)
            view = draw(hand, picture, palm, palm, big, 0.62)
            left = WIDE + column * big
            sheet.paste(view, (left, top))
            sheet.paste(view.resize((48, 48), Image.Resampling.LANCZOS), (left + 126, top + big + 6))
            write.text((left + 8, top + 6), f"{'Right' if right_hand else 'Left'} hand, {'palm' if palm else 'back'}, {body}", fill=(255, 255, 255), font_size=16)
    sheet.save(sys.argv[2])


if __name__ == "__main__":
    main()
