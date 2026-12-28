extends "res://scenes/cog_hq/protobot_rooms.gd"

## The rooms of the Test Chamber, zone 14400, where the Protobots are tested, and so
## is everybody who walks in. Scanner beams, a maze with cheese rolling through
## it, a memory game and floating platforms, with the Mastermind at the end.

const _PLAN := "res://assets/cog_hq/protobot/proto_chamber.json"
const _CLICK_SFX := "res://assets/cog_hq/audio/CHQ_FACT_switch_pressed.ogg"
const _GOOD_SFX := "res://assets/cog_hq/audio/CHQ_FACT_door_unlock.ogg"
const _OBSERVE := 1
const _MAZE := 2
const _MEMORY := 4
const _FLOAT := 6
const _EXAM := 7
const _END := 8

## [across, north, seconds for one sweep there and back, how far into it at the start]
const _SCANNERS: Array[Vector4] = [Vector4(-26.4, 86, 7.0, 0.0), Vector4(26.4, 104, 8.0, 0.3), Vector4(-26.4, 126, 7.4, 0.6), Vector4(26.4, 146, 6.6, 0.1)]
const _SWEEP := 1.0
const _TANK_WIDE := 4.1
const _HALL := Vector2(70, 166)

## [north, seconds for one roll, how far into it at the start, which way]
const _WHEELS: Array[Vector4] = [Vector4(193, 6.4, 0.0, 1.0), Vector4(217, 5.8, 0.4, -1.0), Vector4(241, 5.2, 0.7, 1.0)]
const _WHEEL_WIDE := 2.6
const _WHEEL_FAR := 34.0

const _PADS: Array[Vector2] = [Vector2(-15, 358), Vector2(0, 358), Vector2(15, 358), Vector2(-15, 380), Vector2(0, 380), Vector2(15, 380)]
const _COLORS: Array[Color] = [Color(1.0, 0.25, 0.2), Color(1.0, 0.85, 0.2), Color(0.25, 0.9, 0.35), Color(0.25, 0.55, 1.0), Color(0.75, 0.35, 1.0), Color(1.0, 0.55, 0.15)]
const _LENGTHS: Array[int] = [3, 4, 5]
const _LIT := 0.6
const _BEAT := 0.9
## A toon who has not moved for this long is shown the lights again.
const _FORGOT := 14.0

## [north, how far it drifts, seconds, how far into it at the start, how far it bobs]
const _PLATFORMS: Array[Array] = [
	[466.5, 9.0, 7.0, 0.0, 0.0], [476.0, 11.0, 8.4, 0.35, 0.0], [485.5, 9.0, 6.4, 0.7, 0.0],
	[510.5, 12.0, 7.4, 0.2, 0.9], [520.0, 13.0, 6.8, 0.6, 1.3], [529.5, 12.0, 6.0, 0.95, 0.9],
]
const _PLATFORM_SIZE := Vector3(9.0, 0.9, 7.2)
const _FIRST_LEDGE := 455.0
const _SECOND_LEDGE := 498.0
const _PIT_LOW := -7.0
## The two pits, from ledge to ledge.
const _PITS: Array[Vector2] = [Vector2(460, 492), Vector2(504, 536)]

var _tanks: Array[Vector2] = []
var _keys: Array[Vector2] = []
var _beams: Array[Node3D] = []
var _wheels: Array[Node3D] = []
var _pads: Array[StandardMaterial3D] = []
var _plates: Array[Node3D] = []
var _plate_bodies: Array[AnimatableBody3D] = []
var _orders: Array[PackedInt32Array] = []
var _found: Array[bool] = [false, false, false]
var _known := false
var _stage := -1
var _showing := true
var _clock := -1.0
var _step := 0
var _on_pad := -1
var _flash := 0.0
var _flash_pad := -1
var _order: Label3D
## The maze walls are a body of their own, so the camera can look over them.
var maze_body: StaticBody3D


func _init() -> void:
	building = MAKER.CHAMBER
	_stock = [
		{"kind": "healBarrel", "at": Vector3(-20, 409, 0), "grab": 30, "track": 0, "level": 0},
		{"kind": "healBarrel", "at": Vector3(20, 424, 0), "grab": 30, "track": 0, "level": 0},
		{"kind": "gagBarrel", "at": Vector3(-20, 420, 0), "grab": 5, "track": 4, "level": 5},
		{"kind": "gagBarrel", "at": Vector3(-8, 440, 0), "grab": 5, "track": 5, "level": 5},
		{"kind": "gagBarrel", "at": Vector3(20, 441, 0), "grab": 3, "track": 3, "level": 5},
	]


