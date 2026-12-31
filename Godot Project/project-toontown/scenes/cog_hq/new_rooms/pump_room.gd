extends "res://scenes/cog_hq/new_room.gd"

## The Sellbot Factory's own room: a deep tank of oil between the two doors. Each of the
## three valves lets some of it out, and the walkway to the next valve comes up out of
## it. The last one empties the tank, and the way out is up the ramp from the bottom.
## Steam shoots out of the walkways.

const WAY_IN := Transform3D(Basis.IDENTITY, Vector3.ZERO)
const WAY_OUT := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -170.0))
const SPACE: Array = [[-40.0, -17.0, -170.0, 40.0, 40.0, 0.0]]
const HINT := "Turn all three valves to drain the oil!"

const _TURN := preload("res://assets/cog_hq/audio/CHQ_FACT_arms_retracting.ogg")
const _OPEN := preload("res://assets/cog_hq/audio/CHQ_FACT_door_unlock.ogg")
const _DRAIN := preload("res://assets/cog_hq/audio/CHQ_FACT_elevator_up_down.ogg")

const _HALF := 40.0
const _HIGH := 40.0
const _DEEP := 15.0
const _NEAR := -24.0
const _FAR := -150.0
## Where the two walkways are, and how high the oil stands with 0, 1, 2 and 3 valves open.
const _FIRST := -4.0
const _SECOND := -9.0
const _LEVELS: Array[float] = [-1.5, -6.5, -11.5, -17.0]
const _WIDE := 8.0
const _TURNING := 1.4
const _REACH := 5.5
## A steam jet's round, how long it blows, and how long it hisses first.
const _BEAT := 4.0
const _BLOW := 1.5
const _WARN := 0.6
const _STEAM := 8
const _OIL := 5


class Valve:
	var at := Vector3.ZERO
	var wheel: Node3D
	var arrow: Node3D
	var paint: StandardMaterial3D
	var lamp: StandardMaterial3D
	var turned := 0.0
	var open := false


class Jet:
	var at := Vector3.ZERO
	## Half as wide as the steam is each way.
	var half := Vector2.ZERO
	var back := Vector3.ZERO
	var late := 0.0
	var cloud: CPUParticles3D


var _valves: Array[Valve] = []
var _jets: Array[Jet] = []
var _side := 1.0
var _oil: MeshInstance3D
var _slick: StandardMaterial3D
var _level := _LEVELS[0]
var _dry := Vector3(0.0, 0.2, -10.0)
var _standing := 0.0
var _first := true


func _build() -> void:
	# The second version is the other way around, with one more jet on each walkway.
	_side = -1.0 if version == 1 else 1.0
	_skin("wall", "res://assets/cog_hq/hd/sellbot_factory_57.png", 9.0, Color(1.55, 1.5, 1.45))
	_skin("floor", "res://assets/cog_hq/hd/bossbot_ceo_20.png", 12.0)
	_skin("tank", "res://assets/cog_hq/hd/sellbot_factory_52.png", 14.0, Color(1.05, 1.0, 1.0))
	_skin("walk", "res://assets/cog_hq/hd/sellbot_factory_51.png", 8.0, Color(1.45, 1.45, 1.45))
	var long := WAY_OUT.origin.z
	_door_wall("wall", _HALF * 2.0, _HIGH, Vector3(0.0, 0.0, -0.5))
	_door_wall("wall", _HALF * 2.0, _HIGH, Vector3(0.0, 0.0, long + 0.5))
	for way: float in [-1.0, 1.0]:
		_block("wall", Vector3(1.0, _HIGH, -long), Vector3(way * (_HALF + 0.5), _HIGH * 0.5, long * 0.5))
		_block("tank", Vector3(1.0, _DEEP + 1.0, -long), Vector3(way * (_HALF + 0.5), -(_DEEP + 1.0) * 0.5, long * 0.5))
	_block("wall", Vector3(_HALF * 2.0, 1.0, -long), Vector3(0.0, _HIGH + 0.5, long * 0.5))
	_block("floor", Vector3(_HALF * 2.0, _DEEP + 1.0, -_NEAR), Vector3(0.0, -(_DEEP + 1.0) * 0.5, _NEAR * 0.5))
	_block("floor", Vector3(_HALF * 2.0, _DEEP + 1.0, _FAR - long), Vector3(0.0, -(_DEEP + 1.0) * 0.5, (_FAR + long) * 0.5))
	_block("tank", Vector3(_HALF * 2.0, 1.0, _NEAR - _FAR), Vector3(0.0, -_DEEP - 0.5, (_NEAR + _FAR) * 0.5))
	for spot: float in [-14.0, -50.0, -88.0, -126.0, -158.0]:
		_lamp(Vector3(0.0, _HIGH - 1.0, spot), Vector3(26.0, 0.4, 2.0))
	_build_walks()
	_build_pipes()
	_build_oil()
	_add_valve(Vector3(-26.0 * _side, 0.0, -15.0))
	_add_valve(Vector3(27.0 * _side, _FIRST, -66.0))
	_add_valve(Vector3(-27.0 * _side, _SECOND, -96.0))
	_build_board()


