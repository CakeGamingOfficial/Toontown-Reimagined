extends "res://scenes/cog_hq/protobot_rooms.gd"

## Prototype Works, zone 14300: seven rooms in a row where the Protobots are put
## together, badly. Belts run under swinging arms, a sample Cog has to be matched
## by mixing paint, and jaws close in turn along the scrap chute.

const _PLAN := "res://assets/cog_hq/protobot/proto_works.json"
const _DOT := preload("res://assets/battle/particles/soft-dot.png")
const _STAMP_SFX := "res://assets/cog_hq/audio/CHQ_FACT_stomper_med.ogg"
const _LEVER_SFX := "res://assets/cog_hq/audio/CHQ_FACT_switch_pressed.ogg"
const _GOOD_SFX := "res://assets/cog_hq/audio/CHQ_FACT_door_unlock.ogg"
const _NAMES: PackedStringArray = ["WAY OUT", "ASSEMBLY LINE", "PAINT SHOP", "QUALITY CONTROL", "PARTS STORE", "SCRAP CHUTE", "FINAL ASSEMBLY"]
const _BACKS: PackedStringArray = ["MIND THE ARMS", "WET PAINT", "PASSED (PROBABLY)", "PLEASE SIGN FOR PARTS", "NO WAY BACK", "KEEP IT MOVING"]
const _ARM_HURT := 8
const _PAINT_HURT := 5
const _JAW_HURT := 10

## Each belt: across from and to, north from and to, and which way it runs.
const _LANES: Array[Vector2] = [Vector2(-15, -5), Vector2(-5, 5), Vector2(5, 15)]
const _ZONES: Array[Vector2] = [Vector2(82, 98), Vector2(104, 120), Vector2(126, 142)]
const _WAYS: Array = [[1, -1, 1], [-1, 1, -1], [1, -1, 1]]
const _BELT := 9.0
## [north, seconds for one swing there and back, how far into it at the start]
const _ARMS: Array[Vector3] = [Vector3(90, 4.6, 0.0), Vector3(112, 5.2, 0.0), Vector3(112, 5.2, 0.5), Vector3(134, 4.4, 0.0), Vector3(134, 4.4, 0.25)]
const _ARM_FAR := 13.0

## Red, yellow and blue. A color is the sum of the valves that are open.
const _MIXES: Array[Color] = [
	Color(0.62, 0.65, 0.68), Color(0.86, 0.16, 0.12), Color(0.96, 0.8, 0.14), Color(0.95, 0.48, 0.1),
	Color(0.14, 0.34, 0.86), Color(0.52, 0.2, 0.68), Color(0.2, 0.62, 0.24), Color(0.36, 0.24, 0.16),
]
const _WEAR: PackedStringArray = ["HAT", "JACKET", "TROUSERS"]
const _LEVERS: Array[Vector2] = [Vector2(-15.0, 178), Vector2(-15.0, 192), Vector2(-15.0, 206)]
const _PLATE := Vector2(12, 204)

const _JAWS: Array[float] = [358, 372, 386, 400, 414]
const _JAW_TURN := 4.4
const _JAW_OPEN := 12.4

var _arms: Array[Node3D] = []
var _belts: Array[StandardMaterial3D] = []
var _jaws: Array[Array] = []
var _jaw_bodies: Array[Array] = []
var _shut: Array[bool] = [false, false, false, false, false]
var _wanted := PackedInt32Array()
var _valves: Array[bool] = [false, false, false]
var _stage := -1
var _on_lever := -1
var _on_plate := false
var _wait := 0.0
var _order: Label3D
var _spray: CPUParticles3D


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_gates = [Vector2i(-2, NOBODY), Vector2i(66, 0), Vector2i(160, NOBODY), Vector2i(224, PUZZLE), Vector2i(298, 1), Vector2i(342, NOBODY), Vector2i(436, NOBODY)]
	_stock = [
		{"kind": "healBarrel", "at": Vector3(-19.5, 312, 0), "grab": 30, "track": 0, "level": 0},
		{"kind": "gagBarrel", "at": Vector3(-19.5, 328, 0), "grab": 5, "track": 4, "level": 4},
		{"kind": "gagBarrel", "at": Vector3(19.5, 312, 0), "grab": 5, "track": 5, "level": 4},
		{"kind": "gagBarrel", "at": Vector3(19.5, 328, 0), "grab": 3, "track": 3, "level": 4},
	]
	_way_out = "works out"
	_use_painted_light()
	_block(_PLAN)
	_name_gates(_NAMES, _BACKS)
	_shut_gates()
	for side: float in [-1.0, 1.0]:
		_letter("REJECTED", Vector3(0, 260.0 + side * 3.15, 11.9), Vector3(0, side, 0), Vector2(16.5, 2.4), Color(1.0, 0.36, 0.24))
	for index: int in _ARMS.size():
		_arms.append(_part("Arm%d" % (index + 1)))
	for wanted: String in ["BeltN", "BeltS"]:
		_belts.append(_own_paint(_part(wanted) as MeshInstance3D))
	for index: int in _JAWS.size():
		_jaws.append([_part("Jaw%dL" % (index + 1)), _part("Jaw%dR" % (index + 1))])
		_jaw_bodies.append([_block_body(Vector3(11.4, 10, 7.6)), _block_body(Vector3(11.4, 10, 7.6))])
	_set_up_paint()
	_place_barrels()
	if trip == "works in":
		_lift("Gate0", _HIGH, false)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or get_parent() == null:
		return
	var now := ToonNet.now()
	_run_arms(now)
	_run_jaws(now)
	_follow_paint()
	_wait = maxf(_wait - delta, 0.0)
	var body := get_parent().get_node_or_null("Player") as CharacterBody3D
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if body == null or toon == null:
		return
	var here := body.global_position
	_run_gates(-here.z)
	if _leaving or bool(toon.call("battle_busy")):
		return
	_ride_belts(body, delta)
	_check_arms(toon, here)
	_check_paint(toon, here)
	_check_jaws(toon, body)
	_check_barrels(toon, here)
	if _door_at(_FRONT) == 0:
		_go_through("Gate0", _HIGH, _way_out)


