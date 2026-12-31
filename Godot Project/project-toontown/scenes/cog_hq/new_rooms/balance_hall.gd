extends "res://scenes/cog_hq/new_room.gd"

## The Bullion Mint's own room. The bridge is the beam of a giant scale, and an iron
## weight holds its far end down. Toons push gold bars onto the plate until both sides
## weigh the same. The gate on the far side only opens for a level bridge.

const WAY_IN := Transform3D(Basis.IDENTITY, Vector3.ZERO)
const WAY_OUT := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -135.0))
const SPACE: Array = [[-24.0, -12.0, -135.0, 24.0, 40.0, 0.0]]
const HINT := "Push gold bars onto the plate until the scale is level!"

const _SLIDE := preload("res://assets/cog_hq/audio/CHQ_FACT_arms_retracting.ogg")
const _CLUNK := preload("res://assets/cog_hq/audio/CHQ_FACT_stomper_small.ogg")
const _DONE := preload("res://assets/cog_hq/audio/CHQ_FACT_door_unlock.ogg")

const _HALF := 24.0
const _HIGH := 40.0
const _DEEP := 11.0
const _NEAR := -60.0
const _FAR := -110.0
const _MIDDLE := -85.0
const _BRIDGE := 5.0
const _TILT := 17.0
## Bars start here and stop on the plate. A bar stands on the plate past _ON.
const _BACK := -17.0
const _FRONT := -46.0
const _ON := -40.0
const _PLATE_FROM := -37.0
const _PLATE_TO := -51.0
const _PUSH := 7.0
const _STEADY := 1.2
const _TELL := 0.2
## What each bar weighs, from left to right, and what the iron weight does.
const _BARS: Array = [[10, 30, 20, 40], [20, 10, 50, 30]]
const _IRON: Array[int] = [70, 60]
const _LANES: Array[float] = [-18.0, -10.5, 10.5, 18.0]


class Bar:
	var body: AnimatableBody3D
	var size := Vector3.ZERO
	var weight := 0
	var lane := 0.0
	var at := 0.0
	var told := 0.0
	var mine := 0.0
	var wait := 0.0
	var on := false


var _bars: Array[Bar] = []
var _beam: AnimatableBody3D
var _tilt := _TILT
var _gate: AnimatableBody3D
var _plate: Node3D
var _load: Label3D
var _solved := false
var _level := 0.0
var _lift := 0.0
var _first := true


func _build() -> void:
	_skin("wall", "res://assets/cog_hq/mint/hd/room_0_1.png", 15.0, Color(1.55, 1.35, 0.95))
	_skin("floor", "res://assets/cog_hq/hd/bossbot_ceo_20.png", 15.0)
	_skin("side", "res://assets/cog_hq/hd/sellbot_factory_8.png", 10.0, Color(1.5, 1.3, 0.9))
	var long := WAY_OUT.origin.z
	_door_wall("wall", _HALF * 2.0, _HIGH, Vector3(0.0, 0.0, -0.5))
	_door_wall("wall", _HALF * 2.0, _HIGH, Vector3(0.0, 0.0, long + 0.5))
	for way: float in [-1.0, 1.0]:
		_block("wall", Vector3(1.0, _HIGH + _DEEP + 1.0, -long), Vector3(way * (_HALF + 0.5), (_HIGH - _DEEP - 1.0) * 0.5, long * 0.5))
	_block("wall", Vector3(_HALF * 2.0, 1.0, -long), Vector3(0.0, _HIGH + 0.5, long * 0.5))
	_block("floor", Vector3(_HALF * 2.0, _DEEP + 1.0, -_NEAR), Vector3(0.0, -(_DEEP + 1.0) * 0.5, _NEAR * 0.5))
	_block("floor", Vector3(_HALF * 2.0, _DEEP + 1.0, _FAR - long), Vector3(0.0, -(_DEEP + 1.0) * 0.5, (_FAR + long) * 0.5))
	_block("side", Vector3(_HALF * 2.0, 1.0, _NEAR - _FAR), Vector3(0.0, -_DEEP - 0.5, _MIDDLE))
	# The way back up for anyone who falls.
	var run := 34.0
	var climb := Basis(Vector3.RIGHT, -atan2(_DEEP, run))
	_block("side", Vector3(8.0, 1.0, Vector2(run, _DEEP).length()), Vector3(_HALF - 4.0, -_DEEP * 0.5, _NEAR - run * 0.5) - climb.y * 0.5, true, climb)
	for spot: float in [-14.0, -45.0, -85.0, -122.0]:
		_lamp(Vector3(0.0, _HIGH - 1.0, spot), Vector3(20.0, 0.4, 2.0))
	_build_scale()
	_build_gate()
	for index: int in 4:
		_bars.append(_make_bar(_LANES[index], _BARS[version][index]))


