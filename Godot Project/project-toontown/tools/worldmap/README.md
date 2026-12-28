# The Shticker Book's map

`scenes/shticker/map_places.gd` is the list the book, the loading screen and these tools share.

To add an area:

1. Write a function for it in `places.py`: a little model about two units wide, front toward -y.
   Lay it out like the real playground. `gate`, `bowl`, `tent`, `party`, `trolley` and `hq` are ready made.
2. Add a row to `AREAS` (zone, name, picture, where, how wide, colors, scenery).
3. Add a row to `ROADS` with its streets and the corners of its zigzag. `WATERS` holds the sea and ponds.
4. Build the models: `python tools/worldmap/places.py WORK`
5. In a running game, add `tools/worldmap/bake.gd` to the tree, then call
   `shoot(WORK, WORK, names)` and `shoot_land(WORK)`.
6. `python tools/worldmap/paint.py WORK assets/gui/worldmap`, then let the editor import the pictures.

An area only gets its clouds lifted when `ToonTasks.has_visited` knows its zone, and only takes
Toons there when `ToonTasks.has_teleport` says so.
