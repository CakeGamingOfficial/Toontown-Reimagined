extends Node3D

## Barnyard Boulevard, zone 7100, from Funny Farm to Sleep Street.
## The road, gardens and barns are one model. The shops, hay and flower beds are
## placed from barnyard_street.json, which also lists what is solid.
## Cogs from a taken shop come and go through the outhouses, since there are no
## side doors here. barnyard_boulevard_buildings.json says which one.
## This node sits under the street scene as Geometry. It is ready before the
## street is, so the tunnels are here when the toon looks for them.

const _PLAN := "res://assets/neighborhoods/funny_farm/barnyard_new/barnyard_street.json"
## Preloaded, so the tunnel trip loads them in the background.
const _GROUND := preload("res://assets/neighborhoods/funny_farm/barnyard_new/barnyard_street.glb")
const _OUTHOUSE := preload("res://assets/neighborhoods/funny_farm/barnyard_new/outhouse.glb")
const _OUTHOUSE_DOOR := preload("res://assets/neighborhoods/funny_farm/barnyard_new/outhouse_door.glb")
const _OPEN_SFX := preload("res://assets/interiors/hq/Door_Open_1.ogg")
const _CLOSE_SFX := preload("res://assets/interiors/hq/Door_Close_1.ogg")
const _MODELS := {
	"hay": preload("res://assets/neighborhoods/funny_farm/FF_Haybale.glb"),
	"flowers": preload("res://assets/neighborhoods/funny_farm/FF_Flowers.glb"),
	"bigmill": preload("res://assets/neighborhoods/funny_farm/FF_Windmill.glb"),
	"hq": preload("res://assets/neighborhoods/funny_farm/FF_ToonHQ.glb"),
	"apple-orchard": preload("res://assets/neighborhoods/funny_farm/street_buildings/apple-orchard.glb"),
	"beehive-honey-stand": preload("res://assets/neighborhoods/funny_farm/street_buildings/beehive-honey-stand.glb"),
	"carrot-root-cellar": preload("res://assets/neighborhoods/funny_farm/street_buildings/carrot-root-cellar.glb"),
	"chicken-roof": preload("res://assets/neighborhoods/funny_farm/street_buildings/chicken-roof.glb"),
	"corn-crib": preload("res://assets/neighborhoods/funny_farm/street_buildings/corn-crib.glb"),
	"farm-parcel": preload("res://assets/neighborhoods/funny_farm/street_buildings/farm-parcel.glb"),
	"farm-tool-shed": preload("res://assets/neighborhoods/funny_farm/street_buildings/farm-tool-shed.glb"),
	"flour-bakery": preload("res://assets/neighborhoods/funny_farm/street_buildings/flour-bakery.glb"),
	"flower-bulb": preload("res://assets/neighborhoods/funny_farm/street_buildings/flower-bulb.glb"),
	"greenhouse": preload("res://assets/neighborhoods/funny_farm/street_buildings/greenhouse.glb"),
	"jam-shop": preload("res://assets/neighborhoods/funny_farm/street_buildings/jam-shop.glb"),
	"milk-can": preload("res://assets/neighborhoods/funny_farm/street_buildings/milk-can.glb"),
	"pickle-barrel": preload("res://assets/neighborhoods/funny_farm/street_buildings/pickle-barrel.glb"),
	"produce-market": preload("res://assets/neighborhoods/funny_farm/street_buildings/produce-market.glb"),
	"pumpkin-pie": preload("res://assets/neighborhoods/funny_farm/street_buildings/pumpkin-pie.glb"),
	"red-barn": preload("res://assets/neighborhoods/funny_farm/street_buildings/red-barn.glb"),
	"seed-packet": preload("res://assets/neighborhoods/funny_farm/street_buildings/seed-packet.glb"),
	"tractor-garage": preload("res://assets/neighborhoods/funny_farm/street_buildings/tractor-garage.glb"),
	"windmill": preload("res://assets/neighborhoods/funny_farm/street_buildings/windmill.glb"),
	"wool-shop": preload("res://assets/neighborhoods/funny_farm/street_buildings/wool-shop.glb"),
}
const _NAMES := "res://assets/neighborhoods/funny_farm/streets/barnyard_boulevard_buildings.json"
## The blank sign on each shop: its center, the room for letters, how far it leans
## and whether it is dark wood, which takes light letters.
const _SIGNS := {
	"red-barn": [Vector3(0, 8.8, 0.16), Vector2(6, 2), 0.026, false],
	"milk-can": [Vector3(0.1, 9.45, 0.32), Vector2(5, 2.4), -0.069, false],
	"corn-crib": [Vector3(0.85, 4.38, 0.35), Vector2(3.3, 0.85), 0, false],
	"apple-orchard": [Vector3(0, 7.1, 0.09), Vector2(5.4, 1.7), 0.017, false],
	"jam-shop": [Vector3(0.05, 7, 0.86), Vector2(5.6, 1.8), 0.057, true],
	"flour-bakery": [Vector3(0, 5.25, -0.04), Vector2(3.5, 1.3), -0.022, false],
	"tractor-garage": [Vector3(0, 13.35, -2.15), Vector2(5.2, 2.2), -0.025, false],
	"beehive-honey-stand": [Vector3(0.05, 6.17, 0.22), Vector2(4, 1.2), -0.023, false],
	"chicken-roof": [Vector3(0.05, 10.3, -0.12), Vector2(4.9, 2.4), -0.095, false],
	"carrot-root-cellar": [Vector3(-0.5, 4.93, 0.02), Vector2(3.6, 1.05), -0.018, false],
	"greenhouse": [Vector3(0, 9.35, 0.87), Vector2(6.4, 2), 0.008, false],
	"pumpkin-pie": [Vector3(0, 6.2, 1.31), Vector2(4.4, 1.3), -0.066, true],
	"farm-tool-shed": [Vector3(-0.05, 5.6, 0.35), Vector2(4.3, 1.1), 0.005, false],
	"windmill": [Vector3(0.2, 4.7, 0.27), Vector2(3, 1), -0.016, false],
	"farm-parcel": [Vector3(-0.05, 6.8, 0.62), Vector2(4.6, 1.5), 0, false],
	"flower-bulb": [Vector3(0, 5.6, 1.46), Vector2(3.6, 1.15), -0.003, false],
	"seed-packet": [Vector3(-0.3, 7.3, 0.46), Vector2(4.5, 1.7), -0.056, false],
	"wool-shop": [Vector3(0.1, 8.2, 0.27), Vector2(4.8, 1.6), 0.058, true],
	"pickle-barrel": [Vector3(-0.1, 8.6, 1.18), Vector2(4.6, 2.4), 0.003, true],
	"produce-market": [Vector3(-0.05, 8.12, -1.77), Vector2(5.6, 2), -0.023, false],
}
## These two are too close together for a Cog building, so that list leaves them out.
const _QUIET_SHOPS := {37: "Root Awakening", 38: "Bright Bulb Ideas"}
const _INK := Color(0.27, 0.13, 0.05)
const _CREAM := Color(1.0, 0.95, 0.8)
## A short name on a big sign stops growing here.
const _LETTER_TALL := 1.7
const _YARD := preload("res://scenes/places/farm_yard.gd")
const _LINK := preload("res://scenes/places/farm_link.gd")
## Small things stop drawing this far away.
const _NEAR := {"hay": 150.0, "flowers": 120.0}
const _FAR := 300.0
## Taller than a toon can jump.
const _WALL_TOP := 20.0
const _DECK_TOP := 0.45
const _BANK_TOP := 0.7
const _DOCK_TOP := 0.95
const _DOOR_HINGE := Vector3(-2.3, 0.3, -0.1)
const _DOOR_WIDE := -115.0
## How close a Cog is to the seat while the door stays open.
const _DOOR_REACH := 7.5
## A suit building's width before it is squeezed to the lot.
const _TOWER_WIDE := 30.0
const _TOWER_SQUEEZE := 0.543667
## How far a suit building's front stands ahead of the shops. The farm walls
## between shops end at the shop line, so any less and they cut into it.
const _TOWER_AHEAD := 0.6
## The Cog walls beside it stand this far behind the shop line.
const _FLAT_BACK := 0.6
const _FLAT_DEEP := 4.0
## Nearer the middle than this is the elevator.
const _FLAT_CLEAR := 6.4

