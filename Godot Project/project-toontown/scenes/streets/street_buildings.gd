extends Node

## DistributedBuildingMgr for one street. CogdoPopFactor is 1.5, so the
## classic 18 percent of takeover blocks becomes 27, and bmin and bmax grow
## the same way. Half of that quota, truncated, is Field Offices.
## Toontown Central streets still stop at the raised bmax. Welcome Valley
## never has one. A street cog walks to a shop and takes it. Clients only
## play the drop the server started.

const _PLACES := preload("res://scenes/buildings/boss_places.gd")
const _RULES := preload("res://scenes/buildings/building_rules.gd")
const _COG_LEVELS := preload("res://scenes/cogs/cog_levels.gd")
const _CORP := preload("res://assets/buildings/cog/corp.glb")
const _LEGAL := preload("res://assets/buildings/cog/legal.glb")
const _MONEY := preload("res://assets/buildings/cog/money.glb")
const _SALES := preload("res://assets/buildings/cog/sales.glb")
const _PROTO := preload("res://assets/buildings/cog/proto.glb")
const _ELEVATOR := preload("res://assets/buildings/cog/elevator.glb")
const _SIGN := preload("res://assets/buildings/cog/suit_sign.glb")
## The metal nameplate on the four original one-department buildings and every Field Office.
## The Protobot and shared buildings keep their own signs.
const _NAMEPLATE := preload("res://assets/buildings/cog/cog_nameplate.glb")
const _NAMEPLATE_TRACKS := ["c", "l", "m", "s"]
## The flats beside every Cog building and Field Office: five heights of riveted steel.
const _WALLS := preload("res://assets/buildings/multi/suit_walls_multi.glb")
const _SUIT_DOOR := preload("res://assets/buildings/cog/suit_door.glb")
const _OFFICE_WALLS := preload("res://scenes/streets/office_walls.gd")
## How far an office stands out from the front of the shop. Right in line with it, the walls and
## trees of the next lots came through the front.
const _OFFICE_OUT := 1.6
## Each department has its own Field Office, as wide as its own elevator.
const _FIELD: Dictionary = {
	"s": "res://assets/buildings/field_office/field_office_s_slim.glb",
	"m": "res://assets/buildings/field_office/field_office_m_slim.glb",
	"l": "res://assets/buildings/field_office/field_office_l_slim.glb",
	"c": "res://assets/buildings/field_office/field_office_c_slim.glb",
	"p": "res://assets/buildings/field_office/field_office_p_slim.glb",
}
const _FIELD_LIFTS: Dictionary = {
	"s": "res://assets/buildings/field_office/field_lift_s.glb",
	"m": "res://assets/buildings/field_office/field_lift_m.glb",
	"l": "res://assets/buildings/field_office/field_lift_l.glb",
	"c": "res://assets/buildings/field_office/field_lift_c.glb",
	"p": "res://assets/buildings/field_office/field_lift_p.glb",
}
## The stars on a Field Office's nameplate: one to five of them, this big and this far apart.
const _STAR := preload("res://assets/buildings/boss/critic_star.glb")
const _STAR_SIZE := 2.3
const _STAR_GAP := 2.2
## The star's own picture is a dark brass. These turn it into bronze, silver and gold.
const _STAR_TINT: Array[Color] = [Color(1.42, 0.98, 0.82), Color(1.6, 1.95, 3.25), Color(1.55, 1.4, 0.95)]
## The same row on the back wall inside the elevator, over the Toons' heads.
const _LIFT_STARS := Vector3(0.0, 5.8, 7.7)
const _LIFT_STARS_SIZE := 0.68
## Buildings shared by several departments. The Cogs take shops with them on their own,
## and ~spawnbuilding makes one too. The key is the departments in _DEPTS order,
## with the Protobots first. All of them are modular towers: one shared middle with
## a wing for each department joined to its sides. The tall one has room for four.
## "smlc" and "clms" are the same building. "pclms" has all five inside and shows four of them.
const _MIXED := {
	"cl": "res://assets/buildings/multi/modular-lawbot-bossbot.glb",
	"cm": "res://assets/buildings/multi/modular-cashbot-bossbot.glb",
	"cs": "res://assets/buildings/multi/modular-sellbot-bossbot.glb",
	"lm": "res://assets/buildings/multi/modular-cashbot-lawbot.glb",
	"ls": "res://assets/buildings/multi/modular-sellbot-lawbot.glb",
	"ms": "res://assets/buildings/multi/modular-sellbot-cashbot.glb",
	"clms": "res://assets/buildings/multi/modular-sellbot-cashbot-lawbot-bossbot.glb",
	"pc": "res://assets/buildings/multi/modular-bossbot-protobot.glb",
	"pl": "res://assets/buildings/multi/modular-lawbot-protobot.glb",
	"pm": "res://assets/buildings/multi/modular-cashbot-protobot.glb",
	"ps": "res://assets/buildings/multi/modular-sellbot-protobot.glb",
	"smlc": "res://assets/buildings/multi/modular-sellbot-cashbot-lawbot-bossbot.glb",
	"plms": "res://assets/buildings/multi/modular-sellbot-cashbot-lawbot-protobot.glb",
	"pcms": "res://assets/buildings/multi/modular-sellbot-cashbot-bossbot-protobot.glb",
	"pcls": "res://assets/buildings/multi/modular-sellbot-lawbot-bossbot-protobot.glb",
	"pclm": "res://assets/buildings/multi/modular-cashbot-lawbot-bossbot-protobot.glb",
	"pclms": "res://assets/buildings/multi/modular-sellbot-cashbot-lawbot-protobot.glb",
	"lms": "res://assets/buildings/multi/modular-sellbot-cashbot.glb",
	"cms": "res://assets/buildings/multi/modular-sellbot-cashbot.glb",
	"pms": "res://assets/buildings/multi/modular-sellbot-cashbot.glb",
	"cls": "res://assets/buildings/multi/modular-sellbot-lawbot.glb",
	"pls": "res://assets/buildings/multi/modular-sellbot-lawbot.glb",
	"pcs": "res://assets/buildings/multi/modular-sellbot-bossbot.glb",
	"clm": "res://assets/buildings/multi/modular-cashbot-lawbot.glb",
	"plm": "res://assets/buildings/multi/modular-cashbot-lawbot.glb",
	"pcm": "res://assets/buildings/multi/modular-cashbot-bossbot.glb",
	"pcl": "res://assets/buildings/multi/modular-lawbot-bossbot.glb",
}
## A building with three departments is a pair with the third one's wing on its roof.
## tools/build_shared_wings.py makes the wings.
const _TOP_WINGS := {
	"lms": "res://assets/buildings/multi/wing-lawbot.glb",
	"cms": "res://assets/buildings/multi/wing-bossbot.glb",
	"pms": "res://assets/buildings/multi/wing-protobot.glb",
	"cls": "res://assets/buildings/multi/wing-bossbot.glb",
	"pls": "res://assets/buildings/multi/wing-protobot.glb",
	"pcs": "res://assets/buildings/multi/wing-protobot.glb",
	"clm": "res://assets/buildings/multi/wing-bossbot.glb",
	"plm": "res://assets/buildings/multi/wing-protobot.glb",
	"pcm": "res://assets/buildings/multi/wing-protobot.glb",
	"pcl": "res://assets/buildings/multi/wing-protobot.glb",
}
## Where that wing stands, in model units: sunk into the roof, and a little wider than at the side.
const _TOP_WING_AT := Vector3(0.0, 13.3, 0.35)
const _TOP_WING_SIZE := Vector3(1.3, 0.92, 0.85)
const _MIXED_LIGHTS := preload("res://scenes/buildings/cog_elevator_floor_lights.gd")
## The models are built at about a third of street size.
const _MIXED_TALL := 3.0
const _MIXED_THIN := 0.75
## The eyes and the sign sit within this far of the middle, in model units. The
## sides beyond it are what gives way on a tight lot, never closer than the second.
const _MIXED_KEEP := 3.0
const _MIXED_LEAST := 3.4
## A cog tower before its lot squeezes it, and how deep the space it needs is.
const _TOWER_WIDE := 30.0
const _TOWER_DEEP := 12.0
## Eyes_Look_Around, copied from the four-department model. The two-department models
## have the same pupil nodes but were exported without the clip.
const _EYE_TIMES: Array[float] = [0.0, 0.35, 0.75, 1.3, 1.65, 2.12, 2.48, 2.92, 3.3, 4.0]
const _EYE_LENGTH := 4.0
## Which look each time above holds: 0 ahead, 1 and 2 to the sides, 3 up.
const _EYE_LOOKS: Array[int] = [0, 0, 1, 1, 0, 2, 2, 3, 0, 0]
const _EYE_UPPER: Array[Quaternion] = [
	Quaternion(0.0, 0.0, 0.0, 1.0),
	Quaternion(0.0347, -0.1131, 0.004, 0.993),
	Quaternion(0.0434, 0.1044, -0.0046, 0.9936),
	Quaternion(-0.0436, 0.0262, 0.0011, 0.9987),
]
const _EYE_LOWER: Array[Quaternion] = [
	Quaternion(0.0, 0.0, 0.0, 1.0),
	Quaternion(0.0243, -0.0861, 0.0021, 0.996),
	Quaternion(0.0304, 0.0795, -0.0024, 0.9964),
	Quaternion(-0.0305, 0.0199, 0.0006, 0.9993),
]
## Model units. Without it the Sellbot and Lawbot pupils sink into the lens
## when they look to the side.
const _EYE_LIFT := 0.04
## How far the wings sit behind the elevator, in street units. The
## flats beside the lot are only 1 to 3 behind it, so they cut through the wings.
const _MODULAR_WINGS := 2.3
## The dark stone under a shared building, in the model's own size.
const _BASE_DEEP := 0.4
const _BASE_COLOR := Color(0.2, 0.22, 0.27)
const _CORP_ICON := preload("res://assets/gui/cogs/CorpIcon.png")
const _LEGAL_ICON := preload("res://assets/gui/cogs/LegalIcon.png")
const _MONEY_ICON := preload("res://assets/gui/cogs/MoneyIcon.png")
const _SALES_ICON := preload("res://assets/gui/cogs/SalesIcon.png")
const _PROTO_ICON := preload("res://assets/gui/cogs/ProtoIcon.png")
const _SUITS := preload("res://scenes/streets/street_suits.gd")
const _CAMERA_WALL := preload("res://scenes/playgrounds/camera_wall.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")

const _DEPTS: PackedStringArray = ["c", "l", "m", "s"]
const _PCT := 27
## The Field Offices Toons can go into, by department. One whose letter isn't here still
## shows up on the street, but stays shut.
const OPEN_FIELD_OFFICES := "smlcp"
## How many of the ordinary Cog buildings are shared by several departments: one in four, on
## top of the ones building_rules.gd always keeps in each district.
const SHARED_ODDS := 0.25
## How often a shared building has two, three, four or five departments, out of a hundred.
const _SHARED_SIZES := {2: 45, 3: 30, 4: 15, 5: 10}
const _POP := 1.5
## SuitBuildingInfo floor range, indexed by suit level minus one.
const _FLOORS: Array[Vector2i] = [
	Vector2i(1, 1), Vector2i(1, 2), Vector2i(1, 3), Vector2i(2, 3), Vector2i(2, 4),
	Vector2i(3, 4), Vector2i(3, 5), Vector2i(4, 5), Vector2i(5, 5),
]
const _NAMES := {"c": "Bossbot", "l": "Lawbot", "m": "Cashbot", "s": "Sellbot", "p": "Protobot"}
## What each department puts after a shop's name. A building shared by departments is "Inc."
const _ENDINGS := {"c": "Corp.", "l": "LLP", "m": "Trust", "s": "Co.", "p": "Labs"}
const _LIGHT_OFF := Color(0.5, 0.5, 0.5)
const _LIGHT_ON := Color(1.0, 1.0, 1.0)
## ElevatorUtils.getLeftClosePoint for a normal elevator. Open is the origin.
const _DOOR_SLIDE := 3.5
## Where the shop name goes on a shared building's plaque, in model units: its
## center on the wall, then the width and height the words can fill.
const _MODULAR_PANEL := [Vector3(0.0, 4.2, 3.86), Vector2(3.4, 0.68)]
## The plaque in every elevator and room of a Cog building, except a Field Office. It has the
## badges of all five departments, and the ones who are in the building light up. The model
## has a face for each number of badges, and says where each one goes and how big it is.
# Kept loaded. Reading one from the disk took 60 ms, and every new building did it again.
const _DEPT_PLAQUE := preload("res://assets/buildings/cog/cog-department-plaque.glb")
const _DEPT_PLAQUE_WIDE := preload("res://assets/buildings/cog/cog-department-plaque-horizontal.glb")
## Which badge comes first on the plaque.
const _BADGE_ORDER := "smlcp"
static var _glow_art: GradientTexture2D
const _BADGE_OUT := Color(0.2, 0.22, 0.26)
const _BADGE_LIT := Color(1.18, 1.18, 1.18)
const _BADGE_GLOWS := {
	"s": Color(1.0, 0.36, 0.42), "m": Color(0.35, 1.0, 0.5), "l": Color(0.4, 0.68, 1.0),
	"c": Color(1.0, 0.66, 0.28), "p": Color(0.3, 0.85, 1.0),
}
## Pictures of the finished plaques for the map. tools/build_shared_emblems.py makes them.
const _MIXED_EMBLEMS := {
	"cl": "res://assets/buildings/multi/emblems/lawbot-bossbot-emblem.png",
	"cm": "res://assets/buildings/multi/emblems/cashbot-bossbot-emblem.png",
	"cs": "res://assets/buildings/multi/emblems/sellbot-bossbot-emblem.png",
	"lm": "res://assets/buildings/multi/emblems/cashbot-lawbot-emblem.png",
	"ls": "res://assets/buildings/multi/emblems/sellbot-lawbot-emblem.png",
	"ms": "res://assets/buildings/multi/emblems/sellbot-cashbot-emblem.png",
	"clms": "res://assets/buildings/multi/emblems/four-department-emblem.png",
	"pc": "res://assets/buildings/multi/emblems/bossbot-protobot-emblem.png",
	"pl": "res://assets/buildings/multi/emblems/lawbot-protobot-emblem.png",
	"pm": "res://assets/buildings/multi/emblems/cashbot-protobot-emblem.png",
	"ps": "res://assets/buildings/multi/emblems/sellbot-protobot-emblem.png",
	"smlc": "res://assets/buildings/multi/emblems/four-department-emblem.png",
	"plms": "res://assets/buildings/multi/emblems/sellbot-cashbot-lawbot-protobot-emblem.png",
	"pcms": "res://assets/buildings/multi/emblems/sellbot-cashbot-bossbot-protobot-emblem.png",
	"pcls": "res://assets/buildings/multi/emblems/sellbot-lawbot-bossbot-protobot-emblem.png",
	"pclm": "res://assets/buildings/multi/emblems/cashbot-lawbot-bossbot-protobot-emblem.png",
	"pclms": "res://assets/buildings/multi/emblems/five-department-emblem.png",
	"lms": "res://assets/buildings/multi/emblems/sellbot-cashbot-lawbot-emblem.png",
	"cms": "res://assets/buildings/multi/emblems/sellbot-cashbot-bossbot-emblem.png",
	"pms": "res://assets/buildings/multi/emblems/sellbot-cashbot-protobot-emblem.png",
	"cls": "res://assets/buildings/multi/emblems/sellbot-lawbot-bossbot-emblem.png",
	"pls": "res://assets/buildings/multi/emblems/sellbot-lawbot-protobot-emblem.png",
	"pcs": "res://assets/buildings/multi/emblems/sellbot-bossbot-protobot-emblem.png",
	"clm": "res://assets/buildings/multi/emblems/cashbot-lawbot-bossbot-emblem.png",
	"plm": "res://assets/buildings/multi/emblems/cashbot-lawbot-protobot-emblem.png",
	"pcm": "res://assets/buildings/multi/emblems/cashbot-bossbot-protobot-emblem.png",
	"pcl": "res://assets/buildings/multi/emblems/lawbot-bossbot-protobot-emblem.png",
}
## The plaque hangs over the lowest row of windows: its center and size.
const _MODULAR_PLAQUE := [Vector3(0.0, 4.5, 3.83), Vector2(4.0, 1.9)]
## The eyes face the sidewalk. A paper card pushed the wrong way sits inside the wall.
const _SHOW := preload("res://scenes/streets/building_show.gd")
const _SAFE := preload("res://scenes/streets/safe_spot.gd")
const _DROP_SFX := "res://assets/buildings/cog/audio/cogbldg_drop.ogg"
const _LAND_SFX := "res://assets/buildings/cog/audio/cogbldg_land.ogg"
const _SETTLE_SFX := "res://assets/buildings/cog/audio/cogbldg_settle.ogg"
## loadAnimToToonSfx. The toons take the building back.
const _WEAKEN_SFX := "res://assets/buildings/cog/audio/cogbldg_weaken.ogg"
const _GROW_SFX := "res://assets/buildings/cog/audio/toonbldg_grow.ogg"
const _TOON_SETTLE_SFX := "res://assets/buildings/cog/audio/toonbldg_settle.ogg"
## animToToon waits half of the 8 seconds before the shop grows.
const _GROW_AT := 4.0
## animToSuit. The building falls for 85 percent of the 8 second takeover, from 125 units up.
const _DROP_TIME := 6.8
const _TOTAL_TIME := 8.0
const _INIT_HEIGHT := 125.0

