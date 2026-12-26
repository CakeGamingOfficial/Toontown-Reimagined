extends "res://scenes/cog_hq/protobot_place.gd"

## Blueprint Hall, zone 14200: five rooms in a row, from the front desk to the
## Head Drafter. A door lifts when the Cogs before it are beaten, or when a toon
## walks up if there are none. Half of the place is still only a drawing: in the
## drafting room the crossed squares are built and the dashed ones are not.

const _TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")
const _LABEL := preload("res://scenes/cog_hq/barrel_label.gd")
const _PLAN := "res://assets/cog_hq/protobot/proto_hall.json"
const _TANK := preload("res://assets/cogs/bosses/gag_tank.glb")
const _BUILT := preload("res://assets/cog_hq/protobot/proto_hall_solid.png")
const _DRAWN := preload("res://assets/cog_hq/protobot/proto_hall_dash.png")
const _STAMP_SFX := "res://assets/cog_hq/audio/CHQ_FACT_stomper_small.ogg"
const _PALE := Color(0.8, 0.92, 1.0)
const _HIGH := 11.7
## Where each door stands, and which group of Cogs keeps it shut. -1 is nobody.
const _GATES: Array[Vector2i] = [Vector2i(-2, -2), Vector2i(62, 0), Vector2i(146, -1), Vector2i(230, -1), Vector2i(304, 1)]
const _FRONT: Array[Dictionary] = [{"at": Vector3(0, 0, 0), "out": Vector3(0, 1, 0), "wide": 14.0}]
const _NAMES: PackedStringArray = ["WAY OUT", "DRAFTING ROOM", "PRINT ROOM", "ARCHIVE", "HEAD DRAFTER"]
const _BACKS: PackedStringArray = ["MIND THE GAPS", "NOW PRINTING", "QUIET PLEASE", "KNOCK FIRST"]
const _COLS := 7
const _ROWS := 7
const _SIDE := 8.0
const _PIT_FROM := 76.0
const _LEDGE := Vector3(0.0, 0.35, -70.0)
const _FALL_HURT := 4
const _PRESS_HURT := 6
## Seconds a square that comes and goes is there, out of the whole turn.
const _STAY := 3.4
const _TURN := 5.6
const _STAMP_TURN := 3.6
const _ROLL_TURN := 7.5
const _ROLL_FAR := 10.5
const _ROLL_ROOM := 4.1
const _BARRELS: Array[Dictionary] = [
	{"kind": "healBarrel", "at": Vector3(24.5, 186.5, 0), "grab": 25, "track": 0, "level": 0},
	{"kind": "gagBarrel", "at": Vector3(24.5, 193.5, 0), "grab": 5, "track": 4, "level": 3},
	{"kind": "gagBarrel", "at": Vector3(18.5, 193.5, 0), "grab": 5, "track": 5, "level": 3},
]

var _bodies: Array[StaticBody3D] = []
var _squares: Array[Dictionary] = []
var _stamps: Array[Node3D] = []
var _rolls: Array[Node3D] = []
var _drums: Array[AnimatableBody3D] = []
var _barrels: Array[Node3D] = []
var _down: Array[bool] = [false, false, false, false, false, false]


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_use_painted_light()
	_block(_PLAN)
	_signs()
	for index: int in _GATES.size():
		_bodies.append(_wall(Vector3(14, 12, 2), Vector3(0, 6, -float(_GATES[index].x))))
	_draw_floor()
	for index: int in 6:
		_stamps.append(_part("Stamp%d" % (index + 1)))
	for index: int in 2:
		_rolls.append(_part("Roll%d" % (index + 1)))
		_drums.append(_drum())
	_place_barrels()
	if trip == "hall in":
		_lift("Gate0", _HIGH, false)


func _signs() -> void:
	var south := Vector3(0, -1, 0)
	var north := Vector3(0, 1, 0)
	_letter(_NAMES[0], Vector3(0, 1.1, 15.6), north, Vector2(20, 1.9))
	for index: int in range(1, _GATES.size()):
		var y := float(_GATES[index].x)
		_letter(_NAMES[index], Vector3(0, y - 3.1, 15.6), south, Vector2(23, 1.9))
		_letter(_BACKS[index - 1], Vector3(0, y + 3.1, 15.6), north, Vector2(23, 1.9), _PALE)
	_letter("PLEASE TAKE A NUMBER", Vector3(14.5, 31, 2.0), Vector3(-1, 0, 0), Vector2(18, 1.2))


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or get_parent() == null:
		return
	var now := ToonNet.now()
	_run_squares(now)
	_run_press(now)
	var body := get_parent().get_node_or_null("Player") as CharacterBody3D
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if body == null or toon == null:
		return
	var here := body.global_position
	_run_gates(-here.z)
	if _leaving or bool(toon.call("battle_busy")):
		return
	_shove(body)
	_check_press(toon, here)
	_check_barrels(toon, here)
	if here.y < -5.0:
		_climb_out(toon, body)
	elif _door_at(_FRONT) == 0:
		_go_through("Gate0", _HIGH, "hall out")


