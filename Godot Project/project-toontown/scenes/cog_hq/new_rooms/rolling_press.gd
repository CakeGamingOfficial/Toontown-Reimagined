extends "res://scenes/cog_hq/new_room.gd"

## The Dollar Mint's own room. A long sheet of paper runs under three printing rollers.
## Toons ride it, step off beside each roller, and get back on behind it. Anyone who
## falls off lands in ink, and every platform has a ramp out of it.

const WAY_IN := Transform3D(Basis.IDENTITY, Vector3.ZERO)
const WAY_OUT := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -165.0))
const SPACE: Array = [[-20.0, -5.0, -165.0, 20.0, 30.0, 0.0]]
const HELP := "%s stopped the press!"
const HAZARD := true

const _THUD := preload("res://assets/cog_hq/audio/CHQ_FACT_stomper_med.ogg")
const _SPLASH := preload("res://assets/cog_hq/audio/LB_evidence_hit.ogg")
const _BILLS := "res://assets/cog_hq/new_rooms/bills_%d.png"

const _HALF := 20.0
const _HIGH := 30.0
const _START := -16.0
const _END := -149.0
const _BELT := 6.0
const _DEEP := 4.0
const _ROUND := 5.0
const _HURT := 6
const _INK_WAIT := 2.5
const _LIFT := 13.0
const _LIFT_TIME := 1.2
## Where the rollers are, and the side with a platform to step onto.
const _ROLLERS: Array = [
	[[-1.0, -48.0], [1.0, -83.0], [-1.0, -118.0]],
	[[1.0, -44.0], [1.0, -76.0], [-1.0, -112.0]],
]
## How fast the paper goes. The second way it runs back toward the Toons.
const _SPEED: Array[float] = [10.0, -9.0]
const _BEFORE := 13.0
const _AFTER := 11.0
const _RAMP := 9.0


class Roller:
	var root: AnimatableBody3D
	var drum: Node3D
	var at := 0.0


var _rollers: Array[Roller] = []
var _paper: Array[StandardMaterial3D] = []
var _lifted := 0.0
var _ink_wait := 0.0


func _build() -> void:
	_skin("wall", "res://assets/cog_hq/mint/hd/room_0_1.png", 15.0, Color(1.15, 1.45, 1.2))
	_skin("floor", "res://assets/cog_hq/hd/bossbot_ceo_20.png", 15.0)
	_skin("side", "res://assets/cog_hq/hd/sellbot_factory_8.png", 10.0, Color(1.1, 1.3, 1.1))
	var long := WAY_OUT.origin.z
	_door_wall("wall", _HALF * 2.0, _HIGH, Vector3(0.0, 0.0, -0.5))
	_door_wall("wall", _HALF * 2.0, _HIGH, Vector3(0.0, 0.0, long + 0.5))
	for way: float in [-1.0, 1.0]:
		_block("wall", Vector3(1.0, _HIGH + _DEEP + 1.0, -long), Vector3(way * (_HALF + 0.5), (_HIGH - _DEEP - 1.0) * 0.5, long * 0.5))
	_block("wall", Vector3(_HALF * 2.0, 1.0, -long), Vector3(0.0, _HIGH + 0.5, long * 0.5))
	_block("floor", Vector3(_HALF * 2.0, _DEEP + 1.0, -_START), Vector3(0.0, -(_DEEP + 1.0) * 0.5, _START * 0.5))
	_block("floor", Vector3(_HALF * 2.0, _DEEP + 1.0, _END - long), Vector3(0.0, -(_DEEP + 1.0) * 0.5, (_END + long) * 0.5))
	_solid(Vector3(_HALF * 2.0, 1.0, _START - _END), Vector3(0.0, -_DEEP - 0.5, (_START + _END) * 0.5))
	var ink := plain(Color(0.05, 0.09, 0.2))
	ink.roughness = 0.12
	ink.metallic_specular = 0.8
	var pool := _piece(BoxMesh.new(), ink, Vector3(0.0, -_DEEP - 0.4, (_START + _END) * 0.5))
	(pool.mesh as BoxMesh).size = Vector3(_HALF * 2.0, 1.0, _START - _END)
	_lay_paper()
	for row: Array in _ROLLERS[version]:
		_platform(row[0], row[1])
		_rollers.append(_make_roller(row[1]))
	for way: float in [-1.0, 1.0]:
		_ramp(way, _END)
	for spot: float in [-12.0, -45.0, -80.0, -115.0, -150.0]:
		_lamp(Vector3(0.0, _HIGH - 1.0, spot))