static var _wall_source: Node3D
static var _door_source: Node3D

var json_path := ""
var street_slug := ""
var visuals := true
var district_id := -1

var _landmarks: Dictionary = {}
var _shown: Dictionary = {}
static var _leaf_shader: Shader
## Fronts already narrowed, so the same building on the same lot is worked out once.
static var _slim_fronts := {}
## Models already read from the disk. Dropping one meant reading it again for the next building.
static var _kept: Dictionary[String, PackedScene] = {}
static var _bulb_paints: Dictionary[String, StandardMaterial3D] = {}
var _actors: Dictionary = {}
var _active: Dictionary = {}
var _held_back: Array[Array] = []
## Buildings being put together out of sight while their shops empty, a piece each frame.
var _making: Dictionary[int, Dictionary] = {}
var _heard: Dictionary = {}
var _heard_back := {}
## The smoke, sparks and confetti of each building that is landing or giving out.
var _shows: Dictionary = {}
var _data: Dictionary = {}
var _sig := ""


static func attach(host: Node3D) -> void:
	if Engine.is_editor_hint() or host.get_node_or_null("StreetBuildings") != null:
		return
	var base := host.scene_file_path.get_file().get_basename()
	if not _SUITS.STREETS.has(base):
		return
	var path := str(_SUITS.STREETS[base]).replace("_suits.json", "_buildings.json")
	if not FileAccess.file_exists(path):
		return
	var script := load("res://scenes/streets/street_buildings.gd") as GDScript
	var node := script.new() as Node
	node.name = "StreetBuildings"
	node.set("json_path", path)
	node.set("street_slug", base)
	host.add_child(node)
	preload("res://scenes/streets/street_props.gd").attach(host)


static func target_count(block_count: int, bmin: int, bmax: int) -> int:
	var low := int(0.5 + _POP * float(bmin))
	var high := int(0.5 + _POP * float(bmax))
	var wanted := int(float(block_count) * float(_PCT) / 100.0)
	return clampi(wanted, low, mini(high, block_count))


## assignInitialSuitBuildings. int(wanted * CogdoRatio) of the quota are field offices.
## CogdoRatio defaults to one half.
static func cogdo_quota(total: int) -> int:
	return int(float(total) * 0.5)


## A summoned takeover. The nearest shop still open goes, with the floors that a Cog of this
## type brings to this street. Empty when every shop is taken.
func shop_near(near: Vector3, track: String, cog_type: int) -> Dictionary:
	var used := {}
	for item: Variant in ToonNet.latest("buildings:%d:%s" % [district_id, street_slug]).get("rows", []):
		if item is Dictionary:
			used[int((item as Dictionary).get("block", 0))] = true
	var best: Dictionary = {}
	var least := INF
	for block: Dictionary in _PLACES.free_blocks(street_slug, _data.get("blocks", [])):
		var pos: Array = block.get("pos", [])
		if pos.size() < 3 or used.has(int(block.get("block", 0))):
			continue
		var away := Vector2(float(pos[0]) - near.x, float(pos[2]) - near.z).length()
		if away < least:
			least = away
			best = block
	if best.is_empty():
		return {}
	# pickLevelTypeAndTrack. The street's level, as near as this Cog can be to it.
	var levels: Array = _data.get("levels", [])
	var level := cog_type if levels.is_empty() else int(levels.pick_random())
	level = _COG_LEVELS.fit(cog_type, level)
	# doBuildingTakeover uses the level itself here, one step harder than a Cog who walks in.
	return {
		"block": int(best.get("block", 0)),
		"track": track,
		"difficulty": takeover_index(level),
		"floors": floors_for(level),
		"title": String(best.get("title", "")),
	}


## A Field Office's stars, or 0 for any other building. One saved before offices had stars
## has the fewest its playground can have.
static func office_stars(row: Dictionary, zone: int) -> int:
	if not bool(row.get("cogdo", false)):
		return 0
	var stars := int(row.get("office_stars", 0))
	return clampi(stars if stars > 0 else _RULES.hood_stars(zone).x, 1, _RULES.MAX_STARS)


## A Field Office that Toons can't go into yet.
static func office_shut(row: Dictionary) -> bool:
	return bool(row.get("cogdo", false)) and not OPEN_FIELD_OFFICES.contains(String(row.get("track", "s")))


## The Cog who starts a Field Office is one level above the street's strongest.
static func office_level(levels: Array) -> int:
	var top := 0
	for level: Variant in levels:
		top = maxi(top, int(level))
	return top + 1


## How many departments the next ordinary Cog building has.
static func shared_size() -> int:
	if randf() >= SHARED_ODDS:
		return 1
	var roll := randi() % 100
	for count: int in _SHARED_SIZES:
		roll -= int(_SHARED_SIZES[count])
		if roll < 0:
			return count
	return 2


## Which departments share a building with this one, picked by how common they are on the
## street. Empty when it keeps the building to itself.
static func shared_mix(track: String, shares: Array, size: int) -> String:
	if size < 2:
		return ""
	var letters: PackedStringArray = [track]
	var left := shares.duplicate()
	while true:
		var index := _DEPTS.find(track) if track != "p" else _DEPTS.size()
		if index >= 0 and index < left.size():
			left[index] = 0
		var total := 0.0
		for share: Variant in left:
			total += float(share)
		if letters.size() >= size or total <= 0.0:
			break
		var row := StreetSuits.pick_dept(left)
		track = _DEPTS[row] if row < _DEPTS.size() else "p"
		letters.append(track)
	return mixed_key(letters)


## A shop nobody has taken yet, or empty when there are none.
static func open_shop(blocks: Array, used: Dictionary) -> Dictionary:
	var open: Array[Dictionary] = []
	for item: Variant in blocks:
		if not (item is Dictionary) or used.has(int((item as Dictionary).get("block", 0))):
			continue
		var pos: Variant = (item as Dictionary).get("pos", [])
		if pos is Array and (pos as Array).size() >= 3:
			open.append(item)
	return {} if open.is_empty() else open[randi() % open.size()]


## How many floors the next building on a street with these Cog levels gets. counts has how
## many buildings of 1 to 5 floors the district has, and the height that is the furthest
## below its share goes next. 0 when the street has nothing with that many floors.
static func pick_height(levels: Array, counts: Array[int], least: int = 1) -> int:
	var best: Array[int] = []
	var lowest := INF
	for floors in range(maxi(least, 1), _RULES.FLOOR_SHARE.size() + 1):
		if _levels_with(levels, floors).is_empty():
			continue
		var filled := float(counts[floors - 1]) / float(_RULES.FLOOR_SHARE[floors - 1])
		if filled < lowest and not is_equal_approx(filled, lowest):
			lowest = filled
			best.clear()
		if is_equal_approx(filled, lowest):
			best.append(floors)
	return 0 if best.is_empty() else best[randi() % best.size()]


## One of the street's Cog levels that makes a building this tall.
static func level_for(levels: Array, floors: int) -> int:
	var choices := _levels_with(levels, floors)
	if choices.is_empty():
		return 1 if levels.is_empty() else int(levels[0])
	return choices[randi() % choices.size()]


static func _levels_with(levels: Array, floors: int) -> Array[int]:
	var choices: Array[int] = []
	for item: Variant in levels:
		var span := _FLOORS[clampi(int(item) - 1, 0, _FLOORS.size() - 1)]
		if floors >= span.x and floors <= span.y:
			choices.append(int(item))
	return choices


func _ready() -> void:
	if not _load():
		return
	if visuals:
		_landmarks = _find_landmarks(get_parent())
	if district_id < 0:
		district_id = ToonNet.district_id()
	var net := ToonNet.live()
	if net != null and not net.state_changed.is_connected(_on_net):
		net.state_changed.connect(_on_net)
	if not ToonNet.is_authority():
		ToonNet.request_suits(district_id, street_slug)
	else:
		var traffic := get_node_or_null("/root/StreetTraffic")
		if traffic != null and traffic.has_method("prepare_buildings"):
			traffic.call("prepare_buildings", district_id, street_slug, _data)
	_pull()
	if get_parent() != null and get_parent().get_node_or_null("CogBuilding") == null:
		var rider: Node = load("res://scenes/buildings/cog_building.gd").new()
		rider.name = "CogBuilding"
		get_parent().add_child(rider)
	# Settled towers sit outside the visgroup, so culling has to keep running
	# after the drop finishes or every tower on the street stays drawn.
	set_process(not _actors.is_empty() or not _active.is_empty() or not _making.is_empty())


func _on_net(channel: String) -> void:
	if visuals and channel == "buildings:%d:%s" % [district_id, street_slug]:
		set_process(true)


func _process(_delta: float) -> void:
	if not visuals:
		set_process(false)
		return
	_pull()
	if not _active.is_empty():
		_animate()
	_cull_towers()
	_make_ahead()
	if not _held_back.is_empty():
		_free_held()
	elif _active.is_empty() and _actors.is_empty() and _making.is_empty():
		set_process(false)


func _pull() -> void:
	var rows := _rows()
	var sig := _signature(rows)
	if sig == _sig:
		return
	_sig = sig
	_sync(rows)


func _signature(rows: Array) -> String:
	var parts: PackedStringArray = []
	for item in rows:
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		parts.append("%s:%s:%s:%s:%s%s:%s:%s" % [row.get("block", 0), row.get("state", ""), row.get("since", 0), row.get("floors", 0), row.get("track", ""), row.get("mix", ""), row.get("cogdo", false), row.get("office_stars", 0)])
	return "|".join(parts) + "#" + _HOLIDAYS.invasion_sig(district_id)


func _load() -> bool:
	if not FileAccess.file_exists(json_path):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	if not (parsed is Dictionary):
		return false
	_data = parsed
	var blocks: Variant = _data.get("blocks", [])
	return blocks is Array and not (blocks as Array).is_empty()


static func track_named(raw: String) -> String:
	match raw.to_lower():
		"c", "boss", "bossbot", "corporate", "corp":
			return "c"
		"l", "law", "lawbot", "legal":
			return "l"
		"m", "cash", "cashbot", "money":
			return "m"
		"s", "sell", "sellbot", "sales":
			return "s"
		"p", "proto", "protobot", "prototype":
			return "p"
		_:
			return ""


## "sellbot cashbot", "sellbot-cashbot", any three or four, all five, or "all" for the
## four usual ones. Empty when the words do not name a building that exists.
static func mixed_key(words: PackedStringArray) -> String:
	var found := {}
	for word in words:
		if word.to_lower() in ["all", "four", "every", "multi"]:
			return "clms"
		var track := track_named(word)
		if track != "":
			found[track] = true
	var key := "p" if found.has("p") else ""
	for track in _DEPTS:
		if found.has(track):
			key += track
	if key == "clms":
		key = "smlc"
	return key if _MIXED.has(key) else ""


## Whether these departments make a shared building the game has.
static func is_mix(mix: String) -> bool:
	return _MIXED.has(mix)


static func mixed_name(mix: String) -> String:
	if mix == "clms":
		return "four-department"
	var names: PackedStringArray = []
	# Sellbot first, the way the models are named.
	for track: String in ["s", "m", "l", "c", "p"]:
		if mix.contains(track):
			names.append(dept_name(track))
	return "/".join(names)


## The departments shown on the building and its walls. There is room for four, so
## the one with all five leaves the Bossbots off.
static func shown_departments(mix: String) -> String:
	return "plms" if mix == "pclms" else mix


static func dept_name(track: String) -> String:
	return String(_NAMES.get(track, "Bossbot"))


## The lowest SuitBuildingInfo row that can be this many stories.
static func difficulty_for_floors(floors: int) -> int:
	var want := clampi(floors, 1, 5)
	var index := want - 1
	while index < _FLOORS.size():
		var span := _FLOORS[index]
		if want >= span.x and want <= span.y:
			return index
		index += 1
	return _FLOORS.size() - 1


## doBuildingTakeover passes the suit level itself as the SuitBuildingInfo index.
static func floors_for(level: int) -> int:
	var index := takeover_index(level)
	var span := _FLOORS[index]
	return randi_range(span.x, span.y)


static func takeover_index(level: int) -> int:
	return clampi(level, 0, _FLOORS.size() - 1)


## The closest toon shop, or the closest building that is already a cog building.
func nearest_block(near: Vector3, suit: bool, office := false) -> Dictionary:
	var states := {}
	for item in _rows():
		if item is Dictionary:
			var row: Dictionary = item
			states[int(row.get("block", 0))] = String(row.get("state", "suit"))
	var best := {}
	var best_d := INF
	for key in _landmarks.keys():
		var number := int(key)
		if states.has(number) != suit:
			continue
		# A mini-boss's shop is never taken over.
		if not suit and _PLACES.at(street_slug, number) != "":
			continue
		if office and not _RULES.office_fits(street_slug, number):
			continue
		var landmark: Node = _landmarks[key]
		if landmark == null or not (landmark is Node3D) or not is_instance_valid(landmark):
			continue
		var dist := (landmark as Node3D).global_position.distance_squared_to(near)
		if dist >= best_d:
			continue
		best_d = dist
		best = {
			"block": number,
			"title": _title_of(number),
			"state": String(states.get(number, "")),
		}
	return best


func _title_of(block: int) -> String:
	var blocks: Variant = _data.get("blocks", [])
	if not (blocks is Array):
		return ""
	for item in blocks:
		if item is Dictionary and int((item as Dictionary).get("block", 0)) == block:
			return String((item as Dictionary).get("title", ""))
	return ""


func _rows() -> Array:
	var snap := ToonNet.latest("buildings:%d:%s" % [district_id, street_slug])
	var raw: Variant = snap.get("rows", [])
	if raw is Array:
		return raw
	return []


func _sync(rows: Array) -> void:
	var live := {}
	for item in rows:
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		var block := int(row.get("block", 0))
		live[block] = true
		var landmark: Node = _landmarks.get(block)
		if landmark == null or not (landmark is Node3D):
			continue
		var state := String(row.get("state", "suit"))
		var elapsed := _elapsed(int(row.get("since", 0)))
		var dropping := state == "becoming" and elapsed < _TOTAL_TIME
		if state == "clearing":
			# Read the model while the shop empties, not on the frame it drops.
			_read_ahead(row)
			_show_shop(landmark)
			landmark.set_meta("suit_approaching", true)
			if not _making.has(block):
				_drop_actor(block)
				_making[block] = {"row": row.duplicate()}
			_active.erase(block)
			continue
		if state == "liberating":
			_remember_scale(landmark)
			landmark.visible = true
			landmark.set_meta("cog_building", true)
			_shown[block] = landmark
			var tower := _ensure_actor(landmark as Node3D, row)
			if tower != null:
				_active[block] = row
				_liberate(landmark as Node3D, tower, elapsed)
				_hear_back(block, landmark, elapsed)
			continue
		landmark.remove_meta("suit_approaching")
		if dropping:
			_remember_scale(landmark)
			landmark.visible = true
			landmark.set_meta("cog_building", true)
			_shown[block] = landmark
			var building := _ensure_actor(landmark as Node3D, row)
			if building != null:
				_active[block] = row
				_pose(landmark as Node3D, building, elapsed)
				_hear(block, elapsed)
			continue
		_active.erase(block)
		_settle(landmark as Node3D, row)
	var gone: Array = []
	for block in _shown.keys():
		if not live.has(block):
			gone.append(block)
	for block in gone:
		_release_block(int(block))
	for block: int in _making.keys():
		if not live.has(block):
			_drop_making(block)
	preload("res://scenes/playgrounds/street_batch.gd").flush()


