# Funny Farm playground

Builds the ground, terrace, fence and scenery, the plan `farm_playground.gd` reads, and the
treasure. It borrows the kit in `tools/pitchfork_place`. No extra Python packages needed:

    python build.py "<project>/assets/neighborhoods/funny_farm/playground_new"
    python treasure.py "<project>/assets/neighborhoods/funny_farm/playground_new"
    python places.py "<project>"

`places.py` prints anything that moved, and rewrites Oswald's walk. Let the editor import
the models afterwards.