## The Head Drafter is beaten and the cards are closed.
func win_leave() -> void:
	if _leaving:
		return
	_leaving = true
	trip = "hall out"
	ToonLoading.change_to(_YARD)


# Doors


func _run_gates(north: float) -> void:
	var cogs := get_parent().get_node_or_null("StreetSuits")
	for index: int in range(1, _GATES.size()):
		if _bodies[index] == null:
			continue
		var gate := _GATES[index]
		if gate.y < 0:
			if absf(north - float(gate.x)) > 16.0:
				continue
		elif cogs == null or not bool(cogs.call("group_clear", gate.y)):
			continue
		_bodies[index].queue_free()
		_bodies[index] = null
		_lift("Gate%d" % index, _HIGH, true)


func _wall(size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	body.add_child(shape)
	body.position = at
	add_child(body)
	return body


# The drafting room


## Two ways across are always there. The group shares a seed, so they all see
## the same drawing. Now and then a step of the way comes and goes.
func _draw_floor() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = _TRIPS.floor_seed("protobot_blueprint.tscn")
	var kinds := PackedInt32Array()
	kinds.resize(_COLS * _ROWS)
	for walk: int in 2:
		var col := dice.randi_range(0, 2) if walk == 0 else dice.randi_range(4, _COLS - 1)
		var straight := 0
		for row: int in _ROWS:
			kinds[row * _COLS + col] = 1
			var to := clampi(col + dice.randi_range(-2, 2), 0, _COLS - 1) if row < _ROWS - 1 else col
			straight = straight + 1 if to == col else 0
			if straight == 2:
				kinds[row * _COLS + col] = 2
				straight = 0
			while col != to:
				col += signi(to - col)
				kinds[row * _COLS + col] = 1
	for index: int in kinds.size():
		if kinds[index] == 0 and dice.randf() < 0.22:
			kinds[index] = 2
	var top := _paint(_BUILT, false)
	var drawing := _paint(_DRAWN, true)
	var edge := StandardMaterial3D.new()
	edge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	edge.albedo_color = Color(0.13, 0.25, 0.4)
	for index: int in kinds.size():
		var at := Vector3((float(index % _COLS) - 3.0) * _SIDE, 0.0, -(_PIT_FROM + (float(index / _COLS) + 0.5) * _SIDE))
		var dashes := _card(drawing, at + Vector3(0, -0.05, 0))
		if kinds[index] == 0:
			continue
		var body := _wall(Vector3(_SIDE, 0.8, _SIDE), at + Vector3(0, -0.4, 0))
		var slab := BoxMesh.new()
		slab.size = Vector3(_SIDE - 0.1, 0.78, _SIDE - 0.1)
		slab.material = edge
		var block := MeshInstance3D.new()
		block.mesh = slab
		body.add_child(block)
		var card := _card(top, Vector3(0, 0.41, 0), body)
		dashes.visible = false
		if kinds[index] == 2:
			_squares.append({"body": body, "drawn": dashes, "card": card, "late": dice.randf() * _TURN, "there": true})


func _paint(texture: Texture2D, clear: bool) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_texture = texture
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if clear:
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return paint


func _card(paint: StandardMaterial3D, at: Vector3, on: Node3D = self) -> MeshInstance3D:
	var flat := PlaneMesh.new()
	flat.size = Vector2(_SIDE, _SIDE)
	flat.material = paint
	var card := MeshInstance3D.new()
	card.mesh = flat
	card.position = at
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on.add_child(card)
	return card


## A square shivers for a moment before it goes back to being a drawing.
func _run_squares(now: float) -> void:
	for square: Dictionary in _squares:
		var clock := fposmod(now + float(square["late"]), _TURN)
		var there := clock < _STAY
		var body: StaticBody3D = square["body"]
		var warn := there and clock > _STAY - 1.0
		body.visible = there and (not warn or fposmod(clock * 6.0, 1.0) < 0.65)
		(square["drawn"] as Node3D).visible = not body.visible
		if there != bool(square["there"]):
			square["there"] = there
			body.collision_layer = 1 if there else 0


## The floor of the pit is foam. It costs a little laff, never the last of it.
func _climb_out(toon: Node, body: CharacterBody3D) -> void:
	_hurt(toon, _FALL_HURT)
	_sound(_THUD_SFX)
	body.velocity = Vector3.ZERO
	toon.call("visit_friend", _LEDGE, 0.0)


func _hurt(toon: Node, amount: int) -> void:
	var laff: Vector2i = toon.call("battle_hp")
	if laff.x > 1:
		toon.call("squish", mini(amount, laff.x - 1))


# The print room


func _run_press(now: float) -> void:
	for index: int in _stamps.size():
		var clock := fposmod(now / _STAMP_TURN + float(index % 3) / 3.0 + float(index / 3) * 0.5, 1.0)
		var high := 1.0
		if clock > 0.5 and clock <= 0.58:
			high = 1.0 - pow((clock - 0.5) / 0.08, 2.0)
		elif clock > 0.58 and clock <= 0.72:
			high = 0.0
		elif clock > 0.72:
			high = smoothstep(0.72, 1.0, clock)
		if _stamps[index] != null:
			_stamps[index].position.z = high * 11.0
		var landed := clock > 0.58 and clock <= 0.72
		if landed and not _down[index] and _toon_north() > 150.0 and _toon_north() < 226.0:
			_sound(_STAMP_SFX)
		_down[index] = landed
	for index: int in _rolls.size():
		if _rolls[index] == null:
			continue
		var along := sin(now * TAU / _ROLL_TURN) * _ROLL_FAR * (1.0 if index == 0 else -1.0)
		_rolls[index].position.y = 209.0 + along
		_drums[index].position = Vector3(_rolls[index].position.x, 3.1, -_rolls[index].position.y)
		_rolls[index].rotation = Vector3(-along / 3.0, 0.0, 0.0)


## A toon standing in the way of a roller is pushed along in front of it.
func _shove(body: CharacterBody3D) -> void:
	var at := body.global_position
	if at.y > 5.0:
		return
	for roll: Node3D in _rolls:
		if roll == null or absf(at.x - roll.position.x) > 6.3:
			continue
		var gap := -at.z - roll.position.y
		if absf(gap) < _ROLL_ROOM:
			body.global_position.z = -(roll.position.y + (_ROLL_ROOM if gap >= 0.0 else -_ROLL_ROOM))


## A roller is solid, so nobody walks through it and the camera stays out of it.
func _drum() -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.collision_layer = 1
	body.collision_mask = 0
	var tube := CylinderShape3D.new()
	tube.radius = 3.0
	tube.height = 11.2
	var shape := CollisionShape3D.new()
	shape.shape = tube
	shape.rotation.z = PI * 0.5
	body.add_child(shape)
	add_child(body)
	return body


func _toon_north() -> float:
	var body := get_parent().get_node_or_null("Player") as Node3D
	return -body.global_position.z if body != null else -100.0


func _check_press(toon: Node, here: Vector3) -> void:
	var north := -here.z
	if north < 150.0 or north > 226.0:
		return
	for stamp: Node3D in _stamps:
		if stamp != null and stamp.position.z < 4.5 and absf(here.x - stamp.position.x) < 4.0 and absf(north - stamp.position.y) < 4.0:
			_hurt(toon, _PRESS_HURT)
			return
	for roll: Node3D in _rolls:
		if roll != null and here.y < 5.0 and absf(here.x - roll.position.x) < 6.6 and absf(north - roll.position.y) < 4.6:
			_hurt(toon, _PRESS_HURT)
			return


func _place_barrels() -> void:
	var floor_node := _part("floor")
	if floor_node == null:
		return
	for spec: Dictionary in _BARRELS:
		var tank := _TANK.instantiate() as Node3D
		tank.name = "HallBarrel"
		floor_node.add_child(tank)
		tank.position = spec["at"]
		tank.rotation.z = -PI * 0.5
		tank.scale = Vector3.ONE * 0.5
		tank.set_meta("spec", spec)
		_LABEL.dress(tank, String(spec["kind"]), int(spec["track"]), int(spec["level"]))
		_barrels.append(tank)


## Every toon in the group can empty each barrel once, like in the other places.
func _check_barrels(toon: Node, here: Vector3) -> void:
	for tank: Node3D in _barrels:
		if not tank.visible or tank.global_position.distance_to(here) > 3.0:
			continue
		tank.visible = false
		var spec: Dictionary = tank.get_meta("spec")
		if String(spec["kind"]) == "healBarrel":
			toon.call("heal", int(spec["grab"]))
			continue
		var loadout: ToonLoadout = toon.call("battle_loadout")
		for _grab: int in int(spec["grab"]):
			if loadout == null or int(loadout.purchase(int(spec["track"]), int(spec["level"]))) <= 0:
				break