func _animate() -> void:
	var finished: Array = []
	for block in _active.keys():
		var row: Dictionary = _active[block]
		var landmark: Node = _landmarks.get(block)
		var building: Variant = _actors.get(block)
		if landmark == null or not (landmark is Node3D) or not (building is Node3D):
			finished.append(block)
			continue
		var elapsed := _elapsed(int(row.get("since", 0)))
		if String(row.get("state", "")) == "liberating":
			_liberate(landmark as Node3D, building as Node3D, elapsed)
			_hear_back(int(block), landmark, elapsed)
			continue
		if elapsed >= _TOTAL_TIME:
			_settle(landmark as Node3D, row)
			finished.append(block)
			_hear(int(block), elapsed)
			continue
		_pose(landmark as Node3D, building as Node3D, elapsed)
		_hear(int(block), elapsed)
	for block in finished:
		_active.erase(block)
		_end_show(int(block))
	preload("res://scenes/playgrounds/street_batch.gd").flush()


func _elapsed(since: int) -> float:
	if since <= 0:
		return _TOTAL_TIME
	# The server wrote this time, so measure it on the server's clock.
	return maxf(ToonNet.now() - float(since) / 1000.0, 0.0)


func _show_shop(landmark: Node) -> void:
	_restore_piece(landmark)
	landmark.remove_meta("office_lot")
	_restore_list(landmark, "block_nodes")
	_restore_list(landmark, "door_props")
	if landmark.has_meta("cog_building"):
		landmark.remove_meta("cog_building")


func _restore_list(landmark: Node, key: String) -> void:
	if not landmark.has_meta(key):
		return
	var rows: Array = landmark.get_meta(key)
	for item in rows:
		if item is Node and item != landmark:
			_restore_piece(item)


func _restore_piece(piece: Node) -> void:
	if not is_instance_valid(piece):
		return
	piece.visible = true
	var solid := piece.get_node_or_null("LandmarkSolid") as CollisionObject3D
	if solid != null:
		solid.collision_layer = 1
	_switch_solids(piece, true)
	if piece is Node3D and piece.has_meta("shop_scale"):
		(piece as Node3D).scale = piece.get_meta("shop_scale")
	if piece is Node3D:
		preload("res://scenes/playgrounds/street_batch.gd").fold(piece as Node3D)
	_clear_dark(piece)


func _remember_scale(landmark: Node) -> void:
	if not landmark.has_meta("shop_scale"):
		landmark.set_meta("shop_scale", landmark.scale)


func _settle(landmark: Node3D, row: Dictionary) -> void:
	var block := int(row.get("block", 0))
	_remember_scale(landmark)
	_remember_block(landmark)
	landmark.set_meta("cog_building", true)
	_shown[block] = landmark
	var building := _ensure_actor(landmark, row)
	_remember_props(landmark, building)
	_hide_taken(landmark)
	if bool(row.get("cogdo", false)):
		_clear_office_lot(landmark)
	if building != null and building.has_meta("rest"):
		building.global_transform = building.get_meta("rest")
	_landed(block, building)


func _face_track(row: Dictionary) -> String:
	var forced := _HOLIDAYS.building_track(district_id)
	if forced != "":
		return forced
	return String(row.get("track", "c"))


func _ensure_actor(landmark: Node3D, row: Dictionary) -> Node3D:
	var block := int(row.get("block", 0))
	var office := bool(row.get("cogdo", false))
	var track := _face_track(row)
	var mix := String(row.get("mix", ""))
	if office or not _MIXED.has(mix):
		mix = ""
	var kind := "field_" + track if office else track
	if mix != "":
		kind = "mix_" + mix
	var have: Variant = _actors.get(block)
	if have is Node3D and is_instance_valid(have) and String((have as Node).get_meta("dept", "")) == kind:
		if office:
			_hang_stars(have as Node3D, row)
		return have
	if have != null:
		_drop_actor(block)
	var begun: Dictionary = _making.get(block, {})
	if String(begun.get("kind", "")) != kind or String((begun.get("row", {}) as Dictionary).get("title", "")) != String(row.get("title", "")):
		_drop_making(block)
		begun = _begin(landmark, row, kind, track, mix)
	_making.erase(block)
	for step: Callable in begun["steps"]:
		step.call()
	var made: Node3D = begun["made"]
	if made != null:
		made.visible = true
		made.process_mode = Node.PROCESS_MODE_INHERIT
		_actors[block] = made
	return made


## Puts one more piece on a building whose shop is still emptying. All of it on the frame it
## falls is a visible stop.
func _make_ahead() -> void:
	for block: int in _making:
		var begun := _making[block]
		var row: Dictionary = begun["row"]
		if not begun.has("steps"):
			for path: String in _files(row):
				if not _kept.has(path) and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
					return
			var track := _face_track(row)
			var mix := String(row.get("mix", ""))
			if bool(row.get("cogdo", false)) or not _MIXED.has(mix):
				mix = ""
			var kind := "field_" + track if bool(row.get("cogdo", false)) else track
			begun.merge(_begin(_landmarks[block], row, "mix_" + mix if mix != "" else kind, track, mix))
			return
		var steps: Array = begun["steps"]
		if not steps.is_empty():
			(steps.pop_front() as Callable).call()
			return


func _drop_making(block: int) -> void:
	var made: Variant = _making.get(block, {}).get("made")
	_making.erase(block)
	if made is Node and is_instance_valid(made):
		(made as Node).queue_free()


## The building, still hidden and not solid, and what is left to do to it.
func _begin(landmark: Node3D, row: Dictionary, kind: String, track: String, mix: String) -> Dictionary:
	var office := bool(row.get("cogdo", false))
	var steps: Array[Callable] = []
	var made := _mixed_tower(landmark, row, mix) if mix != "" else _plain_tower(landmark, row, kind, track, steps)
	if made != null:
		made.set_meta("dept", kind)
		made.visible = false
		made.process_mode = Node.PROCESS_MODE_DISABLED
		# This one adds a step for each wall.
		steps.append(func() -> void:
			steps.append_array(_suit_flats(landmark, made, office))
			if office:
				steps.append(_both_sides.bind(made))
				steps.append(_hang_stars.bind(made, row)))
	return {"kind": kind, "made": made, "steps": steps}


func _plain_tower(landmark: Node3D, row: Dictionary, kind: String, track: String, steps: Array[Callable]) -> Node3D:
	var block := int(row.get("block", 0))
	var office := bool(row.get("cogdo", false))
	var model := _packed(String(_FIELD.get(track, _FIELD["s"]))) if office else _model(track)
	if model == null:
		return null
	var building := model.instantiate() as Node3D
	if building == null:
		return null
	var holder := _holder()
	var eyes := _take_face(building) if office else _take_eyes(building)
	building.name = ("FieldOffice%d" if office else "CogBuilding%d") % block
	holder.add_child(building)
	# setupSuitBuilding copies the sb slot, whose width is the lot (about
	# 0.54 to 0.83). The tb landmark is scale 1, which stretches the tower.
	# The imported child still carries the glTF Z-up spin, and leaving both
	# on lays the tower on its side.
	var slot := _suit_slot(landmark)
	if office:
		# setupCogdo: setPosHprScale(suitSlot, 15.463, 0, 0, 0, 0, 0, 1, 1, 1).
		# The slot is already stood up, and the office mesh's height is its
		# local Z, which is that slot's up axis. A second stand-up lays the
		# building on its side. Scale stays 1, unlike a squeezed cog tower.
		var placed := _office_lot(landmark)
		var upright := placed.basis.orthonormalized()
		building.global_transform = Transform3D(upright, placed * Vector3(15.463, 0.0, 0.0))
	else:
		building.global_transform = slot.global_transform
	_drop_import_spin(building)
	if not office and String(landmark.name).to_lower().contains("animated_building"):
		# DistributedAnimBuilding.adjustSbNodepathScale. The anim slot is scale 1.
		var squeezed := building.scale
		squeezed.x = 0.543667
		building.scale = squeezed
	building.set_meta("rest", building.global_transform)
	building.set_meta("rest_scale", building.scale)
	building.set_meta("dept", kind)
	var faced := row.duplicate()
	faced["track"] = track
	faced["cogdo"] = office
	steps.append(_dress_tower.bind(building, faced))
	steps.append(_finish_tower.bind(building, eyes, office))
	return building


func _dress_tower(building: Node3D, faced: Dictionary) -> void:
	_dress(building, faced)
	_use_vertex_colors(building)
	_quiet(building)
	# The front shell is wound inward. From the sidewalk those faces are the
	# back, so a one-sided wall is a hole. The egg drew them from both sides.
	_both_sides(building)


func _finish_tower(building: Node3D, eyes: Node3D, office: bool) -> void:
	# One surface per texture. The elevator alone was a dozen separate draws,
	# and every taken block on the street paid that cost.
	preload("res://scenes/playgrounds/street_batch.gd").flatten_prop(building)
	if eyes != null:
		building.add_child(eyes)
		_start_eyes(eyes)
	# A Field Office is wound inward, and the camera used to go through its front.
	# Toons still have to, because that is the way into the elevator.
	for found: Node in building.find_children("LandmarkSolid", "StaticBody3D", true, false):
		_CAMERA_WALL.copy(found as StaticBody3D)
	# The toon flats hide either way. A cog tower hangs suit walls on them.
	# A field office hangs the cogdo cards, or that side of the block is sky.
	if office:
		# The same gap as under a shared building. This one stands with Z up.
		_stone_slab(building, Vector3(17.8, 9.3, 4.0), Vector3(0.0, 4.2, -1.99))
		# And one over the elevator, whose roof is a little lower than the doorway.
		_stone_slab(building, Vector3(17.8, 1.0, 2.4), Vector3(0.0, 1.2, 13.3))


## A building shared by several departments. The model brings its own elevator,
## doors and floor lights. They are hung on an "elevator" node that uses the
## street elevator's axes and size (X across, Y in, Z up, leaves 4 wide), so
## boarding, the camera and the doors work the same as on any cog building.
func _mixed_tower(landmark: Node3D, row: Dictionary, mix: String) -> Node3D:
	var packed := _packed(String(_MIXED[mix]))
	if packed == null:
		return null
	var holder := _holder()
	# An ordinary tower on this lot says where the door belongs and how wide it is.
	var probe := _SALES.instantiate() as Node3D
	holder.add_child(probe)
	probe.global_transform = _suit_slot(landmark).global_transform
	_drop_import_spin(probe)
	if String(landmark.name).to_lower().contains("animated_building"):
		var squeezed := probe.scale
		squeezed.x = 0.543667
		probe.scale = squeezed
	var probe_door := _find(probe, "door_origin")
	var lot_door := probe_door.global_transform if probe_door != null else probe.global_transform
	probe.free()
	var out := -lot_door.basis.y
	out.y = 0.0
	out = out.normalized() if out.length_squared() > 0.0001 else Vector3.BACK
	var tower := Node3D.new()
	tower.name = "CogBuilding%d" % int(row.get("block", 0))
	holder.add_child(tower)
	var model := packed.instantiate() as Node3D
	model.name = "Model"
	tower.add_child(model)
	_add_top_wing(model, mix)
	var threshold := _find_exact(model, "ElevatorThreshold")
	var left := _find_exact(model, "Door_L")
	var right := _find_exact(model, "Door_R")
	if threshold == null or left == null or right == null:
		tower.free()
		return null
	# Keep the 8 x 9 opening identical on every lot. Align the full threshold, including lateral offset.
	var upright := Basis(Vector3.UP.cross(out), Vector3.UP, out)
	var fit_basis := upright.scaled(Vector3.ONE * _MIXED_TALL)
	var forward := _mixed_forward(landmark, lot_door.origin, out, _MODULAR_WINGS)
	tower.global_transform = Transform3D(fit_basis, lot_door.origin + out * forward + Vector3.UP * 0.06 - fit_basis * threshold.position)
	_mixed_slim(landmark, tower, model, threshold.position.x, mix)
	var half_opening := 4.0 / _MIXED_TALL
	var car := Node3D.new()
	car.name = "elevator"
	tower.add_child(car)
	var unit := 1.0 / _MIXED_TALL
	car.transform = Transform3D(Basis(Vector3(unit, 0, 0), Vector3(0, 0, -unit), Vector3(0, unit, 0)), threshold.position)
	for side in [[left, "left-door", "DoorOpen_L"], [right, "right-door", "DoorOpen_R"]]:
		var leaf_node := side[0] as Node3D
		var tucked := _find_exact(model, String(side[2])) as Node3D
		var slider := Node3D.new()
		slider.name = String(side[1])
		car.add_child(slider)
		var closed_world := leaf_node.global_position
		leaf_node.reparent(slider, true)
		var open_offset := Vector3.ZERO
		if tucked != null:
			open_offset = car.to_local(tucked.global_position) - car.to_local(closed_world)
		# Some models park the open doors up to 2.6 back, inside the car. Sliding
		# that deep cut through the riders, so stay just behind the frame.
		open_offset.y = clampf(open_offset.y, 0.0, 0.3)
		slider.set_meta("mixed_open_offset", open_offset)
		_trim_leaf(leaf_node as MeshInstance3D, car, 4.1)
	car.set_meta("mixed_model", model)
	tower.set_meta("elevator", car)
	_floors(car, int(row.get("floors", 1)))
	var story := int(row.get("story", -1))
	_show_story(car, story)
	_lift_solid(car, 6.0, 0.2)
	_set_doors(car, story >= 0)
	var the_marker := Node3D.new()
	the_marker.name = "door_origin"
	tower.add_child(the_marker)
	the_marker.global_transform = Transform3D(lot_door.basis, car.global_position)
	_quiet(model)
	_mixed_base(tower, model, threshold.position)
	_mixed_solid(tower, model, threshold.position, half_opening)
	_mixed_sign(tower, String(row.get("title", "")))
	var back := _find_exact(model, "BoardingBack") as MeshInstance3D
	var emblem := dept_plaque(mix)
	if back != null and back.mesh != null and emblem != null:
		tower.add_child(emblem)
		emblem.scale = Vector3.ONE * unit
		emblem.position = back.position + Vector3(0.0, 0.62, back.mesh.get_aabb().end.z + 0.02)
	elif emblem != null:
		emblem.free()
	var has_clip := false
	for node in model.find_children("*", "AnimationPlayer", true, false):
		var player := node as AnimationPlayer
		# The four-department model has a short look around and a longer idle that
		# also moves the crown. The longer one covers both.
		var idle := ""
		for clip in player.get_animation_list():
			if idle == "" or player.get_animation(clip).length > player.get_animation(idle).length:
				idle = clip
		if idle != "":
			player.get_animation(idle).loop_mode = Animation.LOOP_LINEAR
			player.play(idle)
			has_clip = true
	if not has_clip:
		_mixed_eyes(model)
	tower.set_meta("rest", tower.global_transform)
	tower.set_meta("rest_scale", tower.scale)
	return tower


## The plaque with these departments lit up, at street size. It faces +Z. The tall one is for
## outside and the wide one is for the rooms. One-sided, because the ride's camera sits behind
## the back wall and looks out through it.
static func dept_plaque(depts: String, wide := false) -> Node3D:
	var packed: PackedScene = _DEPT_PLAQUE_WIDE if wide else _DEPT_PLAQUE
	var shown := _BADGE_ORDER
	var plaque := packed.instantiate() as Node3D
	plaque.name = "DeptEmblem"
	var layout := _find_named(plaque, "Layout%d" % shown.length())
	var face := plaque.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var about: Dictionary = layout.get_meta("extras", {})
	var moved: Array = about.get("uv_offset_from_default", [0.0, 0.0])
	var paint := face.get_active_material(0).duplicate() as StandardMaterial3D
	paint.uv1_offset = Vector3(float(moved[0]), float(moved[1]), 0.0)
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_BACK
	face.set_surface_override_material(0, paint)
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for index: int in shown.length():
		var badge := Sprite3D.new()
		badge.name = "Badge%d" % (index + 1)
		badge.texture = _icon(shown[index])
		badge.pixel_size = float(about.get("badge_size", 1.0)) / float(badge.texture.get_width())
		badge.double_sided = false
		badge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Both are see-through at the edges, so this says the badge is drawn second.
		badge.render_priority = 2
		var socket := _find_named(layout, "Layout%d_DepartmentSocket_%d" % [shown.length(), index + 1])
		socket.add_child(badge)
		var lit := depts.contains(shown[index])
		badge.modulate = _BADGE_LIT if lit else _BADGE_OUT
		if lit:
			var glow := Sprite3D.new()
			glow.name = "Glow"
			glow.texture = _badge_glow()
			glow.pixel_size = float(about.get("badge_size", 1.0)) * 1.75 / float(glow.texture.get_width())
			glow.modulate = _BADGE_GLOWS[shown[index]]
			glow.double_sided = false
			glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			glow.render_priority = 1
			socket.add_child(glow)
	return plaque


