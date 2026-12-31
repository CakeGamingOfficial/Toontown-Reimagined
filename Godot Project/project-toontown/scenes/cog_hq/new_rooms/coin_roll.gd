extends "res://scenes/cog_hq/new_room.gd"

## The Coin Mint's own room. Giant coins drop out of a pipe, roll down a long ramp and go
## into a coin slot. Toons climb it from one gap in the wall to the next.

const WAY_IN := Transform3D(Basis.IDENTITY, Vector3.ZERO)
const WAY_OUT := Transform3D(Basis.IDENTITY, Vector3(0.0, 15.0, -165.0))
const SPACE: Array = [[-18.0, 0.0, -165.0, 18.0, 46.0, 0.0]]
const HELP := "%s stopped the coins!"
const HAZARD := true

const _FACE := "res://assets/cog_hq/new_rooms/coin_face.png"
const _EDGE := "res://assets/cog_hq/new_rooms/coin_edge.png"
const _CLANG := preload("res://assets/cog_hq/audio/CHQ_FACT_stomper_small.ogg")

const _HIGH := 46.0
const _HALF := 18.0
## Half the ramp. The gaps go from here to the wall.
const _LANE := 9.0
const _RISE := 15.0
const _FOOT := -24.0
const _TOP := -134.0
const _ROUND := 6.5
const _FALL := 0.7
const _DROP := 9.0
const _SINK := 0.6
const _HURT := 5
const _GAP := 9.0
## Where the gaps are, from the bottom up: which side, and how far along.
const _GAPS: Array = [
	[[-1.0, -40.0], [1.0, -59.0], [-1.0, -78.0], [1.0, -97.0], [-1.0, -116.0]],
	[[1.0, -44.0], [-1.0, -44.0], [1.0, -79.0], [-1.0, -79.0], [1.0, -113.0], [-1.0, -113.0]],
]
## The first way: a row of coins as wide as the ramp. The second: two coins at a time,
## and one lane is always open.
const _WIDTH: Array[float] = [16.0, 5.2]
const _IN_A_ROW: Array[int] = [4, 1]
const _BETWEEN := 1.0
const _EVERY: Array[float] = [5.0, 3.0]
const _SPEED: Array[float] = [24.0, 20.0]
const _LANES: Array[float] = [-5.9, 0.0, 5.9]


class Coin:
	var root: Node3D
	var wheel: Node3D
	var turn := -1
	var lane := 0


var _coins: Array[Coin] = []
var _stop_at := -1


func _build() -> void:
	_skin("wall", "res://assets/cog_hq/mint/hd/room_0_1.png", 15.0, Color(1.5, 1.35, 1.1))
	_skin("floor", "res://assets/cog_hq/hd/bossbot_ceo_20.png", 15.0)
	_skin("ramp", "res://assets/cog_hq/hd/sellbot_factory_32.png", 10.0, Color(1.3, 1.15, 0.95))
	_skin("side", "res://assets/cog_hq/hd/sellbot_factory_8.png", 10.0, Color(1.6, 1.35, 1.05))
	var long := WAY_OUT.origin.z
	_door_wall("wall", _HALF * 2.0, _HIGH, Vector3(0.0, 0.0, -0.5))
	_door_wall("wall", _HALF * 2.0, _HIGH, Vector3(0.0, 0.0, long + 0.5), _RISE)
	for way: float in [-1.0, 1.0]:
		_block("wall", Vector3(1.0, _HIGH, -long), Vector3(way * (_HALF + 0.5), _HIGH * 0.5, long * 0.5))
	_block("wall", Vector3(_HALF * 2.0, 1.0, -long), Vector3(0.0, _HIGH + 0.5, long * 0.5))
	_block("floor", Vector3(_HALF * 2.0, 2.0, -_FOOT), Vector3(0.0, -1.0, _FOOT * 0.5))
	_block("floor", Vector3(_HALF * 2.0, 2.0, _TOP - long), Vector3(0.0, _RISE - 1.0, (_TOP + long) * 0.5))
	var slope := Vector3(0.0, _RISE, _TOP - _FOOT)
	var tilt := Basis(Vector3.RIGHT, atan2(_RISE, _FOOT - _TOP))
	_block("ramp", Vector3(_HALF * 2.0, 2.0, slope.length()), Vector3(0.0, 0.0, _FOOT) + slope * 0.5 - tilt.y, true, tilt)
	_build_sides()
	_build_pipe(tilt)
	for spot: float in [-12.0, -45.0, -78.0, -111.0, -150.0]:
		_lamp(Vector3(0.0, _HIGH - 1.0, spot))
	var count := ceili((_FALL + slope.length() / _SPEED[version] + _SINK) / _EVERY[version]) + 1
	for index: int in count * (1 if version == 0 else 2):
		_coins.append(_make_coin())


