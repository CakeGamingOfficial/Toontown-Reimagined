extends "res://scenes/cog_hq/new_room.gd"

## The Wire Factory's own room. The floor is made of metal panels with a current under
## them. A third of them flicker, then shock. Everyone sees the same ones light up. The
## rubber mat halfway is always safe.

const WAY_IN := Transform3D(Basis.IDENTITY, Vector3.ZERO)
const WAY_OUT := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -122.0))
const SPACE: Array = [[-30.0, -2.0, -122.0, 30.0, 32.0, 0.0]]
const HINT := "When a floor panel flickers, get off it before it shocks!"

const _SPARK := "res://assets/cog_hq/new_rooms/spark.png"
const _ZAP := preload("res://assets/cog_hq/audio/LB_laser_beam_on_2.ogg")

const _HALF := 30.0
const _HIGH := 30.0
const _START := -14.0
const _TILE := 10.0
const _COLUMNS := 6
const _ROWS_NEAR := 4
const _ROWS_FAR := 4
const _MAT := 10.0
const _LAFF := 6
## How long each third of the panels has, by version, and the parts of it.
const _TURN: Array[float] = [2.0, 1.8]
const _WARN := 0.9
const _SHOCK := 1.1


class Plate:
	var at := Vector3.ZERO
	var group := 0
	var paint: StandardMaterial3D
	var arcs: Node3D


var _panels: Array[Plate] = []
var _coils: Array[StandardMaterial3D] = []
var _last := -1


func _build() -> void:
	_skin("wall", "res://assets/cog_hq/hd/sellbot_factory_57.png", 9.0, Color(0.95, 1.05, 1.3))
	_skin("floor", "res://assets/cog_hq/hd/bossbot_ceo_20.png", 12.0, Color(0.75, 0.8, 0.95))
	var long := WAY_OUT.origin.z
	_door_wall("wall", _HALF * 2.0, _HIGH, Vector3(0.0, 0.0, -0.5))
	_door_wall("wall", _HALF * 2.0, _HIGH, Vector3(0.0, 0.0, long + 0.5))
	for way: float in [-1.0, 1.0]:
		_block("wall", Vector3(1.0, _HIGH, -long), Vector3(way * (_HALF + 0.5), _HIGH * 0.5, long * 0.5))
	_block("wall", Vector3(_HALF * 2.0, 1.0, -long), Vector3(0.0, _HIGH + 0.5, long * 0.5))
	_block("floor", Vector3(_HALF * 2.0, 1.0, -long), Vector3(0.0, -0.5, long * 0.5))
	for spot: float in [-7.0, -59.0, -115.0]:
		_lamp(Vector3(0.0, _HIGH - 1.0, spot))
	var spark := StandardMaterial3D.new()
	spark.albedo_texture = load(_SPARK) as Texture2D
	spark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark.cull_mode = BaseMaterial3D.CULL_DISABLED
	for row: int in _ROWS_NEAR + _ROWS_FAR:
		for column: int in _COLUMNS:
			_add_panel(row, column, spark)
	var middle := _START - _ROWS_NEAR * _TILE - _MAT * 0.5
	var rubber := _piece(BoxMesh.new(), plain(Color(0.09, 0.09, 0.1)), Vector3(0.0, 0.06, middle))
	(rubber.mesh as BoxMesh).size = Vector3(_HALF * 2.0, 0.14, _MAT)
	for way: float in [-1.0, 1.0]:
		var edge := _piece(BoxMesh.new(), plain(Color(0.93, 0.73, 0.1)), Vector3(0.0, 0.08, middle + way * (_MAT * 0.5 - 0.3)))
		(edge.mesh as BoxMesh).size = Vector3(_HALF * 2.0, 0.14, 0.6)
	var words := _words("RUBBER MAT - SAFE", Vector3(0.0, 0.18, middle + 1.2), 0.0, Vector2(26.0, 3.0), Color(1.0, 0.85, 0.3))
	words.rotation.x = -PI * 0.5
	_build_coils()


func _add_panel(row: int, column: int, spark: Material) -> void:
	var panel := Plate.new()
	var far := _MAT if row >= _ROWS_NEAR else 0.0
	panel.at = Vector3((column - (_COLUMNS - 1) * 0.5) * _TILE, 0.0, _START - (row + 0.5) * _TILE - far)
	panel.group = posmod(column + row if version == 0 else column * 2 + row, 3)
	panel.paint = plain(Color(0.34, 0.38, 0.46), 0.01)
	panel.paint.metallic_specular = 0.4
	var plate := _piece(BoxMesh.new(), panel.paint, panel.at + Vector3.UP * 0.04)
	(plate.mesh as BoxMesh).size = Vector3(_TILE - 0.6, 0.1, _TILE - 0.6)
	var bolt := plain(Color(0.2, 0.22, 0.27))
	for corner: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
		var stud := CylinderMesh.new()
		stud.top_radius = 0.35
		stud.bottom_radius = 0.35
		stud.height = 0.14
		stud.radial_segments = 8
		_piece(stud, bolt, panel.at + Vector3(corner.x * 4.0, 0.06, corner.y * 4.0))
	panel.arcs = Node3D.new()
	add_child(panel.arcs)
	panel.arcs.position = panel.at
	for index: int in 2:
		var card := QuadMesh.new()
		card.size = Vector2(_TILE - 1.0, 5.0)
		var arc := _piece(card, spark, Vector3.UP * 2.5, panel.arcs)
		arc.rotation.y = PI * (0.25 + 0.5 * index)
		arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	panel.arcs.visible = false
	_panels.append(panel)


