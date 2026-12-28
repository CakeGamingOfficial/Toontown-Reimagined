extends RefCounted

## Everything on the Shticker Book's map. The book, the loading screen and
## tools/worldmap/bake.gd all read this list, so a new area is one row in AREAS
## and one row in ROADS. tools/worldmap/README.md has the steps.

## The size that every "at" and "size" below is measured in.
const SHEET := Vector2(1600.0, 1200.0)
const PICTURES := "res://assets/gui/worldmap/"
## A place's picture is a square this much wider than its island, and the
## island's middle is at this share of the square.
const ROOM := 1.25
const MIDDLE := Vector2(0.5, 0.644)

## zone: the playground or Cog headquarters. at: the middle of its island.
## size: how wide it stands. ground: the color of the land around it.
## scenery: what grows nearby.
const AREAS: Array[Dictionary] = [
	{"zone": 2000, "name": "Toontown Central", "picture": "toontown_central", "at": Vector2(750, 600), "size": 270.0, "ground": Color("8ed957"), "road": Color("f2b84b"), "scenery": "grove"},
	{"zone": 1000, "name": "Donald's Dock", "picture": "donalds_dock", "at": Vector2(1130, 600), "size": 240.0, "ground": Color("f3dc92"), "road": Color("b87f48"), "scenery": "palms"},
	{"zone": 3000, "name": "The Brrrgh", "picture": "the_brrrgh", "at": Vector2(1140, 280), "size": 240.0, "ground": Color("eef7ff"), "road": Color("8ed4f5"), "scenery": "pines"},
	{"zone": 4000, "name": "Minnie's Melodyland", "picture": "minnies_melodyland", "at": Vector2(790, 285), "size": 236.0, "ground": Color("f7b4dc"), "road": Color("e2559f"), "scenery": "candy"},
	{"zone": 5000, "name": "Daisy Gardens", "picture": "daisy_gardens", "at": Vector2(745, 1000), "size": 238.0, "ground": Color("a6e45c"), "road": Color("e98b3a"), "scenery": "grove"},
	{"zone": 9000, "name": "Donald's Dreamland", "picture": "donalds_dreamland", "at": Vector2(440, 275), "size": 238.0, "ground": Color("a493ee"), "road": Color("6e52cf"), "scenery": "dream"},
	{"zone": 7000, "name": "Funny Farm", "picture": "funny_farm", "at": Vector2(235, 620), "size": 236.0, "ground": Color("d8dc62"), "road": Color("c07a3c"), "scenery": "hay"},
	{"zone": 8000, "name": "Goofy Speedway", "picture": "goofy_speedway", "at": Vector2(495, 800), "size": 190.0, "ground": Color("9ddc5e"), "road": Color("77758c"), "scenery": "grove"},
	{"zone": 6000, "name": "Chip 'n Dale's Park", "picture": "acorn_acres", "at": Vector2(1070, 945), "size": 214.0, "ground": Color("6fc34a"), "road": Color("a5703c"), "scenery": "firs"},
	{"zone": 19000, "name": "Acorn Acres", "picture": "acorn_oaks", "at": Vector2(1440, 610), "size": 190.0, "ground": Color("e3b44e"), "road": Color("c98f4a"), "scenery": "autumn"},
	{"zone": 17000, "name": "Chip 'n Dale's MiniGolf", "picture": "minigolf", "at": Vector2(1345, 1050), "size": 186.0, "ground": Color("93e066"), "road": Color("d9b56a"), "scenery": "grove"},
	{"zone": 11000, "name": "Sellbot HQ", "picture": "sellbot_hq", "at": Vector2(425, 1045), "size": 182.0, "ground": Color("93809c"), "road": Color("5d5168"), "scenery": "rubble"},
	{"zone": 12000, "name": "Cashbot HQ", "picture": "cashbot_hq", "at": Vector2(140, 315), "size": 178.0, "ground": Color("79937f"), "road": Color("4c6155"), "scenery": "rubble"},
	{"zone": 13000, "name": "Lawbot HQ", "picture": "lawbot_hq", "at": Vector2(1462, 315), "size": 178.0, "ground": Color("8390ba"), "road": Color("525d85"), "scenery": "rubble"},
	{"zone": 10000, "name": "Bossbot HQ", "picture": "bossbot_hq", "at": Vector2(1475, 890), "size": 180.0, "ground": Color("9c8464"), "road": Color("66503c"), "scenery": "rubble"},
	{"zone": 14000, "name": "Protobot HQ", "picture": "protobot_hq", "at": Vector2(165, 915), "size": 180.0, "ground": Color("8fa3c4"), "road": Color("4c5f8c"), "scenery": "rubble"},
]

