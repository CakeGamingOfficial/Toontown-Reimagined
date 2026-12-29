extends Node3D

## What the farm streets share: the shops, their signs and doors, the lots Cogs
## build on, the little houses Cogs come and go by, and what is solid.
## barnyard_street.gd, haywire_street.gd and pitchfork_street.gd say what goes
## on each street.
## This node sits under the street scene as Geometry. It is ready before the
## street is, so the tunnels are here when the toon looks for them.

const _OPEN_SFX := preload("res://assets/interiors/hq/Door_Open_1.ogg")
const _CLOSE_SFX := preload("res://assets/interiors/hq/Door_Close_1.ogg")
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

## Panda's Z-up axes, which the ponds and the HQ doors keep.
const _UPRIGHT := Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0))
## A Toon leaving the HQ stops this far out. The usual eight is in the road.
const _HQ_CLEAR := 5.0

const _COG_HOUSE := preload("res://scenes/streets/cog_outhouse.gd")
## An outhouse goes with its closest shop and any other whose middle is this
## near. The ones across the road are farther.
const _BESIDE := 33.0
## How often an outhouse looks at its shops, and how long the change takes.
const _LOOK_EVERY := 0.25
const _SWAP_TIME := 0.9
## No shop has a side door here, so an outhouse takes its joke by its own number.
const _JOKE_STEP := 40

var _outhouses: Array[Dictionary] = []
var _look_in := 0.0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_plan_path()))
	if not (parsed is Dictionary):
		push_error("The street's layout did not load: %s" % _plan_path())
		return
	var plan: Dictionary = parsed
	var ground := _ground().instantiate()
	add_child(ground)
	_place(plan["place"])
	_share_walls(ground, plan)
	_make_solid(plan)
	_place_outhouses(plan["outhouse"], plan["place"])
	# A tunnel takes its own zone from the first numbered node above it.
	var zone := Node3D.new()
	zone.name = _zone_name()
	add_child(zone)
	_gates(zone)
	_dress(ground, plan)


# --- what each street fills in --------------------------------------------


func _zone_name() -> String:
	return ""


func _plan_path() -> String:
	return ""


func _names_path() -> String:
	return ""


func _ground() -> PackedScene:
	return null


func _model(_key: String) -> PackedScene:
	return null


## The blank sign on a shop: its center, the room for letters, how far it leans
## and whether it takes light letters. Empty when there is none.
func _sign_of(_row: Dictionary) -> Array:
	return []


## Names of shops the Cog building list leaves out, by block.
func _quiet_shops() -> Dictionary:
	return {}


func _cog_house() -> PackedScene:
	return null


func _cog_house_door() -> PackedScene:
	return null


func _gates(_zone: Node3D) -> void:
	pass


func _dress(_ground_model: Node, _plan: Dictionary) -> void:
	pass


# --- shops ----------------------------------------------------------------


func _shop_names() -> Dictionary:
	var names := _quiet_shops().duplicate()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_names_path()))
	if parsed is Dictionary:
		for row: Dictionary in (parsed as Dictionary).get("blocks", []):
			names[int(row["block"])] = String(row.get("title", ""))
	return names


## Letters the shop's name on its sign, broken into lines wherever that lets the
## letters come out largest.
func _letter(shop: Node3D, the_sign: Array, title: String) -> void:
	if title.is_empty() or the_sign.is_empty():
		return
	var label := _words(title, the_sign[1])
	label.name = "ShopName"
	label.modulate = _CREAM if bool(the_sign[3]) else _INK
	label.position = the_sign[0]
	label.rotation.x = atan(float(the_sign[2]))
	shop.add_child(label)


## Flat letters as large as this much room allows.
func _words(title: String, room: Vector2) -> Label3D:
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
	label.text = text
	label.font = font
	label.font_size = size
	label.pixel_size = minf(best, _LETTER_TALL / line_tall)
	label.outline_size = 0
	label.shaded = false
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return label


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
		var scene := _model(key)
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
			_letter(holder, _sign_of(row), String(names.get(int(row["b"]), "")))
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