func _set_up() -> void:
	match part:
		_OBSERVE, _MAZE:
			_read_plan()
			if part == _OBSERVE:
				for index: int in _SCANNERS.size():
					_beams.append(_part("Beam%d" % index))
			else:
				for index: int in _WHEELS.size():
					_wheels.append(_part("Cheese%d" % index))
		_MEMORY:
			_set_up_memory()
		_FLOAT:
			for index: int in _PLATFORMS.size():
				_plates.append(_part("Plat%d" % index))
				_plate_bodies.append(_block_body(_PLATFORM_SIZE))
			_run_plates(ToonNet.now())
		_EXAM:
			for side: float in [-1.0, 1.0]:
				_letter("FINAL EXAM", Vector3(side * 26.9, 587, 16.2), Vector3(-side, 0, 0), Vector2(21, 2.2), _PALE)
				_letter("1. WHO WINS?   A. NOT YOU", Vector3(side * 26.9, 587, 13.8), Vector3(-side, 0, 0), Vector2(21, 1.3), _PALE)
				_letter("2. SEE QUESTION 1", Vector3(side * 26.9, 587, 11.8), Vector3(-side, 0, 0), Vector2(21, 1.3), _PALE)


func _run_room(delta: float, toon: Node, body: CharacterBody3D, here: Vector3, free: bool) -> void:
	var now := ToonNet.now()
	match part:
		_OBSERVE:
			_run_beams(now)
			if free and not safe:
				_check_beams(toon, here)
		_MAZE:
			_run_wheels(now)
			_follow_marks()
			if free:
				_check_keys(here)
				if not safe:
					_check_wheels(toon, here, now)
		_MEMORY:
			_follow_marks()
			if free:
				_run_memory(toon, here, delta)
		_FLOAT:
			_run_plates(now)
			if free:
				_check_fall(toon, body, here)
		_END:
			_run_tubes(delta)


func room_done() -> bool:
	if part == _MAZE:
		return _known and not _found.has(false)
	return _stage >= _LENGTHS.size()


func shut(quiet: bool) -> void:
	super(quiet)
	if part == _OBSERVE:
		for beam: Node3D in _beams:
			if beam != null:
				beam.visible = false
	elif part == _FLOAT:
		_put_up_walkways()


## How far the camera has risen over the maze for a toon this far north, 0 to 1.
func rise(north: float) -> float:
	return smoothstep(170.0, 177.0, north) * (1.0 - smoothstep(257.0, 264.0, north))


func _read_plan() -> void:
	var plan: Variant = JSON.parse_string(FileAccess.get_file_as_string(_PLAN))
	if not (plan is Dictionary):
		return
	for spot: Array in (plan as Dictionary).get("tanks", []):
		_tanks.append(Vector2(float(spot[0]), float(spot[1])))
	for spot: Array in (plan as Dictionary).get("keys", []):
		_keys.append(Vector2(float(spot[0]), float(spot[1])))
	if part != _MAZE:
		return
	maze_body = StaticBody3D.new()
	maze_body.name = "MazeSolid"
	maze_body.collision_mask = 0
	for row: Array in (plan as Dictionary).get("maze", []):
		var box := BoxShape3D.new()
		box.size = Vector3(float(row[0]), float(row[1]), float(row[2]))
		var shape := CollisionShape3D.new()
		shape.shape = box
		shape.position = Vector3(float(row[3]), float(row[4]), float(row[5]))
		maze_body.add_child(shape)
	add_child(maze_body)


# The observation hall


func _beam_way(index: int, now: float) -> Vector2:
	var scanner := _SCANNERS[index]
	# The second version starts from the other side and is a little quicker.
	var angle := sin((now / scanner.z + scanner.w) * TAU) * _SWEEP if version == 0 else -sin((now / (scanner.z * 0.9) + scanner.w * 1.7) * TAU) * _SWEEP
	return Vector2(-signf(scanner.x) * cos(angle), sin(angle))


## How far a beam gets before a tank or a wall stops it.
func _beam_reach(from: Vector2, way: Vector2) -> float:
	var reach := 53.0 / maxf(absf(way.x), 0.01)
	if absf(way.y) > 0.01:
		reach = minf(reach, ((_HALL.y if way.y > 0.0 else _HALL.x) - from.y) / way.y)
	for tank: Vector2 in _tanks:
		var along := (tank - from).dot(way)
		var aside := absf((tank - from).cross(way))
		if along > 0.0 and aside < _TANK_WIDE:
			reach = minf(reach, along - sqrt(_TANK_WIDE * _TANK_WIDE - aside * aside))
	return maxf(reach, 0.5)


