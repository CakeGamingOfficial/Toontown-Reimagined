extends Node3D

## The doors that keep a battle room shut until its rows are beaten, and what the rows
## guard: a barrel in a cage, or a valve on the Boiler Room's steam. The server's list
## of Cogs says which rows are left, so everyone sees the same thing.

const _REDESIGN := preload("res://scenes/cog_hq/mint_redesign.gd")
const _DOOR := preload("res://assets/cog_hq/cog_door_handshake.glb")
## Any room with both kinds of barrel. The tanks are copied out of it.
const _DONOR := preload("res://assets/cog_hq/mint/room_2.glb")
const _DONOR_TANKS: Dictionary = {"gagBarrel": "barrel-10041", "healBarrel": "barrel-10034"}
const _DOT := preload("res://assets/battle/particles/soft-dot.png")
const _UNLOCK := preload("res://assets/cog_hq/audio/CHQ_FACT_door_unlock.ogg")
const _ARMS := preload("res://assets/cog_hq/audio/CHQ_FACT_arms_retracting.ogg")
const _SLIDE := preload("res://assets/cog_hq/audio/CHQ_FACT_door_open_sliding.ogg")
const _FINAL := preload("res://assets/cog_hq/audio/CHQ_FACT_door_open_final.ogg")

const _FIRST_BARREL := 990000
const _GRAB: Dictionary = {"gagBarrel": 5, "healBarrel": 7}
const _WORDS: Dictionary = {"gagBarrel": "GAGS", "healBarrel": "LAFF"}
const _INKS: Dictionary = {"gagBarrel": Color(0.62, 0.45, 0.95), "healBarrel": Color(0.2, 0.62, 0.95)}
const _RED := Color(0.75, 0.08, 0.06)
const _GREEN := Color(0.15, 0.9, 0.2)
const _IRON := Color(0.2, 0.21, 0.24)
const _BRASS := Color(0.75, 0.55, 0.2)
const _CAGE_HALF := 3.4
const _CAGE_TALL := 8.4
const _SIGN_HIGH := 10.6
## How much of a door part is left when it is all the way in the frame.
const _THIN := 0.04
const _STEAM_SPOTS: Array[float] = [-6.0, -2.0, 2.0, 6.0]


class RoomLock:
	var cells: Array[int] = []
	var left := -1
	var arms: Node3D
	var arm_left: Node3D
	var arm_right: Node3D
	var top: Node3D
	var bottom: Node3D
	var side_left: Node3D
	var side_right: Node3D
	var body: StaticBody3D
	var root: Node3D
	var lamps: Array[MeshInstance3D] = []
	var ticks: Array[Node3D] = []
	var steam: Array[CPUParticles3D] = []


class Guarded:
	var cell := 0
	var root: Node3D
	var bars: Node3D
	var body: StaticBody3D
	var wheel: Node3D
	var open := false


## What mint_props.gd picks up. "cell" is the row that has to be beaten first.
var barrels: Array[Dictionary] = []

var _locks: Array[RoomLock] = []
var _guarded: Array[Guarded] = []
var _alive: Dictionary = {}
var _known := false


## The pieces are the rooms and hallways MintFloor has built, in walking order.
func build(floor: Dictionary, pieces: Array[Node3D]) -> void:
	for spec: Dictionary in floor.get("locks", []):
		var place := int(spec["piece"])
		if place + 1 >= pieces.size():
			continue
		var id := str(int(spec["id"]))
		var cells: Array[int] = []
		for cell: int in int(spec["rows"]):
			cells.append(int(place / 2.0) * 100 + cell)
		_stairs(id, pieces[place])
		var lock := _door(pieces[place], pieces[place + 1], cells)
		if lock != null and not _REDESIGN.valves(id).is_empty():
			_steam(lock)
		for row: Array in _REDESIGN.cages(id):
			_cage(pieces[place], row, cells[0])
		for row: Array in _REDESIGN.valves(id):
			_valve(pieces[place], row, cells[0])


## True once every Cog in the row is beaten.
func is_clear(cell: int) -> bool:
	return _known and not _alive.has(cell)


func _process(delta: float) -> void:
	_read()
	for lock: RoomLock in _locks:
		_steer_steam(lock, delta)


