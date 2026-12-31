extends "res://scenes/cog_hq/new_room.gd"

## The Gear Factory's own room. The way out is high up, and four big gears turn in the
## pit on the way there. Two of them ride up and down on their shafts. A clock hand
## sweeps over the still ones, and the pit is full of grinding gears.

const WAY_IN := Transform3D(Basis.IDENTITY, Vector3.ZERO)
const WAY_OUT := Transform3D(Basis.IDENTITY, Vector3(0.0, 24.0, -112.0))
const SPACE: Array = [[-40.0, -11.0, -112.0, 40.0, 45.0, 0.0]]
const HINT := "Ride the gears up to the door! Jump over the clock hands!"

const _CLIMB := preload("res://assets/cog_hq/audio/CHQ_FACT_elevator_up_down.ogg")
const _CLANK := preload("res://assets/cog_hq/audio/CHQ_FACT_stomper_small.ogg")

const _HALF := 40.0
const _HIGH := 44.0
const _TOP := 24.0
const _DEEP := 10.0
const _NEAR := -18.0
const _FAR := -92.0
const _WIDE := 8.6
const _THICK := 1.6
const _TEETH := 14
const _LAFF := 5
## How long a lift takes to go up and come back.
const _RIDE := 9.0
const _SWEEP := 4.8
const _HAND_HIGH := 1.5
## Each gear by version: its middle, how high its top gets, and if a hand sweeps it.
const _GEARS: Array = [
	[[-6.0, -27.5, 2.5, 2.5, false], [6.0, -44.5, 3.0, 11.0, false], [-6.0, -61.5, 12.5, 12.5, true], [6.0, -78.5, 13.0, 23.0, false]],
	[[6.0, -27.5, 2.5, 2.5, true], [-6.0, -44.5, 3.0, 11.0, false], [6.0, -61.5, 12.5, 12.5, true], [-6.0, -78.5, 13.0, 23.0, false]],
]


class Gear:
	var at := Vector3.ZERO
	var low := 0.0
	var high := 0.0
	var body: AnimatableBody3D
	var wheel: Node3D
	var shaft: MeshInstance3D
	var hand: Node3D
	var way := 1.0
	var late := 0.0


var _gears: Array[Gear] = []
var _grinders: Array[Node3D] = []
var _dry := -1
var _ramp: StaticBody3D
var _ramp_shape: CollisionShape3D
var _ramp_up := 0.0
var _brass: StandardMaterial3D
var _steel: StandardMaterial3D


func _build() -> void:
	_brass = plain(Color(0.8, 0.55, 0.2))
	_steel = plain(Color(0.46, 0.45, 0.46))
	_skin("wall", "res://assets/cog_hq/hd/sellbot_factory_57.png", 9.0, Color(1.7, 1.4, 1.2))
	_skin("floor", "res://assets/cog_hq/hd/bossbot_ceo_20.png", 12.0, Color(1.05, 0.95, 0.88))
	_skin("pit", "res://assets/cog_hq/hd/sellbot_factory_52.png", 14.0, Color(1.0, 0.72, 0.55))
	var long := WAY_OUT.origin.z
	_door_wall("wall", _HALF * 2.0, _HIGH, Vector3(0.0, 0.0, -0.5))
	_door_wall("wall", _HALF * 2.0, _HIGH, Vector3(0.0, 0.0, long + 0.5), _TOP)
	for way: float in [-1.0, 1.0]:
		_block("wall", Vector3(1.0, _HIGH, -long), Vector3(way * (_HALF + 0.5), _HIGH * 0.5, long * 0.5))
		_block("pit", Vector3(1.0, _DEEP + 1.0, -long), Vector3(way * (_HALF + 0.5), -(_DEEP + 1.0) * 0.5, long * 0.5))
	_block("wall", Vector3(_HALF * 2.0, 1.0, -long), Vector3(0.0, _HIGH + 0.5, long * 0.5))
	_block("floor", Vector3(_HALF * 2.0, _DEEP + 1.0, -_NEAR), Vector3(0.0, -(_DEEP + 1.0) * 0.5, _NEAR * 0.5))
	_block("floor", Vector3(_HALF * 2.0, _TOP + _DEEP + 1.0, _FAR - long), Vector3(0.0, (_TOP - _DEEP - 1.0) * 0.5, (_FAR + long) * 0.5))
	_block("pit", Vector3(_HALF * 2.0, 1.0, _NEAR - _FAR), Vector3(0.0, -_DEEP - 0.5, (_NEAR + _FAR) * 0.5))
	var stripe := plain(Color(0.93, 0.73, 0.1))
	_box_piece(Vector3(_HALF * 2.0, 0.06, 1.0), Vector3(0.0, 0.03, _NEAR + 0.6), stripe)
	_box_piece(Vector3(_HALF * 2.0, 0.06, 1.0), Vector3(0.0, _TOP + 0.03, _FAR - 0.6), stripe)
	for spot: float in [-12.0, -42.0, -72.0, -101.0]:
		_lamp(Vector3(0.0, _HIGH - 1.0, spot), Vector3(26.0, 0.4, 2.0))
	_build_grinders()
	_build_wall_gears()
	for index: int in 4:
		_add_gear(index, _GEARS[version][index])
	_build_ramp()


