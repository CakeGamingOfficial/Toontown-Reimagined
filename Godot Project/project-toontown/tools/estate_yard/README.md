# Estate yard

`pieces.py` models every yard piece (own art) and `build.py` chooses where they go on the Toon Estate.
All six Toons on an account share one yard, with a house, garden and mailbox each. The playground,
campfire, lookout, doodle park, wishing garden and picnic go on the open ground between them.
`ground.json` is the measured ground: houses, garden plots, paths, trees, heights and the big fence.

    python tools/estate_yard/build.py assets/estate/yard

This writes `estate_yard.glb` and `estate_yard.json`. `scenes/estate/estate_yard.gd` puts them on the
ground when an estate loads. Open the Godot editor afterwards so it imports the model again.

The JSON also has what `scenes/estate/estate_family.gd` needs for the Toons nobody is playing:

- `walk`: a grid of the ground, two units a square. `#` is blocked, `.` is grass and `+` is trail.
- `do`: what there is to do, as `[act, x, z, facing, seat]`. A seat of -1 is for anybody.
