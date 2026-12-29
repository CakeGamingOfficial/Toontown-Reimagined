extends "res://scenes/cog_hq/golf_room.gd"

## The Middle Four's own room: a pond with nothing but lily pads to cross it by. A pad
## holds a Toon for a moment and then goes under. The two little islands stay up.

const WAY_IN := Transform3D(Basis.IDENTITY, Vector3.ZERO)
const WAY_OUT := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -172.0))
const SPACE: Array = [[-32.0, -9.0, -172.0, 32.0, 40.0, 0.0]]
const HINT := "Hop across the lily pads before they sink!"
const HELP := "%s made the lily pads stay up!"
const HAZARD := true

const _PLOP := preload("res://assets/audio/sfx/TT_splash2.ogg")
const _SPLASH := preload("res://assets/audio/sfx/TT_splash1.ogg")

const _HALF := 32.0
const _NEAR := -22.0
const _FAR := -150.0
const _BED := -7.0
const _WATER := -1.3
## How high a pad floats, how wide it is, and how far down it goes.
const _FLOAT := -0.5
const _WIDE := 4.7
const _DOWN := 3.6
## Seconds a pad takes to go down, and to come back up.
const _SINKING := 0.9
const _RISING := 0.7
const _LAFF := 8
const _DRIFTING := 6.0


class Pad:
	var home := Vector3.ZERO
	var body: AnimatableBody3D
	var leaf: Node3D
	## Seconds someone has stood on it.
	var stood := 0.0
	## How far it floats from side to side.
	var drift := 0.0
	var under := false


var _pads: Array[Pad] = []
var _islands: Array[Vector3] = [Vector3(0.0, 0.0, -70.0), Vector3(0.0, 0.0, -112.0)]
var _hold := 1.6
var _pond: StandardMaterial3D
var _dry := Vector3(0.0, 0.2, -14.0)


func _build() -> void:
	_lawn(Color(0.95, 1.0, 0.95))
	_skin("mud", _OLD + "6.png", 14.0, Color(1.1, 1.05, 0.9))
	var long := WAY_OUT.origin.z
	var side := 1.0 if version == 0 else -1.0
	_hold = 1.6 if version == 0 else 1.2
	for bank: Array in [[2.0, _NEAR], [_FAR, long - 2.0]]:
		var from: float = bank[0]
		var to: float = bank[1]
		_block("grass", Vector3(_HALF * 2.0, 1.0, from - to), Vector3(0.0, -0.5, (from + to) * 0.5))
		_block("mud", Vector3(_HALF * 2.0, -_BED - 1.0, from - to), Vector3(0.0, (_BED - 1.0) * 0.5, (from + to) * 0.5))
	_block("mud", Vector3(_HALF * 2.0, 1.0, _NEAR - _FAR), Vector3(0.0, _BED - 0.5, (_NEAR + _FAR) * 0.5))
	_hedges(_HALF, long, 20.0)
	for way: float in [-1.0, 1.0]:
		_block("hedge", Vector3(1.0, -_BED, _NEAR - _FAR), Vector3(way * (_HALF + 0.5), _BED * 0.5, (_NEAR + _FAR) * 0.5))
	_build_water()
	for index: int in 2:
		_islands[index].x = [6.0, -6.0][index] * side
		_build_island(_islands[index], index)
	for row: Array in [
		[-3.0, -31.0], [4.0, -43.5], [1.0, -56.0],
		[9.0, -86.0], [0.0, -97.0],
		[-8.0, -128.0], [0.0, -139.5],
	]:
		_add_pad(Vector3(float(row[0]) * side, _FLOAT, row[1]), _pads.size())
	_reeds()
	_hole(Vector3(20.0 * side, 0.0, -160.0), 7.0, Color(0.2, 0.55, 0.9), "4")
	_hole(Vector3(-21.0 * side, 0.0, -11.0), 7.0, Color(0.2, 0.55, 0.9), "3")