func _box_piece(size: Vector3, at: Vector3, paint: Material, onto: Node3D = null) -> void:
	var box := BoxMesh.new()
	box.size = size
	_piece(box, paint, at, onto)


## A flat gear with its teeth, lying down.
func _wheel(wide: float, thick: float, teeth: int, paint: Material, hub: Material) -> Node3D:
	var wheel := Node3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = wide
	disc.bottom_radius = wide
	disc.height = thick
	disc.radial_segments = 36
	_piece(disc, paint, Vector3.ZERO, wheel)
	for index: int in teeth:
		var turn := TAU * index / teeth
		var tooth := BoxMesh.new()
		tooth.size = Vector3(TAU * wide / teeth * 0.5, thick, wide * 0.2)
		var piece := _piece(tooth, paint, Vector3(sin(turn), 0.0, cos(turn)) * wide * 1.06, wheel)
		piece.rotation.y = turn
	for index: int in 5:
		var turn := TAU * index / 5
		var hole := CylinderMesh.new()
		hole.top_radius = wide * 0.17
		hole.bottom_radius = wide * 0.17
		hole.height = thick + 0.04
		_piece(hole, hub, Vector3(sin(turn), 0.0, cos(turn)) * wide * 0.6, wheel)
	var middle := CylinderMesh.new()
	middle.top_radius = wide * 0.15
	middle.bottom_radius = wide * 0.15
	middle.height = thick + 0.1
	_piece(middle, hub, Vector3.ZERO, wheel)
	return wheel


func _add_gear(index: int, spec: Array) -> void:
	var gear := Gear.new()
	gear.at = Vector3(spec[0], 0.0, spec[1])
	gear.low = spec[2]
	gear.high = spec[3]
	gear.way = 1.0 if index % 2 == 0 else -1.0
	gear.late = 0.0 if index < 2 else _RIDE * 0.5
	gear.body = AnimatableBody3D.new()
	gear.body.sync_to_physics = false
	gear.body.collision_mask = 0
	var round_shape := CylinderShape3D.new()
	round_shape.radius = _WIDE
	round_shape.height = _THICK
	var shape := CollisionShape3D.new()
	shape.shape = round_shape
	gear.body.add_child(shape)
	add_child(gear.body)
	gear.wheel = _wheel(_WIDE, _THICK, _TEETH, _brass if gear.low == gear.high else plain(Color(0.86, 0.36, 0.16)), _steel)
	gear.body.add_child(gear.wheel)
	var rod := CylinderMesh.new()
	rod.top_radius = 1.3
	rod.bottom_radius = 1.3
	rod.height = 1.0
	gear.shaft = _piece(rod, _steel, gear.at)
	if bool(spec[4]):
		gear.hand = Node3D.new()
		add_child(gear.hand)
		var red := plain(Color(0.9, 0.14, 0.1), 0.5)
		_box_piece(Vector3(0.9, 0.8, _WIDE), Vector3(0.0, _HAND_HIGH * 0.5, _WIDE * 0.5), red, gear.hand)
		var knob := CylinderMesh.new()
		knob.top_radius = 1.1
		knob.bottom_radius = 1.3
		knob.height = 1.6
		_piece(knob, red, Vector3.UP * 0.8, gear.hand)
	_gears.append(gear)
	_place_gear(gear)


func _place_gear(gear: Gear) -> void:
	var up := clampf(0.5 - 0.7 * cos(TAU * (clock() + gear.late) / _RIDE), 0.0, 1.0)
	var top := lerpf(gear.low, gear.high, up)
	gear.body.position = gear.at + Vector3.UP * (top - _THICK * 0.5)
	gear.wheel.rotation.y = fposmod(clock() * 0.5 * gear.way, TAU)
	var tall := top - _THICK + _DEEP
	gear.shaft.scale.y = tall
	gear.shaft.position.y = -_DEEP + tall * 0.5
	if gear.hand != null:
		gear.hand.position = gear.at + Vector3.UP * top
		gear.hand.rotation.y = fposmod(-clock() * TAU / _SWEEP * gear.way, TAU)


func _build_grinders() -> void:
	var dark := plain(Color(0.3, 0.27, 0.26))
	var hot := plain(Color(1.0, 0.36, 0.08), 0.7)
	for row: int in 4:
		for column: int in 4:
			var gear := _wheel(9.0, 1.2, 12, dark, hot)
			add_child(gear)
			gear.position = Vector3((column - 1.5) * 19.4, -_DEEP + 1.0 + (row + column) % 2 * 0.5, _NEAR - 9.5 - row * 18.3)
			_grinders.append(gear)