func _read() -> void:
	var suits := get_parent().get_parent().get_node_or_null("StreetSuits")
	if suits == null:
		return
	var snap := ToonNet.latest("suits:%d:%s" % [int(suits.get("district_id")), String(suits.get("street_slug"))])
	if not snap.has("rows"):
		return
	_alive.clear()
	for row: Dictionary in snap["rows"]:
		_alive[int((row["cog"] as Dictionary).get("cell", -1))] = true
	# A toon who has only just come in finds the doors the way they were left.
	var quiet := not _known
	_known = true
	for lock: RoomLock in _locks:
		var left := 0
		for cell: int in lock.cells:
			left += int(_alive.has(cell))
		if left != lock.left:
			lock.left = left
			_show_left(lock, quiet)
	for item: Guarded in _guarded:
		if not item.open and is_clear(item.cell):
			item.open = true
			_release(item, quiet)


# The door


func _door(room: Node3D, hall: Node3D, cells: Array[int]) -> RoomLock:
	var frame := hall.get_node_or_null("DoorFrame") as Node3D
	if frame == null:
		return null
	var lock := RoomLock.new()
	lock.cells = cells
	lock.root = Node3D.new()
	lock.root.name = "MintDoor"
	hall.add_child(lock.root)
	lock.root.transform = frame.transform
	# The front of the door looks into the room.
	var inside: AABB = room.get_meta("box", AABB())
	if lock.root.to_local(inside.get_center()).z < 0.0:
		lock.root.rotate_object_local(Vector3.UP, PI)
	var model := _DOOR.instantiate() as Node3D
	model.name = "Door"
	model.rotation.x = -PI / 2.0
	lock.root.add_child(model)
	for spare: String in ["DoorFrame_all", "pocket", "Slide_One_Closed", "Slide_One_Left_Open", "Slide_One_Right_Open", "Slide_Three_Closed", "Slide_Three_Left_Open", "Slide_Three_Right_Open"]:
		var part := _named(model, spare)
		if part != null:
			part.get_parent().remove_child(part)
			part.free()
	lock.arms = _named(model, "Slide_Two_Closed")
	lock.arm_left = _named(model, "Slide_Two_Left_Open")
	lock.arm_right = _named(model, "Slide_Two_Right_Open")
	lock.top = _named(model, "doortop")
	lock.bottom = _named(model, "doorbottom")
	lock.side_left = _named(model, "doorLeft")
	lock.side_right = _named(model, "doorRight")
	lock.arm_left.visible = false
	lock.arm_right.visible = false
	lock.body = _solid(Vector3(15.0, 15.0, 1.6), Vector3(0.0, 7.5, 0.0))
	lock.root.add_child(lock.body)
	_lamps(lock)
	_locks.append(lock)
	return lock


## One lamp for each row. A lit one has a tick on it as well as being green.
func _lamps(lock: RoomLock) -> void:
	var count := lock.cells.size()
	var board := Node3D.new()
	board.name = "Lamps"
	board.position = Vector3(0.0, 17.6, 1.0)
	lock.root.add_child(board)
	var plate := BoxMesh.new()
	plate.size = Vector3(count * 3.2 + 1.2, 3.8, 0.6)
	_mesh(board, plate, _paint(_IRON))
	var rim := BoxMesh.new()
	rim.size = Vector3(count * 3.2 + 1.8, 4.4, 0.4)
	_mesh(board, rim, _paint(_BRASS)).position.z = -0.12
	for index: int in count:
		var x := (index - (count - 1) * 0.5) * 3.2
		var glass := CylinderMesh.new()
		glass.top_radius = 1.05
		glass.bottom_radius = 1.25
		glass.height = 0.4
		glass.radial_segments = 24
		var lamp := _mesh(board, glass, _glow(_RED))
		lamp.position = Vector3(x, 0.0, 0.45)
		lamp.rotation.x = PI / 2.0
		lock.lamps.append(lamp)
		var tick := Node3D.new()
		tick.position = Vector3(x, 0.0, 0.7)
		tick.visible = false
		board.add_child(tick)
		for stroke: Array in [[Vector3(-0.35, -0.2, 0.0), 0.75, -45.0], [Vector3(0.2, 0.05, 0.0), 1.35, 50.0]]:
			var bar := BoxMesh.new()
			bar.size = Vector3(stroke[1], 0.28, 0.12)
			var mark := _mesh(tick, bar, _glow(Color.WHITE))
			mark.position = stroke[0]
			mark.rotation.z = deg_to_rad(stroke[2])
		lock.ticks.append(tick)


func _show_left(lock: RoomLock, quiet: bool) -> void:
	var done := lock.cells.size() - lock.left
	for index: int in lock.lamps.size():
		lock.lamps[index].material_override = _glow(_GREEN if index < done else _RED)
		lock.ticks[index].visible = index < done
	for index: int in lock.steam.size():
		lock.steam[index].emitting = index >= done
	if quiet:
		for puff: CPUParticles3D in lock.steam:
			puff.visible = puff.emitting
	if done > 0 and not quiet:
		_sound(lock.root, _UNLOCK)
	if lock.left == 0:
		_open(lock, quiet)