## A toon stands this far out from the shop line to push its door.
const _DOOR_STEP := 0.2
const _DOOR_SWING := 85.0
## Coming out, a toon stops here. Two shops have a lamp a little farther on.
const _DOOR_CLEAR := 4.6

var _outhouses: Array[Dictionary] = []


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_PLAN))
	if not (parsed is Dictionary):
		push_error("Barnyard Boulevard's layout did not load.")
		return
	var plan: Dictionary = parsed
	var ground := _GROUND.instantiate()
	add_child(ground)
	_place(plan["place"])
	_share_walls(ground, plan)
	_make_solid(plan)
	_place_outhouses(plan["outhouse"])
	# A tunnel takes its own zone from the first numbered node above it.
	var zone := Node3D.new()
	zone.name = "7100"
	add_child(zone)
	_gate(zone, "linktunnel_ff_7000_DNARoot", "FUNNY FARMS", "PLAYGROUND", Vector3(-71.0, 0.0, 0.0), Vector3(1.0, 0.0, 0.0))
	_gate(zone, "linktunnel_dl_9300_DNARoot", "SLEEP STREET", "DONALD'S DREAMLAND", Vector3(61.0, 0.0, 300.0), Vector3(-1.0, 0.0, 0.0))


func _shop_names() -> Dictionary:
	var names := _QUIET_SHOPS.duplicate()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_NAMES))
	if parsed is Dictionary:
		for row: Dictionary in (parsed as Dictionary).get("blocks", []):
			names[int(row["block"])] = String(row.get("title", ""))
	return names


