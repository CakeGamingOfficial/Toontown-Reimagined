"""Puts the pictures from trim.py into the game.

    python install.py PLAN.json CUT_FOLDER OLD_FOLDER [--dry]

The plan is a list of {"from": picture in CUT_FOLDER, "to": {place: "glb" or "loose"}}. Loose places
are written over. Copies packed inside models are taken out, and every one of those models
uses the same file: FOLDER/hd/NAME.png, next to the first copy. Scripts and scenes that name an
unpacked picture are pointed at the new file. OLD_FOLDER keeps everything it changes.
"""
import json
import os
import re
import shutil
import sys

import swap

GAME = swap.GAME
KEEP = None


def keep(path):
    to = os.path.join(KEEP, path)
    if os.path.exists(GAME + path) and not os.path.exists(to):
        if not os.path.isdir(os.path.dirname(to)):
            os.makedirs(os.path.dirname(to))
        shutil.copyfile(GAME + path, to)


def settings(path, near, compressed):
    """The same import choices as the old picture, or squeezed ones for a picture on a model."""
    with open(near) as rows:
        text = rows.read()
    text = text[text.index("[params]"):]
    if compressed:
        text = re.sub(r"compress/mode=\d", "compress/mode=2", text)
        text = re.sub(r"compress/high_quality=\w+", "compress/high_quality=true", text)
        text = re.sub(r"mipmaps/generate=\w+", "mipmaps/generate=true", text)
        text = re.sub(r"detect_3d/compress_to=\d", "detect_3d/compress_to=0", text)
    with open(GAME + path + ".import", "w", newline="\n") as out:
        out.write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://%s"\n\n%s' % (path, text))


def main(plan, cut, dry):
    with open(plan) as rows:
        plan = json.load(rows)
    models, renamed, loose, taken = {}, {}, 0, {}
    for row in plan:
        inside = [p for p, how in row["to"].items() if how == "glb"]
        for place, how in row["to"].items():
            if how == "loose":
                loose += 1
                if not dry:
                    keep("assets/" + place)
                    swap.copy(os.path.join(cut, row["from"]), GAME + "assets/" + place)
        usable, done = [], []
        for place in inside:
            stem, number = place[:-4].rsplit("_", 1)
            model = "assets/" + stem + ".glb"
            doc = swap.read(GAME + model)[0]
            if "bufferView" not in doc["images"][int(number)]:
                done.append(place)
                continue
            usable.append((place, model, int(number)))
        if not inside:
            continue
        first = row["from"] if row["from"] in inside else inside[0]
        folder, base = os.path.split("assets/" + first)
        new = "%s/hd/%s" % (folder, base)
        assert new not in taken, new
        taken[new] = row["from"]
        if not dry:
            if not os.path.isdir(GAME + folder + "/hd"):
                os.makedirs(GAME + folder + "/hd")
            swap.copy(os.path.join(cut, row["from"]), GAME + new)
            if not os.path.exists(GAME + new + ".import"):
                near = "assets/" + first + ".import"
                settings(new, (GAME if os.path.exists(GAME + near) else KEEP + "/") + near, True)
        for place in done:
            renamed["res://assets/" + place] = "res://" + new
        for place, model, number in usable:
            models.setdefault(model, {})[number] = new
            renamed["res://assets/" + place] = "res://" + new
    print("%d loose, %d shared pictures, %d models, %d taken out" % (loose, len(taken), len(models), sum(map(len, models.values()))))
    named = []
    for top, _, files in os.walk(GAME):
        if ".godot" in top or "Claude outputs" in top:
            continue
        for f in files:
            if f.endswith((".gd", ".tscn", ".tres", ".json", ".cfg", ".gdshader")):
                path = os.path.join(top, f)
                with open(path, encoding="utf8", errors="ignore", newline="") as rows:
                    text = rows.read()
                hits = [m for m in set(re.findall(r"res://assets/[^\"')\s]+?\.png", text)) if m in renamed]
                if not hits:
                    continue
                for m in hits:
                    text = re.sub(r'uid="uid://\w+" path="%s"' % re.escape(m), 'path="%s"' % m, text)
                    text = text.replace(m, renamed[m])
                short = os.path.relpath(path, GAME).replace("\\", "/")
                named.append((short, len(hits)))
                if not dry:
                    keep(short)
                    with open(path, "w", encoding="utf8", newline="") as out:
                        out.write(text)
    print(named)
    if dry:
        return
    before = after = 0
    for model in sorted(models):
        keep(model)
        before += os.path.getsize(GAME + model)
        swap.point(model, models[model], None)
        after += os.path.getsize(GAME + model)
        for number in models[model]:
            for end in (".png", ".png.import"):
                old = "%s_%d%s" % (model[:-4], number, end)
                keep(old)
                if os.path.exists(GAME + old):
                    swap.patient(lambda: os.remove(GAME + old))
    print("models %d MB to %d MB" % (before >> 20, after >> 20))


if __name__ == "__main__":
    KEEP = sys.argv[3]
    main(sys.argv[1], sys.argv[2], "--dry" in sys.argv)