## The walls beside the ramp, with a lit gap wherever a Toon can step out of the way.
func _build_sides() -> void:
	var deep := _HALF - _LANE
	for way: float in [-1.0, 1.0]:
		var from := _FOOT
		for gap: Array in _GAPS[version]:
			if gap[0] != way:
				continue
			var middle := float(gap[1])
			_side(way, from, middle + _GAP * 0.5, deep)
			from = middle - _GAP * 0.5
			var floor_high := _ramp_high(middle)
			var light := _piece(BoxMesh.new(), plain(Color(1.0, 0.82, 0.35), 1.2), Vector3(way * (_HALF - 0.1), floor_high + 9.0, middle))
			(light.mesh as BoxMesh).size = Vector3(0.3, 1.2, _GAP - 2.0)
			# Green posts and an arrow show the way in from down the ramp.
			var green := plain(Color(0.2, 1.0, 0.35), 0.9)
			for edge: float in [-1.0, 1.0]:
				var post := _piece(BoxMesh.new(), green, Vector3(way * _LANE, _ramp_high(middle + edge * _GAP * 0.5) + 5.5, middle + edge * _GAP * 0.5))
				(post.mesh as BoxMesh).size = Vector3(0.7, 11.0, 0.7)
			_arrow(Vector3(way * (_LANE - 1.6), floor_high + 16.5, middle + _GAP * 0.5), way, green)
			var mat := _piece(BoxMesh.new(), plain(Color(0.25, 0.85, 0.35), 0.5), Vector3(way * (_LANE + deep * 0.5), floor_high + 0.03, middle))
			(mat.mesh as BoxMesh).size = Vector3(deep - 2.0, 0.08, _GAP - 2.0)
			mat.rotation.x = atan2(_RISE, _FOOT - _TOP)
		_side(way, from, _TOP, deep)


func _arrow(at: Vector3, way: float, paint: Material) -> void:
	var head := PrismMesh.new()
	head.size = Vector3(3.6, 2.4, 0.4)
	_piece(head, paint, at + Vector3(way * 1.4, 0.0, 0.0)).rotation.z = -way * PI * 0.5
	var tail := _piece(BoxMesh.new(), paint, at - Vector3(way * 1.0, 0.0, 0.0))
	(tail.mesh as BoxMesh).size = Vector3(2.6, 1.4, 0.4)


func _side(way: float, from: float, to: float, deep: float) -> void:
	var tall := _ramp_high(to) + 13.0
	_block("side", Vector3(deep, tall, from - to), Vector3(way * (_LANE + deep * 0.5), tall * 0.5, (from + to) * 0.5))


## The coins fall out of this one, and go into the slot at the bottom.
func _build_pipe(tilt: Basis) -> void:
	var metal := plain(Color(0.62, 0.45, 0.2))
	var dark := plain(Color(0.03, 0.03, 0.04))
	var mouth := _RISE + _ROUND * 2.0 + _DROP - 3.0
	var pipe := _piece(BoxMesh.new(), metal, Vector3(0.0, (mouth + _HIGH) * 0.5, _TOP))
	(pipe.mesh as BoxMesh).size = Vector3(_LANE * 2.0 + 2.0, _HIGH - mouth, _ROUND * 2.0 + 3.0)
	var lip := _piece(BoxMesh.new(), plain(Color(0.85, 0.66, 0.28)), Vector3(0.0, mouth + 0.6, _TOP))
	(lip.mesh as BoxMesh).size = Vector3(_LANE * 2.0 + 3.4, 1.4, _ROUND * 2.0 + 4.4)
	var hole := _piece(BoxMesh.new(), dark, Vector3(0.0, mouth - 0.1, _TOP))
	(hole.mesh as BoxMesh).size = Vector3(_LANE * 2.0, 0.2, _ROUND * 2.0 + 1.0)
	var foot := Vector3(0.0, 0.06, _FOOT + 1.2)
	var rim := _piece(BoxMesh.new(), plain(Color(0.85, 0.66, 0.28)), foot)
	(rim.mesh as BoxMesh).size = Vector3(_LANE * 2.0, 0.1, 5.0)
	var slot := _piece(BoxMesh.new(), dark, foot + Vector3.UP * 0.04)
	(slot.mesh as BoxMesh).size = Vector3(_LANE * 2.0 - 1.4, 0.1, 3.2)
	# Two rails show where the coins roll.
	for way: float in [-1.0, 1.0]:
		var rail := _piece(BoxMesh.new(), plain(Color(0.85, 0.66, 0.28)), Vector3(way * (_LANE - 0.4), _RISE * 0.5 + 0.05, (_FOOT + _TOP) * 0.5))
		(rail.mesh as BoxMesh).size = Vector3(0.5, 0.1, Vector2(_RISE, _FOOT - _TOP).length())
		rail.basis = tilt