## Letters the shop's name on its sign, broken into lines wherever that lets the
## letters come out largest.
func _letter(shop: Node3D, key: String, title: String) -> void:
	if title.is_empty() or not _SIGNS.has(key):
		return
	var sign: Array = _SIGNS[key]
	var room: Vector2 = sign[1]
	var font := ToonGui.sign_font()
	var size := 64
	var line_tall := font.get_height(size)
	var words := title.split(" ", false)
	var best := 0.0
	var text := title
	# Every way to break the name: one bit for each gap between words.
	for breaks in 1 << (words.size() - 1):
		var lines := PackedStringArray([words[0]])
		for gap in words.size() - 1:
			if breaks & (1 << gap):
				lines.append(words[gap + 1])
			else:
				lines[-1] += " " + words[gap + 1]
		var widest := 1.0
		for line in lines:
			widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
		var fit := minf(room.x / widest, room.y / (line_tall * float(lines.size())))
		if fit > best:
			best = fit
			text = "\n".join(lines)
	var label := Label3D.new()
	label.name = "ShopName"
	label.text = text
	label.font = font
	label.font_size = size
	label.pixel_size = minf(best, _LETTER_TALL / line_tall)
	label.modulate = _CREAM if bool(sign[3]) else _INK
	label.outline_size = 0
	label.shaded = false
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.position = sign[0]
	label.rotation.x = atan(float(sign[2]))
	shop.add_child(label)


## Tells shop_door.gd where this shop's doorway is and how its doors turn.
func _hang_door(shop: Node3D) -> void:
	var door := shop.find_child("door_origin", true, false) as Node3D
	if door == null:
		return
	var front := shop.global_transform.orthonormalized()
	var spot := front.affine_inverse() * door.global_position
	door.set_meta("shop_mouth", front * Vector3(spot.x, 0.0, _DOOR_STEP))
	door.set_meta("shop_forward", front.basis.z)
	door.set_meta("shop_reach", _DOOR_CLEAR)
	door.set_meta("shop_side", 0.0)
	# Some doors are set back inside a porch, so it is a longer walk.
	door.set_meta("shop_deep", 2.0 + maxf(-spot.z, 0.0))
	if shop.find_child("VisualDoorRecess", true, false) == null:
		_darken_doorway(shop, spot)
	for leaf_name: String in ["def_left_door", "def_right_door"]:
		var leaf := door.find_child(leaf_name, true, false) as Node3D
		if leaf != null:
			leaf.set_meta("swing_axis", Vector3.UP)
			leaf.set_meta("swing_most", _DOOR_SWING)


