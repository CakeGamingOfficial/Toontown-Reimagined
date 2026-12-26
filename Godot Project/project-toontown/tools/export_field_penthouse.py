"""Export the Field Office executive suite: the penthouse, its cage, the
paintings and the shared cogdo elevator."""
from __future__ import annotations

import sys
import types

_toontown = types.ModuleType("panda3d.toontown")
_toontown.DNAStorage = object
_toontown.loadDNAFile = lambda *_args, **_kwargs: None
sys.modules["panda3d.toontown"] = _toontown

from panda3d.core import getModelPath, loadPrcFileData

import export_minigames as games
import export_toon_idle as idle

PHASE = "phase_5/models/cogdominium/"


def tree(relative: str) -> None:
    model = games.load_model(relative)
    if model is None:
        print("missing", relative, flush=True)
        return
    print("--", relative, model.getTightBounds(), flush=True)
    model.ls()
    for node in model.findAllMatches("**/*loc*") + model.findAllMatches("**/*cage*") + model.findAllMatches("**/*elevator*"):
        print(" ", node.getName(), node.getPos(model), node.getHpr(model), node.getScale(model), flush=True)


def main() -> int:
    loadPrcFileData("", "window-type none")
    loadPrcFileData("", "audio-library-name null")
    getModelPath().prependDirectory(idle.ASSETS)
    games.OUT = games.ROOT / "assets" / "buildings" / "field_office"
    games.OUT.mkdir(parents=True, exist_ok=True)
    for name, model in (
        ("field_penthouse", "tt_m_ara_crg_penthouse.bam"),
        ("field_painting_mover", "tt_m_ara_crg_paintingMoverShaker.bam"),
        ("field_painting_eagle", "tt_m_ara_crg_paintingLegalEagle.bam"),
        ("field_elevator_in", "tt_m_ara_csa_elevatorB.bam"),
    ):
        tree(PHASE + model)
        games.scene(name, [(PHASE + model,)])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