func _make_coin() -> Coin:
	var coin := Coin.new()
	coin.root = Node3D.new()
	add_child(coin.root)
	coin.wheel = Node3D.new()
	coin.root.add_child(coin.wheel)
	var count := _IN_A_ROW[version]
	var wide := (_WIDTH[version] - _BETWEEN * (count - 1)) / count
	for index: int in count:
		var one := Node3D.new()
		coin.wheel.add_child(one)
		one.position.x = (index - (count - 1) * 0.5) * (wide + _BETWEEN)
		one.rotation.x = index * 1.3
		_dress(one, wide)
	coin.root.visible = false
	return coin


func _dress(onto: Node3D, wide: float) -> void:
	var rim := CylinderMesh.new()
	rim.top_radius = _ROUND
	rim.bottom_radius = _ROUND
	rim.height = wide
	rim.radial_segments = 40
	rim.cap_top = false
	rim.cap_bottom = false
	var edge := StandardMaterial3D.new()
	edge.albedo_texture = load(_EDGE) as Texture2D
	edge.uv1_scale = Vector3(10.0, 1.0, 1.0)
	edge.roughness = 0.6
	_piece(rim, edge, Vector3.ZERO, onto).rotation.z = PI * 0.5
	for way: float in [-1.0, 1.0]:
		_piece(_disc(), _face_paint(), Vector3(way * wide * 0.5, 0.0, 0.0), onto).rotation.y = way * PI * 0.5


static func _face_paint() -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(_FACE) as Texture2D
	paint.roughness = 0.6
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint


## A round face with the whole picture on it.
static func _disc() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 40
	for index: int in sides:
		for angle: float in [-1.0, float(index + 1) / sides * TAU, float(index) / sides * TAU]:
			var spot := Vector2.ZERO if angle < 0.0 else Vector2.from_angle(angle)
			tool.set_normal(Vector3.BACK)
			tool.set_uv(Vector2(0.5 + spot.x * 0.5, 0.5 - spot.y * 0.5))
			tool.add_vertex(Vector3(spot.x, spot.y, 0.0) * _ROUND)
	return tool.commit()


func _ramp_high(z: float) -> float:
	return clampf((_FOOT - z) / (_FOOT - _TOP), 0.0, 1.0) * _RISE


func shut(quiet: bool) -> void:
	super(quiet)
	# The ones that are already rolling go on to the slot, and hurt nobody.
	_stop_at = -1 if quiet else floori(clock() / _EVERY[version])


func _run(_delta: float, toon: CharacterBody3D, free: bool) -> void:
	var every := _EVERY[version]
	var newest := floori(clock() / every)
	var rows := _coins.size() / (1 if version == 0 else 2)
	var spot := to_local(toon.global_position) + Vector3.UP * 1.5 if toon != null else Vector3.ZERO
	for back: int in rows:
		var turn := newest - back
		var held := posmod(turn, rows)
		var age := clock() - turn * every
		if version == 0:
			_roll(_coins[held], turn, age, 0.0, spot, free)
		else:
			# One lane stays open.
			var open := posmod(hash(posmod(turn, 1200)), 3)
			for pick: int in 2:
				_roll(_coins[held * 2 + pick], turn, age, _LANES[(open + 1 + pick) % 3], spot, free)


func _roll(coin: Coin, turn: int, age: float, lane: float, toon: Vector3, free: bool) -> void:
	var slope := Vector2(_FOOT - _TOP, _RISE)
	var speed := _SPEED[version]
	var far := (age - _FALL) * speed
	var left := age - _FALL - slope.length() / speed
	var gone := left > _SINK or (safe and turn > _stop_at)
	coin.root.visible = not gone
	if gone:
		return
	if coin.turn != turn:
		coin.turn = turn
		coin.lane = 0
	var up := Vector3(0.0, slope.x, slope.y).normalized()
	var at := Vector3(lane, _RISE + _ROUND, _TOP)
	if age < _FALL:
		at.y += _DROP * (1.0 - pow(age / _FALL, 2.0))
	else:
		if coin.lane == 0:
			coin.lane = 1
			_sound(_CLANG, at, -6.0, 1.5)
		var along := clampf(far / slope.length(), 0.0, 1.0)
		at = Vector3(lane, _RISE * (1.0 - along), _TOP + slope.x * along) + up * _ROUND
		if left > 0.0:
			at.y -= (_ROUND * 2.0 + 1.0) * left / _SINK
	coin.root.position = at
	coin.wheel.rotation.x = maxf(far, 0.0) / _ROUND
	if not free or safe or left > _SINK * 0.5:
		return
	if absf(toon.x - at.x) > _WIDTH[version] * 0.5 + 0.8 or Vector2(toon.y - at.y, toon.z - at.z).length() > _ROUND + 0.8:
		return
	if _hurt(_HURT, "coin"):
		_knock(Vector3(0.0, -slope.y, slope.x), 14.0)
