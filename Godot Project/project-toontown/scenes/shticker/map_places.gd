extends RefCounted

## Everything on the Shticker Book's map. The map is one painting, and this list says
## where each place, street and tunnel is painted. The book and the loading screen both
## read it. tools/worldmap/README.md has the steps for a new area.
## MiniGolf and the party grounds are not on the map.

## The size that every "at" and "size" below is measured in.
const SHEET := Vector2(1600.0, 1200.0)
## The Hideout in Cog Nation, for a Toon who has found it: a case in the grass by Chip 'n Dale's Park.
## It is not one of the AREAS, because nobody else should know about it.
const HIDEOUT := 20000
const HIDEOUT_NAME := "The Hideout"
const HIDEOUT_BOX := Rect2(1085.0, 1040.0, 104.0, 95.0)

## zone: the playground or Cog headquarters. at: the middle of its island.
## size: how wide it stands. box: the edges of its painting. ground: the color of the land around it.
## scenery: what grows nearby.
const AREAS: Array[Dictionary] = [
	{"zone": 2000, "name": "Toontown Central", "picture": "toontown_central", "at": Vector2(751, 624), "size": 342.0, "box": Rect2(580, 468, 342, 224), "ground": Color("8ed957"), "road": Color("f2b84b"), "scenery": "grove"},
	{"zone": 1000, "name": "Donald's Dock", "picture": "donalds_dock", "at": Vector2(1135, 620), "size": 310.0, "box": Rect2(980, 490, 310, 180), "ground": Color("f3dc92"), "road": Color("b87f48"), "scenery": "palms"},
	{"zone": 3000, "name": "The Brrrgh", "picture": "the_brrrgh", "at": Vector2(1140, 281), "size": 340.0, "box": Rect2(970, 130, 340, 215), "ground": Color("eef7ff"), "road": Color("8ed4f5"), "scenery": "pines"},
	{"zone": 4000, "name": "Minnie's Melodyland", "picture": "minnies_melodyland", "at": Vector2(810, 287), "size": 290.0, "box": Rect2(665, 150, 290, 200), "ground": Color("f7b4dc"), "road": Color("e2559f"), "scenery": "candy"},
	{"zone": 5000, "name": "Daisy Gardens", "picture": "daisy_gardens", "at": Vector2(720, 1017), "size": 276.0, "box": Rect2(582, 895, 276, 173), "ground": Color("a6e45c"), "road": Color("e98b3a"), "scenery": "grove"},
	{"zone": 9000, "name": "Donald's Dreamland", "picture": "donalds_dreamland", "at": Vector2(460, 286), "size": 300.0, "box": Rect2(310, 160, 300, 175), "ground": Color("a493ee"), "road": Color("6e52cf"), "scenery": "dream"},
	{"zone": 7000, "name": "Funny Farm", "picture": "funny_farm", "at": Vector2(228, 620), "size": 313.0, "box": Rect2(72, 475, 313, 210), "ground": Color("d8dc62"), "road": Color("c07a3c"), "scenery": "hay"},
	{"zone": 8000, "name": "Goofy Speedway", "picture": "goofy_speedway", "at": Vector2(485, 803), "size": 294.0, "box": Rect2(338, 688, 294, 154), "ground": Color("9ddc5e"), "road": Color("77758c"), "scenery": "grove"},
	{"zone": 6000, "name": "Chip 'n Dale's Park", "picture": "acorn_acres", "at": Vector2(1080, 1000), "size": 324.0, "box": Rect2(918, 845, 324, 227), "ground": Color("6fc34a"), "road": Color("a5703c"), "scenery": "firs"},
	{"zone": 19000, "name": "Acorn Acres", "picture": "acorn_oaks", "at": Vector2(1442, 601), "size": 235.0, "box": Rect2(1325, 470, 235, 202), "ground": Color("e3b44e"), "road": Color("c98f4a"), "scenery": "autumn"},
	{"zone": 11000, "name": "Sellbot HQ", "picture": "sellbot_hq", "at": Vector2(385, 1018), "size": 260.0, "box": Rect2(285, 855, 200, 260), "ground": Color("93809c"), "road": Color("5d5168"), "scenery": "rubble"},
	{"zone": 12000, "name": "Cashbot HQ", "picture": "cashbot_hq", "at": Vector2(168, 276), "size": 200.0, "box": Rect2(72, 150, 193, 200), "ground": Color("79937f"), "road": Color("4c6155"), "scenery": "rubble"},
	{"zone": 13000, "name": "Lawbot HQ", "picture": "lawbot_hq", "at": Vector2(1450, 248), "size": 235.0, "box": Rect2(1350, 88, 208, 247), "ground": Color("8390ba"), "road": Color("525d85"), "scenery": "rubble"},
	{"zone": 10000, "name": "Bossbot HQ", "picture": "bossbot_hq", "at": Vector2(1416, 950), "size": 268.0, "box": Rect2(1288, 782, 257, 268), "ground": Color("9c8464"), "road": Color("66503c"), "scenery": "rubble"},
	{"zone": 14000, "name": "Protobot HQ", "picture": "protobot_hq", "at": Vector2(157, 892), "size": 195.0, "box": Rect2(65, 770, 185, 195), "ground": Color("8fa3c4"), "road": Color("4c5f8c"), "scenery": "rubble"},
]

