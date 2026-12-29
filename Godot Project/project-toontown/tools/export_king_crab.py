"""Bake the King Crab's swimLOOP clip for Treasure Dive.

The fishing export already holds the crab's textures. This writes only the moving
mesh, in the crab's own space, so the game can stand it on the lake bottom.
Run from this folder: python export_king_crab.py [Game Assets folder]
"""
from __future__ import annotations

import json
import struct
import sys
from pathlib import Path

import export_fish as fish
import export_toon_idle as idle
from panda3d.core import Filename, getModelPath, loadPrcFileData


ROOT = Path(__file__).resolve().parents[1]
GLB = ROOT / "assets" / "props" / "fish" / "genus_18.glb"
OUT = ROOT / "assets" / "minigames" / "kingcrab.dat"
MODEL = "phase_4/models/char/kingCrab"
# The clip is 40 frames at 24 a second. Every other one is smooth enough at this size.
STEP = 2


def texture_numbers() -> list[int]:
    """Which genus_18 picture each surface wears, in the order the exporter writes them."""
    data = GLB.read_bytes()
    size = struct.unpack("<I", data[12:16])[0]
    glb = json.loads(data[20:20 + size])
    numbers = []
    for mesh in glb["meshes"]:
        for part in mesh["primitives"]:
            look = glb["materials"][part["material"]]["pbrMetallicRoughness"]
            numbers.append(glb["textures"][look["baseColorTexture"]["index"]]["source"])
    return numbers


def main() -> None:
    from direct.actor.Actor import Actor
    from direct.showbase.ShowBase import ShowBase

    if len(sys.argv) > 1:
        idle.ASSETS = Filename.fromOsSpecific(sys.argv[1])
    loadPrcFileData("", "window-type none")
    loadPrcFileData("", "audio-library-name null")
    ShowBase()
    getModelPath().prependDirectory(idle.ASSETS)
    crab = Actor(f"{MODEL}-zero.bam", {"swim": f"{MODEL}-swimLOOP.bam"})
    saved = idle.snapshot(crab)
    control = crab.getAnimControl("swim")
    pictures = texture_numbers()
    shown = sorted(set(pictures))
    uvs: dict[int, list] = {number: [] for number in shown}
    frames = []
    for frame in range(0, control.getNumFrames(), STEP):
        groups = fish._pose(crab, saved, control, frame)
        spots: dict[int, list] = {number: [] for number in shown}
        surface = 0
        for node, surfaces in zip(fish._geom_nodes(crab), groups):
            place = node.getMat(crab)
            for positions, coords, _colors in surfaces:
                number = pictures[surface]
                surface += 1
                for x, y, z in positions:
                    at = place.xformPoint((x, y, z))
                    # Panda's Z is up. Godot's Y is.
                    spots[number].append((at.x, at.z, -at.y))
                if frame == 0:
                    uvs[number] += coords
        frames.append(spots)
    blob = bytearray(struct.pack("<II", len(shown), len(frames)))
    for number in shown:
        blob += struct.pack("<II", number, len(uvs[number]))
        blob += b"".join(struct.pack("<2f", *uv) for uv in uvs[number])
    for spots in frames:
        for number in shown:
            blob += b"".join(struct.pack("<3f", *spot) for spot in spots[number])
    OUT.write_bytes(blob)
    every = [spot for spots in frames[0].values() for spot in spots]
    low = [round(min(spot[axis] for spot in every), 2) for axis in range(3)]
    high = [round(max(spot[axis] for spot in every), 2) for axis in range(3)]
    print("textures", shown, "frames", len(frames), "bytes", len(blob), low, high)


if __name__ == "__main__":
    main()