## The Red Barn came without the dark hallway the other shops have behind their
## doors, so its painted inside showed.
func _darken_doorway(shop: Node3D, spot: Vector3) -> void:
	var card := QuadMesh.new()
	card.size = Vector2(4.1, 5.0)
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color(0.2, 0.17, 0.15)
	card.material = dark
	var hall := MeshInstance3D.new()
	hall.name = "DoorHall"
	hall.mesh = card
	hall.position = Vector3(spot.x, 2.5, spot.z - 0.85)
	shop.add_child(hall)


func _place(rows: Array) -> void:
	var names := _shop_names()
	for row: Dictionary in rows:
		var key := String(row["m"])
		var scene := _MODELS.get(key) as PackedScene
		if scene == null:
			continue
		var node := scene.instantiate() as Node3D
		var holder := Node3D.new()
		holder.name = "farm_" + key
		if row.has("b"):
			# This is the name a street building goes by, so Cogs can take it.
			holder.name = "tb%d_toon_landmark_farm_%s" % [int(row["b"]), key.replace("-", "_")]
		add_child(holder, true)
		var at: Array = row["p"]
		holder.position = Vector3(at[0], at[1], at[2])
		holder.rotation_degrees.y = float(row["yaw"])
		holder.scale = Vector3.ONE * float(row["s"])
		holder.add_child(node)
		if row.has("b"):
			_letter(holder, key, String(names.get(int(row["b"]), "")))
			_hang_door(holder)
		_limit(holder, float(_NEAR.get(key, _FAR)))
		if row.has("b"):
			_lot(holder, int(row["b"]), float(row["w"]), float(row["d"]))


## The shop's own solid, and the spot a Cog building stands on when it lands.
func _lot(shop: Node3D, block: int, wide: float, deep: float) -> void:
	var body := StaticBody3D.new()
	body.name = "LandmarkSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	shop.add_child(body)
	_box(body, Vector3(0.0, _WALL_TOP * 0.5, -deep * 0.5 - 0.05), Vector3(wide, _WALL_TOP, deep - 0.1))
	var squeeze := maxf(_TOWER_SQUEEZE, wide / _TOWER_WIDE)
	var slot := Node3D.new()
	slot.name = "sb%d_slot" % block
	add_child(slot)
	# A slot keeps its height on Z, the way the street files store it.
	var turn := Basis(Vector3.UP, shop.rotation.y)
	var stand := Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0))
	var corner := shop.position + turn * Vector3(-_TOWER_WIDE * 0.5 * squeeze, 0.0, _TOWER_AHEAD)
	corner.y = _DECK_TOP
	slot.transform = Transform3D(turn * stand * Basis.from_scale(Vector3(squeeze, 1.0, 1.0)), corner)


## The farm walls and crates beside a shop go with it when Cogs take it. They
## are pieces of the ground model. The tb name is how a street building finds
## what belongs to its shop, and cog_walls is what stands there instead.
func _share_walls(ground: Node, plan: Dictionary) -> void:
	var shops := {}
	for row: Dictionary in plan["place"]:
		if row.has("b"):
			shops[int(row["b"])] = row
	var count := 0
	for row: Dictionary in plan.get("side", []):
		var body := StaticBody3D.new()
		body.name = "SideSolid"
		body.collision_layer = 1
		body.collision_mask = 0
		add_child(body, true)
		var solid: Array = row["solid"]
		_box(body, Vector3(solid[0], _WALL_TOP * 0.5, solid[2]), Vector3(solid[3], _WALL_TOP, solid[5]))
		var block := int(row["b"])
		var wall := ground.find_child(String(row["n"]), true, false) as Node3D
		if wall == null or not shops.has(block):
			continue
		count += 1
		wall.name = "tb%d_side_%d" % [block, count]
		wall.reparent(self)
		wall.set_meta("cog_walls", _cog_flats(shops[block], row))
		wall.visibility_changed.connect(func() -> void: body.collision_layer = 1 if wall.visible else 0)
	for node in get_children():
		var kind := String(node.name)
		if not (kind.begins_with("farm_hay") or kind.begins_with("farm_flowers")):
			continue
		var owner_block := _doorway_of(shops, (node as Node3D).position)
		if owner_block > 0:
			count += 1
			node.name = "tb%d_yard_%d" % [owner_block, count]
			node.set_meta("cog_walls", [])
	for row: Dictionary in plan.get("front", []):
		var clutter := ground.find_child(String(row["n"]), true, false) as Node3D
		if clutter == null:
			continue
		clutter.name = "tb%d_front" % int(row["b"])
		clutter.reparent(self)
		# Some of it stood right in front of the door.
		var beside: Variant = shops.get(int(row["b"]))
		if beside is Dictionary:
			clutter.position += Basis(Vector3.UP, deg_to_rad(float(beside["yaw"]))) * Vector3(float(row.get("slide", 0.0)), 0.0, 0.0)
		clutter.set_meta("cog_walls", [])