## The ground of a street ends at the front of the lot, and a shared building stands a little
## behind that line. This slab fills the gap, or the sky shows under its walls.
func _mixed_base(tower: Node3D, model: Node3D, door: Vector3) -> void:
	var box := _mixed_box(model, _mixed_parts(model))
	_stone_slab(tower, Vector3(box.size.x, _BASE_DEEP, door.z - box.position.z), Vector3(box.get_center().x, -0.005 - _BASE_DEEP * 0.5, (box.position.z + door.z) * 0.5))


func _stone_slab(building: Node3D, size: Vector3, middle: Vector3) -> void:
	var slab := BoxMesh.new()
	slab.size = size
	var stone := StandardMaterial3D.new()
	stone.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stone.albedo_color = _BASE_COLOR
	slab.material = stone
	var base := MeshInstance3D.new()
	base.name = "StoneBase"
	base.mesh = slab
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	building.add_child(base)
	base.position = middle


## Puts the shop name on a shared building. The words are broken wherever the
## letters come out largest inside the panel.
func _mixed_sign(tower: Node3D, title: String) -> void:
	var size: Vector2 = _MODULAR_PLAQUE[1]
	var plaque := _SIGN.instantiate() as Node3D
	if plaque != null:
		plaque.name = "ShopPlaque"
		tower.add_child(plaque)
		# suitSign is 2.096 wide and 0.646 tall, already facing the street.
		plaque.position = _MODULAR_PLAQUE[0]
		plaque.scale = Vector3(size.x / 2.096, size.y / 0.646, 1.0)
		_sign_material(plaque)
		_quiet(plaque)
	var panel: Array = _MODULAR_PANEL
	var room: Vector2 = panel[1]
	# A short name on a big panel stays about as large as on any cog building.
	var label := _name_label(_company(title), room, 0.5)
	tower.add_child(label)
	label.position = panel[0]


