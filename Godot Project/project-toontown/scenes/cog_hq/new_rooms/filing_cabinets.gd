extends "res://scenes/cog_hq/new_room.gd"

## The first D.A. Office's own room, between two walls of giant filing cabinets. Low
## drawers slam shut across the way, and then the drawers past them slide out one above
## the other, like stairs, up to the door.

const WAY_IN := Transform3D(Basis.IDENTITY, Vector3.ZERO)
const WAY_OUT := Transform3D(Basis.IDENTITY, Vector3(0.0, 25.2, -146.0))
const SPACE: Array = [[-28.0, 0.0, -146.0, 28.0, 52.0, 0.0]]
const HINT := "Climb the drawers while they are open!"
const HELP := "%s jammed the drawers!"
const HAZARD := true

const _RATTLE := preload("res://assets/cog_hq/audio/CHQ_GOON_rattle_shake.ogg")
const _SLAM := preload("res://assets/cog_hq/audio/CHQ_FACT_stomper_med.ogg")
const _DRAWER := "res://assets/cog_hq/new_rooms/drawer.png"

const _HALF := 28.0
const _HIGH := 52.0
## Half the way between the cabinets.
const _LANE := 14.0
const _HARM := 8
## The drawers that slam: how far along, and when in the beat.
const _BEAT := 4.0
const _SLAMS: Array = [[[-28.0, 0.0], [-42.0, 1.4], [-56.0, 2.8]], [[-28.0, 0.0], [-42.0, 2.0], [-56.0, 0.7]]]
const _THICK := 9.0
const _TALL := 8.0
## The drawers that make the stairs.
const _STEPS := 6
const _RISE := 3.6
const _TREAD := 9.0
const _FIRST := -76.0
const _LONG := 17.0
const _ROUND := 7.2
const _OPEN := 4.6
const _MOVE := 0.9


class Drawer:
	var body: AnimatableBody3D
	var side := 1.0
	var long := 0.0
	var shut := 0.0
	var open := 0.0
	var late := 0.0
	var sound := 0


var _slams: Array[Drawer] = []
var _stairs: Array[Drawer] = []


func _build() -> void:
	_skin("wall", "res://assets/cog_hq/hd/bossbot_ceo_1.png", 12.0, Color(1.7, 1.55, 1.45))
	_skin("floor", "res://assets/cog_hq/hd/bossbot_ceo_15.png", 12.0)
	_skin("files", _DRAWER, 8.0, Color(0.86, 0.86, 0.86))
	_skin("step", "res://assets/cog_hq/offices/hd/hall_0_2.png", 10.0, Color(1.35, 1.25, 1.2))
	var long := WAY_OUT.origin.z
	var high := WAY_OUT.origin.y
	var top := _FIRST - _TREAD * (_STEPS - 0.5)
	_door_wall("wall", _HALF * 2.0, _HIGH, Vector3(0.0, 0.0, -0.5))
	_door_wall("wall", _HALF * 2.0, _HIGH, Vector3(0.0, 0.0, long + 0.5), high)
	for way: float in [-1.0, 1.0]:
		_block("wall", Vector3(1.0, _HIGH, -long), Vector3(way * (_HALF + 0.5), _HIGH * 0.5, long * 0.5))
		# The cabinets stop short of the ceiling.
		_block("files", Vector3(_HALF - _LANE, 40.0, -14.0 - top), Vector3(way * (_HALF + _LANE) * 0.5, 20.0, (-14.0 + top) * 0.5))
	_block("wall", Vector3(_HALF * 2.0, 1.0, -long), Vector3(0.0, _HIGH + 0.5, long * 0.5))
	_block("floor", Vector3(_HALF * 2.0, 1.0, -long), Vector3(0.0, -0.5, long * 0.5))
	_block("step", Vector3(_HALF * 2.0, high, top - long), Vector3(0.0, high * 0.5, (top + long) * 0.5))
	for spot: float in [-20.0, -56.0, -92.0, -130.0]:
		_lamp(Vector3(0.0, _HIGH - 1.0, spot))
	for row: Array in _SLAMS[version]:
		var side := 1.0 if _slams.size() % 2 == version else -1.0
		_slams.append(_make(side, Vector3(_LANE * 2.0, _TALL, _THICK), 0.1, row[0], -1.0, _LANE * 2.0 - 0.2, row[1]))
		var warn := _piece(BoxMesh.new(), plain(Color(0.93, 0.73, 0.1)), Vector3(0.0, 0.03, float(row[0])))
		(warn.mesh as BoxMesh).size = Vector3(_LANE * 2.0, 0.06, _THICK + 1.0)
		var inside := _piece(BoxMesh.new(), plain(Color(0.2, 0.2, 0.24)), Vector3(0.0, 0.05, float(row[0])))
		(inside.mesh as BoxMesh).size = Vector3(_LANE * 2.0, 0.06, _THICK)
	for index: int in _STEPS:
		var side := 1.0 if index % 2 == version else -1.0
		# The second version opens them two at a time.
		var late := index * 0.9 if version == 0 else (index / 2) * 1.8
		_stairs.append(_make(side, Vector3(_LONG, 3.0, _TREAD - 0.2), (index + 1) * _RISE - 3.0, _FIRST - index * _TREAD, 0.2, _LONG, late))