func _run_beams(now: float) -> void:
	for index: int in _beams.size():
		if _beams[index] == null:
			continue
		var way := _beam_way(index, now)
		var reach := _beam_reach(Vector2(_SCANNERS[index].x, _SCANNERS[index].y), way)
		_beams[index].basis = Basis(Vector3(0, 0, 1), way.angle()) * Basis.from_scale(Vector3(reach, 1.0, 1.0))


func _check_beams(toon: Node, here: Vector3) -> void:
	var at := Vector2(here.x, -here.z)
	if at.y < _HALL.x or at.y > _HALL.y:
		return
	for index: int in _SCANNERS.size():
		var from := Vector2(_SCANNERS[index].x, _SCANNERS[index].y)
		var way := _beam_way(index, ToonNet.now())
		var along := (at - from).dot(way)
		if along > 0.0 and along < _beam_reach(from, way) + 0.4 and absf((at - from).cross(way)) < 1.6:
			_hurt(toon, harm)
			return


# The rat maze


func _wheel_at(index: int, now: float) -> float:
	var wheel := _WHEELS[index]
	# In the second version the cheese comes from the other side.
	return lerpf(-_WHEEL_FAR, _WHEEL_FAR, fposmod(now / wheel.y + wheel.z, 1.0)) * (wheel.w if version == 0 else -wheel.w)


func _run_wheels(now: float) -> void:
	for index: int in _wheels.size():
		if _wheels[index] == null:
			continue
		var across := _wheel_at(index, now)
		_wheels[index].position.x = across
		_wheels[index].rotation.y = across / _WHEEL_WIDE
		_wheels[index].visible = absf(across) < 29.0 and not safe


func _check_wheels(toon: Node, here: Vector3, now: float) -> void:
	for index: int in _WHEELS.size():
		var across := _wheel_at(index, now)
		if absf(across) < 29.0 and absf(-here.z - _WHEELS[index].x) < 2.5 and absf(here.x - across) < 3.4 and here.y < 5.0:
			_hurt(toon, harm)
			return


func _check_keys(here: Vector3) -> void:
	for index: int in _keys.size():
		if not _found[index] and _known and Vector2(here.x, -here.z).distance_to(_keys[index]) < 2.3:
			_found[index] = true
			_light_key(index)
			_sound(_CLICK_SFX)
			_TRIPS.mark("key%d" % index, true)


func _light_key(index: int) -> void:
	for row: Array in [["Key%d", not _found[index]], ["Lit%d", _found[index]], ["Bulb%d", _found[index]]]:
		var piece := _part(String(row[0]) % index)
		if piece != null:
			piece.visible = row[1]


## The server keeps which buttons are down and how far the memory test is.
func _follow_marks() -> void:
	var marks := _TRIPS.marks()
	for index: int in _found.size():
		var down := bool(marks.get("key%d" % index, false))
		if not _known or (down and not _found[index]):
			_found[index] = _found[index] or down
			_light_key(index)
			if _known:
				_sound(_CLICK_SFX)
	_known = true
	var stage := clampi(int(marks.get("memory", 0)), 0, _LENGTHS.size())
	if stage <= _stage:
		return
	if _stage >= 0:
		_sound(_GOOD_SFX)
	_stage = stage
	_show_again(1.6)


# The memory test


## Everyone in the group gets the same three patterns. No pad comes twice in a row.
func _set_up_memory() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = dice_seed
	for length: int in _LENGTHS:
		var order := PackedInt32Array()
		while order.size() < length:
			var pick := dice.randi_range(0, _PADS.size() - 1)
			if order.is_empty() or order[order.size() - 1] != pick:
				order.append(pick)
		_orders.append(order)
	for index: int in _PADS.size():
		_pads.append(_own_paint(_part("Pad%d" % index) as MeshInstance3D))
	_order = _letter("YOUR TURN  0/5", Vector3(0, 398.7, 20.1), Vector3(0, -1, 0), Vector2(22, 2.4))


func _show_again(after: float) -> void:
	_showing = true
	_clock = -after
	_step = 0


