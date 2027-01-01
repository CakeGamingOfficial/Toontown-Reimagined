# Estate rooms

The inside of each estate house, to match the outside. All our own art.

    python tools/estate_rooms/patterns.py assets/estate/rooms/tex
    python tools/estate_rooms/build.py assets/estate/rooms

`patterns.py` draws the wallpaper, border, panelling, floor and trim. `rooms.py` models the trim,
ceilings, archways and the furniture each house comes with, and `build.py` writes `estate_rooms.glb`.
The room's walls are still those of `house_interior.glb`, so saved furniture and windows stay put.
The second storey and its stairs are modelled here too; `scenes/interiors/house_upstairs.gd` builds its
walls and floors.
`scenes/interiors/house_rooms.gd` puts it all in place. Open the Godot editor afterwards so it imports
the model and pictures again.
