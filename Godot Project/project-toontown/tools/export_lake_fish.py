"""Bake the swim clips of the six fish in Treasure Dive.

Their models in assets/minigames keep the pictures but stand still. This writes the moving
mesh of each one next to them, as <name>.dat, for scenes/trolley/lake_fish.gd to play.
Run from this folder with Panda3D's Python: python export_lake_fish.py [Game Assets folder]
"""
from __future__ import annotations

import gzip
import json
import struct
import sys
from pathlib import Path

import export_fish as fish
import export_toon_idle as idle
from panda3d.core import Filename, getModelPath, loadPrcFileData


ROOT = Path(__file__).resolve().parents[1]
FOLDER = ROOT / "assets" / "minigames"
MODELS = {
    "clownfish": "clownFish",
    "pbjfish": "PBJfish",
    "bearacuda": "BearAcuda",
    "balloonfish": "balloonFish",
    "nurseshark": "nurseShark",
    "pianotuna": "pianoTuna",
}
# The last frame of each clip the game uses. The balloon fish has a lot more after this.
LAST = {"balloonfish": 201}


def looks(name: str) -> tuple[list[int], list[dict]]:
    """Which material each surface wears, in the order the exporter writes them."""
    data = (FOLDER / f"{name}.glb").read_bytes()
    size = struct.unpack("<I", data[12:16])[0]
    glb = json.loads(data[20:20 + size])
    skins = []
    for material in glb["materials"]:
        paint = material["pbrMetallicRoughness"]
        picture = paint.get("baseColorTexture")
        skins.append({
            "picture": glb["textures"][picture["index"]]["source"] if picture else -1,
            "color": paint.get("baseColorFactor", [1.0, 1.0, 1.0, 1.0]),
            "mode": {"OPAQUE": 0, "MASK": 1, "BLEND": 2}[material.get("alphaMode", "OPAQUE")],
        })
    worn = [part["material"] for mesh in glb["meshes"] for part in mesh["primitives"]]
    return worn, skins


def bake(name: str, model: str) -> None:
    from direct.actor.Actor import Actor

    path = f"phase_4/models/char/{model}"
    actor = Actor(f"{path}-zero.bam", {"swim": f"{path}-swim.bam"})
    saved = idle.snapshot(actor)
    control = actor.getAnimControl("swim")
    worn, skins = looks(name)
    uvs: list[list] = [[] for _ in skins]
    colors: list[list] = [[] for _ in skins]
    frames = []
    for frame in range(min(control.getNumFrames(), LAST.get(name, 9999))):
        groups = fish._pose(actor, saved, control, frame)
        spots: list[list] = [[] for _ in skins]
        surface = 0
        for node, surfaces in zip(fish._geom_nodes(actor), groups):
            place = node.getMat(actor)
            for positions, coords, tints in surfaces:
                skin = worn[surface]
                surface += 1
                for x, y, z in positions:
                    at = place.xformPoint((x, y, z))
                    # Panda's Z is up. Godot's Y is.
                    spots[skin].append((at.x, at.z, -at.y))
                if frame == 0:
                    uvs[skin] += coords or [(0.0, 0.0)] * len(positions)
                    colors[skin] += tints or [(1.0, 1.0, 1.0, 1.0)] * len(positions)
        assert surface == len(worn), (name, surface, len(worn))
        frames.append(spots)
    used = [index for index in range(len(skins)) if uvs[index]]
    blob = bytearray(struct.pack("<II", len(used), len(frames)))
    for index in used:
        skin = skins[index]
        blob += struct.pack("<ii4fI", skin["picture"], skin["mode"], *skin["color"], len(uvs[index]))
        blob += b"".join(struct.pack("<2f", *uv) for uv in uvs[index])
        blob += b"".join(struct.pack("<4f", *color) for color in colors[index])
    for spots in frames:
        for index in used:
            blob += b"".join(struct.pack("<3f", *spot) for spot in spots[index])
    (FOLDER / f"{name}.dat").write_bytes(struct.pack("<I", len(blob)) + gzip.compress(bytes(blob), 9, mtime=0))
    every = [spot for spots in frames[0] for spot in spots]
    low = [round(min(spot[axis] for spot in every), 2) for axis in range(3)]
    high = [round(max(spot[axis] for spot in every), 2) for axis in range(3)]
    print(name, "frames", control.getNumFrames(), "kept", len(frames), "bytes", (FOLDER / f"{name}.dat").stat().st_size, low, high)


def main() -> None:
    from direct.showbase.ShowBase import ShowBase

    if len(sys.argv) > 1:
        idle.ASSETS = Filename.fromOsSpecific(sys.argv[1])
    loadPrcFileData("", "window-type none")
    loadPrcFileData("", "audio-library-name null")
    ShowBase()
    getModelPath().prependDirectory(idle.ASSETS)
    for name, model in MODELS.items():
        bake(name, model)


if __name__ == "__main__":
    main()