func _build_wall_gears() -> void:
	for way: float in [-1.0, 1.0]:
		for index: int in 3:
			var wide: float = [9.0, 6.0, 11.0][index]
			var gear := _wheel(wide, 1.0, 14, _steel, _brass)
			var stand := Node3D.new()
			add_child(stand)
			stand.position = Vector3(way * (_HALF - 0.8), [28.0, 17.0, 26.0][index], [-26.0, -44.0, -68.0][index])
			stand.rotation.z = PI * 0.5
			stand.add_child(gear)
			_grinders.append(gear)


## The way up once somebody pressed the button.
func _build_ramp() -> void:
	var low := Vector3(0.0, 0.0, _NEAR)
	var high := Vector3(0.0, _TOP, _FAR)
	var size := Vector3(9.0, 0.8, low.distance_to(high) + 0.6)
	_ramp = StaticBody3D.new()
	_ramp.collision_mask = 0
	add_child(_ramp)
	var turn := Basis.looking_at(high - low, Vector3.UP)
	_ramp.transform = Transform3D(turn, (low + high) * 0.5 - turn.y * 0.4)
	_ramp.position.x = 30.0 if version == 0 else -30.0
	_ramp_up = _ramp.position.y
	_box_piece(size, Vector3.ZERO, plain(Color(0.5, 0.52, 0.57)), _ramp)
	for way: float in [-1.0, 1.0]:
		_box_piece(Vector3(0.4, 1.2, size.z), Vector3(way * 4.4, 0.0, 0.0), plain(Color(0.93, 0.73, 0.1)), _ramp)
	for index: int in 18:
		_box_piece(Vector3(8.0, 0.1, 0.4), Vector3(0.0, 0.42, (index - 8.5) * 4.2), _steel, _ramp)
	var box := BoxShape3D.new()
	box.size = size
	_ramp_shape = CollisionShape3D.new()
	_ramp_shape.shape = box
	_ramp_shape.disabled = true
	_ramp.add_child(_ramp_shape)
	_ramp.visible = false


func shut(quiet: bool) -> void:
	super.shut(quiet)
	_ramp.visible = true
	if quiet:
		_ramp_shape.set_deferred("disabled", false)
		return
	_ramp.position.y = _ramp_up - 12.0
	var tween := create_tween()
	tween.tween_property(_ramp, "position:y", _ramp_up, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_ramp_shape.set_deferred.bind("disabled", false))
	_sound(_CLIMB, _ramp.position)


func _run(_delta: float, toon: CharacterBody3D, free: bool) -> void:
	for index: int in _grinders.size():
		_grinders[index].rotation.y = fposmod(clock() * (0.8 if index % 2 == 0 else -0.8), TAU)
	var riding := _riding(toon) if toon != null and free else -1
	var held := Vector3.ZERO
	var turned := 0.0
	if riding >= 0:
		held = to_local(toon.global_position) - _gears[riding].body.position
		turned = _gears[riding].wheel.rotation.y
	for gear: Gear in _gears:
		_place_gear(gear)
	if riding >= 0:
		var gear := _gears[riding]
		var there := gear.body.position + held.rotated(Vector3.UP, wrapf(gear.wheel.rotation.y - turned, -PI, PI))
		_carry(toon, there - to_local(toon.global_position))
	if toon == null or not free:
		return
	var spot := to_local(toon.global_position)
	if riding >= 0:
		if _gears[riding].low == _gears[riding].high:
			_dry = riding
		_sweep(_gears[riding], spot)
	elif toon.is_on_floor() and spot.z > _NEAR:
		_dry = -1
	if spot.y < -5.0:
		_hurt(_LAFF, "pit", 1.0)
		_sound(_CLANK, spot)
		toon.velocity = Vector3.ZERO
		_shove_left = 0.0
		# The clock hand leaves a Toon alone right after a fall.
		_hurt_until["hand"] = Time.get_ticks_msec() / 1000.0 + 2.5
		var back := Vector3(spot.x, 0.4, _NEAR + 6.0)
		if _dry >= 0:
			back = _gears[_dry].at + Vector3(0.0, _gears[_dry].low + 0.4, 4.0)
		toon.global_position = to_global(back)


func _riding(toon: CharacterBody3D) -> int:
	if not toon.is_on_floor():
		return -1
	var spot := to_local(toon.global_position)
	for index: int in _gears.size():
		var gap := spot - _gears[index].body.position
		if Vector2(gap.x, gap.z).length() < _WIDE + 0.8 and absf(gap.y - _THICK * 0.5) < 0.9:
			return index
	return -1


func _sweep(gear: Gear, spot: Vector3) -> void:
	if gear.hand == null or safe:
		return
	var gap := gear.hand.transform.affine_inverse() * spot
	if absf(gap.x) < 1.1 and gap.z > 0.0 and gap.z < _WIDE and gap.y < _HAND_HIGH:
		if _hurt(_LAFF, "hand"):
			_sound(_CLANK, spot)
