"""The Toon's half of petting and calling a doodle, from the original game's own clips.

Toon.getScratchPetIval is petin, petloop and petend. Toon.getCallPetIval is callPet.
Run it with Panda's Python from the tools folder:  python doodles/export_moves.py
Then squeeze the new files:  godot --headless --path . -s tools/squeeze_anims.gd
"""
import sys
import types
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
_toontown = types.ModuleType("panda3d.toontown")
_toontown.DNAStorage = object
_toontown.loadDNAFile = lambda *_args, **_kwargs: None
sys.modules["panda3d.toontown"] = _toontown

from panda3d.core import Filename, getModelPath, loadPrcFileData

import export_dog_ears as ears
import export_toon_idle as idle

MOVES = (("petin", "phase_4"), ("petloop", "phase_4"), ("petend", "phase_4"), ("callPet", "phase_5.5"))


def main():
    loadPrcFileData("", "window-type none")
    loadPrcFileData("", "audio-library-name null")
    loadPrcFileData("", "default-model-extension .bam")
    idle.ASSETS = Filename.from_os_specific(r"G:\Toontown-Reimagined\Original Toontown Assets\Game Assets")
    getModelPath().prependDirectory(idle.ASSETS)
    for suffix, phase in MOVES:
        ending = "_%s.bam" % suffix
        for name, model, _neutral in idle.PARTS:
            idle.export_part(name, model, idle.anim_path(model, phase, ending), suffix)
        for code, prefix in ears.HEADS.items():
            try:
                ears.export_ears(code, prefix, suffix, phase, ending)
            except RuntimeError as error:
                print("skip", code, suffix, error, flush=True)


if __name__ == "__main__":
    main()
