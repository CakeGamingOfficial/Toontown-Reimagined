extends "res://scenes/cog_hq/protobot_rooms.gd"

## The Sketch Bridge, a room of the Concept Lab. There is no bridge over the pit until
## a pencil draws one, and a rubber comes along right behind it. Follow the pencil.
## Every time it starts over it draws another way across.

const _FROM := 18.0
const _TO := 98.0
const _LEDGE := Vector3(0.0, 0.35, -11.0)
const _WIDE := 7.5
const _LONG := 4.4
const _THICK := 0.5
const _FAR := 15.0
## Seconds the pencil takes to get across. Even the longest line is slower than a Toon.
const _DRAW: Array[float] = [11.0, 10.5]
## How long a piece stays before the rubber gets to it.
const _STAY: Array[float] = [3.6, 3.2]
## Seconds the pencil taps on the ledge before it starts.
const _READY := 2.2
const _WARN := 0.8
## How many turns the line takes on its way across.
const _TURNS: Array[int] = [5, 7]
const _PIECES := 48

var _slabs: Array[StaticBody3D] = []
var _there: Array[bool] = []
var _path := PackedVector2Array()
var _long := 0.0
var _round := -1
var _pencil: Node3D
var _rubber: Node3D
var _paper: StandardMaterial3D
var _ink: StandardMaterial3D


func _init() -> void:
	building = MAKER.SKETCH


func _roams(wanted: String) -> int:
	return 0 if wanted == "Pencil" or wanted == "Rubber" else -1


func _set_up() -> void:
	_pencil = _part("Pencil")
	_rubber = _part("Rubber")
	_paper = _flat_paint(Color(0.98, 0.98, 0.94))
	_ink = _flat_paint(Color(0.2, 0.26, 0.42))
	for index: int in _PIECES:
		_slabs.append(_slab())
		_there.append(false)


func _flat_paint(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = color
	return paint


## A piece of paper with a pencil line down both sides.
func _slab() -> StaticBody3D:
	var body := _wall(Vector3(_WIDE, _THICK, _LONG), Vector3.ZERO)
	body.collision_layer = 0
	body.visible = false
	var rows: Array = [
		[Vector3.ZERO, Vector3(_WIDE, _THICK, _LONG), _paper],
		[Vector3(-_WIDE * 0.5, 0.02, 0), Vector3(0.35, _THICK + 0.06, _LONG), _ink],
		[Vector3(_WIDE * 0.5, 0.02, 0), Vector3(0.35, _THICK + 0.06, _LONG), _ink],
	]
	for row: Array in rows:
		var box := BoxMesh.new()
		box.size = row[1]
		box.material = row[2]
		var mesh := MeshInstance3D.new()
		mesh.mesh = box
		mesh.position = row[0]
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(mesh)
	return body


## The way across for one round, the same for everyone in the group.
func _draw_path(turn: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = dice_seed * 101 + turn
	var turns := _TURNS[version]
	_path = PackedVector2Array([Vector2(0.0, _FROM - 1.5)])
	var side := 1.0 if dice.randf() < 0.5 else -1.0
	for index: int in turns:
		var north := lerpf(_FROM, _TO, (float(index) + 0.8) / (float(turns) + 0.6))
		_path.append(Vector2(side * dice.randf_range(5.0, _FAR if version == 0 else 11.0), north))
		side = -side if dice.randf() < 0.75 else side
	_path.append(Vector2(0.0, _TO + 1.5))
	_long = 0.0
	for index: int in range(1, _path.size()):
		_long += _path[index - 1].distance_to(_path[index])


## Where the line is after this far, and which way it goes.
func _along(far: float) -> Array[Vector2]:
	var left := clampf(far, 0.0, _long)
	for index: int in range(1, _path.size()):
		var step := _path[index - 1].distance_to(_path[index])
		if left <= step or index == _path.size() - 1:
			var way := (_path[index] - _path[index - 1]).normalized()
			return [_path[index - 1] + way * minf(left, step), way]
		left -= step
	return [Vector2.ZERO, Vector2(0, 1)]


func _turn_time() -> float:
	return _READY + _DRAW[version] + _STAY[version] + 0.6


func _run_room(_delta: float, toon: Node, body: CharacterBody3D, here: Vector3, free: bool) -> void:
	if not safe:
		_run_pencil(ToonNet.now())
	if free and here.y < -6.0:
		if not safe:
			_hurt(toon, harm)
		_sound(_THUD_SFX)
		body.velocity = Vector3.ZERO
		toon.call("visit_friend", to_global(_LEDGE), 0.0)


func _run_pencil(now: float) -> void:
	var turn := floori(now / _turn_time())
	var clock := fposmod(now, _turn_time()) - _READY
	if turn != _round:
		_round = turn
		_draw_path(turn)
		_lay_slabs()
	var speed := _long / _DRAW[version]
	var far := clock * speed
	var gone := (clock - _STAY[version]) * speed
	for index: int in _slabs.size():
		var at := (float(index) + 0.5) * _LONG * 0.86
		var there := at < far and at > gone and at - _LONG * 0.5 < _long
		var left := (at - gone) / speed
		_slabs[index].visible = there and (left > _WARN or fposmod(left * 7.0, 1.0) < 0.6)
		if there != _there[index]:
			_there[index] = there
			_slabs[index].collision_layer = 1 if there else 0
	var tip := _along(far)[0]
	var wiggle := sin(now * 21.0) * 0.8 if clock > 0.0 and far < _long else 0.0
	var tap := absf(sin(now * 6.0)) * 0.8 if clock <= 0.0 else 0.0
	if _pencil != null:
		_pencil.position = Vector3(tip.x + wiggle, tip.y, tap + (0.1 if far < _long else minf((far - _long) * 0.3, 12.0)))
	if _rubber != null:
		var at := _along(gone)[0]
		_rubber.visible = gone > 0.0 and gone < _long
		_rubber.position = Vector3(at.x + sin(now * 16.0) * 1.6, at.y, 0.1)


func _lay_slabs() -> void:
	for index: int in _slabs.size():
		var spot := _along((float(index) + 0.5) * _LONG * 0.86)
		_slabs[index].position = Vector3(spot[0].x, -_THICK * 0.5 - 0.002 * float(index % 3), -spot[0].y)
		_slabs[index].rotation.y = -atan2(spot[1].x, spot[1].y)


## The last Toon across inks the bridge in. It runs straight over and stays there.
func shut(quiet: bool) -> void:
	super(quiet)
	if _rubber != null:
		_rubber.visible = false
	if _pencil != null:
		_pencil.position = Vector3(18.0, _TO + 6.0, 0.0)
	_path = PackedVector2Array([Vector2(0.0, _FROM - 1.5), Vector2(0.0, _TO + 1.5)])
	_long = _TO - _FROM + 3.0
	_lay_slabs()
	for index: int in _slabs.size():
		var there := (float(index) + 0.5) * _LONG * 0.86 < _long
		_slabs[index].visible = there
		_slabs[index].collision_layer = 1 if there else 0