## from and to: the two ends. A road that is not finished goes to 0.
## streets: the street on each side of the tunnel. None means one tunnel between the two.
## zones: the same streets by number, so the map can mark the one the Toon is on.
## path: the corners of the zigzag, from inside one place to inside the other.
const ROADS: Array[Dictionary] = [
	{"from": 2000, "to": 4000, "streets": ["Loopy Lane", "Alto Avenue"], "zones": [2200, 4100], "path": [Vector2(715, 520), Vector2(690, 470), Vector2(790, 430), Vector2(760, 360)]},
	{"from": 2000, "to": 1000, "streets": ["Punchline Place", "Barnacle Boulevard"], "zones": [2300, 1100], "path": [Vector2(870, 610), Vector2(925, 650), Vector2(960, 585), Vector2(1020, 610)]},
	{"from": 2000, "to": 5000, "streets": ["Silly Street", "Elm Street"], "zones": [2100, 5100], "path": [Vector2(770, 680), Vector2(840, 745), Vector2(735, 815), Vector2(765, 920)]},
	{"from": 1000, "to": 5000, "streets": ["Seaweed Street", "Maple Street"], "zones": [1200, 5200], "path": [Vector2(1065, 670), Vector2(950, 760), Vector2(990, 830), Vector2(830, 950)]},
	{"from": 1000, "to": 3000, "streets": ["Lighthouse Lane", "Walrus Way"], "zones": [1300, 3100], "path": [Vector2(1130, 520), Vector2(1190, 470), Vector2(1095, 425), Vector2(1140, 350)]},
	{"from": 3000, "to": 4000, "streets": ["Sleet Street", "Baritone Boulevard"], "zones": [3200, 4200], "path": [Vector2(1030, 300), Vector2(980, 330), Vector2(950, 280), Vector2(895, 310)]},
	{"from": 4000, "to": 9000, "streets": ["Tenor Terrace", "Lullaby Lane"], "zones": [4300, 9100], "path": [Vector2(680, 300), Vector2(640, 330), Vector2(600, 280), Vector2(550, 300)]},
	{"from": 9000, "to": 7000, "streets": ["Sleepy Street", "Barnyard Boulevard"], "zones": [9300, 7100], "path": [Vector2(420, 350), Vector2(450, 425), Vector2(330, 470), Vector2(300, 560)]},
	{"from": 9000, "to": 12000, "streets": ["Pajama Place"], "zones": [9200], "path": [Vector2(330, 300), Vector2(295, 330), Vector2(265, 285), Vector2(215, 315)]},
	{"from": 3000, "to": 13000, "streets": ["Polar Place"], "zones": [3300], "path": [Vector2(1250, 300), Vector2(1295, 335), Vector2(1325, 285), Vector2(1385, 320)]},
	{"from": 5000, "to": 11000, "streets": ["Oak Street"], "zones": [5300], "path": [Vector2(640, 1015), Vector2(595, 1050), Vector2(560, 1000), Vector2(505, 1035)]},
	{"from": 7000, "to": 14000, "streets": ["Pitchfork Place"], "zones": [7300], "path": [Vector2(230, 690), Vector2(290, 735), Vector2(185, 775), Vector2(180, 860)]},
	{"from": 7000, "to": 0, "streets": ["Haywire Highway"], "zones": [7200], "path": [Vector2(140, 655), Vector2(80, 680), Vector2(75, 730)]},
	{"from": 2000, "to": 8000, "streets": [], "zones": [], "path": [Vector2(660, 660), Vector2(605, 680), Vector2(630, 735), Vector2(565, 765)]},
	{"from": 1000, "to": 6000, "streets": [], "zones": [], "path": [Vector2(1160, 680), Vector2(1200, 750), Vector2(1105, 800), Vector2(1085, 880)]},
	{"from": 1000, "to": 19000, "streets": ["Driftwood Drive", "Hickory Hollow"], "zones": [1400, 19100], "path": [Vector2(1235, 625), Vector2(1285, 655), Vector2(1305, 600), Vector2(1360, 625)]},
	{"from": 19000, "to": 0, "streets": ["S'more Street"], "zones": [19200], "path": [Vector2(1410, 660), Vector2(1350, 700), Vector2(1380, 755)]},
	{"from": 19000, "to": 0, "streets": ["Pancake Pass"], "zones": [19300], "path": [Vector2(1500, 650), Vector2(1548, 690), Vector2(1500, 735)]},
	{"from": 6000, "to": 17000, "streets": [], "zones": [], "path": [Vector2(1165, 965), Vector2(1200, 1015), Vector2(1235, 985), Vector2(1265, 1030)]},
	{"from": 17000, "to": 10000, "streets": [], "zones": [], "path": [Vector2(1425, 1055), Vector2(1520, 1030), Vector2(1485, 985), Vector2(1500, 930)]},
]