## from and to: the two ends. A road that is not finished goes to 0.
## streets: the street on each side of the tunnel. None means one tunnel between the two.
## zones: the same streets by number, so the map can mark the one the Toon is on.
## path: the corners of the zigzag, from one place to the other.
## gate: the foot of its tunnel, or the end of a road that is not finished.
const ROADS: Array[Dictionary] = [
	{"from": 2000, "to": 4000, "streets": ["Loopy Lane", "Alto Avenue"], "zones": [2200, 4100], "path": [Vector2(715, 515), Vector2(682, 462), Vector2(742, 440), Vector2(800, 415), Vector2(758, 340)], "gate": Vector2(742, 446)},
	{"from": 2000, "to": 1000, "streets": ["Punchline Place", "Barnacle Boulevard"], "zones": [2300, 1100], "path": [Vector2(900, 640), Vector2(940, 655), Vector2(955, 625), Vector2(985, 590)], "gate": Vector2(955, 626)},
	{"from": 2000, "to": 5000, "streets": ["Silly Street", "Elm Street"], "zones": [2100, 5100], "path": [Vector2(770, 685), Vector2(835, 752), Vector2(776, 780), Vector2(720, 822), Vector2(765, 905)], "gate": Vector2(776, 790)},
	{"from": 1000, "to": 5000, "streets": ["Seaweed Street", "Maple Street"], "zones": [1200, 5200], "path": [Vector2(1055, 672), Vector2(945, 755), Vector2(988, 815), Vector2(845, 950)], "gate": Vector2(988, 826)},
	{"from": 1000, "to": 3000, "streets": ["Lighthouse Lane", "Walrus Way"], "zones": [1300, 3100], "path": [Vector2(1125, 535), Vector2(1188, 468), Vector2(1135, 440), Vector2(1080, 415), Vector2(1135, 338)], "gate": Vector2(1135, 450)},
	{"from": 3000, "to": 4000, "streets": ["Sleet Street", "Baritone Boulevard"], "zones": [3200, 4200], "path": [Vector2(1040, 305), Vector2(1000, 325), Vector2(982, 300), Vector2(935, 305)], "gate": Vector2(982, 310)},
	{"from": 4000, "to": 9000, "streets": ["Tenor Terrace", "Lullaby Lane"], "zones": [4300, 9100], "path": [Vector2(700, 300), Vector2(655, 325), Vector2(628, 298), Vector2(590, 300)], "gate": Vector2(628, 308)},
	{"from": 9000, "to": 7000, "streets": ["Sleepy Street", "Barnyard Boulevard"], "zones": [9300, 7100], "path": [Vector2(425, 338), Vector2(460, 412), Vector2(386, 438), Vector2(325, 465), Vector2(300, 520)], "gate": Vector2(386, 446)},
	{"from": 9000, "to": 12000, "streets": ["Pajama Place"], "zones": [9200], "path": [Vector2(320, 325), Vector2(295, 300), Vector2(245, 312), Vector2(220, 300)], "gate": Vector2(295, 308)},
	{"from": 3000, "to": 13000, "streets": ["Polar Place"], "zones": [3300], "path": [Vector2(1290, 300), Vector2(1318, 300), Vector2(1370, 315)], "gate": Vector2(1318, 308)},
	{"from": 5000, "to": 11000, "streets": ["Oak Street"], "zones": [5300], "path": [Vector2(598, 1030), Vector2(575, 1038), Vector2(526, 1010), Vector2(470, 1045)], "gate": Vector2(526, 1020)},
	{"from": 7000, "to": 14000, "streets": ["Pitchfork Place"], "zones": [7300], "path": [Vector2(230, 688), Vector2(288, 742), Vector2(230, 762), Vector2(180, 775), Vector2(175, 840)], "gate": Vector2(230, 770)},
	{"from": 7000, "to": 0, "streets": ["Haywire Highway"], "zones": [7200], "path": [Vector2(125, 660), Vector2(75, 680), Vector2(73, 725)], "gate": Vector2(73, 735)},
	{"from": 2000, "to": 8000, "streets": [], "zones": [], "path": [Vector2(620, 662), Vector2(590, 690), Vector2(613, 712), Vector2(625, 745), Vector2(580, 760)], "gate": Vector2(613, 722)},
	{"from": 1000, "to": 6000, "streets": [], "zones": [], "path": [Vector2(1160, 672), Vector2(1205, 750), Vector2(1158, 780), Vector2(1110, 800), Vector2(1085, 885)], "gate": Vector2(1158, 786)},
	{"from": 1000, "to": 19000, "streets": ["Driftwood Drive", "Hickory Hollow"], "zones": [1400, 19100], "path": [Vector2(1240, 635), Vector2(1285, 655), Vector2(1303, 625), Vector2(1335, 595)], "gate": Vector2(1303, 630)},
	{"from": 19000, "to": 0, "streets": ["S'more Street"], "zones": [19200], "path": [Vector2(1410, 668), Vector2(1345, 705), Vector2(1380, 745)], "gate": Vector2(1382, 765)},
	{"from": 19000, "to": 0, "streets": ["Pancake Pass"], "zones": [19300], "path": [Vector2(1510, 668), Vector2(1555, 695), Vector2(1510, 738)], "gate": Vector2(1509, 758)},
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


## A road as closely spaced points.
static func open_road(road: Dictionary) -> PackedVector2Array:
	var shown := PackedVector2Array()
	var path: Array = road["path"]
	for index: int in path.size() - 1:
		var from: Vector2 = path[index]
		var to: Vector2 = path[index + 1]
		var steps := maxi(int(from.distance_to(to) / 3.0), 1)
		for step: int in steps:
			shown.append(from.lerp(to, float(step) / float(steps)))
	return shown


static func gate(road: Dictionary) -> Vector2:
	return road["gate"]


## Where to mark a playground, Cog headquarters or street. Vector2.INF when it is not on the map.
static func mark(zone: int) -> Vector2:
	if zone == HIDEOUT:
		return HIDEOUT_BOX.get_center() + Vector2(0.0, -24.0)
	# Cog Nation is a secret under Chip 'n Dale's Park, so the pin stays over the way in.
	if zone - posmod(zone, 1000) == 20000:
		return mark(6000)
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


## Where a place is painted, as a share of the sheet. room: how much of the land around it to add.
static func spot(row: Dictionary, room: float = 0.0) -> Rect2:
	var edges := (row["box"] as Rect2).grow(room)
	return Rect2(edges.position / SHEET, edges.size / SHEET)