func _open(lock: RoomLock, quiet: bool) -> void:
	if quiet:
		lock.body.queue_free()
		for part: Node3D in [lock.arms, lock.arm_left, lock.arm_right, lock.top, lock.bottom, lock.side_left, lock.side_right]:
			part.visible = false
		return
	var steps := create_tween()
	steps.tween_interval(0.6)
	steps.tween_callback(_sound.bind(lock.root, _ARMS))
	steps.tween_callback(lock.arms.set_visible.bind(false))
	steps.tween_callback(lock.arm_left.set_visible.bind(true))
	steps.tween_callback(lock.arm_right.set_visible.bind(true))
	_pair(steps, lock.arm_left, Vector3(-7.1, 0, 0), lock.arm_right, Vector3(7.3, 0, 0), 1.1)
	steps.tween_callback(_sound.bind(lock.root, _SLIDE))
	_pair(steps, lock.top, Vector3(0, 0, 14.1), lock.bottom, Vector3.ZERO, 1.2, Vector3(1, 1, _THIN))
	steps.tween_callback(_sound.bind(lock.root, _SLIDE))
	_pair(steps, lock.side_left, Vector3(-6.6, 0, 0), lock.side_right, Vector3(6.8, 0, 0), 1.2)
	steps.tween_callback(_sound.bind(lock.root, _FINAL))
	steps.tween_callback(lock.body.queue_free)


