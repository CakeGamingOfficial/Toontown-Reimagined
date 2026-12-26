# Pitchfork Place

Builds the street, its 36 shops and their rooms. Run in a scratch folder with Python (no extra packages needed):

    python shops.py out/shops
    python street.py out "<project>/assets/neighborhoods/funny_farm/haywire"
    python rooms.py out/rooms t_shops.json t_table.json out/pitchfork_street.json
    python flood.py

`t_shops.json` and `t_table.json` are copies of `assets/interiors/shops/shops.json` and
`assets/interiors/farm_shops/farm_shops.json`; the rooms add their rows to them.
`flood.py` prints any place where a Toon could walk out of the street.
Copy the results into `assets/`, then let the editor import them.