## Tall coils along the walls, with a light on top that blinks with the floor.
func _build_coils() -> void:
	var copper := plain(Color(0.78, 0.42, 0.2))
	var dark := plain(Color(0.2, 0.22, 0.27))
	for index: int in 4:
		for way: float in [-1.0, 1.0]:
			var at := Vector3(way * (_HALF - 1.6), 0.0, -24.0 - index * 25.0)
			var post := CylinderMesh.new()
			post.top_radius = 0.7
			post.bottom_radius = 1.2
			post.height = 14.0
			_piece(post, dark, at + Vector3.UP * 7.0)
			for ring: int in 7:
				var loop := TorusMesh.new()
				loop.inner_radius = 0.7
				loop.outer_radius = 1.4
				loop.rings = 16
				loop.ring_segments = 8
				_piece(loop, copper, at + Vector3.UP * (3.5 + ring * 1.4))
			var glow := plain(Color(0.4, 0.8, 1.0), 0.6)
			var ball := SphereMesh.new()
			ball.radius = 1.4
			ball.height = 2.8
			_piece(ball, glow, at + Vector3.UP * 15.0)
			_solid(Vector3(2.4, 14.0, 2.4), at + Vector3.UP * 7.0)
			_coils.append(glow)
	var wire := plain(Color(0.08, 0.08, 0.1))
	for way: float in [-1.0, 1.0]:
		for high: float in [17.5, 19.0, 20.5]:
			var cable := CylinderMesh.new()
			cable.top_radius = 0.25
			cable.bottom_radius = 0.25
			cable.height = -WAY_OUT.origin.z - 2.0
			_piece(cable, wire, Vector3(way * (_HALF - 0.6), high, WAY_OUT.origin.z * 0.5)).rotation.x = PI * 0.5


## How far a third of the panels is: under 0 still, 0 to 1 flickering, over 1 shocking.
func state(group: int) -> float:
	if safe:
		return -1.0
	var turn := _TURN[version]
	var at := fposmod(clock() - group * turn, turn * 3.0)
	if at < _WARN:
		return at / _WARN
	return 1.0 + (at - _WARN) / _SHOCK if at < _WARN + _SHOCK else -1.0


func _run(_delta: float, toon: CharacterBody3D, free: bool) -> void:
	var states: Array[float] = [state(0), state(1), state(2)]
	var live := -1
	for group: int in 3:
		if states[group] >= 1.0:
			live = group
	if live != _last:
		_last = live
		if live >= 0 and toon != null and _here(toon):
			_sound(_ZAP, Vector3(0.0, 3.0, clampf(to_local(toon.global_position).z, WAY_OUT.origin.z, 0.0)), -12.0, 1.3)
	var flick := fmod(clock(), 0.16) < 0.08
	var shown := int(clock() * 16.0)
	for index: int in _panels.size():
		var panel := _panels[index]
		var now := states[panel.group]
		panel.arcs.visible = now >= 1.0
		if now >= 1.0:
			panel.arcs.rotation.y = posmod(shown * 5 + index * 3, 4) * PI * 0.5
			panel.paint.emission = Color(0.35, 0.75, 1.0)
			panel.paint.emission_energy_multiplier = 1.1
		elif now >= 0.0:
			panel.paint.emission = Color(1.0, 0.75, 0.1)
			panel.paint.emission_energy_multiplier = 0.9 if flick else 0.25
		else:
			panel.paint.emission_energy_multiplier = 0.0
	for glow: StandardMaterial3D in _coils:
		glow.emission_energy_multiplier = 0.1 if safe else (1.4 if live >= 0 and flick else 0.5)
	if toon == null or not free or live < 0 or states[live] < 1.12:
		return
	var spot := to_local(toon.global_position)
	if spot.y > 1.0:
		return
	for panel: Plate in _panels:
		if panel.group == live and absf(spot.x - panel.at.x) < _TILE * 0.5 - 0.7 and absf(spot.z - panel.at.z) < _TILE * 0.5 - 0.7:
			_hurt(_LAFF, "shock", 1.4)
			return