## The sea, the river and the ponds: from x, y to x, y, and how wide.
const WATERS: Array[Array] = [
	[1270.0, 455.0, 1660.0, 445.0, 50.0],
	[1236.0, 600.0, 1272.0, 470.0, 32.0],
	[465.0, 590.0, 545.0, 575.0, 34.0],
	[930.0, 1112.0, 1010.0, 1120.0, 22.0],
]


static func area(zone: int) -> Dictionary:
	for row: Dictionary in AREAS:
		if int(row["zone"]) == zone:
			return row
	return {}


static func is_place(picture: String) -> bool:
	for row: Dictionary in AREAS:
		if String(row["picture"]) == picture:
			return true
	return false


## A road as closely spaced points, without the parts under the two places.
static func open_road(road: Dictionary) -> PackedVector2Array:
	var shown := PackedVector2Array()
	var path: Array = road["path"]
	for index: int in path.size() - 1:
		var from: Vector2 = path[index]
		var to: Vector2 = path[index + 1]
		var steps := maxi(int(from.distance_to(to) / 3.0), 1)
		for step: int in steps:
			var point := from.lerp(to, float(step) / float(steps))
			if not _on_place(int(road["from"]), point) and not _on_place(int(road["to"]), point):
				shown.append(point)
	return shown


static func _on_place(zone: int, point: Vector2) -> bool:
	var row := area(zone)
	if row.is_empty():
		return false
	var wide := float(row["size"])
	return ((point - (row["at"] as Vector2)) * Vector2(1.0, 1.5)).length() < wide * 0.47


## The tunnel's place on a road, or the end of a road that is not finished.
static func gate(road: Dictionary) -> Vector2:
	var shown := open_road(road)
	if shown.is_empty():
		return (road["path"] as Array)[0]
	return shown[int((shown.size() - 1) * (0.5 if int(road["to"]) != 0 else 1.0))]


## Where to mark a playground, Cog headquarters or street. Vector2.INF when it is not on the map.
static func mark(zone: int) -> Vector2:
	for road: Dictionary in ROADS:
		var side := (road["zones"] as Array).find(zone - posmod(zone, 100))
		var shown := open_road(road)
		if side < 0 or shown.is_empty():
			continue
		if (road["zones"] as Array).size() == 1:
			return shown[int(shown.size() * 0.28)]
		return shown[int(shown.size() * (0.22 if side == 0 else 0.78))]
	var row := area(zone - posmod(zone, 1000))
	if row.is_empty():
		return Vector2.INF
	return (row["at"] as Vector2) + Vector2(0.0, float(row["size"]) * 0.12)


## Where a place's picture goes, as a share of the sheet.
static func picture_rect(row: Dictionary) -> Rect2:
	var side := float(row["size"]) * ROOM
	var at: Vector2 = row["at"]
	return Rect2((at - MIDDLE * side) / SHEET, Vector2(side, side) / SHEET)


## The part of a picture's place that answers the mouse, as a share of the sheet.
static func spot(row: Dictionary) -> Rect2:
	var wide := float(row["size"])
	var at: Vector2 = row["at"]
	return Rect2((at - Vector2(wide * 0.46, wide * 0.52)) / SHEET, Vector2(wide * 0.92, wide * 0.84) / SHEET)