func _build_walks() -> void:
	# Down from the first door, out to the second valve.
	_slope(Vector3(0.0, 0.0, _NEAR), Vector3(0.0, _FIRST, _NEAR - 12.0), _WIDE)
	_walk(Vector3(0.0, _FIRST, -47.0), Vector2(_WIDE, 22.0))
	_walk(Vector3(10.0 * _side, _FIRST, -62.0), Vector2(28.0, _WIDE))
	_walk(Vector3(27.0 * _side, _FIRST, -64.0), Vector2(16.0, 14.0))
	# Down again, and across to the third.
	_slope(Vector3(27.0 * _side, _FIRST, -71.0), Vector3(27.0 * _side, _SECOND, -88.0), _WIDE)
	_walk(Vector3(27.0 * _side, _SECOND, -92.0), Vector2(_WIDE, 8.0))
	_walk(Vector3(2.0 * _side, _SECOND, -92.0), Vector2(42.0, _WIDE))
	_walk(Vector3(-27.0 * _side, _SECOND, -93.0), Vector2(16.0, 14.0))
	# Up out of the empty tank, and the way back for anyone who needs it.
	_slope(Vector3(0.0, 0.0, _FAR), Vector3(0.0, -_DEEP, _FAR + 38.0), 12.0)
	_slope(Vector3(-35.0 * _side, 0.0, _NEAR), Vector3(-35.0 * _side, -_DEEP, _NEAR - 38.0), 8.0)
	_add_jet(Vector3(0.0, _FIRST, -46.0), false, Vector3.BACK, 0.0)
	_add_jet(Vector3(11.0 * _side, _FIRST, -62.0), true, Vector3(-_side, 0.0, 0.0), 1.6)
	_add_jet(Vector3(12.0 * _side, _SECOND, -92.0), true, Vector3(_side, 0.0, 0.0), 0.8)
	_add_jet(Vector3(-8.0 * _side, _SECOND, -92.0), true, Vector3(_side, 0.0, 0.0), 2.6)
	if version == 1:
		_add_jet(Vector3(0.0, _FIRST, -54.0), false, Vector3.BACK, 2.0)
		_add_jet(Vector3(2.0 * _side, _SECOND, -92.0), true, Vector3(_side, 0.0, 0.0), 1.7)


## A flat walkway on legs, with yellow edges to see it by.
func _walk(top: Vector3, size: Vector2) -> void:
	_block("walk", Vector3(size.x, 1.0, size.y), top + Vector3.DOWN * 0.5)
	var leg := _DEEP + top.y - 1.0
	for way: float in [-1.0, 1.0]:
		_block("tank", Vector3(1.6, leg, 1.6), top + Vector3(way * maxf(size.x * 0.5 - 3.0, 0.0), -1.0 - leg * 0.5, 0.0))


## A ramp from one spot down to another.
func _slope(high: Vector3, low: Vector3, wide: float) -> void:
	var away := low - high
	var turn := Basis.looking_at(away, Vector3.UP)
	_block("walk", Vector3(wide, 1.0, away.length() + 0.4), (high + low) * 0.5 - turn.y * 0.5, true, turn)