func _build_water() -> void:
	_pond = StandardMaterial3D.new()
	_pond.albedo_texture = load(_PICTURES + "pond.png") as Texture2D
	_pond.albedo_color = Color(0.92, 0.97, 1.0, 0.86)
	_pond.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pond.uv1_scale = Vector3(2.6, 5.2, 1.0)
	_pond.roughness = 0.3
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(_HALF * 2.0, _NEAR - _FAR)
	_piece(sheet, _pond, Vector3(0.0, _WATER, (_NEAR + _FAR) * 0.5))


func _build_island(at: Vector3, index: int) -> void:
	var the_round := CylinderShape3D.new()
	the_round.radius = 8.0
	the_round.height = -_BED
	var shape := CollisionShape3D.new()
	shape.shape = the_round
	_still.add_child(shape)
	shape.position = at + Vector3.UP * _BED * 0.5
	_drum(at + Vector3.UP * _BED * 0.5, 7.9, 9.6, -_BED - 0.02, plain(Color(0.52, 0.4, 0.26)), 28)
	_drum(at + Vector3.DOWN * 0.24, 8.0, 8.2, 0.5, plain(Color(0.42, 0.72, 0.28)), 28)
	_drum(at + Vector3(0.0, 0.02, 0.0), 4.5, 4.5, 0.04, plain(Color(0.6, 0.85, 0.36)), 28)
	# A little fountain that nobody bumps into.
	var way := -1.0 if at.x > 0.0 else 1.0
	var bowl := at + Vector3(-way * 14.0, _WATER, 0.0)
	var stone := plain(Color(0.76, 0.77, 0.8))
	_drum(bowl + Vector3.UP * 1.2, 1.0, 1.6, 4.0, stone)
	_drum(bowl + Vector3.UP * 3.4, 4.0, 1.4, 1.2, stone, 24)
	_drum(bowl + Vector3.UP * 4.02, 3.6, 3.6, 0.1, plain(Color(0.35, 0.7, 0.9)), 24)
	add_child(_spray(bowl + Vector3.UP * 4.0, index))


func _spray(at: Vector3, index: int) -> CPUParticles3D:
	var drop := SphereMesh.new()
	drop.radius = 0.16
	drop.height = 0.32
	drop.radial_segments = 6
	drop.rings = 3
	drop.material = plain(Color(0.78, 0.92, 1.0), 0.3)
	var spray := CPUParticles3D.new()
	spray.name = "Fountain%d" % index
	spray.mesh = drop
	spray.amount = 60
	spray.lifetime = 1.3
	spray.direction = Vector3.UP
	spray.spread = 14.0
	spray.gravity = Vector3.DOWN * 18.0
	spray.initial_velocity_min = 10.0
	spray.initial_velocity_max = 13.0
	spray.position = at
	return spray


func _add_pad(at: Vector3, index: int) -> void:
	var pad := Pad.new()
	pad.home = at
	if version == 1:
		pad.drift = [0.0, 5.0, -5.0, 0.0, 6.0, -5.0, 5.0][index]
	pad.body = AnimatableBody3D.new()
	pad.body.sync_to_physics = false
	pad.body.collision_layer = 1
	pad.body.collision_mask = 0
	var the_round := CylinderShape3D.new()
	the_round.radius = _WIDE
	the_round.height = 0.6
	var shape := CollisionShape3D.new()
	shape.shape = the_round
	shape.position.y = -0.3
	pad.body.add_child(shape)
	add_child(pad.body)
	pad.body.position = at
	pad.leaf = Node3D.new()
	pad.body.add_child(pad.leaf)
	pad.leaf.rotation.y = index * 1.7
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(_PICTURES + "lily_pad.png") as Texture2D
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	paint.roughness = 0.8
	var top := PlaneMesh.new()
	top.size = Vector2.ONE * _WIDE * 2.08
	_piece(top, paint, Vector3.UP * 0.01, pad.leaf)
	_drum(Vector3.DOWN * 0.2, _WIDE * 0.86, _WIDE * 0.7, 0.36, plain(Color(0.2, 0.42, 0.18)), 24, pad.leaf)
	if index % 2 == 0:
		_flower(Vector3(0.0, 0.0, _WIDE * 0.78), pad.leaf)
	_pads.append(pad)


