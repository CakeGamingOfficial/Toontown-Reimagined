"""Turn CCharPaths.py into Godot playground routes.

Panda points are (x, y, z) with Z up. Godot stores (x, z, -y).
"""
from __future__ import annotations

import json
from pathlib import Path

SRC = Path(r"G:\Toontown-Reimagined\Original Toontown Assets\Source Code\toontown\classicchars\CCharPaths.py")
OUT = Path(__file__).resolve().parents[1] / "assets" / "chars" / "classic_routes.json"

CAST = (
    {
        "id": "mickey",
        "name": "Mickey",
        "scene": "toontown_central.tscn",
        "speed": 5.0,
        "paths": "__mickeyPaths",
        "waypoints": "__mickeyWaypoints",
        "model": "res://assets/chars/mickey.glb",
        "prefix": "res://assets/chars/mickey",
        "idle": "wait",
        "walk": "run",
        "color": [0.55, 0.32, 0.12],
        "side": 0.0,
    },
    {
        "id": "minnie",
        "name": "Minnie",
        "scene": "minnies_melodyland.tscn",
        "speed": 3.2,
        "paths": "__minniePaths",
        "waypoints": "__minnieWaypoints",
        "model": "res://assets/chars/minnie.glb",
        "prefix": "res://assets/chars/minnie",
        "idle": "wait",
        "walk": "walk",
        "color": [0.85, 0.25, 0.45],
        "side": 0.0,
    },
    {
        "id": "daisy",
        "name": "Daisy",
        "scene": "daisy_gardens.tscn",
        "speed": 2.3,
        "paths": "__daisyPaths",
        "waypoints": "__daisyWaypoints",
        "model": "res://assets/chars/daisy.glb",
        "prefix": "res://assets/chars/daisy",
        "idle": "wait",
        "walk": "walk",
        "color": [0.55, 0.25, 0.75],
        "side": 0.0,
    },
    {
        "id": "donald",
        "name": "Donald",
        "scene": "donalds_dreamland.tscn",
        "speed": 3.68,
        "paths": "__donaldPaths",
        "waypoints": "__donaldWaypoints",
        "model": "res://assets/chars/donald.glb",
        "prefix": "res://assets/chars/donald",
        "idle": "wait",
        "walk": "walk",
        "color": [0.15, 0.35, 0.85],
        "side": 0.0,
    },
    {
        "id": "pluto",
        "name": "Pluto",
        "scene": "the_burrrgh.tscn",
        "speed": 5.5,
        "paths": "__plutoPaths",
        "waypoints": "__plutoWaypoints",
        "model": "res://assets/chars/pluto.glb",
        "prefix": "res://assets/chars/pluto",
        "idle": "wait",
        "walk": "walk",
        "color": [0.85, 0.55, 0.15],
        "side": 0.0,
    },
    {
        "id": "goofy",
        "name": "Goofy",
        "scene": "goofy_speedway.tscn",
        "speed": 5.2,
        "paths": "__goofySpeedwayPaths",
        "waypoints": "__goofySpeedwayWaypoints",
        "model": "res://assets/chars/goofy.glb",
        "prefix": "res://assets/chars/goofy",
        "idle": "wait",
        "walk": "walk",
        "color": [0.9, 0.45, 0.1],
        "side": 0.0,
    },
    {
        "id": "chip",
        "name": "Chip",
        "scene": "acorn_acres.tscn",
        "speed": 3.0,
        "paths": "__chipPaths",
        "waypoints": "__chipWaypoints",
        "model": "res://assets/chars/chip.glb",
        "prefix": "res://assets/chars/chip",
        "idle": "wait",
        "walk": "walk",
        "color": [0.45, 0.28, 0.12],
        "side": 0.0,
    },
    {
        "id": "dale",
        "name": "Dale",
        "scene": "acorn_acres.tscn",
        "speed": 3.5,
        "paths": "__chipPaths",
        "waypoints": "__chipWaypoints",
        "model": "res://assets/chars/dale.glb",
        "prefix": "res://assets/chars/dale",
        "idle": "wait",
        "walk": "walk",
        "color": [0.75, 0.2, 0.15],
        "side": 3.0,
    },
)


def godot(point) -> list[float]:
    x, y, z = point
    return [float(x), float(z), float(-y)]


def main() -> None:
    text = SRC.read_text(encoding="utf-8")
    text = text.split("DaleOrbitDistanceOverride")[0]
    lines = [line for line in text.splitlines() if not line.startswith("from ") and not line.startswith("import ")]
    source = "\n".join(lines).replace("Point3", "")
    namespace: dict = {}
    exec(source, namespace)
    routes = []
    for cast in CAST:
        paths = namespace[cast["paths"]]
        waypoints = namespace[cast["waypoints"]]
        nodes = {}
        links = {}
        for key, value in paths.items():
            point = value[0]
            neighbors = value[1]
            if isinstance(neighbors, str):
                neighbors = (neighbors,)
            nodes[key] = godot(point)
            links[key] = list(neighbors)
        vias = {}
        for row in waypoints:
            start, end, _flag, points = row
            if not points:
                continue
            vias[f"{start}>{end}"] = [godot(point) for point in points]
        routes.append({
            "id": cast["id"],
            "name": cast["name"],
            "scene": cast["scene"],
            "speed": cast["speed"],
            "model": cast["model"],
            "prefix": cast["prefix"],
            "idle": cast["idle"],
            "walk": cast["walk"],
            "color": cast["color"],
            "side": cast["side"],
            "nodes": nodes,
            "links": links,
            "vias": vias,
        })
    OUT.write_text(json.dumps(routes), encoding="utf-8")
    print(f"wrote {OUT} characters={len(routes)}")


if __name__ == "__main__":
    main()