func _build_scale() -> void:
	var gold := plain(Color(0.9, 0.7, 0.26))
	gold.roughness = 0.45
	var iron := plain(Color(0.2, 0.21, 0.24))
	var post := PrismMesh.new()
	post.size = Vector3(12.0, _DEEP - 0.6, 7.0)
	_piece(post, iron, Vector3(0.0, -_DEEP * 0.5 - 0.6, _MIDDLE)).rotation.y = PI * 0.5
	var size := Vector3(_BRIDGE * 2.0, 1.0, _NEAR - _FAR - 0.6)
	_beam = _mover(size, Vector3(0.0, -0.5, _MIDDLE))
	var deck := _piece(BoxMesh.new(), iron, Vector3.ZERO, _beam)
	(deck.mesh as BoxMesh).size = size
	for way: float in [-1.0, 1.0]:
		var rail := _piece(BoxMesh.new(), gold, Vector3(way * (_BRIDGE - 0.3), 0.55, 0.0), _beam)
		(rail.mesh as BoxMesh).size = Vector3(0.6, 0.5, size.z)
	for spot: int in range(-3, 4):
		var plank := _piece(BoxMesh.new(), gold, Vector3(0.0, 0.5, spot * 7.0), _beam)
		(plank.mesh as BoxMesh).size = Vector3(_BRIDGE * 2.0 - 1.0, 0.06, 0.5)
	# The iron weight hangs under the far end.
	var chunk := _piece(BoxMesh.new(), iron, Vector3(0.0, -2.6, -size.z * 0.5 + 4.0), _beam)
	(chunk.mesh as BoxMesh).size = Vector3(9.0, 4.0, 6.0)
	_plate = Node3D.new()
	add_child(_plate)
	for way: float in [-1.0, 1.0]:
		var pad := _piece(BoxMesh.new(), gold, Vector3(way * 14.2, 0.06, (_PLATE_FROM + _PLATE_TO) * 0.5), _plate)
		(pad.mesh as BoxMesh).size = Vector3(17.0, 0.12, _PLATE_FROM - _PLATE_TO)
		var inside := _piece(BoxMesh.new(), iron, Vector3(way * 14.2, 0.1, (_PLATE_FROM + _PLATE_TO) * 0.5), _plate)
		(inside.mesh as BoxMesh).size = Vector3(15.6, 0.12, _PLATE_FROM - _PLATE_TO - 1.4)
	for lane: float in _LANES:
		var track := _piece(BoxMesh.new(), plain(Color(0.45, 0.36, 0.18)), Vector3(lane, 0.04, (_BACK + _PLATE_FROM) * 0.5))
		(track.mesh as BoxMesh).size = Vector3(3.4, 0.06, _BACK - _PLATE_FROM + 6.0)
	# The board everyone reads.
	var board := _piece(BoxMesh.new(), iron, Vector3(0.0, 23.0, _NEAR + 1.0))
	(board.mesh as BoxMesh).size = Vector3(26.0, 8.0, 0.8)
	var frame := _piece(BoxMesh.new(), gold, Vector3(0.0, 23.0, _NEAR + 0.8))
	(frame.mesh as BoxMesh).size = Vector3(27.4, 9.4, 0.7)
	_words("IRON WEIGHT  %d" % _IRON[version], Vector3(0.0, 25.0, _NEAR + 1.5), 0.0, Vector2(23.0, 2.2), Color(0.85, 0.88, 0.95))
	_load = _words("YOUR GOLD  00", Vector3(0.0, 21.2, _NEAR + 1.5), 0.0, Vector2(23.0, 2.2), Color(1.0, 0.82, 0.3))
	for way: float in [-1.0, 1.0]:
		var rod := _piece(BoxMesh.new(), iron, Vector3(way * 9.0, 33.0, _NEAR + 1.0))
		(rod.mesh as BoxMesh).size = Vector3(0.5, 13.0, 0.5)


func _build_gate() -> void:
	var gold := plain(Color(0.9, 0.7, 0.26))
	_gate = _mover(Vector3(_HALF * 2.0, 24.0, 1.0), Vector3(0.0, 12.0, _FAR - 1.5))
	for index: int in 17:
		var rod := _piece(BoxMesh.new(), gold, Vector3((index - 8) * 2.9, 0.0, 0.0), _gate)
		(rod.mesh as BoxMesh).size = Vector3(0.6, 24.0, 0.6)
	for high: float in [-10.0, 0.0, 10.0]:
		var bar := _piece(BoxMesh.new(), gold, Vector3(0.0, high, 0.0), _gate)
		(bar.mesh as BoxMesh).size = Vector3(_HALF * 2.0, 0.9, 0.9)


