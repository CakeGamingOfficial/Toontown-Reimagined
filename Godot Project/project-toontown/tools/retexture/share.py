"""Takes the pictures packed inside models back out, so a picture is only kept once.

    python share.py MATCH.json MERGE.json BACKUP_FOLDER

MATCH.json is [[model, [[number, name, size, file, why], ...]], ...]: the unpacked file that is the
same as each packed picture. MERGE.json is {file: the same file somewhere else}, and those go away.
Cogs are left out of the second one, because their code finds suits and faces by file name.
"""
import json
import os
import shutil
import sys
from multiprocessing import Pool
from urllib.parse import unquote

import swap

GAME = swap.GAME


def keep(path, folder):
    to = os.path.join(folder, path)
    if not os.path.exists(to):
        os.makedirs(os.path.dirname(to), exist_ok=True)
        shutil.copyfile(GAME + path, to)


def model(job):
    path, inside, merge, folder = job
    try:
        doc = swap.read(GAME + path)[0]
    except Exception:
        return path, 0, 0
    here = os.path.dirname(path)
    packed = [number for number, image in enumerate(doc.get("images", [])) if "bufferView" in image]
    swaps = {number: merge.get(file, file) for number, _, _, file, _ in inside if file and number in packed}
    linked = {}
    for number, image in enumerate(doc.get("images", [])):
        if "uri" in image:
            now = os.path.normpath(here + "/" + unquote(image["uri"])).replace("\\", "/")
            if now in merge:
                linked[number] = merge[now]
    if not swaps and not linked:
        return path, 0, 0
    before = os.path.getsize(GAME + path)
    keep(path, folder)
    if swaps:
        swap.point(path, swaps, None)
    if linked:
        doc, blob = swap.read(GAME + path)
        for number, to in linked.items():
            doc["images"][number]["uri"] = os.path.relpath(GAME + to, GAME + here).replace("\\", "/")
        swap.write(GAME + path, doc, blob)
    return path, before, os.path.getsize(GAME + path)


def gone(job):
    path, folder = job
    for file in (path, path + ".import"):
        keep(file, folder)
        swap.patient(lambda: os.remove(GAME + file))


def main(match, merge, folder):
    with open(match) as rows:
        match = {path: inside for path, inside in json.load(rows)}
    with open(merge) as rows:
        merge = json.load(rows)
    models = []
    for top, _, files in os.walk(GAME + "assets"):
        for file in files:
            if file.endswith(".glb"):
                path = os.path.relpath(os.path.join(top, file), GAME).replace("\\", "/")
                if not any(skip in path for skip in ("field_office", "barnyard_block", "FF_Tunnel_Light")):
                    models.append((path, match.get(path, []), merge, folder))
    with Pool(6) as pool:
        done = [row for row in pool.imap_unordered(model, models, 8) if row[1]]
        print("%d models, %d MB to %d MB" % (len(done), sum(r[1] for r in done) >> 20, sum(r[2] for r in done) >> 20))
        pool.map(gone, [(path, folder) for path in merge], 16)
    print("%d files the same as another one taken away" % len(merge))


if __name__ == "__main__":
    main(*sys.argv[1:4])