func _flower(at: Vector3, onto: Node3D) -> void:
	var pink := plain(Color(1.0, 0.62, 0.8))
	for index: int in 7:
		var petal := _ball(at + Vector3(sin(index * TAU / 7.0), 0.75, cos(index * TAU / 7.0)) * 0.62, 0.55, pink, onto)
		petal.scale = Vector3(0.75, 1.1, 0.75)
	_ball(at + Vector3.UP * 0.75, 0.4, plain(Color(1.0, 0.85, 0.25)), onto)


func _reeds() -> void:
	var stalk := plain(Color(0.32, 0.56, 0.24))
	var top := plain(Color(0.42, 0.26, 0.14))
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	for index: int in 44:
		var way := -1.0 if index % 2 == 0 else 1.0
		var at := Vector3(way * dice.randf_range(26.5, 31.0), _WATER, dice.randf_range(_FAR + 3.0, _NEAR - 3.0))
		var high := dice.randf_range(5.0, 9.0)
		_drum(at + Vector3.UP * high * 0.5, 0.09, 0.14, high, stalk, 6)
		_drum(at + Vector3.UP * (high + 0.4), 0.34, 0.34, 1.9, top, 8)


func _run(delta: float, toon: CharacterBody3D, free: bool) -> void:
	_pond.uv1_offset = Vector3(sin(clock() * 0.2) * 0.1, clock() * 0.02, 0.0)
	var spots := _everyone(toon)
	for pad: Pad in _pads:
		_run_pad(pad, delta, toon, spots)
	if toon != null and free:
		_keep_dry(toon)


func _run_pad(pad: Pad, delta: float, toon: CharacterBody3D, spots: Array[Vector3]) -> void:
	var at := pad.body.position
	var held := false
	for spot: Vector3 in spots:
		if Vector2(spot.x - at.x, spot.z - at.z).length() < _WIDE + 0.3 and absf(spot.y - at.y) < 0.9:
			held = true
	if held and not safe:
		pad.stood = minf(pad.stood + delta, _hold + _SINKING)
	else:
		pad.stood = maxf(pad.stood - delta * _RISING, 0.0)
	var gone := smoothstep(_hold, _hold + _SINKING, pad.stood)
	var to := pad.home + Vector3(pad.drift * sin(clock() * TAU / _DRIFTING), 0.0, 0.0)
	to.y += sin(clock() * 2.0 + pad.home.z) * 0.06 - (0.12 if held else 0.0) - gone * _DOWN
	var riding := toon != null and toon.is_on_floor() and _on(pad, to_local(toon.global_position))
	pad.body.position = to
	if riding:
		_carry(toon, to - at)
	# It shivers before it goes.
	var worry := clampf(pad.stood / _hold, 0.0, 1.0) if held and gone == 0.0 else 0.0
	pad.leaf.rotation.x = sin(clock() * 26.0) * 0.035 * worry * worry
	pad.leaf.rotation.z = cos(clock() * 22.0) * 0.035 * worry * worry
	var under := gone > 0.35
	if under and not pad.under:
		_sound(_PLOP, to, -6.0, 0.8)
	pad.under = under


func _on(pad: Pad, spot: Vector3) -> bool:
	var at := pad.body.position
	return Vector2(spot.x - at.x, spot.z - at.z).length() < _WIDE + 0.5 and absf(spot.y - at.y) < 0.7


## A Toon who falls in climbs out where they last stood on land.
func _keep_dry(toon: CharacterBody3D) -> void:
	var spot := to_local(toon.global_position)
	if spot.y < _WATER - 0.7:
		_sound(_SPLASH, spot, -2.0)
		_hurt(_LAFF, "pond", 1.0)
		toon.velocity = Vector3.ZERO
		_shove_left = 0.0
		toon.global_position = to_global(_dry + Vector3.UP * 0.4)
		return
	if not toon.is_on_floor() or spot.y < -0.2:
		return
	if spot.z > _NEAR + 1.0 and spot.z < 0.0:
		_dry = Vector3(clampf(spot.x, -20.0, 20.0), 0.0, _NEAR + 5.0)
	elif spot.z < _FAR - 1.0:
		_dry = Vector3(spot.x, 0.0, _FAR - 5.0)
	else:
		for island: Vector3 in _islands:
			if Vector2(spot.x - island.x, spot.z - island.z).length() < 8.0:
				_dry = island