func _puzzle_done() -> bool:
	return _stage >= _WEAR.size()


# The assembly line


func _run_arms(now: float) -> void:
	for index: int in _arms.size():
		if _arms[index] == null:
			continue
		var turn := (now / _ARMS[index].y + _ARMS[index].z) * TAU
		_arms[index].position.x = sin(turn) * _ARM_FAR
		# The claw hangs a little behind the way it is going.
		_arms[index].rotation = Vector3(0.0, cos(turn) * 0.16, 0.0)
	var slip := fposmod(now * _BELT / 8.0, 1.0)
	for index: int in _belts.size():
		if _belts[index] != null:
			_belts[index].uv1_offset.y = -slip


func _ride_belts(body: CharacterBody3D, delta: float) -> void:
	var at := body.global_position
	if at.y > 1.2:
		return
	for zone: int in _ZONES.size():
		if -at.z < _ZONES[zone].x or -at.z > _ZONES[zone].y:
			continue
		for lane: int in _LANES.size():
			if at.x >= _LANES[lane].x and at.x < _LANES[lane].y:
				body.global_position.z -= float(_WAYS[zone][lane]) * _BELT * delta
				return


func _check_arms(toon: Node, here: Vector3) -> void:
	for index: int in _arms.size():
		if _arms[index] != null and absf(-here.z - _ARMS[index].x) < 2.6 and absf(here.x - _arms[index].position.x) < 3.6:
			_hurt(toon, _ARM_HURT)
			return


# The paint shop


## Everyone in the group gets the same three colors. The hat is never plain.
func _set_up_paint() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = _TRIPS.floor_seed("protobot_works.tscn") + 3
	var mixed: Array[int] = [3, 5, 6, 7]
	for index: int in _WEAR.size():
		var pick := mixed[dice.randi_range(0, mixed.size() - 1)]
		mixed.erase(pick)
		_wanted.append(pick)
		_tint("Want%d" % index, _MIXES[pick])
		_tint("Made%d" % index, _MIXES[0])
	var west := Vector3(-1, 0, 0)
	_letter("SAMPLE", Vector3(16.9, 182, 0.35), west, Vector2(6, 1.1))
	_letter("YOURS", Vector3(16.9, 204, 0.35), west, Vector2(6, 1.1))
	_letter("PULL TO MIX    STAND HERE TO PAINT", Vector3(27.2, 193, 18.4), west, Vector2(26, 1.3), _PALE)
	for index: int in 3:
		_letter(["RED", "YELLOW", "BLUE"][index], Vector3(-15.9, _LEVERS[index].y, 1.3), Vector3(1, 0, 0), Vector2(2.2, 0.9))
	_letter("MATCH THE TROUSERS", Vector3(27.2, 193, 14.6), west, Vector2(26, 2.6))
	_order = get_child(get_child_count() - 1) as Label3D
	_spray = CPUParticles3D.new()
	_spray.one_shot = true
	_spray.emitting = false
	_spray.amount = 60
	_spray.lifetime = 0.9
	_spray.explosiveness = 0.5
	_spray.direction = Vector3(0, -1, 0)
	_spray.spread = 16.0
	_spray.initial_velocity_min = 7.0
	_spray.initial_velocity_max = 13.0
	_spray.scale_amount_min = 0.7
	_spray.scale_amount_max = 1.8
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.vertex_color_use_as_albedo = true
	paint.albedo_texture = _DOT
	puff.material = paint
	_spray.mesh = puff
	add_child(_spray)


