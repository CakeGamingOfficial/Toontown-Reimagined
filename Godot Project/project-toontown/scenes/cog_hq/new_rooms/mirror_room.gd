extends "res://scenes/cog_hq/new_room.gd"

## The Gemstone Mint's own room. A beam of light crosses the room, and big diamonds turn
## it a corner at a time. Stepping on a diamond's button turns it. A colored gem tints the
## beam that goes through it, and the lock only opens for a beam in its own color.

const _HUES := preload("res://scenes/gui/color_help.gd")
const WAY_IN := Transform3D(Basis.IDENTITY, Vector3.ZERO)
const WAY_OUT := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -110.0))
const SPACE: Array = [[-24.0, -6.0, -110.0, 24.0, 40.0, 0.0]]
const HINT := "Step on the buttons to turn the diamonds. Bring the lock a beam in its color!"

const _STOCK := preload("res://scenes/cog_hq/gem_stock.gd")
const _TURN := preload("res://assets/cog_hq/audio/CHQ_FACT_arms_retracting.ogg")
const _CLICK := preload("res://assets/cog_hq/audio/CHQ_FACT_stomper_small.ogg")
const _DONE := preload("res://assets/cog_hq/audio/CHQ_FACT_door_unlock.ogg")

const _HALF := 24.0
const _HIGH := 30.0
const _LONG := 110.0
## How high the beam runs.
const _BEAM := 5.0
const _LANE := 14.0
const _ROWS: Array[float] = [-20.0, -40.0, -60.0, -84.0]
const _PAD := 2.3
const _HOLD := 0.8

## Lane, row, which way it leans at the start. The light comes in at row 1 and has to
## leave at row 2. It can go around either end of the room.
const _DIAMONDS: Array = [
	[[0, 1, 1], [0, 0, 1], [1, 0, 0], [1, 2, 0], [0, 3, 1], [1, 3, 1]],
	[[0, 1, 1], [0, 0, 1], [1, 0, 1], [1, 2, 0], [0, 3, 1], [1, 3, 0]],
]
## What stands in the light: a gem and where, in the room's own feet.
const _TINTS: Array = [
	[["SAPPHIRE", -14.0, -72.0], ["RUBY", -6.5, -84.0], ["TOPAZ", 6.5, -20.0], ["EMERALD", 14.0, -40.0]],
	[["RUBY", -14.0, -72.0], ["TOPAZ", -6.5, -84.0], ["EMERALD", 6.5, -20.0], ["SAPPHIRE", 14.0, -40.0]],
]
const _LOCK: Array[String] = ["RUBY", "SAPPHIRE"]


class Diamond:
	var spot := Vector3.ZERO
	var button := Vector3.ZERO
	var start := 0
	var lean := 0
	var shown := 0.0
	var stone: Node3D
	var pad: MeshInstance3D
	var stood := false


var _diamonds: Array[Diamond] = []
var _tints: Array[Dictionary] = []
var _light: Array[MeshInstance3D] = []
var _paints: Dictionary[String, StandardMaterial3D] = {}
var _lock_stone: MeshInstance3D
var _gate: AnimatableBody3D
var _solved := false
var _lit := 0.0
var _lift := 0.0
var _first := true
## The second version is the first one seen in a mirror.
var _side := 1.0


