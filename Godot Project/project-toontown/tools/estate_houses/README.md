# Estate houses

`houses.py` models the free cottage (six colour schemes, one per seat) and the houses sold in the
Cattlelog, all our own art. The front door stands at z = 7.15 on every house.

    python tools/estate_houses/build.py assets/estate/houses

This writes `estate_houses.glb` and `estate_houses.json`. `scenes/estate/estate_house.gd` stands the
right house on the lot; its `SHOP` list holds the names, prices and ids. Never reuse an id: saves and
visitors know a house by it. Open the Godot editor afterwards so it imports the model again.