func _own_paint(piece: MeshInstance3D) -> StandardMaterial3D:
	if piece == null or piece.mesh == null:
		return null
	var paint := piece.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
	piece.set_surface_override_material(0, paint)
	return paint


func _tint(wanted: String, color: Color) -> void:
	var paint := _own_paint(_part(wanted) as MeshInstance3D)
	if paint != null:
		paint.albedo_color = color


func _mix() -> int:
	return int(_valves[0]) + int(_valves[1]) * 2 + int(_valves[2]) * 4


## The server keeps the valves and how much of the Cog is painted.
func _follow_paint() -> void:
	var marks := _TRIPS.marks()
	for index: int in 3:
		var open := bool(marks.get("valve%d" % index, false))
		var lever := _part("Lever%d" % index)
		if lever != null:
			lever.rotation.y = lerp_angle(lever.rotation.y, 0.6 if open else -0.6, 0.2)
		var lamp := _part("Lamp%d" % index)
		if lamp != null:
			lamp.visible = open
		if open != _valves[index]:
			_valves[index] = open
			if _stage >= 0:
				_sound(_LEVER_SFX)
	var stage := clampi(int(marks.get("painted", 0)), 0, _WEAR.size())
	if stage == _stage:
		return
	for index: int in stage:
		_tint("Made%d" % index, _MIXES[_wanted[index]])
	if _stage >= 0 and stage > _stage:
		_burst(Vector3(21, 14.6, -204), _MIXES[_wanted[stage - 1]])
		_sound(_GOOD_SFX)
	_stage = stage
	_order.text = "ALL DONE. SHIP IT!" if _puzzle_done() else "MATCH THE %s" % _WEAR[stage]


func _burst(at: Vector3, color: Color) -> void:
	_spray.position = at
	_spray.color = color
	_spray.restart()


func _check_paint(toon: Node, here: Vector3) -> void:
	var at := Vector2(here.x, -here.z)
	var near := -1
	for index: int in _LEVERS.size():
		if at.distance_to(_LEVERS[index]) < (3.6 if _on_lever == index else 2.6):
			near = index
	if near >= 0 and near != _on_lever and not _puzzle_done():
		_TRIPS.mark("valve%d" % near, not _valves[near])
	_on_lever = near
	var stood := absf(at.x - _PLATE.x) < 2.4 and absf(at.y - _PLATE.y) < 2.4
	var plate := _part("Press")
	if plate != null:
		plate.position.z = 0.0 if stood else 0.2
	if stood and not _on_plate and not _puzzle_done() and _wait <= 0.0:
		_wait = 0.8
		if _mix() == _wanted[_stage]:
			_TRIPS.mark("painted", _stage + 1)
		else:
			_burst(here + Vector3(0, 9, 0), _MIXES[_mix()])
			_sound(_THUD_SFX)
			_hurt(toon, _PAINT_HURT)
	_on_plate = stood


# The scrap chute


## The jaws close one after the other. Half of the gap that is left, by jaw.
func _gap(index: int, now: float) -> float:
	var clock := fposmod(now / _JAW_TURN - float(index) * 0.22, 1.0)
	if clock < 0.56:
		return _JAW_OPEN
	if clock < 0.64:
		return _JAW_OPEN * (1.0 - pow((clock - 0.56) / 0.08, 2.0))
	if clock < 0.76:
		return 0.0
	return _JAW_OPEN * smoothstep(0.76, 1.0, clock)


func _run_jaws(now: float) -> void:
	for index: int in _jaws.size():
		var gap := _gap(index, now)
		for side: int in 2:
			var way := -1.0 if side == 0 else 1.0
			var jaw: Node3D = _jaws[index][side]
			if jaw != null:
				jaw.position.x = way * gap
			(_jaw_bodies[index][side] as Node3D).position = Vector3(way * (gap + 5.7), 5.0, -_JAWS[index])
		var closed := gap <= 0.0
		if closed and not _shut[index] and _toon_north() > 340.0 and _toon_north() < 430.0:
			_sound(_STAMP_SFX)
		_shut[index] = closed


## Caught between them, a toon is spat out on the side they came from.
func _check_jaws(toon: Node, body: CharacterBody3D) -> void:
	var here := body.global_position
	for index: int in _JAWS.size():
		if absf(-here.z - _JAWS[index]) > 4.6 or _gap(index, ToonNet.now()) > absf(here.x) + 1.4:
			continue
		_hurt(toon, _JAW_HURT)
		body.velocity = Vector3.ZERO
		body.global_position = Vector3(clampf(here.x, -9.0, 9.0), 0.1, -(_JAWS[index] - 6.9))
		return


func _block_body(size: Vector3) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.collision_layer = 1
	body.collision_mask = 0
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	return body