func _build() -> void:
	_side = 1.0 if version == 0 else -1.0
	_skin("wall", "res://assets/cog_hq/mint/hd/room_0_1.png", 15.0, Color(1.0, 1.1, 1.6))
	_skin("floor", "res://assets/cog_hq/hd/bossbot_ceo_20.png", 15.0, Color(0.85, 0.9, 1.15))
	_skin("side", "res://assets/cog_hq/hd/sellbot_factory_8.png", 10.0, Color(0.9, 1.0, 1.5))
	_door_wall("wall", _HALF * 2.0, _HIGH, Vector3(0.0, 0.0, -0.5))
	_door_wall("wall", _HALF * 2.0, _HIGH, Vector3(0.0, 0.0, -_LONG + 0.5))
	for way: float in [-1.0, 1.0]:
		_block("wall", Vector3(1.0, _HIGH, _LONG), Vector3(way * (_HALF + 0.5), _HIGH * 0.5, -_LONG * 0.5))
	_block("wall", Vector3(_HALF * 2.0, 1.0, _LONG), Vector3(0.0, _HIGH + 0.5, -_LONG * 0.5))
	_block("floor", Vector3(_HALF * 2.0, 2.0, _LONG), Vector3(0.0, -1.0, -_LONG * 0.5))
	for spot: float in [-14.0, -52.0, -94.0]:
		_lamp(Vector3(0.0, _HIGH - 1.0, spot), Vector3(18.0, 0.4, 2.0))
	for row: Array in _STOCK.GEMS:
		_paints[row[0]] = _beam_paint(row[1])
	_paints[""] = _beam_paint(Color(0.95, 0.97, 1.0))
	for row: Array in _DIAMONDS[version]:
		_diamonds.append(_make_diamond(row))
	for row: Array in _TINTS[version]:
		_make_tint(String(row[0]), Vector3(float(row[1]) * _side, _BEAM, float(row[2])))
	_build_source()
	_build_lock()
	_gate = _mover(Vector3(17.0, 16.0, 1.0), Vector3(0.0, 8.0, -_LONG + 2.0))
	var steel := plain(Color(0.62, 0.68, 0.82))
	for index: int in 7:
		var rod := _piece(BoxMesh.new(), steel, Vector3((index - 3) * 2.6, 0.0, 0.0), _gate)
		(rod.mesh as BoxMesh).size = Vector3(0.6, 16.0, 0.6)
	for high: float in [-6.0, 0.0, 6.0]:
		var bar := _piece(BoxMesh.new(), steel, Vector3(0.0, high, 0.0), _gate)
		(bar.mesh as BoxMesh).size = Vector3(17.0, 0.9, 0.9)