## Draws two parts of the door back into the frame. The mint walls are single sheets, so
## a part has to close up toward its outer edge. It cannot slide away behind the wall.
func _pair(steps: Tween, one: Node3D, one_edge: Vector3, two: Node3D, two_edge: Vector3, seconds: float, thin: Vector3 = Vector3(_THIN, 1, 1)) -> void:
	for part: Array in [[one, one_edge], [two, two_edge]]:
		for change: Array in [["scale", thin], ["position", part[1] * (1.0 - _THIN)]]:
			steps.parallel().tween_property(part[0], String(change[0]), change[1], seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	steps.tween_callback(one.set_visible.bind(false))
	steps.tween_callback(two.set_visible.bind(false))


# What the rows guard


func _cage(room: Node3D, row: Array, first: int) -> void:
	var kind := String(row[0])
	var item := Guarded.new()
	item.cell = first + int(row[1])
	item.root = _stand(room, "SupplyCage", row[2], row[3])
	var tank := _tank(kind)
	if tank == null:
		return
	item.root.add_child(tank)
	barrels.append({
		"id": _FIRST_BARREL + first * 10 + _guarded.size(), "name": "barrel-cage", "kind": kind,
		"grab": _GRAB[kind], "track": "random", "level": 5 if kind == "gagBarrel" else 0,
		"root": tank, "cell": item.cell,
	})
	var plinth := BoxMesh.new()
	plinth.size = Vector3(_CAGE_HALF * 2.0 + 0.6, 0.12, _CAGE_HALF * 2.0 + 0.6)
	_mesh(item.root, plinth, _paint(_IRON)).position.y = 0.06
	item.bars = Node3D.new()
	item.root.add_child(item.bars)
	var iron := _paint(Color(0.42, 0.43, 0.47))
	for index: int in 5:
		var along := (index - 2) * _CAGE_HALF * 0.5
		for spot: Vector2 in [Vector2(along, _CAGE_HALF), Vector2(along, -_CAGE_HALF), Vector2(_CAGE_HALF, along), Vector2(-_CAGE_HALF, along)]:
			_rod(item.bars, Vector3(spot.x, _CAGE_TALL * 0.5, spot.y), _CAGE_TALL, 0.16, iron)
	for high: float in [0.35, _CAGE_TALL]:
		for side: float in [-1.0, 1.0]:
			var rail := BoxMesh.new()
			rail.size = Vector3(_CAGE_HALF * 2.0 + 0.4, 0.35, 0.4)
			_mesh(item.bars, rail, iron).position = Vector3(0.0, high, side * _CAGE_HALF)
			var cross := BoxMesh.new()
			cross.size = Vector3(0.4, 0.35, _CAGE_HALF * 2.0 + 0.4)
			_mesh(item.bars, cross, iron).position = Vector3(side * _CAGE_HALF, high, 0.0)
	item.body = _solid(Vector3(_CAGE_HALF * 2.0 + 0.4, _CAGE_TALL, _CAGE_HALF * 2.0 + 0.4), Vector3(0.0, _CAGE_TALL * 0.5, 0.0))
	item.root.add_child(item.body)
	# The sign is on a post behind, so it stays up when the bars go down.
	for side: float in [-1.0, 1.0]:
		_rod(item.root, Vector3(side * 2.6, 5.2, -_CAGE_HALF - 0.4), 10.4, 0.2, iron)
	var board := BoxMesh.new()
	board.size = Vector3(7.6, 2.9, 0.3)
	_mesh(item.root, board, _paint(_INKS[kind])).position = Vector3(0.0, _SIGN_HIGH, -_CAGE_HALF - 0.4)
	for side: float in [1.0, -1.0]:
		var word := Label3D.new()
		word.text = _WORDS[kind]
		word.font = ToonGui.suit_font()
		word.font_size = 96
		word.pixel_size = 0.022
		word.outline_size = 0
		word.double_sided = false
		word.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
		word.position = Vector3(0.0, _SIGN_HIGH, -_CAGE_HALF - 0.4 + side * 0.18)
		word.rotation.y = 0.0 if side > 0.0 else PI
		item.root.add_child(word)
	_guarded.append(item)


func _tank(kind: String) -> Node3D:
	var donor := _DONOR.instantiate() as Node3D
	var found := _named(donor, _DONOR_TANKS[kind])
	if found == null:
		donor.free()
		return null
	# The tank keeps the size it has in the room it came from.
	var turned := found.transform.basis
	var above := found.get_parent()
	while above is Node3D:
		turned = (above as Node3D).transform.basis * turned
		above = above.get_parent()
	found.get_parent().remove_child(found)
	donor.free()
	found.name = "barrel-cage"
	# Its picture is on the -Y side of the tank, and that has to look out of the cage.
	var face := turned * Vector3(0.0, -1.0, 0.0)
	turned = Basis(Vector3.UP, -atan2(face.x, face.z)) * turned
	found.transform = Transform3D(turned, Vector3(0.0, 0.1, 0.0))
	return found


func _valve(room: Node3D, row: Array, first: int) -> void:
	var item := Guarded.new()
	item.cell = first + int(row[0])
	item.root = _stand(room, "SteamValve", row[1], row[2])
	var pipe := _paint(Color(0.45, 0.3, 0.22))
	_rod(item.root, Vector3(0.0, 4.5, 0.0), 9.0, 0.6, pipe)
	for high: float in [0.3, 8.8]:
		_rod(item.root, Vector3(0.0, high, 0.0), 0.6, 1.0, pipe)
	var stem := _rod(item.root, Vector3(0.0, 4.4, 0.9), 1.4, 0.25, _paint(_BRASS))
	stem.rotation.x = PI / 2.0
	item.wheel = Node3D.new()
	item.wheel.position = Vector3(0.0, 4.4, 1.6)
	item.root.add_child(item.wheel)
	var hoop := TorusMesh.new()
	hoop.inner_radius = 1.15
	hoop.outer_radius = 1.55
	hoop.rings = 24
	hoop.ring_segments = 8
	var red := _paint(_RED)
	_mesh(item.wheel, hoop, red).rotation.x = PI / 2.0
	for turn: int in 2:
		var spoke := BoxMesh.new()
		spoke.size = Vector3(2.6, 0.3, 0.25)
		_mesh(item.wheel, spoke, red).rotation.z = turn * PI / 2.0
	item.root.add_child(_solid(Vector3(1.6, 9.0, 1.6), Vector3(0.0, 4.5, 0.0)))
	_guarded.append(item)


func _release(item: Guarded, quiet: bool) -> void:
	if item.wheel != null:
		if not quiet:
			create_tween().tween_property(item.wheel, "rotation:z", -TAU * 1.25, 1.6).set_trans(Tween.TRANS_SINE)
			_sound(item.root, _ARMS)
		return
	item.body.queue_free()
	if quiet:
		item.bars.visible = false
		return
	_sound(item.root, _SLIDE)
	var drop := create_tween()
	drop.tween_property(item.bars, "position:y", -_CAGE_TALL - 0.4, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	drop.tween_callback(item.bars.set_visible.bind(false))


## Four jets across the door. Each valve shuts one.
func _steam(lock: RoomLock) -> void:
	for x: float in _STEAM_SPOTS:
		var puff := CPUParticles3D.new()
		puff.name = "Steam"
		puff.amount = 26
		puff.lifetime = 1.7
		puff.preprocess = 1.7
		puff.position = Vector3(x, 0.2, 2.6)
		puff.direction = Vector3.UP
		puff.spread = 8.0
		puff.gravity = Vector3.ZERO
		puff.initial_velocity_min = 6.5
		puff.initial_velocity_max = 8.5
		puff.scale_amount_min = 2.6
		puff.scale_amount_max = 4.2
		var swell := Curve.new()
		swell.add_point(Vector2(0.0, 0.35))
		swell.add_point(Vector2(1.0, 1.0))
		puff.scale_amount_curve = swell
		var fade := Gradient.new()
		fade.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
		fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		fade.add_point(0.15, Color(1.0, 1.0, 1.0, 0.55))
		fade.add_point(0.6, Color(1.0, 1.0, 1.0, 0.4))
		puff.color_ramp = fade
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		paint.billboard_keep_scale = true
		paint.vertex_color_use_as_albedo = true
		paint.albedo_texture = _DOT
		var quad := QuadMesh.new()
		quad.material = paint
		puff.mesh = quad
		lock.root.add_child(puff)
		lock.steam.append(puff)


## A jet that has been shut thins out before it goes.
func _steer_steam(lock: RoomLock, delta: float) -> void:
	for puff: CPUParticles3D in lock.steam:
		if puff.emitting or not puff.visible:
			continue
		var age := float(puff.get_meta("age", 0.0)) + delta
		puff.set_meta("age", age)
		if age > puff.lifetime:
			puff.visible = false


## The same stairs again on the other side of the room, with a slope to walk on.
func _stairs(id: String, room: Node3D) -> void:
	if not _REDESIGN.has_stairs(id):
		return
	var into := room.global_transform.affine_inverse()
	var flip := Transform3D(Basis.from_scale(Vector3(-1.0, 1.0, 1.0)), Vector3(_REDESIGN.stairs_middle(id) * 2.0, 0.0, 0.0))
	var space := AABB()
	for label: String in ["stairs", "stairwall"]:
		var from := _named(room, label) as MeshInstance3D
		if from == null:
			continue
		var copy := MeshInstance3D.new()
		copy.name = "Second%s" % label
		copy.mesh = from.mesh
		for surface: int in from.mesh.get_surface_count():
			copy.set_surface_override_material(surface, from.get_active_material(surface))
		room.add_child(copy)
		copy.transform = flip * into * from.global_transform
		if label == "stairs":
			space = copy.transform * from.get_aabb()
	var low := space.position
	var high := space.end
	var slope := ConvexPolygonShape3D.new()
	slope.points = PackedVector3Array([
		Vector3(low.x, low.y, high.z), Vector3(high.x, low.y, high.z),
		Vector3(low.x, low.y, low.z), Vector3(high.x, low.y, low.z),
		Vector3(low.x, high.y, low.z), Vector3(high.x, high.y, low.z),
	])
	var body := StaticBody3D.new()
	body.name = "SecondStairs"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = slope
	body.add_child(shape)
	room.add_child(body)


# Small parts


func _stand(room: Node3D, label: String, at: Vector3, yaw: float) -> Node3D:
	var root := Node3D.new()
	root.name = label
	root.position = at
	root.rotation.y = deg_to_rad(yaw)
	room.add_child(root)
	return root


func _solid(size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = at
	body.add_child(shape)
	return body


func _mesh(onto: Node3D, shape: Mesh, paint: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = shape
	part.material_override = paint
	onto.add_child(part)
	return part


func _rod(onto: Node3D, at: Vector3, tall: float, radius: float, paint: Material) -> MeshInstance3D:
	var rod := CylinderMesh.new()
	rod.top_radius = radius
	rod.bottom_radius = radius
	rod.height = tall
	rod.radial_segments = 10
	rod.rings = 0
	var part := _mesh(onto, rod, paint)
	part.position = at
	return part


func _paint(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	return paint


func _glow(color: Color) -> StandardMaterial3D:
	var paint := _paint(color)
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return paint


func _sound(at: Node3D, stream: AudioStream) -> void:
	if not is_instance_valid(at) or not at.is_visible_in_tree():
		return
	var voice := AudioStreamPlayer3D.new()
	voice.stream = stream
	voice.unit_size = 30.0
	voice.max_distance = 220.0
	voice.finished.connect(voice.queue_free)
	at.add_child(voice)
	voice.play()


func _named(node: Node, wanted: String) -> Node3D:
	if String(node.name) == wanted:
		return node as Node3D
	for child: Node in node.get_children():
		var found := _named(child, wanted)
		if found != null:
			return found
	return null
