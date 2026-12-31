"""Bake the pose a lured Cog holds, suit?-lured.bam, for the three bodies and the Skelecogs.

export_street_cogs.py and export_factory_cogs.py bake the rest of a Cog's clips. This one was
missing. Run it with Panda3D's python, then tools/squeeze_anims.gd.
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import export_factory_cogs as factory

factory._shim_dll_directory()
factory._stub_toontown()

import export_street_cogs as suits
from panda3d.core import Filename, getModelPath, loadPrcFileData

ASSETS = Path(__file__).resolve().parents[3] / "Original Toontown Assets" / "Game Assets"


def main() -> int:
    loadPrcFileData("", "window-type none")
    loadPrcFileData("", "audio-library-name null")
    loadPrcFileData("", "model-cache-dir")
    root = Filename.from_os_specific(str(ASSETS))
    suits.ASSETS = ASSETS
    suits.toon_export.ASSETS = root
    getModelPath().prependDirectory(root)
    jobs = [(body, row[0], row[2], body) for body, row in suits.BODIES.items()]
    jobs += [(body, row[0], row[1], f"robot_{body}") for body, row in factory.ROBOTS.items()]
    for body, mesh, neutral_file, folder in jobs:
        model = suits.load_model(mesh)
        model.setTag("suit_body", body)
        saved, neutral = suits.pose_neutral(model, neutral_file)
        suits.BODIES_NEUTRAL[body] = neutral
        dest = suits.ANIMS / folder / "lured.walk"
        frames, rate = suits.bake_clip(model, saved, f"phase_5/models/char/suit{body.upper()}-lured.bam", dest)
        print(f"{folder} lured: {frames} frames @ {rate}", flush=True)
        model.removeNode()
    return 0


if __name__ == "__main__":
    sys.exit(main())