## The shop this spot is in front of, if a Cog building there would land on it
## or have it in the doorway.
func _doorway_of(shops: Dictionary, spot: Vector3) -> int:
	for block: int in shops:
		var at: Array = shops[block]["p"]
		var turn := Basis(Vector3.UP, deg_to_rad(float(shops[block]["yaw"])))
		var there := turn.inverse() * (spot - Vector3(at[0], 0.0, at[2]))
		if absf(there.x) < 9.5 and there.z > 0.0 and there.z < 7.0:
			return block
	return 0


## One Cog wall across the front and one down the open end. Each is a card one
## unit square: X runs along it, Y goes in and Z goes up.
func _cog_flats(shop: Dictionary, row: Dictionary) -> Array:
	var at: Array = shop["p"]
	var turn := Basis(Vector3.UP, deg_to_rad(float(shop["yaw"])))
	var middle := global_transform * Transform3D(turn, Vector3(at[0], 0.0, at[2]))
	var way := float(row["dir"])
	var near := float(shop["w"]) * 0.5
	var far := near + float(row["w"])
	near = maxf(near, _FLAT_CLEAR)
	var tall := float(row["h"])
	var wall := "wall_suit_build%d_%s" % [clampi(roundi(tall / 10.0), 1, 5), "ur" if way > 0.0 else "ul"]
	var up := Vector3(0.0, tall, 0.0)
	var left := near if way > 0.0 else -far
	var face := Transform3D(Basis(Vector3(far - near, 0.0, 0.0), Vector3.FORWARD, up), Vector3(left, 0.0, -_FLAT_BACK))
	var start := -_FLAT_BACK if way > 0.0 else -_FLAT_BACK - _FLAT_DEEP
	var end := Transform3D(Basis(Vector3(0.0, 0.0, -way * _FLAT_DEEP), Vector3(-way, 0.0, 0.0), up), Vector3(far * way, 0.0, start))
	return [{"wall": wall, "xform": middle * face}, {"wall": wall, "xform": middle * end}]


func _place_outhouses(rows: Array) -> void:
	var body := StaticBody3D.new()
	body.name = "OuthouseSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for row: Dictionary in rows:
		var at: Array = row["p"]
		var house := _OUTHOUSE.instantiate() as Node3D
		house.name = "Outhouse"
		add_child(house, true)
		house.position = Vector3(at[0], at[1], at[2])
		house.rotation_degrees.y = float(row["yaw"])
		var door := _OUTHOUSE_DOOR.instantiate() as Node3D
		door.name = "Door"
		door.position = _DOOR_HINGE
		house.add_child(door)
		_limit(house, _FAR)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(7.4, _WALL_TOP, 6.4)
		shape.shape = box
		shape.transform = house.transform * Transform3D(Basis.IDENTITY, Vector3(0.0, _WALL_TOP * 0.5, -3.0))
		body.add_child(shape)
		var sound := AudioStreamPlayer3D.new()
		sound.max_distance = 90.0
		sound.unit_size = 12.0
		house.add_child(sound)
		_outhouses.append({"at": house.transform * Vector3(0.0, 0.0, -2.0), "door": door, "sound": sound, "open": false})