func _build_pipes() -> void:
	var red := plain(Color(0.62, 0.24, 0.16))
	var steel := plain(Color(0.42, 0.44, 0.48))
	var brass := plain(Color(0.86, 0.66, 0.2))
	for way: float in [-1.0, 1.0]:
		for row: int in 3:
			var wide: float = [2.6, 1.7, 1.2][row]
			var pipe := CylinderMesh.new()
			pipe.top_radius = wide
			pipe.bottom_radius = wide
			pipe.height = -WAY_OUT.origin.z - 1.0
			pipe.radial_segments = 16
			var at := Vector3(way * (_HALF - wide - 0.4), 20.0 + row * 5.0, WAY_OUT.origin.z * 0.5)
			_piece(pipe, [red, steel, brass][row] as Material, at).rotation.x = PI * 0.5
			for spot: int in 6:
				var ring := CylinderMesh.new()
				ring.top_radius = wide + 0.35
				ring.bottom_radius = wide + 0.35
				ring.height = 1.2
				ring.radial_segments = 16
				_piece(ring, steel, Vector3(at.x, at.y, -14.0 - spot * 28.0)).rotation.x = PI * 0.5
		# The big drains the oil comes in by.
		for spot: float in [-44.0, -118.0]:
			var drop := CylinderMesh.new()
			drop.top_radius = 2.2
			drop.bottom_radius = 2.2
			drop.height = 32.0
			drop.radial_segments = 16
			_piece(drop, red, Vector3(way * (_HALF - 3.0), 4.0, spot))


func _build_oil() -> void:
	_slick = StandardMaterial3D.new()
	_slick.albedo_texture = load("res://assets/cog_hq/new_rooms/oil.png") as Texture2D
	_slick.albedo_color = Color(0.85, 0.85, 0.9)
	_slick.uv1_scale = Vector3(2.4, 3.8, 1.0)
	_slick.roughness = 0.25
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(_HALF * 2.0, _NEAR - _FAR)
	_oil = _piece(sheet, _slick, Vector3(0.0, _level, (_NEAR + _FAR) * 0.5))


func _add_valve(at: Vector3) -> void:
	var valve := Valve.new()
	valve.at = at
	valve.paint = plain(Color(0.88, 0.16, 0.12), 0.15)
	valve.lamp = plain(Color(0.88, 0.16, 0.12), 0.7)
	var steel := plain(Color(0.42, 0.44, 0.48))
	var stem := CylinderMesh.new()
	stem.top_radius = 0.7
	stem.bottom_radius = 1.0
	stem.height = 3.4
	_piece(stem, steel, at + Vector3.UP * 1.7)
	_solid(Vector3(2.0, 4.0, 2.0), at + Vector3.UP * 2.0)
	valve.wheel = Node3D.new()
	add_child(valve.wheel)
	valve.wheel.position = at + Vector3.UP * 3.7
	var rim := TorusMesh.new()
	rim.inner_radius = 1.5
	rim.outer_radius = 2.0
	_piece(rim, valve.paint, Vector3.ZERO, valve.wheel)
	for index: int in 2:
		var spoke := _piece(BoxMesh.new(), valve.paint, Vector3.ZERO, valve.wheel)
		(spoke.mesh as BoxMesh).size = Vector3(3.4, 0.3, 0.4)
		spoke.rotation.y = index * PI * 0.5
	valve.arrow = Node3D.new()
	add_child(valve.arrow)
	valve.arrow.position = at + Vector3.UP * 9.0
	var gold := plain(Color(1.0, 0.85, 0.15), 0.6)
	var tip := CylinderMesh.new()
	tip.top_radius = 1.1
	tip.bottom_radius = 0.0
	tip.height = 1.5
	_piece(tip, gold, Vector3.ZERO, valve.arrow)
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.45
	shaft.bottom_radius = 0.45
	shaft.height = 1.6
	_piece(shaft, gold, Vector3.UP * 1.5, valve.arrow)
	_valves.append(valve)