func _place_outhouses(rows: Array, shops: Array) -> void:
	var body := StaticBody3D.new()
	body.name = "OuthouseSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for row: Dictionary in rows:
		var at: Array = row["p"]
		var house := Node3D.new()
		house.name = "Outhouse"
		add_child(house, true)
		var wood := _cog_house().instantiate() as Node3D
		wood.name = "Wood"
		house.add_child(wood)
		house.position = Vector3(at[0], at[1], at[2])
		house.rotation_degrees.y = float(row["yaw"])
		var door := _cog_house_door().instantiate() as Node3D
		door.name = "Door"
		door.position = _DOOR_HINGE
		wood.add_child(door)
		_limit(house, _FAR)
		# joke_doors.gd finds it by this.
		house.set_meta("joke_house", _JOKE_STEP * posmod(int(_zone_name()) / 100, 10) + _outhouses.size())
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
		_outhouses.append({"at": house.transform * Vector3(0.0, 0.0, -2.0), "door": door, "sound": sound, "open": false,
			"house": house, "wood": wood, "metal": null, "look": "", "want": "", "seen": false, "swap": 1.0,
			"shops": _beside(row, shops)})


## The shops an outhouse goes with, closest first. One around a corner counts.
func _beside(row: Dictionary, shops: Array) -> Array[int]:
	var at := Vector2(float(row["p"][0]), float(row["p"][2]))
	var order: Array = []
	for shop: Dictionary in shops:
		if not shop.has("b") or _quiet_shops().has(int(shop["b"])):
			continue
		var spot: Array = shop["p"]
		order.append([at.distance_to(Vector2(float(spot[0]), float(spot[2]))), int(shop["b"])])
	order.sort()
	var found: Array[int] = []
	for pair: Array in order:
		if found.is_empty() or float(pair[0]) < _BESIDE:
			found.append(int(pair[1]))
	return found


## Which Cogs an outhouse belongs to now: a department, a shared building's
## departments after a dash, or nothing while Toons have both shops.
func _cogs_beside(house: Dictionary, buildings: Node) -> String:
	for block: int in house["shops"]:
		var look := String(buildings.call("cog_look", block))
		if look != "":
			return look
	return ""


func _watch_shops() -> void:
	var buildings := get_parent().get_node_or_null("StreetBuildings")
	if buildings == null:
		return
	for house in _outhouses:
		var look := _cogs_beside(house, buildings)
		house["want"] = look
		if look == String(house["look"]):
			house["seen"] = true
			continue
		if float(house["swap"]) < 1.0:
			continue
		# One that was already taken when the street loaded just stands there.
		if bool(house["seen"]):
			house["swap"] = 0.0
		else:
			_dress_outhouse(house, look)
		house["seen"] = true
		# No jokes from the moment it starts to change.
		_hush(house, look)


func _hush(house: Dictionary, look: String) -> void:
	var node: Node3D = house["house"]
	if look != "":
		node.set_meta("cog_building", true)
	elif node.has_meta("cog_building"):
		node.remove_meta("cog_building")


func _dress_outhouse(house: Dictionary, look: String) -> void:
	house["look"] = look
	var old: Variant = house["metal"]
	if old is Node3D:
		(old as Node3D).queue_free()
		house["metal"] = null
	(house["wood"] as Node3D).visible = look == ""
	(house["house"] as Node3D).scale.y = 1.0
	var door := (house["wood"] as Node3D).get_node("Door") as Node3D
	if look != "":
		var metal: Node3D = _COG_HOUSE.build(look.get_slice("-", 0), look.get_slice("-", 1) if look.contains("-") else "")
		(house["house"] as Node3D).add_child(metal)
		_limit(metal, _FAR)
		house["metal"] = metal
		door = metal.get_node("Door") as Node3D
	door.rotation_degrees.y = (house["door"] as Node3D).rotation_degrees.y
	house["door"] = door


## Squashes flat, comes back up as the other one, and settles with a bounce.
func _swap(house: Dictionary, delta: float) -> void:
	var before := float(house["swap"])
	if before >= 1.0:
		return
	var along := minf(before + delta / _SWAP_TIME, 1.0)
	house["swap"] = along
	if along >= 0.35 and before < 0.35:
		_dress_outhouse(house, String(house["want"]))
		_hush(house, String(house["want"]))
	var tall := 1.0 - along / 0.35
	if along >= 0.35:
		var up := (along - 0.35) / 0.65
		tall = 1.0 - cos(up * PI * 2.5) * (1.0 - up)
	(house["house"] as Node3D).scale.y = 1.0 if along >= 1.0 else maxf(tall, 0.02)


