# Estate yard

`pieces.py` models every yard piece (own art) and `build.py` chooses where they go on the six estates.
`ground.json` is the measured ground: houses, garden plots, paths, trees, heights and the big fence.

    python tools/estate_yard/build.py assets/estate/yard

This writes `estate_yard.glb` and `estate_yard.json`. `scenes/estate/estate_yard.gd` puts them on the
ground when an estate loads. Open the Godot editor afterwards so it imports the model again.
