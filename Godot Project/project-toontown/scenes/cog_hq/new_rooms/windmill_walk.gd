extends "res://scenes/cog_hq/golf_room.gd"

## The Front Two's own room: three windmills stand on the path, and the only way on is
## through each one. Their blades sweep past the opening.

const WAY_IN := Transform3D(Basis.IDENTITY, Vector3.ZERO)
const WAY_OUT := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -172.0))
const SPACE: Array = [[-30.0, -2.0, -172.0, 30.0, 40.0, 0.0]]
const HINT := "Run through the windmills between the blades!"
const HELP := "%s stopped the windmills!"
const HAZARD := true

const _SWISH := preload("res://assets/audio/sfx/target_wind_fly_loop.ogg")
const _HIT := preload("res://assets/minigolf/audio/Golf_Hit_Ball.ogg")

const _HALF := 30.0
const _OPEN := 12.0
const _TALL := 11.0
const _DEEP := 11.0
## How high the middle of the blades is, how long they are, and how far they stand out.
const _HUB := 17.0
const _LONG := 16.0
const _OUT := 13.0
const _LAFF := 12


class Mill:
	var at := Vector3.ZERO
	var rotor: Node3D
	## Seconds for one turn. Below zero goes the other way.
	var turn := 10.0
	var last := 0.0
	var angle := 0.0


var _mills: Array[Mill] = []


func _build() -> void:
	_lawn()
	_skin("plaster", _PICTURES + "../courses/room_17_5.png", 10.0, Color(1.75, 1.68, 1.5))
	var long := WAY_OUT.origin.z
	_block("grass", Vector3(_HALF * 2.0, 2.0, -long + 2.0), Vector3(0.0, -1.0, long * 0.5))
	_hedges(_HALF, long, 22.0)
	var second := version == 1
	# The second version has quicker blades, and the way through is not straight ahead.
	_add_mill(Vector3(0.0, 0.0, -42.0), 10.0 if not second else 8.0, Color(0.86, 0.2, 0.18))
	_add_mill(Vector3(0.0 if not second else -13.0, 0.0, -88.0), -9.0 if not second else -7.2, Color(0.2, 0.45, 0.85))
	_add_mill(Vector3(0.0 if not second else 13.0, 0.0, -134.0), 8.0 if not second else 6.0, Color(0.95, 0.72, 0.15))
	_hole(Vector3(19.0, 0.0, -20.0), 7.0, Color(0.86, 0.2, 0.18), "1")
	_hole(Vector3(-19.0, 0.0, -64.0), 7.0, Color(0.2, 0.45, 0.85), "2")
	_hole(Vector3(19.0, 0.0, -110.0), 7.0, Color(0.95, 0.72, 0.15), "3")
	for at: Vector3 in [Vector3(-20.0, 1.8, -16.0), Vector3(21.0, 1.8, -65.0), Vector3(-20.0, 1.8, -111.0), Vector3(-19.0, 1.8, -158.0)]:
		_ball(at, 1.9, plain(Color(0.96, 0.96, 0.94)))
		_drum(at + Vector3.DOWN * 1.7, 0.5, 0.2, 0.6, plain(Color(0.8, 0.3, 0.2)))
		_solid(Vector3(3.0, 4.0, 3.0), at)
	_stones()


## Stepping stones from door to door, by way of the openings.
func _stones() -> void:
	var stops: Array[Vector3] = [Vector3(0.0, 0.0, -4.0)]
	for mill: Mill in _mills:
		stops.append(mill.at + Vector3(0.0, 0.0, _DEEP + 5.0))
		stops.append(mill.at - Vector3(0.0, 0.0, _DEEP + 3.0))
	stops.append(Vector3(0.0, 0.0, WAY_OUT.origin.z + 4.0))
	var paint := plain(Color(0.86, 0.83, 0.74))
	for index: int in stops.size() - 1:
		var from := stops[index]
		var to := stops[index + 1]
		if index % 2 == 1:
			_box((from + to) * 0.5 + Vector3.UP * 0.03, Vector3(_OPEN - 2.0, 0.06, absf(to.z - from.z)), paint)
			continue
		var count := maxi(int(from.distance_to(to) / 5.0), 1)
		for step: int in count + 1:
			_drum(from.lerp(to, float(step) / count) + Vector3.UP * 0.03, 1.9, 1.9, 0.06, paint, 12)