## A name for a sign. The words are broken wherever the letters come out largest inside
## the room there is, and no line is ever taller than the tallest.
func _name_label(title: String, room: Vector2, tallest: float) -> Label3D:
	var words := title.split(" ", false)
	var font := ToonGui.suit_font()
	var font_size := 64
	var line_height := font.get_height(font_size)
	var best := 0.0
	var text := " ".join(words)
	for first: int in words.size():
		for last: int in range(first, words.size()):
			var limit := font.get_string_size(" ".join(words.slice(first, last + 1)), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			var lines := PackedStringArray()
			var widest := 0.0
			var line := ""
			for word: String in words:
				var longer := word if line == "" else line + " " + word
				if line != "" and font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > limit + 0.5:
					lines.append(line)
					longer = word
				line = longer
			lines.append(line)
			for done: String in lines:
				widest = maxf(widest, font.get_string_size(done, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
			var fit := minf(room.x / maxf(widest, 1.0), room.y / (line_height * float(lines.size())))
			if fit > best:
				best = fit
				text = "\n".join(lines)
	var label := Label3D.new()
	label.name = "ShopName"
	label.text = text
	label.font = font
	label.font_size = font_size
	label.pixel_size = minf(best, tallest / line_height)
	label.modulate = Color(1, 1, 1)
	label.outline_modulate = Color(0.08, 0.08, 0.1, 0.9)
	label.outline_size = 10
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.double_sided = false
	label.render_priority = 4
	label.outline_render_priority = 3
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return label


## Gives a shared building with no clip of its own the four-department eye motion.
func _mixed_eyes(model: Node3D) -> void:
	var clip := Animation.new()
	clip.length = _EYE_LENGTH
	clip.loop_mode = Animation.LOOP_LINEAR
	for eye_name: String in ["Eye_L", "Eye_R", "EyeLower_L", "EyeLower_R", "EyeUpper_L", "EyeUpper_R"]:
		var eye := _find_exact(model, eye_name)
		if eye == null:
			continue
		eye.position.z += _EYE_LIFT
		var looks: Array[Quaternion] = _EYE_LOWER if eye_name.begins_with("EyeLower") else _EYE_UPPER
		var rest := eye.quaternion
		var track := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track, model.get_path_to(eye))
		for index: int in _EYE_TIMES.size():
			clip.rotation_track_insert_key(track, _EYE_TIMES[index], rest * looks[_EYE_LOOKS[index]].normalized())
	if clip.get_track_count() == 0:
		return
	var library := AnimationLibrary.new()
	library.add_animation("Eyes_Look_Around", clip)
	var player := AnimationPlayer.new()
	player.name = "EyePlayer"
	model.add_child(player)
	player.add_animation_library("", library)
	player.play("Eyes_Look_Around")


## A shared building is up to 43 across, and some lots have less than that before
## the next tower. Its sides are drawn in to fit, only as low down as they are too
## wide. The doorway, eyes and sign are in the middle and keep their shape.
func _mixed_slim(landmark: Node3D, tower: Node3D, model: Node3D, door_x: float, mix: String) -> void:
	var facade := _find_exact(model, "Facade") as MeshInstance3D
	if facade == null or facade.mesh == null:
		return
	var room := _mixed_room(landmark, tower, door_x)
	var low := minf(door_x - room.x, -_MIXED_LEAST)
	var high := maxf(door_x + room.y, maxf(_MIXED_LEAST, door_x + 1.9))
	var parts := _mixed_parts(model)
	var box := _mixed_box(model, parts)
	if box.position.x >= low and box.end.x <= high:
		return
	var key := "%s %.1f %.1f" % [mix, low, high]
	if not _slim_fronts.has(key):
		_slim_fronts[key] = _slim_meshes(model, parts, low, high, maxf(_MIXED_KEEP, door_x + 1.6))
	var slim: Array = _slim_fronts[key]
	for index in parts.size():
		parts[index].mesh = slim[index]


func _add_top_wing(model: Node3D, mix: String) -> void:
	if not _TOP_WINGS.has(mix):
		return
	var wing := _packed(String(_TOP_WINGS[mix])).instantiate() as Node3D
	wing.name = "TopWing"
	model.add_child(wing)
	wing.transform = Transform3D(Basis.from_scale(_TOP_WING_SIZE), _TOP_WING_AT)


## The front, and any office wings and window tiers built onto it.
func _mixed_parts(model: Node3D) -> Array[MeshInstance3D]:
	var parts: Array[MeshInstance3D] = [_find_exact(model, "Facade") as MeshInstance3D]
	for group_name: String in ["HighPopulationSellbot", "NewWindowTiersAndCrown", "TopWing"]:
		var group := _find_exact(model, group_name)
		if group == null:
			continue
		for node in group.find_children("*", "MeshInstance3D", true, false):
			parts.append(node as MeshInstance3D)
	return parts


func _mixed_box(model: Node3D, parts: Array[MeshInstance3D]) -> AABB:
	var box := AABB()
	for index in parts.size():
		var part := _part_place(model, parts[index]) * parts[index].mesh.get_aabb()
		box = part if index == 0 else box.merge(part)
	return box


func _part_place(model: Node3D, part: Node3D) -> Transform3D:
	return model.global_transform.affine_inverse() * part.global_transform


## How far this building can reach to each side of its door before the next
## block's tower, in model units.
func _mixed_room(landmark: Node3D, tower: Node3D, door_x: float) -> Vector2:
	var into := tower.global_transform.affine_inverse()
	var room := Vector2(INF, INF)
	for other in _landmarks.values():
		if other == landmark or not (other is Node3D) or not is_instance_valid(other):
			continue
		if (other as Node3D).global_position.distance_to(landmark.global_position) > 70.0:
			continue
		var slot := _suit_slot(other as Node3D)
		if slot == other:
			continue
		var spot := Rect2()
		for index in 4:
			var corner := into * (slot.global_transform * Vector3(_TOWER_WIDE * float(index % 2), _TOWER_DEEP * float(index >> 1), 0.0))
			var flat := Vector2(corner.x - door_x, corner.z)
			spot = Rect2(flat, Vector2.ZERO) if index == 0 else spot.expand(flat)
		# Only a tower beside this one on the same line. One around the corner or
		# behind stays covered, and the wings close the gaps next to it.
		var faces := -slot.global_basis.y.normalized().dot(tower.global_basis.z.normalized())
		if faces < 0.9 or absf((into * slot.global_position).z - 3.2) > 3.0:
			continue
		if spot.position.x > 0.0:
			room.y = minf(room.y, spot.position.x)
		elif spot.end.x < 0.0:
			room.x = minf(room.x, -spot.end.x)
	return room


## Every part is drawn in by the same amount at the same height, so windows stay on
## their walls.
func _slim_meshes(model: Node3D, parts: Array[MeshInstance3D], low: float, high: float, keep: float) -> Array:
	var box := _mixed_box(model, parts)
	# How wide each story is, so an upper story that fits is left alone.
	var bottom := box.position.y
	var steps := int(box.size.y) + 3
	var lefts := PackedFloat32Array()
	var rights := PackedFloat32Array()
	lefts.resize(steps)
	rights.resize(steps)
	for index in parts.size():
		var place := _part_place(model, parts[index])
		for surface in parts[index].mesh.get_surface_count():
			var arrays := parts[index].mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			if index == 0:
				for point in points:
					var at := place * point
					_note_width(lefts, rights, int(at.y - bottom), int(at.y - bottom), at.x, at.x)
				continue
			# A flat wall only has corners, so each face fills in the stories it spans.
			var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
			for corner in range(0, order.size() - 2, 3):
				var a := place * points[order[corner]]
				var b := place * points[order[corner + 1]]
				var c := place * points[order[corner + 2]]
				_note_width(lefts, rights, int(minf(a.y, minf(b.y, c.y)) - bottom), int(maxf(a.y, maxf(b.y, c.y)) - bottom), minf(a.x, minf(b.x, c.x)), maxf(a.x, maxf(b.x, c.x)))
	var slim: Array = []
	for part in parts:
		slim.append(_slim_mesh(part.mesh, _part_place(model, part), bottom, lefts, rights, low, high, keep))
	return slim


func _note_width(lefts: PackedFloat32Array, rights: PackedFloat32Array, first: int, last: int, left: float, right: float) -> void:
	for near in range(maxi(first - 1, 0), mini(last + 3, lefts.size())):
		lefts[near] = minf(lefts[near], left)
		rights[near] = maxf(rights[near], right)


func _slim_mesh(from: Mesh, place: Transform3D, bottom: float, lefts: PackedFloat32Array, rights: PackedFloat32Array, low: float, high: float, keep: float) -> Mesh:
	var slim := ArrayMesh.new()
	var shaped := from as ArrayMesh
	if shaped != null and shaped.get_blend_shape_count() > 0:
		slim.blend_shape_mode = shaped.blend_shape_mode
		for index in shaped.get_blend_shape_count():
			slim.add_blend_shape(shaped.get_blend_shape_name(index))
	var back := place.affine_inverse()
	for surface in from.get_surface_count():
		var arrays := from.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var moved := PackedVector3Array()
		moved.resize(points.size())
		for index in points.size():
			var at := place * points[index]
			var x := at.x
			if absf(x) > _MIXED_KEEP and not (x > 0.0 and x <= keep):
				var up := maxf(at.y - bottom, 0.0)
				var step := mini(int(up), lefts.size() - 2)
				var part := up - float(step)
				if x > 0.0:
					var edge := lerpf(rights[step], rights[step + 1], part)
					if edge > high:
						var hold := minf(keep, high - 0.3)
						at.x = hold + (x - hold) * (high - hold) / (edge - hold)
				else:
					var edge := lerpf(lefts[step], lefts[step + 1], part)
					if edge < low:
						at.x = -_MIXED_KEEP + (x + _MIXED_KEEP) * (low + _MIXED_KEEP) / (edge + _MIXED_KEEP)
				moved[index] = back * at
			else:
				moved[index] = points[index]
		arrays[Mesh.ARRAY_VERTEX] = moved
		# The crown's sway is kept as a second copy of the points. It moves in too.
		var shapes: Array[Array] = []
		if slim.get_blend_shape_count() > 0:
			shapes = from.surface_get_blend_shape_arrays(surface)
			if slim.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_NORMALIZED:
				for shape in shapes:
					var swayed: PackedVector3Array = shape[Mesh.ARRAY_VERTEX]
					for index in swayed.size():
						swayed[index] += moved[index] - points[index]
					shape[Mesh.ARRAY_VERTEX] = swayed
		slim.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, shapes)
		slim.surface_set_material(surface, from.surface_get_material(surface))
	return slim


## Steps a shared building out until its wings stand in front of the flats beside
## it. The front flat on the block decides how far.
func _mixed_forward(landmark: Node3D, door: Vector3, out: Vector3, wings: float) -> float:
	_remember_block(landmark)
	if not landmark.has_meta("block_nodes"):
		return 0.0
	var side := Vector3.UP.cross(out)
	var front := -INF
	for item in landmark.get_meta("block_nodes"):
		if not (item is Node3D) or item == landmark:
			continue
		if not (item as Node).has_meta("cog_walls"):
			capture_flat(item as Node3D)
		for slot in (item as Node).get_meta("cog_walls", []):
			var wall: Transform3D = slot["xform"]
			var near := wall.origin - door
			var far := wall * Vector3(1.0, 0.0, 0.0) - door
			# Only a flat facing the street, beside this building.
			if absf(near.dot(out) - far.dot(out)) > 1.0 or absf(near.dot(out)) > 5.0:
				continue
			if minf(absf(near.dot(side)), absf(far.dot(side))) > 24.0:
				continue
			front = maxf(front, near.dot(out))
	if front == -INF:
		return 0.0
	return clampf(front + wings + 1.0, 0.0, 7.0)


## Some of these elevators are slimmer than their open doors. Whatever slides
## past the door frame is not drawn, so it never sticks out of the building.
func _trim_leaf(leaf: MeshInstance3D, car: Node3D, reach: float) -> void:
	if leaf == null or leaf.mesh == null:
		return
	if _leaf_shader == null:
		_leaf_shader = Shader.new()
		_leaf_shader.code = "shader_type spatial;\nrender_mode cull_disabled;\nuniform vec4 tint : source_color;\nuniform float metal;\nuniform float rough;\nuniform vec3 middle;\nuniform vec3 side;\nuniform float reach;\nvarying vec3 spot;\nvoid vertex() { spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }\nvoid fragment() {\n\tif (abs(dot(spot - middle, side)) > reach) { discard; }\n\tALBEDO = tint.rgb;\n\tMETALLIC = metal;\n\tROUGHNESS = rough;\n}"
	for surface in leaf.mesh.get_surface_count():
		var was := leaf.mesh.surface_get_material(surface) as BaseMaterial3D
		if was == null:
			continue
		var mat := ShaderMaterial.new()
		mat.shader = _leaf_shader
		mat.set_shader_parameter("tint", was.albedo_color)
		mat.set_shader_parameter("metal", was.metallic)
		mat.set_shader_parameter("rough", was.roughness)
		mat.set_shader_parameter("middle", car.global_position)
		mat.set_shader_parameter("side", car.global_basis.x.normalized())
		mat.set_shader_parameter("reach", reach)
		leaf.set_surface_override_material(surface, mat)


## Solid on both sides of the doorway, above it and behind the car.
func _mixed_solid(tower: Node3D, model: Node3D, door: Vector3, leaf: float) -> void:
	var facade := _find_exact(model, "Facade") as MeshInstance3D
	if facade == null:
		return
	var box := _mixed_box(model, _mixed_parts(model))
	var size := tower.global_basis.get_scale()
	var body := StaticBody3D.new()
	body.name = "LandmarkSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	# The tower is stretched. A solid must not be, so it stands on its own.
	body.top_level = true
	tower.add_child(body)
	body.global_transform = tower.global_transform.orthonormalized()
	var front := door.z
	var back := box.position.z
	var parts: Array[AABB] = [
		AABB(Vector3(box.position.x, 0, back), Vector3(door.x - leaf - box.position.x, box.size.y, front - back)),
		AABB(Vector3(door.x + leaf, 0, back), Vector3(box.end.x - door.x - leaf, box.size.y, front - back)),
		AABB(Vector3(door.x - leaf, 3.0, back), Vector3(leaf * 2.0, box.size.y - 3.0, front - back)),
		AABB(Vector3(door.x - leaf, 0, back), Vector3(leaf * 2.0, 3.0, front - 2.0 - back)),
	]
	for part in parts:
		if part.size.x <= 0.01 or part.size.y <= 0.01 or part.size.z <= 0.01:
			continue
		var shape := CollisionShape3D.new()
		var solid := BoxShape3D.new()
		solid.size = part.size * size
		shape.shape = solid
		shape.position = part.get_center() * size
		body.add_child(shape)


## DNAFlatBuilding.setup_suit_flat_building. Each toon wall becomes the suit
## wall of that story, and a wall that had a joke door gets suit_door centered
## on it. The pieces ride down with the tower. The toon flat hides when it lands.
## Gives back one step for each wall.
func _suit_flats(landmark: Node3D, tower: Node3D, office: bool = false) -> Array[Callable]:
	var steps: Array[Callable] = []
	_remember_block(landmark)
	if not landmark.has_meta("block_nodes"):
		return steps
	_sources()
	if _wall_source == null:
		return steps
	var rows: Array = landmark.get_meta("block_nodes")
	var beside: Array[Dictionary] = []
	for item in rows:
		if not (item is Node3D) or item == landmark:
			continue
		# The street fold measures these walls while it clears the toon
		# meshes. A building that is already taken is built first, so measure
		# them here while the toon walls still exist.
		if not (item as Node).has_meta("cog_walls"):
			capture_flat(item as Node3D)
		if not (item as Node).has_meta("cog_walls"):
			continue
		var slots: Array = (item as Node).get_meta("cog_walls")
		for slot in slots:
			if slot is Dictionary and office:
				beside.append((slot as Dictionary).duplicate())
			elif slot is Dictionary:
				steps.append(_place_slot.bind(tower, slot))
	if office:
		for strip in _OFFICE_WALLS.close(tower.global_transform, _office_lot(landmark), beside):
			_stone_slab(tower, strip[0], strip[1])
			_lift_block(tower, "SideFloor", [strip])
		for slot in beside:
			steps.append(_place_slot.bind(tower, slot, true))
	return steps


func _place_slot(tower: Node3D, slot: Dictionary, office: bool = false) -> void:
	var source := _find_static(_wall_source, String(slot.get("wall", "")))
	if source == null:
		return
	var piece := source.duplicate() as Node3D
	if piece == null:
		return
	tower.add_child(piece)
	var xform: Transform3D = slot["xform"]
	if tower.has_meta("elevator") and String(tower.get_meta("dept", "")).begins_with("mix_"):
		xform = _clear_of_car(tower, xform)
	piece.global_transform = xform
	_use_vertex_colors(piece)
	_quiet(piece)
	_front_piece(piece, 1)
	_wall_solid(piece)
	# Only a Cog building has a door in its flats.
	if office or not slot.has("door") or _door_source == null:
		return
	var door_source := _find_static(_door_source, "g1")
	if door_source == null:
		return
	var door := door_source.duplicate() as Node3D
	if door == null:
		return
	tower.add_child(door)
	var door_xform: Transform3D = slot["door"]
	door.global_transform = door_xform
	_use_vertex_colors(door)
	_quiet(door)
	_black_door(door)
	_front_piece(door, 3)


## A few lots have a flat that reaches across the doorway. End it at the edge of
## the elevator, or it stands inside the car. The building hides the cut.
func _clear_of_car(tower: Node3D, wall: Transform3D) -> Transform3D:
	var car := tower.get_meta("elevator") as Node3D
	var side := tower.global_basis.x.normalized()
	var out := tower.global_basis.z.normalized()
	var near := wall.origin - car.global_position
	if absf(wall.basis.x.dot(out)) > 1.0 or absf(near.dot(out)) > 14.0:
		return wall
	var from := near.dot(side)
	var span := wall.basis.x.dot(side)
	var to := from + span
	# The Sellbot/Lawbot front has gaps between its columns, so end it farther out.
	var edge := 11.0 if String(tower.get_meta("dept", "")) == "mix_ls" else 5.5
	if absf(span) < 0.1 or maxf(from, to) <= -edge or minf(from, to) >= edge:
		return wall
	# Keep the longer end.
	var keep_right := maxf(from, to) - edge >= -edge - minf(from, to)
	var cut := edge if keep_right else -edge
	var inner_is_start := (from < to) == keep_right
	var at := clampf((cut - from) / span, 0.0, 1.0)
	var left := 1.0 - at if inner_is_start else at
	if left < 0.02:
		left = 0.02
	var trimmed := wall
	if inner_is_start:
		trimmed.origin = wall.origin + wall.basis.x * (1.0 - left)
	trimmed.basis.x = wall.basis.x * left
	return trimmed


## The suit door's center card has no texture, so it imports gray. The opening
## is a black interior.
func _black_door(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		var mat := mesh.get_active_material(0) as StandardMaterial3D
		if mesh.mesh != null and str(mesh.name) == "node" and (mat == null or mat.albedo_texture == null):
			var black := StandardMaterial3D.new()
			black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			black.albedo_color = Color(0.0, 0.0, 0.0, 1.0)
			black.cull_mode = BaseMaterial3D.CULL_DISABLED
			black.vertex_color_use_as_albedo = false
			for index in mesh.mesh.get_surface_count():
				mesh.set_surface_override_material(index, black)
	for child in node.get_children():
		_black_door(child)


## The suit wall is a flat card. A toon's body walks through the card, so the
## card gets a box on its thin side.
func _wall_solid(piece: Node3D) -> void:
	var mesh := _wall_mesh(piece)
	if mesh == null:
		return
	var aabb := mesh.get_aabb()
	var size := aabb.size
	var center := aabb.position + size * 0.5
	var scale := mesh.global_basis.get_scale()
	if size.y <= size.x and size.y <= size.z:
		size.y = 1.0 / maxf(scale.y, 0.001)
	elif size.x <= size.z:
		size.x = 1.0 / maxf(scale.x, 0.001)
	else:
		size.z = 1.0 / maxf(scale.z, 0.001)
	var body := StaticBody3D.new()
	body.name = "WallSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = center
	body.add_child(shape)
	mesh.add_child(body)


func _wall_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		return node as MeshInstance3D
	for child in node.get_children():
		var found := _wall_mesh(child)
		if found != null:
			return found
	return null


## Called while the flat's wall meshes still exist, before the street batch
## folds them into the flat. The stored transforms are the suit pieces.
static func capture_flat(flat: Node3D) -> void:
	if flat == null or flat.has_meta("cog_walls"):
		return
	_sources()
	var slots: Array = []
	_scan_walls(flat, slots)
	flat.set_meta("cog_walls", slots)


static func _sources() -> void:
	if _wall_source == null:
		_wall_source = _WALLS.instantiate() as Node3D
	if _door_source == null:
		_door_source = _SUIT_DOOR.instantiate() as Node3D


static func _scan_walls(node: Node, slots: Array) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		var low := str(mesh.name).to_lower()
		# Fence flats (wall_fence_wood, wall_woodflower_fence, wall_stone_fence)
		# are half-height walls. A takeover hides the flat, so they take the
		# same suit wall as any other wall of that story.
		if low.begins_with("wall_") and mesh.mesh != null:
			var slot := _wall_slot(mesh)
			if not slot.is_empty():
				slots.append(slot)
	for child in node.get_children():
		_scan_walls(child, slots)


static func _wall_slot(mesh: MeshInstance3D) -> Dictionary:
	var aabb := mesh.get_aabb()
	var width := aabb.size.x
	var height := aabb.size.z
	if aabb.size.y > height:
		height = aabb.size.y
	if width < 2.0 or height < 2.0:
		return {}
	var story := clampi(int(round(height / 10.0)), 1, 5)
	var side := "ur"
	var low := str(mesh.name).to_lower()
	if "_ul" in low or "_dl" in low:
		side = "ul"
	# The wall and the suit piece are both still Panda Z-up in mesh space.
	# The street node's transform stands them up. Both models are flat on Y=0,
	# so the door has to sit in front of the wall or the depth fight opens a
	# slot of sky. Toon joke doors are authored at about y=-0.06.
	var lip := 0.6
	var wall_at := aabb.position + Vector3(-lip, -0.04, 0.0)
	var world := mesh.global_transform * Transform3D(Basis.IDENTITY.scaled(Vector3(width + lip * 2.0, 1.0, height)), wall_at)
	var slot := {
		"wall": "wall_suit_build%d_%s" % [story, side],
		"xform": world,
	}
	if _has_door(mesh):
		var origin := Vector3(aabb.position.x + width * 0.5, aabb.position.y - 0.16, aabb.position.z)
		slot["door"] = mesh.global_transform * Transform3D(Basis.IDENTITY, origin)
	return slot


static func _has_door(node: Node) -> bool:
	for child in node.get_children():
		var low := str(child.name).to_lower()
		if low.begins_with("door_single") or low.begins_with("door_garage"):
			return true
		if _has_door(child):
			return true
	return false


static func _find_static(root: Node, needle: String) -> Node3D:
	if root == null or needle.is_empty():
		return null
	if str(root.name).contains(needle) and root is Node3D:
		return root as Node3D
	for child in root.get_children():
		var found := _find_static(child, needle)
		if found != null:
			return found
	return null


func _holder() -> Node3D:
	var holder := get_node_or_null("Placed") as Node3D
	if holder != null:
		return holder
	holder = Node3D.new()
	holder.name = "Placed"
	add_child(holder)
	return holder


func _drop_actor(block: int) -> void:
	_drop_making(block)
	var have: Variant = _actors.get(block)
	_actors.erase(block)
	_heard.erase(block)
	_heard_back.erase(block)
	_end_show(block)
	if have is Node and is_instance_valid(have):
		(have as Node).queue_free()


func block_taken(block: int) -> bool:
	var landmark: Node = _landmarks.get(block)
	return landmark != null and is_instance_valid(landmark) and landmark.has_meta("cog_building")


## The Cogs standing on a block right now, for what goes with the building: a
## department, or "c-cl" for a shared one. Empty from the moment the building
## starts sinking, and until a falling one lands.
func cog_look(block: int) -> String:
	for item in _rows():
		if not (item is Dictionary) or int((item as Dictionary).get("block", 0)) != block:
			continue
		var row: Dictionary = item
		var state := String(row.get("state", "suit"))
		if state == "clearing":
			return ""
		if state == "becoming" and _elapsed(int(row.get("since", 0))) < _DROP_TIME:
			return ""
		if state == "liberating" and _elapsed(int(row.get("since", 0))) >= _GROW_AT:
			return ""
		var mix := String(row.get("mix", ""))
		return "%s-%s" % [mix.substr(0, 1), mix] if _MIXED.has(mix) else _face_track(row)
	return ""


func _release_block(block: int) -> void:
	var landmark: Node = _shown.get(block)
	_shown.erase(block)
	_active.erase(block)
	var lift := elevator_node(block)
	var frame := elevator_frame(block, lift) if lift != null else Transform3D.IDENTITY
	_drop_actor(block)
	if landmark != null and is_instance_valid(landmark):
		_show_shop(landmark)
		landmark.remove_meta("suit_approaching")
		if lift != null:
			_free_toon(_shop_solids(block), frame)


func _pose(landmark: Node3D, building: Node3D, elapsed: float) -> void:
	var rest: Transform3D = building.get_meta("rest")
	var rest_scale: Vector3 = building.get_meta("rest_scale")
	_remember_block(landmark)
	_remember_props(landmark, building)
	_show_for(landmark, building).taking(elapsed)
	if elapsed < _DROP_TIME:
		var fall := _SHOW.fall(elapsed)
		_lean(building, rest, rest_scale, fall.z, fall.y, Vector3.UP * fall.x)
		_squash_taken(landmark, _SHOW.shop_tall(elapsed), lerpf(0.0, 0.75, smoothstep(0.0, _SHOW.PLUNGE, elapsed)))
		return
	_hide_taken(landmark)
	if String(building.get_meta("dept", "")).begins_with("field_"):
		_clear_office_lot(landmark)
	building.global_transform = rest
	building.scale = _squashed(building, rest_scale, _SHOW.bounce(elapsed - _DROP_TIME))


## Slants the tower to one side like a drawing, with its foot flat on the ground, and moves it.
func _lean(building: Node3D, rest: Transform3D, rest_scale: Vector3, tall: float, slant: float, move: Vector3) -> void:
	var stage: Node3D = _shows.get(_block_of_actor(building))
	building.global_transform = rest
	building.scale = _squashed(building, rest_scale, tall)
	if stage == null:
		building.global_position += move
		return
	var foot := stage.global_position
	# Every foot of height moves it a little farther along the front of the shop.
	var tip := Basis(Vector3.RIGHT, Vector3.UP + stage.global_basis.x.normalized() * slant, Vector3.BACK)
	building.global_transform = Transform3D(tip, foot + move - tip * foot) * building.global_transform


func _block_of_actor(building: Node3D) -> int:
	for block: int in _actors:
		if _actors[block] == building:
			return block
	return -1


func _show_for(landmark: Node3D, building: Node3D) -> _SHOW:
	var block := _block_of(str(landmark.name))
	var have: _SHOW = _shows.get(block)
	if have != null:
		have.visible = _zone_shown(landmark)
		return have
	var stage := _SHOW.new()
	stage.name = "BuildingShow%d" % block
	_holder().add_child(stage)
	var rest: Transform3D = building.get_meta("rest")
	var front := rest.origin
	var way := Vector3.BACK
	var door := _find(building, "door_origin")
	if door != null:
		# The tower may already be up in the air, so its door is measured from where it will stand.
		var into := rest * building.global_transform.affine_inverse() * door.global_transform
		front = into.origin
		way = -into.basis.y
		way.y = 0.0
		way = way.normalized() if way.length_squared() > 0.0001 else Vector3.BACK
	var row: Dictionary = _active.get(block, {})
	var depts := String(row.get("mix", ""))
	if bool(row.get("cogdo", false)) or not _MIXED.has(depts):
		depts = _face_track(row)
	stage.place(front, way, depts)
	stage.street = get_parent() as Node3D
	stage.visible = _zone_shown(landmark)
	_shows[block] = stage
	return stage


## The last puffs may still be in the air when the building is done.
func _end_show(block: int) -> void:
	var stage: Node = _shows.get(block)
	_shows.erase(block)
	if stage != null and is_instance_valid(stage) and stage.is_inside_tree():
		stage.create_tween().tween_callback(stage.queue_free).set_delay(4.0)


## animToToon. The suit bounces and sinks. Halfway through, the shop grows back.
func _liberate(landmark: Node3D, building: Node3D, elapsed: float) -> void:
	_remember_block(landmark)
	_remember_props(landmark, building)
	var stage := _show_for(landmark, building)
	stage.losing(elapsed)
	var pose := _SHOW.fail(elapsed)
	var suit := pose.x
	if building.has_meta("rest"):
		building.global_transform = building.get_meta("rest")
	var rest_scale := Vector3.ONE
	if building.has_meta("rest_scale"):
		rest_scale = building.get_meta("rest_scale")
	# animToToon removes the tower once it is flat. _cull_towers would show it again.
	building.set_meta("tower_sunk", suit <= 0.02)
	building.visible = suit > 0.02 and _zone_shown(landmark)
	if building.has_meta("rest"):
		_lean(building, building.get_meta("rest"), rest_scale, suit, pose.y, stage.global_basis.x * pose.z)
	if elapsed < _GROW_AT:
		_hide_taken(landmark)
		return
	var grown := _axis_scale(elapsed - _GROW_AT, 11, 1.2, 4.0, 4.0, 1.0, 0.01)
	_squash_list(landmark, "block_nodes", grown, 0.0, false)
	_squash_list(landmark, "door_props", grown, 0.0, false)


## The same scale with only the height changed. Street models keep Panda's Z up
## under a turn, so height is their Z. A shared building's height is its Y.
func _squashed(node: Node3D, full: Vector3, amount: float) -> Vector3:
	var next := full
	var best := 0
	var most := -1.0
	for axis in 3:
		var along := absf(node.global_basis[axis].normalized().y)
		if along > most:
			most = along
			best = axis
	next[best] = full[best] * amount
	return next


## createBounceTrack. The last step of a growing shop settles at full height.
func _axis_scale(elapsed: float, bounces: int, start_scale: float, total: float, slow: float, rest: float, begin: float = -1.0) -> float:
	var count := bounces + 1
	var bounce_time := total / float(count)
	if slow > 0.0:
		bounce_time = total / (float(count) + slow - 1.0)
	var span := bounce_time * slow if slow > 0.0 else bounce_time
	var diff := start_scale - rest
	var cursor := 0.0
	# The shop is flattened, then the first leap starts there and settles at full height.
	var from := rest if begin < 0.0 else begin
	for step in count:
		var dest := rest
		if step == count - 1 and rest < 0.5:
			dest = 1.0
		elif step != count - 1 and step % 2 == 1:
			dest = rest - diff
		elif step != count - 1:
			dest = rest + diff
		if elapsed <= cursor + span:
			var blend := clampf((elapsed - cursor) / maxf(span, 0.001), 0.0, 1.0)
			blend = blend * blend * (3.0 - 2.0 * blend)
			return lerpf(from, dest, blend)
		from = dest
		cursor += span
		diff *= 0.5
		span = bounce_time
	return 1.0 if rest < 0.5 else rest


## Every picture on it is swapped for a darker copy of itself. A flat tint over the top drew
## black boxes around the trees and lamps, which are pictures cut out of a square card.
func _darken(landmark: Node, amount: float) -> void:
	if not landmark.has_meta("shade"):
		var made: Dictionary = {}
		_dim(landmark, made)
		landmark.set_meta("shade", made)
	var copies: Dictionary = landmark.get_meta("shade")
	var left := 1.0 - clampf(amount, 0.0, 1.0)
	for source: BaseMaterial3D in copies:
		var full := source.albedo_color
		(copies[source] as BaseMaterial3D).albedo_color = Color(full.r * left, full.g * left, full.b * left, full.a)


func _clear_dark(landmark: Node) -> void:
	landmark.remove_meta("shade")
	_undim(landmark)


func _dim(node: Node, copies: Dictionary) -> void:
	# A shadow is as dark as it gets.
	if String(node.name).to_lower().contains("shadow"):
		return
	var mesh := node as MeshInstance3D
	if mesh != null and mesh.mesh != null and not mesh.has_meta("day_paint"):
		var day: Array = []
		for surface: int in mesh.mesh.get_surface_count():
			day.append(mesh.get_surface_override_material(surface))
			var source := mesh.get_active_material(surface) as BaseMaterial3D
			if source == null:
				continue
			if not copies.has(source):
				copies[source] = source.duplicate()
			mesh.set_surface_override_material(surface, copies[source] as Material)
		mesh.set_meta("day_paint", day)
	for child: Node in node.get_children():
		_dim(child, copies)


func _undim(node: Node) -> void:
	if node.has_meta("day_paint"):
		var day: Array = node.get_meta("day_paint")
		for surface: int in day.size():
			(node as MeshInstance3D).set_surface_override_material(surface, day[surface] as Material)
		node.remove_meta("day_paint")
	for child: Node in node.get_children():
		_undim(child)


## The street already has its own shadows. A suit tower that casts them
## redraws the block every frame.
## The tower is parented beside the street, not inside the visgroup, so hiding
## the block did not hide it. Follow the zone the shop lives in.
func _cull_towers() -> void:
	for block in _actors.keys():
		var building: Variant = _actors[block]
		if not (building is Node3D) or not is_instance_valid(building):
			continue
		var landmark: Node = _landmarks.get(block)
		var show := true
		if landmark != null and is_instance_valid(landmark):
			show = _zone_shown(landmark)
		if bool((building as Node3D).get_meta("tower_sunk", false)):
			show = false
		var actor := building as Node3D
		var hidden := not show
		if actor.visible == show and bool(actor.get_meta("tower_culled", not hidden)) == hidden:
			continue
		actor.visible = show
		actor.set_meta("tower_culled", hidden)
		_tower_collision(actor, show)


func _tower_collision(node: Node, show: bool) -> void:
	if node is CollisionObject3D:
		var body := node as CollisionObject3D
		if body.name == "LandmarkSolid" or body.name == "WallSolid":
			var layer: int = 1 if show else 0
			if body.collision_layer != layer:
				body.collision_layer = layer
	for child in node.get_children():
		_tower_collision(child, show)


func _zone_shown(landmark: Node) -> bool:
	var current: Node = landmark
	while current != null:
		var node_name := String(current.name)
		if node_name.length() >= 4 and node_name.is_valid_int() and current is Node3D:
			return (current as Node3D).is_visible_in_tree()
		current = current.get_parent()
	return true


func _both_sides(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		if mesh.mesh != null and mesh.material_override == null:
			for index in mesh.mesh.get_surface_count():
				var mat := mesh.get_active_material(index) as BaseMaterial3D
				if mat == null or mat.cull_mode == BaseMaterial3D.CULL_DISABLED:
					continue
				var copy := mat.duplicate() as BaseMaterial3D
				copy.cull_mode = BaseMaterial3D.CULL_DISABLED
				mesh.set_surface_override_material(index, copy)
	for child in node.get_children():
		_both_sides(child)


func _front_piece(node: Node, priority: int) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		if mesh.mesh != null:
			for index in mesh.mesh.get_surface_count():
				var mat := mesh.get_active_material(index) as BaseMaterial3D
				if mat == null:
					continue
				var copy := mat.duplicate() as BaseMaterial3D
				copy.cull_mode = BaseMaterial3D.CULL_DISABLED
				copy.render_priority = priority
				mesh.set_surface_override_material(index, copy)
	for child in node.get_children():
		_front_piece(child, priority)


func _quiet(node: Node) -> void:
	if node is GeometryInstance3D:
		var geom := node as GeometryInstance3D
		geom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		geom.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	for child in node.get_children():
		_quiet(child)


func _hear(block: int, elapsed: float) -> void:
	if not _heard.has(block):
		_heard[block] = elapsed
		if elapsed < 0.25:
			_sfx(_DROP_SFX)
		return
	var prev := float(_heard[block])
	if prev < _DROP_TIME and elapsed >= _DROP_TIME:
		_sfx(_LAND_SFX)
	if prev < _TOTAL_TIME and elapsed >= _TOTAL_TIME:
		_sfx(_SETTLE_SFX)
	_heard[block] = elapsed


## animToToon's sounds. The tower weakens, then the shop grows and settles.
func _hear_back(block: int, landmark: Node, elapsed: float) -> void:
	var prev := float(_heard_back.get(block, -1.0))
	_heard_back[block] = elapsed
	if not _zone_shown(landmark):
		return
	if prev < 0.0 and elapsed < 1.0:
		_sfx(_WEAKEN_SFX)
	if prev >= 0.0 and prev < _GROW_AT and elapsed >= _GROW_AT:
		_sfx(_GROW_SFX)
		_sfx(_TOON_SETTLE_SFX)


func _sfx(path: String) -> void:
	var stream := load(path) as AudioStream
	if stream == null:
		return
	var speaker := ToonAudio.effect_player()
	speaker.stream = stream
	speaker.volume_db = -4.0
	add_child(speaker)
	speaker.play()
	speaker.finished.connect(speaker.queue_free)


## Every model file a row's building needs that is not always loaded.
func _files(row: Dictionary) -> PackedStringArray:
	var mix := String(row.get("mix", ""))
	if bool(row.get("cogdo", false)):
		var track := _face_track(row)
		return PackedStringArray([_FIELD.get(track, _FIELD["s"]), _FIELD_LIFTS.get(track, _FIELD_LIFTS["s"])])
	if not _MIXED.has(mix):
		return PackedStringArray()
	var files := PackedStringArray([_MIXED[mix]])
	if _TOP_WINGS.has(mix):
		files.append(_TOP_WINGS[mix])
	return files


func _read_ahead(row: Dictionary) -> void:
	for path: String in _files(row):
		if not _kept.has(path) and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_request(path)


static func _packed(path: String) -> PackedScene:
	if not _kept.has(path):
		var reading := ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
		_kept[path] = (ResourceLoader.load_threaded_get(path) if reading else load(path)) as PackedScene
	return _kept[path]


func _model(track: String) -> PackedScene:
	match track:
		"l":
			return _LEGAL
		"m":
			return _MONEY
		"s":
			return _SALES
		"p":
			return _PROTO
		_:
			return _CORP


func _dress(building: Node3D, row: Dictionary) -> void:
	var track := String(row.get("track", "c"))
	var office := bool(row.get("cogdo", false))
	var door := _find(building, "door_origin")
	if door != null:
		var car := _packed(String(_FIELD_LIFTS.get(track, _FIELD_LIFTS["s"]))) if office else _ELEVATOR
		var elevator := car.instantiate() as Node3D
		if elevator != null:
			door.add_child(elevator)
			elevator.transform = Transform3D.IDENTITY
			_drop_import_spin(elevator)
			# normalizeElevator keeps the car at world scale 1. The lot scale
			# squeezes the tower, not the doors.
			var spun := elevator.global_basis.orthonormalized()
			elevator.global_transform = Transform3D(spun, elevator.global_position)
			building.set_meta("elevator", elevator)
			# loadElevator(cogdo=True) has no floor bulbs and no department medallion.
			if not office:
				_floors(elevator, int(row.get("floors", 1)))
				var story := int(row.get("story", -1))
				_show_story(elevator, story)
				# An occupied building keeps the street doors shut. The floor
				# cars set their own doors and must not inherit that.
				_set_doors(elevator, story >= 0)
				_medallion(elevator, track)
			frame_solid(elevator)
			if office:
				seal_lift(elevator)
			_lift_solid(elevator, 6.06 if office else 6.8, 1.3, not office)
			_lift_doors(elevator, 1.0 if not office and int(row.get("story", -1)) >= 0 else 0.0)
			_CAMERA_WALL.cover(_find_named(elevator, "frame") as MeshInstance3D, elevator, elevator.global_basis.z)
	var origin := _find(building, "sign_origin")
	if origin == null:
		return
	if office or _NAMEPLATE_TRACKS.has(track):
		_mount_nameplate(origin, String(row.get("title", "")).strip_edges(), track, office)
		return
	var the_sign := _SIGN.instantiate() as Node3D
	if the_sign == null:
		return
	origin.add_child(the_sign)
	_drop_import_spin(the_sign)
	_sign_material(the_sign)
	var the_wrap := 17
	var caption := _caption(String(row.get("title", "")), track)
	var metrics := _sign_metrics(caption, the_wrap)
	var text_height := metrics.x
	var z_scale := metrics.y
	# setupSuitBuilding: pos (0, 0, textHeight * 0.8 / zScale), scale (8, 8, 8 * zScale).
	# Local +Y points into the tower. A step the other way keeps the plaque off
	# the front card. Panda draws it there with a decal; without one the wall wins.
	var lift := text_height * 0.8 / z_scale
	the_sign.transform = Transform3D.IDENTITY
	the_sign.position = Vector3(0.0, -0.35, lift)
	the_sign.scale = Vector3(8.0, 8.0, 8.0 * z_scale)
	var label := Label3D.new()
	label.text = caption
	label.font = ToonGui.suit_font()
	label.font_size = 48
	label.pixel_size = 0.02
	label.modulate = Color(1, 1, 1)
	label.outline_modulate = Color(0, 0, 0, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Label3D width is pixels. 20px is narrower than one suit glyph, so the title stacked down the plaque.
	var sample := "0".repeat(the_wrap)
	var cell := label.font.get_string_size(sample, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size)
	label.width = maxf(cell.x, float(the_wrap) * label.font_size)
	label.position = Vector3(0.0, -0.04, -0.21 + text_height * 0.1 / z_scale)
	_aim_title(the_sign, label, origin)
	# The lot squeezes the plaque on X and the sign grows on Z, so a square
	# glyph scale comes out tall and narrow. Widen the line so it fills the frame.
	var glyph := 0.082
	var wide := 1.45
	label.scale = Vector3(glyph * wide, glyph / z_scale, glyph)
	the_sign.add_child(label)


static var _plate_mesh: ArrayMesh
static var _star_rows: Dictionary[int, MultiMesh] = {}
static var _lift_sides: Dictionary[String, ArrayMesh] = {}
static var _lift_step: BoxMesh

## The metal nameplate over the door, as wide as the old plaque. The shop name takes
## the top of it and the department the bottom.
func _mount_nameplate(origin: Node3D, title: String, track: String, office := false) -> void:
	if _plate_mesh == null:
		_plate_mesh = _nameplate_mesh()
	# The lot squeezes the building across. This holder undoes that, so the screws stay
	# round. A sign has Z up and faces -Y, and the holder has Y up and faces +Z.
	var squeeze := origin.global_basis.x.length() / origin.global_basis.z.length()
	var size := Vector2(16.77 * squeeze, 0.0)
	size.y = clampf(size.x * 0.5, 5.8, 7.0)
	if office:
		# Between the doorway and the ledge, with the stars standing on top.
		size = Vector2(11.0, 4.4)
	var holder := Node3D.new()
	holder.name = "NameplateMount"
	origin.add_child(holder)
	holder.position = Vector3(0.0, -0.35, 1.3) if not office else Vector3(0.0, -0.9, 0.2)
	holder.basis = Basis(Vector3(1.0 / squeeze, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))
	var plate := MeshInstance3D.new()
	plate.name = "Nameplate"
	plate.mesh = _plate_mesh
	# The merge would drop its plain metal colors.
	plate.set_meta("no_solid", true)
	plate.scale = Vector3(size.x / 0.5333, size.y / 0.2667, _PLATE_DEEP / 0.031)
	holder.add_child(plate)
	var words := _name_label(_field_caption(title) if office else _company(title, track), Vector2(size.x * 0.79, size.y * 0.5), 1.7)
	words.position = Vector3(0.0, size.y * 0.09, _PLATE_DEEP * 0.62)
	holder.add_child(words)
	var dept := _name_label(String(_NAMES.get(track, "Bossbot")), Vector2(size.x * 0.6, size.y * 0.17), 1.2)
	dept.name = "DeptName"
	dept.position = Vector3(0.0, size.y * -0.27, _PLATE_DEEP * 0.62)
	holder.add_child(dept)


const _PLATE_DEEP := 0.72


## The model comes in seven pieces. Everything but the name field is plain color, so
## those become one surface painted by its corners, and the plate costs two draws.
## The stars stand on an office's nameplate. An office that is already up only gets new
## stars when they change. A row of them is one mesh drawn once, and offices share it.
func _hang_stars(building: Node3D, row: Dictionary) -> void:
	var stars := office_stars(row, preload("res://scenes/interiors/shop_door.gd").street_zone(get_parent().scene_file_path))
	var shown := building.find_child("OfficeStars", true, false) as MultiMeshInstance3D
	if shown == null:
		var plate := building.find_child("NameplateMount", true, false) as Node3D
		if plate == null:
			return
		shown = MultiMeshInstance3D.new()
		shown.name = "OfficeStars"
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plate.add_child(shown)
		shown.position = Vector3(0.0, 2.2 + _STAR_SIZE * 0.4, 0.5)
	if shown.multimesh == null or shown.multimesh.instance_count != stars:
		shown.multimesh = _star_row(stars)
	if building.has_meta("elevator"):
		lift_stars(building.get_meta("elevator") as Node3D, stars)


## A Field Office's doors slide out from in front of nothing: with them shut, the sky showed on
## both sides and Toons could walk through. This puts a wall behind each door, painted like the
## door's own back, and makes the whole car solid. X across, Y in, Z up.
static func seal_lift(car: Node3D) -> void:
	if car == null or car.get_node_or_null("LiftSides") != null:
		return
	seal_sides(car, car)
	_lift_block(car, "LiftWalls", [
		[Vector3(4.6, 0.5, 11.0), Vector3(6.35, 0.6, 5.5)],
		[Vector3(4.6, 0.5, 11.0), Vector3(-6.35, 0.6, 5.5)],
		[Vector3(0.5, 6.0, 11.0), Vector3(4.3, 3.4, 5.5)],
		[Vector3(0.5, 6.0, 11.0), Vector3(-4.3, 3.4, 5.5)],
		[Vector3(9.0, 0.5, 11.0), Vector3(0.0, 6.3, 5.5)],
	])
	_lift_block(car, "LiftDoors", [[Vector3(8.2, 0.6, 10.0), Vector3(0.0, 0.1, 5.0)]])


## The panels alone. The maze's exit has the same doors, a level further down in its model.
static func seal_sides(model: Node3D, holder: Node3D) -> void:
	var key := model.scene_file_path
	if not _lift_sides.has(key):
		_lift_sides[key] = _lift_side_mesh(model)
	var sides := MeshInstance3D.new()
	sides.name = "LiftSides"
	sides.mesh = _lift_sides[key]
	sides.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(sides)


## On the street, nothing was solid inside an elevator: a Toon who walked through the shut
## doors behind a party that was already riding fell out of the world. deep is where the back
## wall is, doors where the doors shut.
static func _lift_solid(car: Node3D, deep: float, doors: float, sides: bool = false) -> void:
	if car == null:
		return
	var boxes: Array = [[Vector3(9.0, deep + 0.6, 2.0), Vector3(0.0, deep * 0.5 - 0.2, -0.9)]]
	if car.get_node_or_null("LiftWalls") == null:
		boxes.append([Vector3(0.5, deep, 9.0), Vector3(4.25, deep * 0.5 + 0.8, 4.5)])
		boxes.append([Vector3(0.5, deep, 9.0), Vector3(-4.25, deep * 0.5 + 0.8, 4.5)])
		boxes.append([Vector3(9.0, 0.5, 9.0), Vector3(0.0, deep + 0.25, 4.5)])
	if sides:
		# The panels beside the doors.
		boxes.append([Vector3(4.2, 0.5, 9.0), Vector3(6.1, 1.05, 4.5)])
		boxes.append([Vector3(4.2, 0.5, 9.0), Vector3(-6.1, 1.05, 4.5)])
	# On a few lots the ground stops short of the doors, because the shop covered that part.
	# This lies a little under the ground, so it only shows where there is none.
	var step := Vector3(17.2, 5.6, 1.0)
	var spot := Vector3(0.0, -2.2, -0.56)
	boxes.append([step, spot])
	_lift_block(car, "LiftFloor", boxes)
	if _lift_step == null:
		_lift_step = BoxMesh.new()
		_lift_step.size = step
		var stone := StandardMaterial3D.new()
		stone.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		stone.albedo_color = _BASE_COLOR
		_lift_step.material = stone
	var base := MeshInstance3D.new()
	base.name = "LiftStep"
	base.mesh = _lift_step
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	car.add_child(base)
	base.position = spot
	if car.get_node_or_null("LiftDoors") == null:
		_lift_block(car, "LiftDoors", [[Vector3(8.0, 0.6, 9.0), Vector3(0.0, doors, 4.5)]])


static func _lift_side_mesh(car: Node3D) -> ArrayMesh:
	var made := ArrayMesh.new()
	for side: float in [-1.0, 1.0]:
		var face := _find_named(car, "left_door_face" if side < 0.0 else "right_door_face") as MeshInstance3D
		if face == null:
			var door := _find_named(car, "left_door" if side < 0.0 else "right_door")
			var parts: Array[Node] = [] if door == null else door.find_children("*", "MeshInstance3D", true, false)
			if parts.is_empty():
				continue
			face = parts[0] as MeshInstance3D
		# The part of the picture that the back of the door shows.
		var arrays := face.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var spots: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var paint := Rect2()
		var most := 0.0
		for at: int in range(0, order.size(), 3):
			var size := (verts[order[at + 1]] - verts[order[at]]).cross(verts[order[at + 2]] - verts[order[at]])
			if absf(size.y) > most and minf(verts[order[at]].y, minf(verts[order[at + 1]].y, verts[order[at + 2]].y)) > 0.3:
				most = absf(size.y)
				paint = Rect2(spots[order[at]], Vector2.ZERO).expand(spots[order[at + 1]]).expand(spots[order[at + 2]])
		var wall := SurfaceTool.new()
		wall.begin(Mesh.PRIMITIVE_TRIANGLES)
		var near := 4.02 * side
		var far := 8.62 * side
		for front: bool in [true, false]:
			wall.set_normal(Vector3(0.0, -1.0 if front else 1.0, 0.0))
			var corners: Array[Vector2] = [Vector2(minf(near, far), 0.0), Vector2(minf(near, far), 10.6), Vector2(maxf(near, far), 10.6), Vector2(maxf(near, far), 0.0)]
			for corner: int in ([0, 1, 2, 0, 2, 3] if front else [0, 2, 1, 0, 3, 2]):
				var spot: Vector2 = corners[corner]
				wall.set_uv(paint.position + paint.size * Vector2(0.05 + 0.9 * float(corner > 1), 0.05 + 0.9 * float(corner == 0 or corner == 3)))
				wall.add_vertex(Vector3(spot.x, 0.4 if front else 0.42, spot.y))
		wall.generate_tangents()
		wall.set_material(face.mesh.surface_get_material(0))
		wall.commit(made)
	return made


static func _lift_block(car: Node3D, block_name: String, boxes: Array) -> void:
	var body := StaticBody3D.new()
	body.name = block_name
	body.collision_layer = 1
	body.collision_mask = 0
	for item: Array in boxes:
		var box := BoxShape3D.new()
		box.size = item[0]
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.position = item[1]
		body.add_child(shape)
	# A shared building is stretched to its lot. A solid must not be, so it stands on its own.
	var stretched := not car.global_basis.get_scale().is_equal_approx(Vector3.ONE)
	body.top_level = stretched
	car.add_child(body)
	if stretched:
		body.global_transform = car.global_transform.orthonormalized()


## Only shut doors stop a Toon.
static func _lift_doors(car: Node, closed: float) -> void:
	var doors := car.get_node_or_null("LiftDoors") as StaticBody3D
	var layer := 1 if closed > 0.9 else 0
	if doors != null and doors.collision_layer != layer:
		doors.collision_layer = layer


## A Field Office's stars on the back wall of its elevator, on the street and on every floor.
static func lift_stars(car: Node3D, stars: int) -> void:
	if car == null:
		return
	var shown := car.get_node_or_null("LiftStars") as MultiMeshInstance3D
	if shown == null:
		shown = MultiMeshInstance3D.new()
		shown.name = "LiftStars"
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		car.add_child(shown)
		# The car has Z up and its doors toward -Y.
		shown.position = _LIFT_STARS
		shown.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		shown.scale = Vector3.ONE * _LIFT_STARS_SIZE
	if shown.multimesh == null or shown.multimesh.instance_count != stars:
		shown.multimesh = _star_row(stars)


static func _star_row(stars: int) -> MultiMesh:
	if _star_rows.has(stars):
		return _star_rows[stars]
	var scene := _STAR.instantiate()
	var made := MultiMesh.new()
	made.transform_format = MultiMesh.TRANSFORM_3D
	made.use_colors = true
	var star := (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.duplicate() as ArrayMesh
	var metal := star.surface_get_material(0).duplicate() as BaseMaterial3D
	metal.vertex_color_use_as_albedo = true
	metal.vertex_color_is_srgb = true
	star.surface_set_material(0, metal)
	made.mesh = star
	made.instance_count = stars
	for index: int in stars:
		var across := (float(index) - float(stars - 1) * 0.5) * _STAR_GAP
		made.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3.ONE * _STAR_SIZE), Vector3(across, 0.0, 0.0)))
		made.set_instance_color(index, _STAR_TINT[_RULES.star_metal(index + 1)])
	scene.free()
	_star_rows[stars] = made
	return made


static func _nameplate_mesh() -> ArrayMesh:
	var scene := _NAMEPLATE.instantiate()
	var source := (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	var painted := SurfaceTool.new()
	painted.begin(Mesh.PRIMITIVE_TRIANGLES)
	var made := ArrayMesh.new()
	for index: int in source.get_surface_count():
		var metal := source.surface_get_material(index) as StandardMaterial3D
		var arrays := source.surface_get_arrays(index)
		if metal.albedo_texture != null:
			made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			made.surface_set_material(0, metal)
			continue
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for corner: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
			painted.set_color(metal.albedo_color)
			painted.set_normal(norms[corner])
			painted.add_vertex(verts[corner])
	painted.index()
	painted.commit(made)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.68
	paint.metallic = 0.14
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	made.surface_set_material(made.get_surface_count() - 1, paint)
	scene.free()
	return made


## The pupils and lids of an ordinary Cog building, on a node of their own. They move, so they
## must stay out of the one flat mesh that the rest of the building becomes. Null when it has none.
func _take_eyes(building: Node3D) -> Node3D:
	var parts: Array[Node] = []
	if building.get_node_or_null("BlinkLid_L") == null:
		return null
	for child: Node in building.get_children():
		if child is AnimationPlayer or String(child.name).contains("BlinkLid") or String(child.name).contains("Pupil"):
			parts.append(child)
	var eyes := Node3D.new()
	eyes.name = "Eyes"
	# The model's own parts stand with Z up here, but the eyes were made with Y up.
	eyes.basis = Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))
	for part: Node in parts:
		building.remove_child(part)
		part.owner = null
		eyes.add_child(part)
	return eyes


## The top half of a Field Office and its eyes, which rock and look around. They stay out of
## the flat mesh too. The steps to them keep their names, so the animation still finds them.
func _take_face(building: Node3D) -> Node3D:
	var body := building.get_node_or_null("office") as Node3D
	var upper := building.get_node_or_null("office/Upper") as Node3D
	if body == null or upper == null:
		return null
	var face := Node3D.new()
	face.name = "Eyes"
	var step := Node3D.new()
	step.name = "office"
	face.add_child(step)
	_use_vertex_colors(upper)
	body.remove_child(upper)
	upper.owner = null
	step.add_child(upper)
	for found: Node in building.find_children("*", "AnimationPlayer", false, false):
		building.remove_child(found)
		found.owner = null
		face.add_child(found)
	return face


## Blinks and looks around for as long as the building stands, each one at its own moment.
func _start_eyes(eyes: Node3D) -> void:
	for part: Node in eyes.get_children():
		var card := part as MeshInstance3D
		if card != null:
			card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for found: Node in eyes.find_children("*", "AnimationPlayer", false, false):
		var player := found as AnimationPlayer
		var clip := String(player.get_animation_list()[0])
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		player.play(clip)
		player.seek(randf() * player.get_animation(clip).length, true)


func _drop_import_spin(root: Node3D) -> void:
	for child in root.get_children():
		if not (child is Node3D):
			continue
		var body := child as Node3D
		var basis := body.basis
		var z_up := basis.x.distance_to(Vector3(1, 0, 0)) < 0.02
		z_up = z_up and basis.y.distance_to(Vector3(0, 0, -1)) < 0.02
		z_up = z_up and basis.z.distance_to(Vector3(0, 1, 0)) < 0.02
		if z_up:
			body.basis = Basis.IDENTITY
		return


## TextNode.getHeight for a two-or-three line plaque, then (height + 2) / 3.
## A cog building wraps at 17.
func _sign_metrics(caption: String, the_wrap: int = 17) -> Vector2:
	var height := 0.0
	var limit := maxi(the_wrap, 1)
	for line in caption.split("\n"):
		var remain := line
		if remain.is_empty():
			height += 1.0
			continue
		while not remain.is_empty():
			height += 1.0
			if remain.length() <= limit:
				break
			var window := remain.substr(0, limit + 1)
			var space := window.rfind(" ")
			var cut := limit
			if space > 0:
				cut = space + 1
			remain = remain.substr(cut)
	return Vector2(height, (height + 2.0) / 3.0)


func _field_caption(title: String) -> String:
	var line := title.strip_edges()
	if line == "":
		return "Cog Field Office"
	return line + " Field Office"


## The shop's name with the Cogs' ending. Leave the department out for a shared building.
static func _company(title: String, track := "") -> String:
	var line := title.strip_edges()
	return "%s, %s" % [line if line != "" else "Cogs", _ENDINGS.get(track, "Inc.")]


## The name on the tag that floats at a Cog building. It is the same as on its sign.
func tag_title(row: Dictionary) -> String:
	var title := String(row.get("title", ""))
	if bool(row.get("cogdo", false)):
		return _field_caption(title)
	return _company(title, "" if _MIXED.has(String(row.get("mix", ""))) else _face_track(row))


func _caption(title: String, track: String) -> String:
	return _company(title, track) + "\n" + String(_NAMES.get(track, "Bossbot"))


func _floors(elevator: Node, floors: int) -> void:
	elevator.set_meta("floor_count", maxi(floors, 1))


## DistributedElevatorExt.setFloor. story is the 0-based floor a group is on.
## -1 is an empty elevator: every bulb stays at LIGHT_OFF.
func _show_story(elevator: Node, story: int) -> void:
	var floors := int(elevator.get_meta("floor_count", 1))
	if elevator.has_meta("mixed_model"):
		_mixed_lights(elevator.get_meta("mixed_model") as Node3D, floors, story)
		return
	var lights: Array[Node] = []
	_collect_lights(elevator, lights)
	for light in lights:
		var digit := str(light.name).substr(str(light.name).length() - 1, 1)
		if not digit.is_valid_int():
			continue
		var index := int(digit) - 1
		if index < 0 or index >= floors:
			light.visible = false
			continue
		light.visible = true
		var color := _LIGHT_OFF
		if story >= 0 and index == story:
			color = _LIGHT_ON
		_paint_bulb(light, color)


## The model's own lights: one lit lamp per floor. While toons are inside, only
## the floor they are on stays bright.
func _mixed_lights(model: Node3D, floors: int, story: int) -> void:
	_MIXED_LIGHTS.set_floor_count(model, floors)
	if story < 0:
		return
	for index in floors:
		var lens := _find_exact(model, "FloorLens%d" % (index + 1)) as MeshInstance3D
		if lens == null or index == story:
			continue
		var dim := StandardMaterial3D.new()
		dim.albedo_color = Color("6b573b")
		lens.material_override = dim


## Door the suit-building nametag hangs on. The landmark stands in until the car exists.
func marker(block: int) -> Vector3:
	var spot := elevator_spot(block)
	if spot != Vector3.ZERO:
		return spot
	var have: Variant = _landmarks.get(block)
	if have is Node3D and is_instance_valid(have):
		return (have as Node3D).global_position + Vector3.UP * 4.0
	return Vector3.ZERO


## Where Toons end up when they come out of this building: on the sidewalk, away from the
## Cogs' path and outside everything the shop brings back with it. One spot for each seat.
func exit_spots(block: int, elevator: Node3D) -> Array[Vector3]:
	return _spots_clear_of(_shop_solids(block), elevator_frame(block, elevator), [-4.6, 4.6, -1.6, 1.6])


func _spots_clear_of(walls: Array[CollisionObject3D], frame: Transform3D, sides: Array[float]) -> Array[Vector3]:
	# The shop's walls are off while the Cogs have it. They count as if they were back.
	var layers: Array[int] = []
	for wall in walls:
		layers.append(wall.collision_layer)
		wall.collision_layer = 1
	var out := -frame.basis.y
	var turned := Vector3(out.x, 0.0, out.z).cross(Vector3.UP).dot(frame.basis.x) < 0.0
	var wanted: Array[float] = []
	for side in sides:
		wanted.append(-side if turned else side)
	var spots := _SAFE.out_of(get_parent() as Node3D, frame.origin, out, wanted)
	for index in walls.size():
		walls[index].collision_layer = layers[index]
	return spots


func _shop_solids(block: int) -> Array[CollisionObject3D]:
	var out: Array[CollisionObject3D] = []
	var landmark: Node = _landmarks.get(block)
	if landmark == null or not is_instance_valid(landmark):
		return out
	_remember_block(landmark as Node3D)
	var pieces: Array = [landmark]
	pieces.append_array(landmark.get_meta("block_nodes", []))
	pieces.append_array(landmark.get_meta("door_props", []))
	for piece: Variant in pieces:
		if not is_instance_valid(piece):
			continue
		var solid := (piece as Node).get_node_or_null("LandmarkSolid") as CollisionObject3D
		if solid != null and not out.has(solid):
			out.append(solid)
	return out


## A Toon who stands where a shop comes back, or where a Cog building lands, steps out of it.
func _free_toon(walls: Array[CollisionObject3D], frame: Transform3D) -> void:
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if toon == null or walls.is_empty():
		return
	if bool(toon.call("held_for_battle")):
		# Looked at again when the battle lets go of the Toon.
		_held_back.append([walls, frame])
		set_process(true)
		return
	var feet: Vector3 = toon.call("battle_point")
	var out := -frame.basis.y
	var space := (get_parent() as Node3D).get_world_3d().direct_space_state
	if feet.distance_to(frame.origin) > 45.0:
		return
	if not _SAFE.is_stuck(space, feet, out, walls):
		# Behind or beside the building, the way out may be gone without touching anything.
		if await _SAFE.can_leave(get_parent() as Node3D, feet):
			return
		if not is_inside_tree() or not is_instance_valid(toon) or bool(toon.call("held_for_battle")):
			return
		feet = toon.call("battle_point")
		if feet.distance_to(frame.origin) > 45.0:
			return
	var side := clampf((feet - frame.origin).dot(frame.basis.x.normalized()), -4.6, 4.6)
	var spot := _spots_clear_of(walls, frame, [side])[0]
	toon.call("visit_friend", spot + Vector3.UP * 0.1, rad_to_deg(atan2(-out.x, -out.z)))


## Shops that came back and buildings that landed while the Toon was in a battle.
func _free_held() -> void:
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if toon != null and bool(toon.call("held_for_battle")):
		return
	var waiting := _held_back
	_held_back = []
	for item: Array in waiting:
		var walls: Array[CollisionObject3D] = []
		for wall: Variant in item[0]:
			if is_instance_valid(wall):
				walls.append(wall as CollisionObject3D)
		await _free_toon(walls, item[1])


## Once for each Cog building, when it is down.
func _landed(block: int, building: Node3D) -> void:
	if building == null or building.has_meta("landed"):
		return
	building.set_meta("landed", true)
	var lift := elevator_node(block)
	if lift == null:
		return
	var walls: Array[CollisionObject3D] = []
	for found: Node in building.find_children("*", "StaticBody3D", true, false):
		walls.append(found as CollisionObject3D)
	_free_toon(walls, elevator_frame(block, lift))


func elevator_spot(block: int) -> Vector3:
	var have: Variant = _actors.get(block)
	if not (have is Node3D) or not is_instance_valid(have):
		return Vector3.ZERO
	var building := have as Node3D
	var door := _find(building, "elevator")
	if door == null:
		return building.global_position
	return door.global_position


## The suit elevator hung on this building's door. Null until the takeover has landed.
func elevator_node(block: int) -> Node3D:
	var have: Variant = _actors.get(block)
	if not (have is Node) or not is_instance_valid(have):
		return null
	if not (have as Node).has_meta("elevator"):
		return null
	var elevator: Variant = (have as Node).get_meta("elevator")
	if elevator is Node3D and is_instance_valid(elevator):
		return elevator
	return null


## Where the elevator stands while the tower is at full size. A bouncing or
## sinking tower must not move the toons who just ran out of it.
func elevator_frame(block: int, elevator: Node3D) -> Transform3D:
	var tower: Variant = _actors.get(block)
	if not (tower is Node3D) or not is_instance_valid(tower) or not (tower as Node).has_meta("rest"):
		return elevator.global_transform
	var rest: Transform3D = (tower as Node).get_meta("rest")
	return rest * ((tower as Node3D).global_transform.affine_inverse() * elevator.global_transform)


func set_doors(block: int, closed: float) -> void:
	var have: Variant = _actors.get(block)
	if not (have is Node) or not is_instance_valid(have):
		return
	if not (have as Node).has_meta("elevator"):
		return
	var elevator: Node = (have as Node).get_meta("elevator")
	if not is_instance_valid(elevator):
		return
	_lift_doors(elevator, closed)
	if _move_mixed_elevator_doors(elevator, closed):
		return
	var slide := _DOOR_SLIDE * clampf(closed, 0.0, 1.0)
	var left := _find(elevator, "left-door")
	if left == null:
		left = _find(elevator, "left_door")
	var right := _find(elevator, "right-door")
	if right == null:
		right = _find(elevator, "right_door")
	if left != null:
		left.position.x = slide
	if right != null:
		right.position.x = -slide


func set_story(block: int, story: int) -> void:
	var have: Variant = _actors.get(block)
	if not (have is Node) or not is_instance_valid(have):
		return
	if not (have as Node).has_meta("elevator"):
		return
	var elevator: Node = (have as Node).get_meta("elevator")
	# Lights only. set_doors runs first on every frame, and a story of -1 while
	# the doors were closing threw them open again.
	if is_instance_valid(elevator):
		_show_story(elevator, story)


## DistributedSuitInterior.setElevatorLights. The street car and both floor
## cars use the same bulbs.
func paint_elevator(elevator: Node, floors: int, story: int) -> void:
	if elevator == null or not is_instance_valid(elevator):
		return
	_floors(elevator, floors)
	_show_story(elevator, story)


func _paint_bulb(node: Node, color: Color) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		mesh.material_override = _bulb_paint(mesh.get_active_material(0) as StandardMaterial3D, color)
	for child in node.get_children():
		_paint_bulb(child, color)


## Every bulb with the same look shares one material that is never thrown away. Each bulb
## used to have its own, and removing a building froze the game while they were deleted.
static func _bulb_paint(source: StandardMaterial3D, color: Color) -> StandardMaterial3D:
	var picture: Texture2D = source.albedo_texture if source != null else null
	var key := "%d %s" % [picture.get_instance_id() if picture != null else 0, color.to_html()]
	if _bulb_paints.has(key):
		return _bulb_paints[key]
	var mat := source.duplicate() as StandardMaterial3D if source != null else StandardMaterial3D.new()
	# setColor on the bulb. Unshaded keeps LIGHT_OFF gray and LIGHT_ON white
	# instead of letting the street shade both of them the same.
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	var lit := color.r > 0.75
	mat.emission_enabled = lit
	if lit:
		mat.emission = Color.WHITE
		mat.emission_texture = mat.albedo_texture
		mat.emission_energy_multiplier = 1.0
	_bulb_paints[key] = mat
	return mat


func _move_mixed_elevator_doors(elevator: Node, closed: float) -> bool:
	if not elevator.has_meta("mixed_model"):
		return false
	var open_amount := 1.0 - clampf(closed, 0.0, 1.0)
	for the_name in ["left-door", "right-door"]:
		var slider := elevator.get_node_or_null(NodePath(the_name)) as Node3D
		if slider != null:
			var offset: Vector3 = slider.get_meta("mixed_open_offset", Vector3.ZERO)
			# Clear the jamb first; then slide sideways into the pocket.
			slider.position = Vector3(offset.x * smoothstep(0.18, 1.0, open_amount), offset.y * smoothstep(0.0, 0.38, open_amount), offset.z * open_amount)
	return true


func _set_doors(elevator: Node, closed: bool) -> void:
	_lift_doors(elevator, 1.0 if closed else 0.0)
	if _move_mixed_elevator_doors(elevator, 1.0 if closed else 0.0):
		return
	var left := _find(elevator, "left-door")
	if left == null:
		left = _find(elevator, "left_door")
	var right := _find(elevator, "right-door")
	if right == null:
		right = _find(elevator, "right_door")
	var slide: float = _DOOR_SLIDE if closed else 0.0
	if left != null:
		left.position.x = slide
	if right != null:
		right.position.x = -slide


func _collect_lights(node: Node, into: Array[Node]) -> void:
	if str(node.name).begins_with("floor_light_"):
		into.append(node)
	for child in node.get_children():
		_collect_lights(child, into)


func _medallion(elevator: Node, track: String) -> void:
	var cab := _find_exact(elevator, "elevator")
	if cab == null:
		cab = elevator
	var plaque := dept_plaque(track)
	if plaque == null:
		return
	plaque.position = Vector3(0.0, 6.74, 6.36)
	plaque.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	cab.add_child(plaque)


## A soft round light. It is brightest where the rim of the badge is.
static func _badge_glow() -> Texture2D:
	if _glow_art == null:
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.54, 0.7, 1.0])
		fade.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1.0, 1.0, 1.0, 0.45), Color(1.0, 1.0, 1.0, 0.0)])
		_glow_art = GradientTexture2D.new()
		_glow_art.gradient = fade
		_glow_art.width = 128
		_glow_art.height = 128
		_glow_art.fill = GradientTexture2D.FILL_RADIAL
		_glow_art.fill_from = Vector2(0.5, 0.5)
		_glow_art.fill_to = Vector2(1.0, 0.5)
	return _glow_art