## The paper is blank at first. Every roller prints a little more on it.
func _lay_paper() -> void:
	_block("side", Vector3(_BELT * 2.0, _DEEP, _START - _END), Vector3(0.0, -_DEEP * 0.5 - 0.05, (_START + _END) * 0.5))
	var edges: Array[float] = [_START]
	for row: Array in _ROLLERS[version]:
		edges.append(row[1])
	edges.append(_END)
	var stages := edges.size() - 1
	for index: int in stages:
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = load(_BILLS % (index if version == 0 else stages - 1 - index)) as Texture2D
		paint.roughness = 1.0
		_paper.append(paint)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for corner: Vector2 in [Vector2(-1, 0), Vector2(1, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(-1, 1), Vector2(1, 1)]:
			var z := lerpf(edges[index], edges[index + 1], corner.y)
			tool.set_normal(Vector3.UP)
			# One sheet of bills is as wide as the belt.
			tool.set_uv(Vector2(corner.x * 0.5 + 0.5, z / (_BELT * 2.0)))
			tool.add_vertex(Vector3(corner.x * _BELT, 0.03, z))
		_piece(tool.commit(), paint, Vector3.ZERO).name = "Paper%d" % index
	for way: float in [-1.0, 1.0]:
		var strip := _piece(BoxMesh.new(), plain(Color(0.25, 0.27, 0.28)), Vector3(way * _BELT, -0.05, (_START + _END) * 0.5))
		(strip.mesh as BoxMesh).size = Vector3(0.5, 0.2, _START - _END)


func _platform(way: float, at: float) -> void:
	var wide := _HALF - _BELT
	_block("floor", Vector3(wide, _DEEP, _BEFORE + _AFTER), Vector3(way * (_BELT + wide * 0.5), -_DEEP * 0.5, at + (_BEFORE - _AFTER) * 0.5))
	_ramp(way, at + _BEFORE)
	var green := plain(Color(0.2, 1.0, 0.35), 0.9)
	for along: float in [_BEFORE - 0.6, -_AFTER + 0.6]:
		var line := _piece(BoxMesh.new(), green, Vector3(way * (_BELT + wide * 0.5), 0.05, at + along))
		(line.mesh as BoxMesh).size = Vector3(wide - 1.0, 0.1, 0.6)
	var the_sign := _arrow(Vector3(way * (_BELT + 4.0), 12.0, at + 4.0), way, green)
	the_sign.name = "Arrow"


## Out of the ink, up to an edge at `at`.
func _ramp(way: float, at: float) -> void:
	var wide := _HALF - _BELT
	var slope := Vector3(0.0, _DEEP, -_RAMP)
	var tilt := Basis(Vector3.RIGHT, atan2(_DEEP, _RAMP))
	_block("side", Vector3(wide, 1.0, slope.length() + 0.4), Vector3(way * (_BELT + wide * 0.5), -_DEEP * 0.5, at + _RAMP * 0.5) - tilt.y * 0.5, true, tilt)


func _arrow(at: Vector3, way: float, paint: Material) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.position = at
	var head := PrismMesh.new()
	head.size = Vector3(3.6, 2.4, 0.4)
	_piece(head, paint, Vector3(way * 1.4, 0.0, 0.0), root).rotation.z = -way * PI * 0.5
	var tail := _piece(BoxMesh.new(), paint, Vector3(-way * 1.0, 0.0, 0.0), root)
	(tail.mesh as BoxMesh).size = Vector3(2.6, 1.4, 0.4)
	return root


func _make_roller(at: float) -> Roller:
	var roller := Roller.new()
	roller.at = at
	roller.root = _mover(Vector3(_BELT * 2.0 + 2.0, 16.0, 6.0), Vector3(0.0, 8.1, at))
	roller.drum = Node3D.new()
	roller.root.add_child(roller.drum)
	roller.drum.position.y = _ROUND - 8.0
	var tube := CylinderMesh.new()
	tube.top_radius = _ROUND
	tube.bottom_radius = _ROUND
	tube.height = _BELT * 2.0 + 0.4
	tube.radial_segments = 36
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = load(_BILLS % 3) as Texture2D
	skin.albedo_color = Color(0.45, 0.62, 0.55)
	skin.uv1_scale = Vector3(4.0, 2.0, 1.0)
	skin.roughness = 0.4
	_piece(tube, skin, Vector3.ZERO, roller.drum).rotation.z = PI * 0.5
	var metal := plain(Color(0.3, 0.33, 0.34))
	var warn := plain(Color(1.0, 0.75, 0.1), 0.3)
	for way: float in [-1.0, 1.0]:
		var arm := _piece(BoxMesh.new(), metal, Vector3(way * (_BELT + 0.65), 0.4, 0.0), roller.root)
		(arm.mesh as BoxMesh).size = Vector3(0.7, 15.0, 3.0)
		var cap := CylinderMesh.new()
		cap.top_radius = 1.6
		cap.bottom_radius = 1.6
		cap.height = 0.5
		_piece(cap, warn, Vector3(way * (_BELT + 1.15), _ROUND - 8.0, 0.0), roller.root).rotation.z = PI * 0.5
	var beam := _piece(BoxMesh.new(), metal, Vector3(0.0, 7.0, 0.0), roller.root)
	(beam.mesh as BoxMesh).size = Vector3(_BELT * 2.0 + 2.0, 3.0, 4.0)
	var band := _piece(BoxMesh.new(), warn, Vector3(0.0, 6.9, 0.0), roller.root)
	(band.mesh as BoxMesh).size = Vector3(_BELT * 2.0 + 0.4, 1.0, 4.2)
	return roller


func shut(quiet: bool) -> void:
	super(quiet)
	_lifted = 1.0 if quiet else 0.0
	if not quiet:
		for roller: Roller in _rollers:
			_sound(_THUD, Vector3(0.0, 8.0, roller.at), -4.0, 0.8)


func _run(delta: float, toon: CharacterBody3D, free: bool) -> void:
	if safe:
		_lifted = minf(_lifted + delta / _LIFT_TIME, 1.0)
	for roller: Roller in _rollers:
		roller.root.position.y = 8.1 + _LIFT * smoothstep(0.0, 1.0, _lifted)
	if not safe:
		var speed := _SPEED[version]
		for paint: StandardMaterial3D in _paper:
			paint.uv1_offset.y = fposmod(clock() * speed / (_BELT * 2.0), 1.0)
		for roller: Roller in _rollers:
			roller.drum.rotation.x = -fposmod(clock() * speed / _ROUND, TAU)
	_ink_wait = maxf(_ink_wait - delta, 0.0)
	if not free or safe:
		return
	var spot := to_local(toon.global_position)
	if spot.z > _START or spot.z < _END:
		return
	if spot.y < -_DEEP + 1.0 and absf(spot.x) > _BELT:
		if _ink_wait <= 0.0:
			_ink_wait = _INK_WAIT
			_sound(_SPLASH, spot, -4.0, 0.7)
			_hurt(_HURT, "ink", 0.5)
		return
	if absf(spot.x) < _BELT and spot.y < 0.8 and spot.y > -1.0:
		_drift(toon, Vector3(0.0, 0.0, -_SPEED[version] * delta))
	if absf(spot.x) > _BELT + 0.6:
		return
	for roller: Roller in _rollers:
		if absf(spot.z - roller.at) < 4.9 and spot.y < 14.0 and _hurt(_HURT, "roller", 0.8):
			_sound(_THUD, Vector3(0.0, 1.0, roller.at), -4.0, 1.3)
			# Away from the side the Toon came from.
			_knock(Vector3(0.0, 0.0, signf(spot.z - roller.at)), 13.0)