func _add_mill(at: Vector3, turn: float, color: Color) -> void:
	var mill := Mill.new()
	mill.at = at
	mill.turn = turn
	mill.last = INF
	var white := plain(Color(0.96, 0.94, 0.88))
	var trim := plain(color)
	var wood := plain(Color(0.46, 0.3, 0.18))
	# The house, with the way through the middle.
	for way: float in [-1.0, 1.0]:
		_block("plaster", Vector3(8.0, 14.0, _DEEP * 2.0), at + Vector3(way * (_OPEN * 0.5 + 4.0), 7.0, 0.0))
		_box(at + Vector3(way * (_OPEN * 0.5 + 0.4), _TALL * 0.5, _DEEP + 0.1), Vector3(0.9, _TALL, 0.5), trim)
		var side := _HALF - way * at.x - (_OPEN * 0.5 + 8.0)
		_block("hedge", Vector3(side, 13.0, 5.0), at + Vector3(way * (_OPEN * 0.5 + 8.0 + side * 0.5), 6.5, 0.0))
	_block("plaster", Vector3(_OPEN, 14.0 - _TALL, _DEEP * 2.0), at + Vector3(0.0, _TALL + (14.0 - _TALL) * 0.5, 0.0))
	_box(at + Vector3(0.0, _TALL + 0.4, _DEEP + 0.1), Vector3(_OPEN + 1.7, 0.9, 0.5), trim)
	_box(at + Vector3(0.0, 14.3, 0.0), Vector3(_OPEN + 17.4, 0.7, _DEEP * 2.0 + 1.4), trim)
	# The tower and its hat.
	_drum(at + Vector3(0.0, 24.0, 0.0), 7.4, 10.4, 19.0, white, 8).rotation.y = PI / 8.0
	_drum(at + Vector3(0.0, 33.8, 0.0), 8.4, 8.4, 0.8, trim, 8).rotation.y = PI / 8.0
	_drum(at + Vector3(0.0, 38.4, 0.0), 0.3, 8.8, 8.6, trim, 8).rotation.y = PI / 8.0
	_ball(at + Vector3(0.0, 43.0, 0.0), 1.0, white)
	for high: float in [22.0, 28.5]:
		var out := lerpf(10.4, 7.4, (high - 14.5) / 19.0) * cos(PI / 8.0)
		_box(at + Vector3(0.0, high, out), Vector3(3.4, 3.8, 0.5), wood)
		_box(at + Vector3(0.0, high, out + 0.1), Vector3(2.6, 3.0, 0.5), plain(Color(1.0, 0.9, 0.55), 0.4))
	# The blades.
	_drum(at + Vector3(0.0, _HUB, _OUT - 3.0), 0.8, 0.8, 7.0, wood, 12).rotation.x = PI * 0.5
	mill.rotor = Node3D.new()
	add_child(mill.rotor)
	mill.rotor.position = at + Vector3(0.0, _HUB, _OUT)
	_ball(Vector3(0.0, 0.0, 0.4), 1.5, trim, mill.rotor)
	for index: int in 4:
		var blade := Node3D.new()
		mill.rotor.add_child(blade)
		blade.rotation.z = index * PI * 0.5
		_box(Vector3(0.0, -_LONG * 0.5, 0.0), Vector3(0.7, _LONG, 0.5), wood, blade)
		_box(Vector3(1.0, -_LONG * 0.63, 0.05), Vector3(3.6, _LONG * 0.7, 0.2), trim if index % 2 == 0 else white, blade)
		for bar: int in 4:
			_box(Vector3(1.0, -_LONG * (0.34 + bar * 0.19), 0.1), Vector3(3.8, 0.3, 0.4), wood, blade)
	_mills.append(mill)


func _run(delta: float, toon: CharacterBody3D, free: bool) -> void:
	for index: int in _mills.size():
		var mill := _mills[index]
		if safe:
			# They stop with the opening clear.
			var rest := snappedf(mill.angle - PI * 0.25, PI * 0.5) + PI * 0.25
			mill.angle = lerpf(mill.angle, rest, 1.0 - exp(-delta * 2.0))
		else:
			mill.angle = TAU * fposmod(clock() / mill.turn, 1.0)
		mill.rotor.rotation.z = mill.angle
		# How far the nearest blade is from pointing straight down.
		var near := wrapf(mill.angle, -PI * 0.25, PI * 0.25)
		if not safe and signf(near) != signf(mill.last) and absf(near) < 0.4 and toon != null:
			if absf(to_local(toon.global_position).z - mill.at.z) < 45.0:
				_sound(_SWISH, mill.at + Vector3(0.0, 4.0, _OUT), -12.0, 1.5)
		mill.last = near
		if toon == null or not free or safe:
			continue
		var spot := to_local(toon.global_position) - mill.at
		if absf(spot.z - _OUT) > 1.7 or spot.y > 8.0 or spot.y < -1.0:
			continue
		var low := _HUB - spot.y - 2.0
		var off := wrapf(atan2(spot.x, low) - mill.angle, -PI * 0.25, PI * 0.25) * Vector2(spot.x, low).length()
		# The sail is wider on one side of its bar.
		if off > -1.7 and off < 3.6 and _hurt(_LAFF, "blade", 1.2):
			_sound(_HIT, spot + mill.at, 0.0, 0.7)
			_knock(Vector3(signf(mill.turn) * 0.5, 0.0, 1.0), 11.0)