## The lights play for a toon who is in the room, and then it is their turn.
func _run_memory(toon: Node, here: Vector3, delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	var north := -here.z
	var lit := -1
	if room_done():
		_order.text = "PASSED!"
	elif north < 342.0:
		_show_again(1.2)
	else:
		_clock += delta
		var order := _orders[_stage]
		if _showing:
			_order.text = "WATCH  %d/%d" % [_stage + 1, _LENGTHS.size()]
			var beat := floori(_clock / _BEAT)
			if beat >= order.size():
				_showing = false
				_clock = 0.0
			elif _clock >= 0.0 and fposmod(_clock, _BEAT) < _LIT:
				lit = order[beat]
				if fposmod(_clock, _BEAT) < delta:
					_sound(_CLICK_SFX)
		else:
			_order.text = "YOUR TURN  %d/%d" % [_step, order.size()]
			if _clock > _FORGOT:
				_show_again(0.6)
	var pad := _pad_under(here)
	if pad >= 0 and pad != _on_pad and not _showing and not room_done():
		_step_on(toon, pad)
	_on_pad = pad
	for index: int in _pads.size():
		if _pads[index] == null:
			continue
		var glow := index == lit or (index == _flash_pad and _flash > 0.0) or room_done()
		_pads[index].albedo_color = _COLORS[index] if glow else _COLORS[index].darkened(0.72)


func _pad_under(here: Vector3) -> int:
	for index: int in _PADS.size():
		if absf(here.x - _PADS[index].x) < 3.2 and absf(-here.z - _PADS[index].y) < 3.2 and here.y < 1.5:
			return index
	return -1


func _step_on(toon: Node, pad: int) -> void:
	_flash = 0.5
	_flash_pad = pad
	_clock = 0.0
	if _orders[_stage][_step] != pad:
		_sound(_THUD_SFX)
		_hurt(toon, harm / 2)
		_show_again(1.6)
		return
	_sound(_CLICK_SFX)
	_step += 1
	if _step >= _orders[_stage].size():
		_TRIPS.mark("memory", _stage + 1)
		_show_again(2.5)


# The floating room


## The engine carries a toon who stands on one.
func _run_plates(now: float) -> void:
	for index: int in _plate_bodies.size():
		var plan := _PLATFORMS[index]
		# The second version drifts the other way round.
		var turn := (now / float(plan[2]) + float(plan[3])) * TAU if version == 0 else -(now / float(plan[2]) + float(plan[3]) + 0.25) * TAU
		var at := Vector3(sin(turn) * float(plan[1]), sin(turn * 1.5) * float(plan[4]), -float(plan[0]))
		_plate_bodies[index].position = at + Vector3(0, -_PLATFORM_SIZE.y * 0.5, 0)
		if _plates[index] != null:
			_plates[index].position = Vector3(at.x, -at.z, at.y)


func _check_fall(toon: Node, body: CharacterBody3D, here: Vector3) -> void:
	if here.y > _PIT_LOW:
		return
	_hurt(toon, harm)
	_sound(_THUD_SFX)
	body.velocity = Vector3.ZERO
	var ledge := _SECOND_LEDGE if -here.z > _SECOND_LEDGE else _FIRST_LEDGE
	toon.call("visit_friend", to_global(Vector3(0.0, 0.35, -ledge)), 0.0)


## A bridge over each pit, for everyone after the first.
func _put_up_walkways() -> void:
	for index: int in _plates.size():
		_plate_bodies[index].collision_layer = 0
		if _plates[index] != null:
			_plates[index].visible = false
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.72, 0.78, 0.84)
	steel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var trim := steel.duplicate() as StandardMaterial3D
	trim.albedo_color = Color(0.2, 0.5, 0.95)
	for pit: Vector2 in _PITS:
		var size := Vector3(9.0, 0.6, pit.y - pit.x + 2.0)
		var bridge := _wall(size, Vector3(0.0, -0.3, -(pit.x + pit.y) * 0.5))
		for row: Array in [[Vector3(0, 0, 0), size, steel], [Vector3(-4.3, 0.1, 0), Vector3(0.5, 0.7, size.z), trim], [Vector3(4.3, 0.1, 0), Vector3(0.5, 0.7, size.z), trim]]:
			var box := BoxMesh.new()
			box.size = row[1]
			box.material = row[2]
			var slab := MeshInstance3D.new()
			slab.mesh = box
			slab.position = row[0]
			bridge.add_child(slab)


# The Mastermind


## The glass goes up when the Cog inside is called to the fight.
func _run_tubes(delta: float) -> void:
	var cogs := lead.get_parent().get_node_or_null("StreetSuits")
	if cogs == null:
		return
	var called: Array[bool] = [false, false, false]
	for actor: Node in cogs.get_children():
		if actor.has_meta("tube") and bool(actor.get_meta("in_fight", false)):
			called[int(actor.get_meta("tube"))] = true
	for index: int in called.size():
		var glass := _part("Tube%d" % index)
		if glass != null:
			glass.position.z = move_toward(glass.position.z, 16.0 if called[index] else 1.0, delta * 12.0)
