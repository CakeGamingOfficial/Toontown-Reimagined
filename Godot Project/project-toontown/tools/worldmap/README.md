# The Shticker Book's map

The map is one painting, 1600 x 1200. `assets/gui/worldmap/land.webp` is the book's copy and
`whole.jpg` is the loading screen's. They are the same picture.
`scenes/shticker/map_places.gd` says where everything is painted on it.

To add an area:

1. Paint it and its road into both copies.
2. Add a row to `AREAS`: zone, name, `box` (the edges of its painting), `at` and `size`
   (the middle and width of the round picture on the loading screen).
3. Add a row to `ROADS` with its streets, the corners of its road, and the foot of its tunnel.

An area only gets its clouds lifted when `ToonTasks.has_visited` knows its zone, and only takes
Toons there when `ToonTasks.has_teleport` says so. `clouds.py` paints the clouds.

`places.py`, `bake.gd`, `paint.py` and the small pictures in `assets/gui/worldmap` made the
drawn map before this one. Nothing in the game uses them now.
