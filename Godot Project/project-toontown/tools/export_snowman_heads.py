"""Export the two snowman heads the Snowman cheesy effect puts on a Toon."""
from __future__ import annotations

import sys
import types
from pathlib import Path

_toontown = types.ModuleType("panda3d.toontown")
_toontown.DNAStorage = object
_toontown.loadDNAFile = lambda *_args, **_kwargs: None
sys.modules["panda3d.toontown"] = _toontown

from panda3d.core import Filename, Loader, NodePath, getModelPath, loadPrcFileData

from export_toontown_central import GltfWriter


ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT.parents[1] / "Original Toontown Assets" / "Game Assets"
OUT = ROOT / "assets" / "toons" / "effects"


def main() -> int:
    loadPrcFileData("", "model-cache-dir")
    getModelPath().prependDirectory(Filename.from_os_specific(str(ASSETS)))
    OUT.mkdir(parents=True, exist_ok=True)
    for size in ("short", "tall"):
        path = ASSETS / "phase_4" / "models" / "props" / f"tt_m_efx_snowmanHead_{size}.bam"
        node = Loader.getGlobalPtr().loadSync(Filename.from_os_specific(str(path)))
        if node is None:
            print("missing", path)
            return 1
        wrapper = NodePath(f"snowman_{size}")
        clone = NodePath(node).copyTo(wrapper)
        clone.ls()
        print(size, clone.getTightBounds())
        writer = GltfWriter()
        writer.add_node(wrapper, None)
        (OUT / f"snowman_{size}.glb").write_bytes(writer.pack(f"snowman_{size}"))
        print(size, "meshes", writer.mesh_count)
    return 0


if __name__ == "__main__":
    sys.exit(main())