func _build_board() -> void:
	var steel := plain(Color(0.2, 0.21, 0.24))
	var frame := _piece(BoxMesh.new(), plain(Color(0.86, 0.66, 0.2)), Vector3(0.0, 25.0, _NEAR - 0.2))
	(frame.mesh as BoxMesh).size = Vector3(27.4, 9.4, 0.7)
	var board := _piece(BoxMesh.new(), steel, Vector3(0.0, 25.0, _NEAR))
	(board.mesh as BoxMesh).size = Vector3(26.0, 8.0, 0.8)
	_words("OIL TANK VALVES", Vector3(0.0, 27.0, _NEAR + 0.5), 0.0, Vector2(23.0, 2.2), Color(1.0, 0.85, 0.4))
	for index: int in 3:
		var bulb := CylinderMesh.new()
		bulb.top_radius = 1.3
		bulb.bottom_radius = 1.3
		bulb.height = 0.6
		_piece(bulb, _valves[index].lamp, Vector3((index - 1) * 6.0, 23.4, _NEAR + 0.5)).rotation.x = PI * 0.5
	for way: float in [-1.0, 1.0]:
		var rod := _piece(BoxMesh.new(), steel, Vector3(way * 9.0, 35.0, _NEAR))
		(rod.mesh as BoxMesh).size = Vector3(0.5, 11.0, 0.5)


## Steam through a grate that goes all the way across a walkway.
func _add_jet(at: Vector3, along_x: bool, back: Vector3, late: float) -> void:
	var jet := Jet.new()
	jet.at = at
	jet.half = Vector2(1.6, _WIDE * 0.5 + 0.5) if along_x else Vector2(_WIDE * 0.5 + 0.5, 1.6)
	jet.back = back
	jet.late = late
	var frame := _piece(BoxMesh.new(), plain(Color(0.93, 0.73, 0.1)), at + Vector3.UP * 0.03)
	(frame.mesh as BoxMesh).size = Vector3(4.0, 0.06, _WIDE) if along_x else Vector3(_WIDE, 0.06, 4.0)
	var grate := _piece(BoxMesh.new(), plain(Color(0.1, 0.1, 0.12)), at + Vector3.UP * 0.05)
	(grate.mesh as BoxMesh).size = Vector3(3.0, 0.08, _WIDE - 1.0) if along_x else Vector3(_WIDE - 1.0, 0.08, 3.0)
	for index: int in 5:
		var bar := _piece(BoxMesh.new(), plain(Color(0.5, 0.52, 0.56)), at + Vector3.UP * 0.1)
		(bar.mesh as BoxMesh).size = Vector3(3.0, 0.08, 0.3) if along_x else Vector3(0.3, 0.08, 3.0)
		var slot := (index - 2) * 1.5
		bar.position += Vector3(0.0, 0.0, slot) if along_x else Vector3(slot, 0.0, 0.0)
	jet.cloud = _steam(jet)
	add_child(jet.cloud)
	jet.cloud.position = at + Vector3.UP * 0.2
	_jets.append(jet)


static func _steam(jet: Jet) -> CPUParticles3D:
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)])
	fade.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var puff := GradientTexture2D.new()
	puff.gradient = fade
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(1.0, 0.5)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = puff
	paint.vertex_color_use_as_albedo = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var card := QuadMesh.new()
	card.size = Vector2.ONE * 3.0
	card.material = paint
	var thin := Gradient.new()
	thin.colors = PackedColorArray([Color(1, 1, 1, 0.8), Color(0.92, 0.95, 1.0, 0.6), Color(0.92, 0.95, 1.0, 0.0)])
	thin.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	var cloud := CPUParticles3D.new()
	cloud.mesh = card
	cloud.amount = 70
	cloud.lifetime = 0.6
	cloud.emitting = false
	cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	cloud.emission_box_extents = Vector3(jet.half.x - 0.9, 0.1, jet.half.y - 0.9)
	cloud.direction = Vector3.UP
	cloud.spread = 6.0
	cloud.gravity = Vector3.ZERO
	cloud.initial_velocity_min = 15.0
	cloud.initial_velocity_max = 21.0
	cloud.scale_amount_min = 0.7
	cloud.scale_amount_max = 1.3
	cloud.color_ramp = thin
	return cloud