## Heavier bars are bigger, and the number is on both ends.
func _make_bar(lane: float, weight: int) -> Bar:
	var bar := Bar.new()
	bar.lane = lane
	bar.weight = weight
	bar.at = _BACK
	bar.told = _BACK
	bar.size = Vector3(4.6, 2.6 + weight * 0.05, 5.0)
	bar.body = _mover(bar.size, Vector3(lane, bar.size.y * 0.5, _BACK))
	var gold := plain(Color(0.95, 0.69, 0.2))
	gold.roughness = 0.35
	var half := bar.size * 0.5
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# A bar is narrower at the top.
	var low: Array[Vector3] = []
	var high: Array[Vector3] = []
	for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		low.append(Vector3(corner.x * half.x, -half.y, corner.y * half.z))
		high.append(Vector3(corner.x * half.x * 0.8, half.y, corner.y * half.z * 0.86))
	for index: int in 4:
		var next := (index + 1) % 4
		_face(tool, low[index], high[index], high[next], low[next])
	_face(tool, high[0], high[3], high[2], high[1])
	_piece(tool.commit(), gold, Vector3.ZERO, bar.body)
	for way: float in [-1.0, 1.0]:
		var label := _words(str(weight), Vector3.ZERO, 0.0, Vector2(3.0, 2.0), Color(0.35, 0.22, 0.02))
		label.reparent(bar.body, false)
		label.position = Vector3(0.0, 0.0, way * (half.z * 0.93 + 0.14))
		label.rotation = Vector3(-atan2(half.z * 0.14, bar.size.y), 0.0 if way > 0.0 else PI, 0.0)
	var top := _words(str(weight), Vector3.ZERO, 0.0, Vector2(3.0, 2.6), Color(0.35, 0.22, 0.02))
	top.reparent(bar.body, false)
	top.position = Vector3(0.0, half.y + 0.05, 0.0)
	top.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	return bar


static func _face(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	tool.set_normal((c - a).cross(b - a).normalized())
	for spot: Vector3 in [a, b, c, a, c, d]:
		tool.add_vertex(spot)


func _run(delta: float, toon: CharacterBody3D, free: bool) -> void:
	var sum := 0
	for index: int in _bars.size():
		var bar := _bars[index]
		_move_bar(index, bar, delta, toon if free and not _solved else null)
		sum += bar.weight if bar.on else 0
	_load.text = "YOUR GOLD  %02d" % sum
	if not _solved and bool(_read("done", false)):
		_finish(_first)
	_first = false
	var lean := clampf(float(_IRON[version] - sum) / 40.0, -1.0, 1.0) * _TILT
	if _solved:
		lean = 0.0
	_tilt = move_toward(_tilt, lean, delta * 14.0)
	# The near end is up in the air until there is enough gold.
	_beam.rotation.x = -deg_to_rad(_tilt)
	_plate.position.y = lerpf(0.0, -0.05, clampf(float(sum) / _IRON[version], 0.0, 1.0))
	if _solved:
		_lift = minf(_lift + delta / 1.4, 1.0)
		_gate.position.y = 12.0 + 23.0 * smoothstep(0.0, 1.0, _lift)
		return
	_level = _level + delta if sum == _IRON[version] and absf(_tilt) < 0.1 else 0.0
	if _level > _STEADY and free:
		_level = 0.0
		_write("done", true)


func _finish(quiet: bool) -> void:
	_solved = true
	if quiet:
		_tilt = 0.0
		_lift = 1.0
		return
	_sound(_DONE, Vector3(0.0, 4.0, _FAR))
	_say("The scale is level!")


## A Toon leaning on either end of a bar pushes it. Everyone else sees it slide.
func _move_bar(index: int, bar: Bar, delta: float, toon: CharacterBody3D) -> void:
	bar.mine = maxf(bar.mine - delta, 0.0)
	bar.wait = maxf(bar.wait - delta, 0.0)
	var before := bar.at
	if toon != null:
		var spot := to_local(toon.global_position) - Vector3(bar.lane, 0.0, bar.at)
		var gap := absf(spot.z) - bar.size.z * 0.5
		var pushing := -signf(spot.z)
		var leans := toon.is_on_wall() and (global_basis.inverse() * toon.get_wall_normal()).z * pushing < -0.7
		if absf(spot.x) < bar.size.x * 0.5 + 0.3 and spot.y < bar.size.y - 0.5 and gap > -0.2 and gap < 1.7 and leans:
			if bar.mine <= 0.0:
				_sound(_SLIDE, Vector3(bar.lane, 1.0, bar.at), -10.0, 0.7)
			bar.at = clampf(bar.at + pushing * _PUSH * delta, _FRONT, _BACK)
			bar.mine = 0.6
	if bar.mine > 0.0:
		if bar.wait <= 0.0 and not is_equal_approx(bar.told, bar.at):
			bar.wait = _TELL
			bar.told = bar.at
			_write("bar%d" % index, snappedf(bar.at, 0.01))
	else:
		bar.told = float(_read("bar%d" % index, _BACK))
		bar.at = move_toward(bar.at, bar.told, delta * (_PUSH * 2.0 if not _first else 1000.0))
	bar.body.position.z = bar.at
	var on := bar.at < _ON
	if on != bar.on:
		bar.on = on
		if not _first:
			_sound(_CLUNK, Vector3(bar.lane, 1.0, bar.at), -4.0, 1.2)
	if toon != null and not is_equal_approx(before, bar.at):
		# Nobody stands inside a bar that slides at them.
		var near := to_local(toon.global_position) - Vector3(bar.lane, 0.0, bar.at)
		var deep := bar.size.z * 0.5 + 0.9 - absf(near.z)
		if absf(near.x) < bar.size.x * 0.5 + 0.7 and near.y < bar.size.y - 0.3 and deep > 0.0 and signf(near.z) == signf(bar.at - before):
			_drift(toon, Vector3(0.0, 0.0, signf(near.z) * deep))