static func _beam_paint(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(color, 0.85)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return paint


## Name, color and cut.
static func _facts(gem: String) -> Array:
	for row: Array in _STOCK.GEMS:
		if row[0] == gem:
			return row
	return _STOCK.GEMS[0]


func _stand(spot: Vector3, wide: float, top: float) -> void:
	var foot := CylinderMesh.new()
	foot.top_radius = wide * 0.55
	foot.bottom_radius = wide
	foot.height = top
	_piece(foot, plain(Color(0.3, 0.33, 0.45)), Vector3(spot.x, top * 0.5, spot.z))
	_solid(Vector3(wide * 1.5, 7.0, wide * 1.5), Vector3(spot.x, 3.5, spot.z))


func _make_diamond(row: Array) -> Diamond:
	var made := Diamond.new()
	var lane := (-_LANE if int(row[0]) == 0 else _LANE) * _side
	made.spot = Vector3(lane, _BEAM, _ROWS[int(row[1])])
	made.start = int(row[2])
	made.lean = made.start
	made.shown = _angle(made.lean)
	_stand(made.spot, 1.7, _BEAM - 2.6)
	made.stone = Node3D.new()
	add_child(made.stone)
	made.stone.position = made.spot
	made.stone.rotation.y = made.shown
	_piece(_STOCK.cut(8, 2.7, 0.7), _STOCK.paint(Color(0.86, 0.95, 1.0)), Vector3.ZERO, made.stone)
	var ring := TorusMesh.new()
	ring.inner_radius = 2.5
	ring.outer_radius = 2.95
	_piece(ring, plain(Color(0.95, 0.78, 0.3)), Vector3.ZERO, made.stone).rotation.x = PI * 0.5
	# The button lies in front of the stone, on the side the Toons walk past.
	made.button = Vector3(lane - signf(lane) * 4.5, 0.0, made.spot.z + 5.5)
	var rim := CylinderMesh.new()
	rim.top_radius = _PAD + 0.5
	rim.bottom_radius = _PAD + 0.7
	rim.height = 0.24
	_piece(rim, plain(Color(0.22, 0.24, 0.32)), made.button + Vector3.UP * 0.12)
	var pad := CylinderMesh.new()
	pad.top_radius = _PAD
	pad.bottom_radius = _PAD
	pad.height = 0.3
	made.pad = _piece(pad, plain(Color(0.25, 0.6, 1.0), 0.5), made.button + Vector3.UP * 0.25)
	var word := _words("TURN", made.button + Vector3.UP * 0.43, 0.0, Vector2(3.2, 1.2), Color.WHITE)
	word.rotation.x = -PI * 0.5
	return made


func _make_tint(gem: String, spot: Vector3) -> void:
	var facts := _facts(gem)
	_stand(spot, 0.9, _BEAM - 2.0)
	var stone := _piece(_STOCK.cut(int(facts[2]), 2.1, 0.8), _STOCK.paint(facts[1]), spot)
	# The light goes through its face.
	stone.rotation.y = PI * 0.5 if absf(spot.x) < _LANE else 0.0
	_HUES.crown_mark(stone, gem.capitalize(), 1.3, Vector3(0.0, 3.2, 0.0))
	_tints.append({"gem": gem, "spot": spot})


func _build_source() -> void:
	var dark := plain(Color(0.18, 0.2, 0.28))
	var spot := Vector3(-(_HALF - 1.2) * _side, _BEAM, _ROWS[1])
	var box := _piece(BoxMesh.new(), dark, spot)
	(box.mesh as BoxMesh).size = Vector3(2.4, 4.0, 4.0)
	var eye := _piece(SphereMesh.new(), _paints[""], spot + Vector3(1.2 * _side, 0.0, 0.0))
	(eye.mesh as SphereMesh).radius = 0.9
	(eye.mesh as SphereMesh).height = 1.8


## The lock is a big gem on the wall, cut and colored like the beam it wants.
func _build_lock() -> void:
	var gem := _LOCK[version]
	var facts := _facts(gem)
	var wall := (_HALF - 0.4) * _side
	var spot := Vector3(wall, _BEAM, _ROWS[2])
	var plate := _piece(BoxMesh.new(), plain(Color(0.18, 0.2, 0.28)), spot + Vector3(0.0, 2.6, 0.0))
	(plate.mesh as BoxMesh).size = Vector3(0.8, 13.0, 10.0)
	_lock_stone = _piece(_STOCK.cut(int(facts[2]), 3.0, 0.8), _STOCK.paint((facts[1] as Color).darkened(0.35)), spot - Vector3(0.6 * _side, 0.0, 0.0))
	_lock_stone.rotation.y = PI * 0.5
	_words("%s LOCK" % gem, spot + Vector3(-0.5 * _side, 6.0, 0.0), -90.0 * _side, Vector2(9.0, 1.9), Color(1.0, 0.86, 0.4))
	# Also over the way out, so nobody has to look for it.
	var board := _piece(BoxMesh.new(), plain(Color(0.18, 0.2, 0.28)), Vector3(0.0, 21.0, -_LONG + 1.5))
	(board.mesh as BoxMesh).size = Vector3(24.0, 6.0, 0.6)
	_words("THE LOCK NEEDS %s LIGHT" % gem, Vector3(2.0, 21.0, -_LONG + 1.9), 0.0, Vector2(17.0, 2.0), Color(1.0, 0.86, 0.4))
	_piece(_STOCK.cut(int(facts[2]), 1.9, 0.4), _STOCK.paint(facts[1]), Vector3(-9.3, 21.0, -_LONG + 2.2))


## Which way a stone faces. 0 sends light going right away from the way in.
func _angle(lean: int) -> float:
	return (PI * 0.25 if lean == 0 else -PI * 0.25) + PI


func _run(delta: float, toon: CharacterBody3D, free: bool) -> void:
	for index: int in _diamonds.size():
		_run_diamond(index, delta, toon if free and not _solved else null)
	var tint := _shine()
	if not _solved and bool(_read("done", false)):
		_finish(_first)
	_first = false
	if _solved:
		_lift = minf(_lift + delta / 1.4, 1.0)
		_gate.position.y = 8.0 + 15.5 * smoothstep(0.0, 1.0, _lift)
		return
	_lit = _lit + delta if tint == _LOCK[version] else 0.0
	if _lit > _HOLD and free:
		_lit = 0.0
		_write("done", true)


func _run_diamond(index: int, delta: float, toon: CharacterBody3D) -> void:
	var made := _diamonds[index]
	var lean := int(_read("gem%d" % index, made.start))
	if lean != made.lean:
		made.lean = lean
		if not _first:
			_sound(_TURN, made.spot, -8.0, 1.5)
	var goal := _angle(made.lean)
	made.shown = goal if _first else move_toward(made.shown, goal, delta * 4.0)
	made.stone.rotation.y = made.shown
	var on := false
	if toon != null:
		var gap := to_local(toon.global_position) - made.button
		on = Vector2(gap.x, gap.z).length() < _PAD + 0.3 and gap.y < 1.0
	if on and not made.stood:
		_sound(_CLICK, made.button, -8.0, 1.5)
		_write("gem%d" % index, 1 - made.lean)
	made.stood = on
	made.pad.position.y = 0.16 if on else 0.25


## Draws the light corner by corner. Returns the color that gets to the lock, or "".
func _shine() -> String:
	var at := Vector3(-(_HALF - 1.0) * _side, _BEAM, _ROWS[1])
	var way := Vector3(_side, 0.0, 0.0)
	var tint := ""
	var used := 0
	var found := ""
	for step: int in 16:
		# The next thing the light meets.
		var far := (_HALF - absf(at.x) if at.x * way.x > 0.0 else _HALF + absf(at.x)) - 0.6
		if way.x == 0.0:
			far = (_LONG + at.z if way.z < 0.0 else -at.z) - 0.6
		var mirror: Diamond = null
		var gem := ""
		for made: Diamond in _diamonds:
			var gap := (made.spot - at).dot(way)
			if gap > 0.1 and gap < far and (made.spot - at - way * gap).length() < 0.1:
				far = gap
				mirror = made
				gem = ""
		for row: Dictionary in _tints:
			var gap := ((row["spot"] as Vector3) - at).dot(way)
			if gap > 0.1 and gap < far and ((row["spot"] as Vector3) - at - way * gap).length() < 0.1:
				far = gap
				mirror = null
				gem = row["gem"]
		_draw_light(used, at, at + way * far, tint)
		used += 1
		at += way * far
		if gem != "":
			tint = gem
			continue
		if mirror == null:
			if way.x * _side > 0.5 and absf(at.z - _ROWS[2]) < 0.1:
				found = tint if tint != "" else "NONE"
			break
		# While a stone is still turning, the light stops at it.
		if absf(mirror.shown - _angle(mirror.lean)) > 0.02:
			break
		var normal := Vector3(sin(mirror.shown), 0.0, cos(mirror.shown))
		way = way.bounce(normal).snapped(Vector3.ONE)
	for index: int in range(used, _light.size()):
		_light[index].visible = false
	return found


func _draw_light(index: int, from: Vector3, to: Vector3, tint: String) -> void:
	if index >= _light.size():
		var made := _piece(BoxMesh.new(), _paints[""], Vector3.ZERO)
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_light.append(made)
	var beam := _light[index]
	beam.visible = true
	beam.material_override = _paints[tint]
	beam.position = (from + to) * 0.5
	(beam.mesh as BoxMesh).size = (to - from).abs() + Vector3.ONE * 0.5


func _finish(quiet: bool) -> void:
	_solved = true
	var facts := _facts(_LOCK[version])
	_lock_stone.material_override = plain(facts[1], 1.6)
	if quiet:
		_lift = 1.0
		return
	_sound(_DONE, Vector3(0.0, 4.0, -_LONG))
	_say("The gem lock is open!")