## A door swings open while a Cog is on its way out or in.
func _process(delta: float) -> void:
	if _outhouses.is_empty():
		return
	var suits := get_parent().get_node_or_null("StreetSuits")
	var busy: Array[Vector3] = []
	if suits != null:
		for cog in suits.get_children():
			if not (cog is Node3D) or not bool(cog.get_meta("building_suit", false)):
				continue
			var phase := int(cog.get("_phase"))
			if phase == 3 or (phase == 0 and bool(cog.get("_from_building"))):
				busy.append((cog as Node3D).global_position)
	for house in _outhouses:
		var spot: Vector3 = house["at"]
		var open := false
		for at in busy:
			if Vector2(at.x - spot.x, at.z - spot.z).length() < _DOOR_REACH:
				open = true
				break
		var sound: AudioStreamPlayer3D = house["sound"]
		if open != bool(house["open"]):
			house["open"] = open
			sound.stream = _OPEN_SFX if open else _CLOSE_SFX
			sound.play()
		var door: Node3D = house["door"]
		var goal := _DOOR_WIDE if open else 0.0
		door.rotation_degrees.y = move_toward(door.rotation_degrees.y, goal, (320.0 if open else 200.0) * delta)


func _gate(zone: Node3D, link: String, top: String, bottom: String, mouth: Vector3, out: Vector3) -> void:
	var barn: Node3D = _YARD.barn_gate(top, bottom)
	barn.name = link
	zone.add_child(barn)
	_LINK._seat_mouth(barn, mouth, out)
	_limit(barn, _FAR)


func _limit(node: Node, reach: float) -> void:
	for found in node.find_children("*", "GeometryInstance3D", true, false):
		(found as GeometryInstance3D).visibility_range_end = reach


# --- solid ground and walls -----------------------------------------------


func _make_solid(plan: Dictionary) -> void:
	var body := StaticBody3D.new()
	body.name = "StreetSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	_box(body, Vector3(0.0, -1.0, 120.0), Vector3(1000.0, 2.0, 1000.0))
	for row: Array in plan["solid"]:
		# Boxes that start overhead, like a barn loft, are only for show.
		if float(row[1]) - float(row[4]) * 0.5 >= 4.0:
			continue
		_box(body, Vector3(row[0], _WALL_TOP * 0.5, row[2]), Vector3(row[3], _WALL_TOP, row[5]))
	for row: Array in plan["deck"]:
		_ramped(body, Rect2(row[0], row[2], row[1] - row[0], row[3] - row[2]), _DECK_TOP)
	var pond: Array = plan["pond"]
	var center := Vector2(pond[0], pond[1])
	var reach := float(pond[2])
	var bank := PackedVector3Array()
	for step in 32:
		var way := Vector2.from_angle(TAU * float(step) / 32.0)
		var low := center + way * (reach + 0.6)
		var high := center + way * (reach - 0.9)
		bank.append(Vector3(low.x, 0.0, low.y))
		bank.append(Vector3(high.x, _BANK_TOP, high.y))
	_hull(body, bank)
	for turn in 4:
		var way := Vector2.from_angle(PI * 0.5 * float(turn))
		var side := way.orthogonal().abs() * 2.4
		var near := center + way * 18.0
		var far := center + way * (reach - 0.2)
		_ramped(body, Rect2(near.min(far) - side, (near - far).abs() + side * 2.0), _DOCK_TOP)


func _box(body: StaticBody3D, at: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = at
	body.add_child(node)


## A low deck with sloped sides, so a toon walks up instead of tripping on it.
func _ramped(body: StaticBody3D, area: Rect2, top: float) -> void:
	var points := PackedVector3Array()
	for pair: Array in [[area.grow(top * 1.2), 0.0], [area, top]]:
		var flat: Rect2 = pair[0]
		var high: float = pair[1]
		points.append(Vector3(flat.position.x, high, flat.position.y))
		points.append(Vector3(flat.end.x, high, flat.position.y))
		points.append(Vector3(flat.end.x, high, flat.end.y))
		points.append(Vector3(flat.position.x, high, flat.end.y))
	_hull(body, points)


func _hull(body: StaticBody3D, points: PackedVector3Array) -> void:
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var node := CollisionShape3D.new()
	node.shape = shape
	body.add_child(node)
