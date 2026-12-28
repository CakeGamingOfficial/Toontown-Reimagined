extends "res://scenes/cog_hq/protobot_rooms.gd"

## The rooms of Blueprint Hall, zone 14200. Half of the place is still only a drawing: in the
## drafting room the crossed squares are built and the dashed ones are not.

const _BUILT := preload("res://assets/cog_hq/protobot/proto_hall_solid.png")
const _DRAWN := preload("res://assets/cog_hq/protobot/proto_hall_dash.png")
const _STAMP_SFX := "res://assets/cog_hq/audio/CHQ_FACT_stomper_small.ogg"
const _COLS := 7
const _ROWS := 7
const _SIDE := 8.0
const _PIT_FROM := 76.0
const _LEDGE := Vector3(0.0, 0.35, -70.0)
## Seconds a square that comes and goes is there, out of the whole turn.
const _STAY := 3.4
const _TURN := 5.6
const _STAMP_TURN := 3.6
const _ROLL_TURN := 7.5
const _ROLL_FAR := 10.5
const _ROLL_ROOM := 4.1

var _top: StandardMaterial3D
var _edge: StandardMaterial3D
var _squares: Array[Dictionary] = []
var _stamps: Array[Node3D] = []
var _rolls: Array[Node3D] = []
var _drums: Array[AnimatableBody3D] = []
## The dashed squares that are never built, until the helper button is pressed.
var _gaps: Array[Dictionary] = []
var _down: Array[bool] = [false, false, false, false, false, false]


func _init() -> void:
	building = MAKER.HALL
	_stock = [
		{"kind": "healBarrel", "at": Vector3(24.5, 186.5, 0), "grab": 25, "track": 0, "level": 0},
		{"kind": "gagBarrel", "at": Vector3(24.5, 193.5, 0), "grab": 5, "track": 4, "level": 3},
		{"kind": "gagBarrel", "at": Vector3(18.5, 193.5, 0), "grab": 5, "track": 5, "level": 3},
	]


func _set_up() -> void:
	match part:
		0:
			_letter("PLEASE TAKE A NUMBER", Vector3(14.5, 31, 2.0), Vector3(-1, 0, 0), Vector2(18, 1.2))
		1:
			_draw_floor()
		2:
			for index: int in 6:
				_stamps.append(_part("Stamp%d" % (index + 1)))
			for index: int in 2:
				_rolls.append(_part("Roll%d" % (index + 1)))
				_drums.append(_drum())


func _run_room(_delta: float, toon: Node, body: CharacterBody3D, here: Vector3, free: bool) -> void:
	var now := ToonNet.now()
	if part == 1:
		_run_squares(now)
		if free and here.y < -5.0:
			_climb_out(toon, body)
	elif part == 2:
		_run_press(now)
		if free:
			_shove(body, here)
			_check_press(toon, here)


func shut(quiet: bool) -> void:
	super(quiet)
	for gap: Dictionary in _gaps:
		_build(gap["drawn"], gap["at"])


# The drafting room


## Two ways across are always there. The group shares a seed, so they all see
## the same drawing. Now and then a step of the way comes and goes.
func _draw_floor() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = dice_seed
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
	var drawing := _paint(_DRAWN, true)
	for index: int in kinds.size():
		var at := Vector3((float(index % _COLS) - 3.0) * _SIDE, 0.0, -(_PIT_FROM + (float(index / _COLS) + 0.5) * _SIDE))
		var dashes := _card(drawing, at + Vector3(0, -0.05, 0))
		if kinds[index] == 0:
			_gaps.append({"drawn": dashes, "at": at})
			continue
		var body := _build(dashes, at)
		if kinds[index] == 2:
			_squares.append({"body": body, "drawn": dashes, "late": dice.randf() * _TURN, "there": true})


func _build(dashes: Node3D, at: Vector3) -> StaticBody3D:
	if _top == null:
		_top = _paint(_BUILT, false)
		_edge = StandardMaterial3D.new()
		_edge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_edge.albedo_color = Color(0.13, 0.25, 0.4)
	var body := _wall(Vector3(_SIDE, 0.8, _SIDE), at + Vector3(0, -0.4, 0))
	var slab := BoxMesh.new()
	slab.size = Vector3(_SIDE - 0.1, 0.78, _SIDE - 0.1)
	slab.material = _edge
	var block := MeshInstance3D.new()
	block.mesh = slab
	body.add_child(block)
	_card(_top, Vector3(0, 0.41, 0), body)
	dashes.visible = false
	return body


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
		# In the second version they stay a shorter time and come back sooner.
		var stay := _STAY if version == 0 else _STAY * 0.8
		var clock := fposmod(now + float(square["late"]), _TURN if version == 0 else _TURN * 0.8) if not safe else 0.0
		var there := clock < stay
		var body: StaticBody3D = square["body"]
		var warn := there and clock > stay - 1.0
		body.visible = there and (not warn or fposmod(clock * 6.0, 1.0) < 0.65)
		(square["drawn"] as Node3D).visible = not body.visible
		if there != bool(square["there"]):
			square["there"] = there
			body.collision_layer = 1 if there else 0


## The floor of the pit is foam. It costs a little laff, never the last of it.
func _climb_out(toon: Node, body: CharacterBody3D) -> void:
	_hurt(toon, harm)
	_sound(_THUD_SFX)
	body.velocity = Vector3.ZERO
	toon.call("visit_friend", to_global(_LEDGE), 0.0)


# The print room


func _run_press(now: float) -> void:
	for index: int in _stamps.size():
		# The second version stamps a whole row at a time.
		var late := float(index % 3) / 3.0 + float(index / 3) * 0.5 if version == 0 else float(index / 3) * 0.5
		var clock := fposmod(now / _STAMP_TURN + late, 1.0) if not safe else 0.0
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
		if landed and not _down[index]:
			_sound(_STAMP_SFX)
		_down[index] = landed
	for index: int in _rolls.size():
		if _rolls[index] == null:
			continue
		var along := sin(now * TAU / (_ROLL_TURN if version == 0 else _ROLL_TURN * 0.85)) * _ROLL_FAR * (1.0 if index == 0 or version == 1 else -1.0)
		if safe:
			along = _ROLL_FAR * 0.8
		_rolls[index].position.y = 209.0 + along
		_drums[index].position = Vector3(_rolls[index].position.x, 3.1, -_rolls[index].position.y)
		_rolls[index].rotation = Vector3(-along / 3.0, 0.0, 0.0)


## A toon standing in the way of a roller is pushed along in front of it.
func _shove(body: CharacterBody3D, at: Vector3) -> void:
	if at.y > 5.0:
		return
	for roll: Node3D in _rolls:
		if roll == null or absf(at.x - roll.position.x) > 6.3:
			continue
		var gap := -at.z - roll.position.y
		if absf(gap) < _ROLL_ROOM:
			body.global_position.z += -(roll.position.y + (_ROLL_ROOM if gap >= 0.0 else -_ROLL_ROOM)) - at.z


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


func _check_press(toon: Node, here: Vector3) -> void:
	var north := -here.z
	if safe:
		return
	for stamp: Node3D in _stamps:
		if stamp != null and stamp.position.z < 4.5 and absf(here.x - stamp.position.x) < 4.0 and absf(north - stamp.position.y) < 4.0:
			_hurt(toon, harm)
			return
	for roll: Node3D in _rolls:
		if roll != null and here.y < 5.0 and absf(here.x - roll.position.x) < 6.6 and absf(north - roll.position.y) < 4.6:
			_hurt(toon, harm)
			return