static func _icon(track: String) -> Texture2D:
	match track:
		"l":
			return _LEGAL_ICON
		"m":
			return _MONEY_ICON
		"s":
			return _SALES_ICON
		"p":
			return _PROTO_ICON
		_:
			return _CORP_ICON


## The doorway stays open. The metal frame, its corners, and the light panel
## are the solid shell around that opening.
static func frame_solid(elevator: Node) -> void:
	if elevator == null:
		return
	for piece in ["frame", "corners", "light_panel_frame"]:
		var mesh := _find_named(elevator, piece) as MeshInstance3D
		if mesh == null or mesh.mesh == null or mesh.get_node_or_null(piece + "_col") != null:
			continue
		mesh.create_trimesh_collision()
		var body := mesh.get_node_or_null(piece + "_col") as StaticBody3D
		if body == null:
			continue
		body.collision_layer = 1
		body.collision_mask = 0


static func _find_named(root: Node, wanted: String) -> Node3D:
	for child in root.get_children():
		if str(child.name) == wanted and child is Node3D:
			return child as Node3D
		var found := _find_named(child, wanted)
		if found != null:
			return found
	return null


## The shell around the elevator has vertex colors and no texture. Leaving
## them off draws those faces solid white on every department.
func _use_vertex_colors(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		# A paint over the whole mesh hides these. Adding one under it made Godot print a
		# page of errors when the building went away, which froze the game.
		if mesh.mesh != null and mesh.material_override == null:
			for index in mesh.mesh.get_surface_count():
				var arrays: Array = mesh.mesh.surface_get_arrays(index)
				if arrays[Mesh.ARRAY_COLOR] == null:
					continue
				var mat := mesh.get_active_material(index) as StandardMaterial3D
				if mat == null or mat.vertex_color_use_as_albedo or mat.albedo_texture != null:
					continue
				var copy := mat.duplicate() as StandardMaterial3D
				copy.vertex_color_use_as_albedo = true
				mesh.set_surface_override_material(index, copy)
	for child in node.get_children():
		_use_vertex_colors(child)


func _sign_material(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		if mesh.mesh != null:
			for index in mesh.mesh.get_surface_count():
				var mat := mesh.get_active_material(index) as BaseMaterial3D
				if mat == null:
					continue
				var copy := mat.duplicate() as BaseMaterial3D
				copy.cull_mode = BaseMaterial3D.CULL_DISABLED
				copy.render_priority = 2
				mesh.set_surface_override_material(index, copy)
	for child in node.get_children():
		_sign_material(child)


## The sb node is the suit slot. tb is the toon shop and is left at scale 1.
func _suit_slot(landmark: Node3D) -> Node3D:
	var prefix := "sb%d_" % _block_of(str(landmark.name))
	var found := _find_prefix(get_parent(), prefix)
	if found == null:
		return landmark
	return found


## The lot a Field Office stands on. An animated shop's slot is not squeezed to the lot like the
## others, which would put the office 7 to one side.
func _office_lot(landmark: Node3D) -> Transform3D:
	var lot := _suit_slot(landmark).global_transform
	if String(landmark.name).to_lower().contains("animated_building"):
		lot.basis.x *= 0.543667
	lot.origin -= lot.basis.y.normalized() * _OFFICE_OUT
	return lot


func _find_prefix(node: Node, prefix: String) -> Node3D:
	if node is Node3D and String(node.name).begins_with(prefix):
		return node as Node3D
	for child in node.get_children():
		var found := _find_prefix(child, prefix)
		if found != null:
			return found
	return null


func _aim_title(the_sign: Node3D, label: Label3D, origin: Node3D) -> void:
	# Label3D faces its -Z. The plaque's local -Y is the sidewalk, local Z is up.
	# The slot's basis turns those axes over, so the title is rotated to match the eyes.
	var right := -origin.global_basis.x.normalized()
	var up := -origin.global_basis.z.normalized()
	var into := origin.global_basis.y.normalized()
	var world_basis := Basis(right, up, into).orthonormalized()
	var sign_basis := the_sign.global_transform.basis.orthonormalized()
	label.basis = sign_basis.inverse() * world_basis


func _remember_block(landmark: Node3D) -> void:
	if landmark.has_meta("block_nodes"):
		return
	var block := _block_of(str(landmark.name))
	var nodes: Array[Node3D] = []
	_collect_block(get_parent(), block, nodes)
	landmark.set_meta("block_nodes", nodes)


func _collect_block(node: Node, block: int, into: Array[Node3D]) -> void:
	if node is Node3D and _block_root(node, block):
		into.append(node as Node3D)
	for child in node.get_children():
		_collect_block(child, block, into)


func _block_root(node: Node, block: int) -> bool:
	var the_name := str(node.name)
	if not the_name.begins_with("tb") or _block_of(the_name) != block:
		return false
	var parent := node.get_parent()
	if parent != null and str(parent.name).begins_with("tb") and _block_of(str(parent.name)) == block:
		return false
	return true


func _remember_props(landmark: Node3D, building: Node3D) -> void:
	if landmark.has_meta("door_props") or building == null:
		return
	var door := _find(building, "door_origin")
	var props: Array[Node3D] = []
	if door != null:
		_collect_props(get_parent(), door, props)
	landmark.set_meta("door_props", props)


func _collect_props(node: Node, door: Node3D, into: Array[Node3D]) -> void:
	var low := str(node.name).to_lower()
	if node is Node3D and low.begins_with("interactive_prop_"):
		var prop := node as Node3D
		var delta := prop.global_position - door.global_position
		var outward := door.global_basis.y.normalized()
		var right := Vector3.UP.cross(outward).normalized()
		var ahead := delta.dot(outward)
		var side := absf(delta.dot(right))
		if side < 12.0 and ahead > -3.0 and ahead < 16.0 and absf(delta.y) < 8.0:
			into.append(prop)
	for child in node.get_children():
		_collect_props(child, door, into)


func _squash_taken(landmark: Node3D, crush: float, darken: float) -> void:
	_squash_list(landmark, "block_nodes", crush, darken, false)
	_squash_list(landmark, "door_props", crush, 0.0, false)


func _hide_taken(landmark: Node3D) -> void:
	_squash_list(landmark, "block_nodes", 1.0, 0.0, true)
	_squash_list(landmark, "door_props", 1.0, 0.0, true)


## A Field Office brings solid walls for its whole lot. The shop's own would stand in front of
## the elevator on some lots. The shapes are switched off and not the layer, which the street
## sets again whenever this part of it comes into view.
func _clear_office_lot(landmark: Node3D) -> void:
	if landmark.has_meta("office_lot"):
		return
	landmark.set_meta("office_lot", true)
	for item: Variant in landmark.get_meta("block_nodes", []):
		if is_instance_valid(item) and item != landmark:
			_switch_solids(item as Node, false)


func _switch_solids(piece: Node, on: bool) -> void:
	for body: Node in piece.find_children("*Solid", "StaticBody3D", true, false):
		for shape: Node in body.get_children():
			if shape is CollisionShape3D:
				(shape as CollisionShape3D).disabled = not on


func _squash_list(landmark: Node3D, key: String, crush: float, darken: float, hide: bool) -> void:
	if not landmark.has_meta(key):
		return
	var rows: Array = landmark.get_meta(key)
	for item in rows:
		if not (item is Node3D) or not is_instance_valid(item):
			continue
		var body := item as Node3D
		if not body.has_meta("shop_scale"):
			body.set_meta("shop_scale", body.scale)
		var shop_scale: Vector3 = body.get_meta("shop_scale")
		if hide:
			if body.visible or body.has_meta("shade"):
				body.visible = false
				body.scale = shop_scale
				_clear_dark(body)
				preload("res://scenes/playgrounds/street_batch.gd").touch(body)
			# The suit wall stands on this flat's footprint, so the solid stays.
			var solid := body.get_node_or_null("LandmarkSolid") as CollisionObject3D
			if solid != null and not body.has_meta("cog_walls"):
				solid.collision_layer = 0
			continue
		var next := _squashed(body, shop_scale, crush)
		body.visible = true
		preload("res://scenes/playgrounds/street_batch.gd").unfold(body)
		if body.scale != next:
			body.scale = next
		if darken > 0.0:
			_darken(body, darken)
		elif body.has_meta("shade"):
			_clear_dark(body)


func _find_landmarks(root: Node) -> Dictionary:
	var found := {}
	_walk_landmarks(root, found)
	return found


func _walk_landmarks(node: Node, found: Dictionary) -> void:
	var the_name := str(node.name)
	if the_name.begins_with("tb") and (the_name.contains("toon_landmark") or the_name.contains("animated_building")):
		var block := _block_of(the_name)
		if block >= 0:
			found[block] = node
	for child in node.get_children():
		_walk_landmarks(child, found)


func _block_of(node_name: String) -> int:
	var digits := ""
	var index := 2
	while index < node_name.length() and node_name.substr(index, 1).is_valid_int():
		digits += node_name.substr(index, 1)
		index += 1
	if digits.is_empty():
		return -1
	return int(digits)


func _find(root: Node, needle: String) -> Node3D:
	if str(root.name).contains(needle) and root is Node3D:
		return root as Node3D
	for child in root.get_children():
		var found := _find(child, needle)
		if found != null:
			return found
	return null


func _find_exact(root: Node, wanted: String) -> Node3D:
	for child in root.get_children():
		if str(child.name) == wanted and child is Node3D:
			return child as Node3D
		var found := _find_exact(child, wanted)
		if found != null:
			return found
	return null