## A drawer from the `side` wall. `shut` and `open` are how far out its front is.
func _make(side: float, size: Vector3, low: float, along: float, shut_at: float, open_at: float, late: float) -> Drawer:
	var drawer := Drawer.new()
	drawer.side = side
	drawer.long = size.x
	drawer.shut = shut_at
	drawer.open = open_at
	drawer.late = late
	drawer.body = _mover(size, Vector3(0.0, low + size.y * 0.5, along))
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(_DRAWER) as Texture2D
	paint.albedo_color = Color(1.08, 1.04, 1.0)
	var front := BoxMesh.new()
	front.size = Vector3(0.5, size.y + 0.4, size.z)
	var metal := plain(Color(0.66, 0.62, 0.5))
	_piece(front, metal, Vector3(-side * size.x * 0.5, 0.0, 0.0), drawer.body)
	# One picture on the end that everyone sees.
	var card := QuadMesh.new()
	card.size = Vector2(size.z, size.y + 0.4)
	_piece(card, paint, Vector3(-side * (size.x * 0.5 + 0.27), 0.0, 0.0), drawer.body).rotation.y = -side * PI * 0.5
	var tray := BoxMesh.new()
	tray.size = Vector3(size.x, size.y - 0.4, size.z - 0.4)
	_piece(tray, metal, Vector3(0.0, -0.2, 0.0), drawer.body)
	# The tops of the papers. A Toon walks on them.
	var sheets := int(size.x / 1.6)
	for index: int in sheets:
		var file := BoxMesh.new()
		file.size = Vector3(1.0, 0.4, size.z - 0.9)
		var tone := plain([Color(0.98, 0.95, 0.84), Color(0.93, 0.8, 0.5), Color(0.98, 0.95, 0.84), Color(0.75, 0.84, 0.92)][index % 4])
		_piece(file, tone, Vector3((index + 0.5) * size.x / sheets - size.x * 0.5, size.y * 0.5 - 0.2, 0.0), drawer.body)
	_put(drawer, drawer.shut)
	return drawer


## Slides a drawer so its front is this far out of the cabinet.
func _put(drawer: Drawer, out: float) -> void:
	drawer.body.position.x = drawer.side * (_LANE - out + drawer.long * 0.5)


func _out(drawer: Drawer) -> float:
	return _LANE + drawer.long * 0.5 - drawer.side * drawer.body.position.x


func _run(_delta: float, toon: CharacterBody3D, free: bool) -> void:
	for drawer: Drawer in _slams:
		_run_slam(drawer, toon if free else null)
	for drawer: Drawer in _stairs:
		_run_step(drawer, toon if free else null)


func _run_slam(drawer: Drawer, toon: CharacterBody3D) -> void:
	var beat := fposmod(clock() + drawer.late, _BEAT)
	var out := drawer.shut
	if not safe:
		if beat < 1.7:
			drawer.sound = 0
		elif beat < 2.4:
			# It rattles before it goes.
			out = 0.5 + 0.5 * sin(beat * 50.0)
			if drawer.sound == 0:
				drawer.sound = 1
				_sound(_RATTLE, drawer.body.position, -8.0)
		elif beat < 2.65:
			out = lerpf(0.0, drawer.open, (beat - 2.4) / 0.25)
		elif beat < 3.2:
			out = drawer.open
			if drawer.sound == 1:
				drawer.sound = 2
				_sound(_SLAM, drawer.body.position, -4.0)
		else:
			out = lerpf(drawer.open, drawer.shut, (beat - 3.2) / 0.8)
	_put(drawer, out)
	if toon == null or safe or out < 1.2:
		return
	var spot := to_local(toon.global_position) - drawer.body.position
	var front := drawer.side * (_LANE - out) - drawer.body.position.x
	var past := (spot.x - front) * drawer.side
	if spot.y > _TALL * 0.5 - 0.3 or past < -1.0:
		return
	var deep := _THICK * 0.5 + 1.0 - absf(spot.z)
	if deep <= 0.0:
		return
	# Out of its way, by whichever end is closer.
	var way := 1.0 if spot.z >= 0.0 else -1.0
	toon.global_position += global_basis * Vector3(0.0, 0.0, way * (deep + 0.05))
	if beat < 3.2 and _hurt(_HARM, "drawer"):
		_knock(Vector3(0.0, 0.0, way), 3.0)


func _run_step(drawer: Drawer, toon: CharacterBody3D) -> void:
	var beat := fposmod(clock() - drawer.late, _ROUND)
	var out := drawer.open
	if not safe:
		if beat > _OPEN:
			out = lerpf(drawer.open, drawer.shut, smoothstep(0.0, 1.0, (beat - _OPEN) / _MOVE))
		if beat > _ROUND - _MOVE:
			out = lerpf(drawer.shut, drawer.open, smoothstep(0.0, 1.0, (beat - _ROUND + _MOVE) / _MOVE))
		elif beat > _OPEN - 0.7 and beat < _OPEN:
			out -= 0.25 + 0.25 * sin(beat * 45.0)
	var before := drawer.body.position.x
	var spot := Vector3.ZERO
	var rides := false
	if toon != null:
		spot = to_local(toon.global_position) - drawer.body.position
		rides = toon.is_on_floor() and absf(spot.x) < drawer.long * 0.5 + 0.4 and absf(spot.z) < _TREAD * 0.5 + 0.2 and absf(spot.y - 1.5) < 0.6
	_put(drawer, out)
	if rides:
		_drift(toon, Vector3(drawer.body.position.x - before, 0.0, 0.0))