func _run(delta: float, toon: CharacterBody3D, free: bool) -> void:
	var open := 0
	for index: int in _valves.size():
		_run_valve(index, delta, toon if free else null)
		open += 1 if _valves[index].open else 0
	var goal := _LEVELS[open]
	_level = goal if _first else move_toward(_level, goal, delta * 2.2)
	_first = false
	_oil.position.y = _level
	_oil.visible = _level > -_DEEP
	_slick.uv1_offset = Vector3(sin(clock() * 0.12) * 0.12, clock() * 0.012, 0.0)
	for index: int in _jets.size():
		_run_jet(index, toon if free else null)
	if toon != null and free:
		_keep_dry(delta, toon)


func _run_valve(index: int, delta: float, toon: CharacterBody3D) -> void:
	var valve := _valves[index]
	valve.arrow.visible = not valve.open and _level < valve.at.y - 0.4
	valve.arrow.position.y = valve.at.y + 8.6 + sin(clock() * 5.0) * 0.6
	if valve.open:
		return
	if bool(_read("valve%d" % index, false)):
		_open_valve(index)
		return
	if toon == null or valve.turned >= 1.0:
		return
	var spot := to_local(toon.global_position) - valve.at
	if Vector2(spot.x, spot.z).length() > _REACH or absf(spot.y) > 2.0 or not toon.is_on_floor():
		valve.turned = maxf(valve.turned - delta, 0.0)
		return
	if valve.turned == 0.0:
		_sound(_TURN, valve.at, -4.0, 0.8)
	valve.turned = minf(valve.turned + delta / _TURNING, 1.0)
	valve.wheel.rotation.y += delta * 5.0
	if valve.turned >= 1.0:
		_write("valve%d" % index, true)


func _open_valve(index: int) -> void:
	var valve := _valves[index]
	valve.open = true
	for paint: StandardMaterial3D in [valve.paint, valve.lamp]:
		paint.albedo_color = Color(0.2, 0.85, 0.3)
		paint.emission = paint.albedo_color
	if _first:
		return
	_sound(_OPEN, valve.at)
	_sound(_DRAIN, Vector3(0.0, _level, valve.at.z), -4.0, 0.7)
	var left := _valves.filter(func(each: Valve) -> bool: return not each.open).size()
	_say("The tank is empty!" if left == 0 else "The oil is going down! %d to go." % left)


func _run_jet(index: int, toon: CharacterBody3D) -> void:
	var jet := _jets[index]
	var beat := fposmod(clock() + jet.late, _BEAT)
	var works := not safe and _level < jet.at.y - 0.3
	var blowing := works and beat < _BLOW
	var hissing := works and beat > _BEAT - _WARN
	jet.cloud.emitting = blowing or hissing
	jet.cloud.speed_scale = 1.0 if blowing else 0.35
	if toon == null or not blowing or beat < 0.15:
		return
	var spot := to_local(toon.global_position) - jet.at
	if absf(spot.x) < jet.half.x and absf(spot.z) < jet.half.y and spot.y > -1.0 and spot.y < 8.0:
		if _hurt(_STEAM, "steam"):
			_knock(jet.back, 6.0)


## A Toon who falls in the oil comes out where they last stood.
func _keep_dry(delta: float, toon: CharacterBody3D) -> void:
	var spot := to_local(toon.global_position)
	if spot.y < _level - 0.9:
		_hurt(_OIL, "oil", 1.0)
		toon.velocity = Vector3.ZERO
		_shove_left = 0.0
		toon.global_position = to_global(_dry + Vector3.UP * 0.3)
		return
	if not toon.is_on_floor() or spot.y < _level + 0.6 or _shove_left > 0.0:
		_standing = 0.0
		return
	_standing += delta
	if _standing > 0.25:
		_standing = 0.0
		_dry = spot