## A door swings open while a Cog is on its way out or in.
func _process(delta: float) -> void:
	if _outhouses.is_empty():
		return
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = _LOOK_EVERY
		_watch_shops()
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
		_swap(house, delta)
		var spot: Vector3 = house["at"]
		var open := false
		for at in busy:
			if Vector2(at.x - spot.x, at.z - spot.z).length() < _DOOR_REACH:
				open = true
				break
		var sound: AudioStreamPlayer3D = house["sound"]
		if open != bool(house["open"]):
			house["open"] = open
			(house["house"] as Node3D).set_meta("cog_at_door", open)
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


# --- fishing and Toon HQ --------------------------------------------------


## The water is part of the ground model. fishing_spots.gd hangs the fish and the
## docks on fishing_pond, and the fisherman stands on his own marker, facing turn.
func _fishing(fisherman: Vector3, turn: float) -> void:
	var pond := Node3D.new()
	pond.name = "fishing_pond"
	pond.basis = _UPRIGHT
	add_child(pond)
	var stand := Node3D.new()
	stand.name = "npc_fisherman_origin_0"
	stand.transform = Transform3D(_UPRIGHT.rotated(Vector3.UP, deg_to_rad(turn)), fisherman)
	add_child(stand)


## What toon_hq_door.gd looks for on a Toon HQ: two doors, their panels and where
## they stand. Both are the same doorway, the way Funny Farm's HQ has it.
## closed is the shut door and leaf is the side that swings. A model with the door
## painted on needs neither. hall is how wide and deep the building is.
func _toon_hq(tip: Vector3, yaw: float, half: float, hall: Vector2, closed: PackedScene = null, leaf: PackedScene = null) -> void:
	var front := Basis(Vector3.UP, deg_to_rad(yaw))
	var hq := Node3D.new()
	hq.name = "farm_toon_landmark_hq_DNARoot"
	hq.position = tip
	hq.basis = front
	hq.set_meta("no_solid", true)
	hq.set_meta("hq_reach", _HQ_CLEAR)
	add_child(hq)
	# The camera stops at a body of the building's own, the way it does at a shop.
	var solid := StaticBody3D.new()
	solid.name = "LandmarkSolid"
	solid.collision_layer = 1
	solid.collision_mask = 0
	hq.add_child(solid)
	_box(solid, Vector3(0.0, _WALL_TOP * 0.5, 0.35 - hall.y * 0.5), Vector3(hall.x, _WALL_TOP, hall.y))
	# A door's Y points out of the building and its Z points up.
	var out := Basis(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, 1.0, 0.0))
	for index in 2:
		var origin := Node3D.new()
		origin.name = "door_origin_%d" % index
		origin.basis = out
		hq.add_child(origin)
		var door := Node3D.new()
		door.name = "door_%d" % index
		door.basis = out
		hq.add_child(door)
		var left := Node3D.new()
		left.name = "leftDoor"
		left.position.x = half
		door.add_child(left)
		var right := Node3D.new()
		right.name = "rightDoor"
		right.position.x = -half
		right.set_meta("door_paint", true)
		door.add_child(right)
		if closed == null or leaf == null or index > 0:
			continue
		var shut := closed.instantiate() as Node3D
		shut.name = "door_flat"
		shut.basis = out.inverse()
		door.add_child(shut)
		var swing := leaf.instantiate() as Node3D
		swing.basis = out.inverse()
		swing.position.y = 0.1
		right.add_child(swing)
		var hole := Node3D.new()
		hole.name = "doorFrameHoleRight"
		hole.visible = false
		door.add_child(hole)
		var card := MeshInstance3D.new()
		var dark := QuadMesh.new()
		dark.size = Vector2(half, 7.1)
		card.mesh = dark
		card.basis = out.inverse()
		# door_motion.gd brings the card forward a little more when it shows it.
		card.position = Vector3(-half * 0.5, 0.17, 3.55)
		hole.add_child(card)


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
	for row: Array in plan.get("round", []):
		_bank(body, Vector2(row[0], row[1]), float(row[2]), float(row[3]))
	_more_solid(body, plan)


## Anything solid that only one street has.
func _more_solid(_body: StaticBody3D, _plan: Dictionary) -> void:
	pass


## A round island with a sloped edge.
func _bank(body: StaticBody3D, center: Vector2, reach: float, top: float) -> void:
	var points := PackedVector3Array()
	for step in 32:
		var way := Vector2.from_angle(TAU * float(step) / 32.0)
		var low := center + way * (reach + 0.6)
		var high := center + way * (reach - 0.9)
		points.append(Vector3(low.x, 0.0, low.y))
		points.append(Vector3(high.x, top, high.y))
	_hull(body, points)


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
