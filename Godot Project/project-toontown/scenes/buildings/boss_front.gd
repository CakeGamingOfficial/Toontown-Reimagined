extends Node3D

## What a mini-boss has put on the front of the shop it moved into. See boss_places.gd.

const _PLACES := preload("res://scenes/buildings/boss_places.gd")
const _TICKER := preload("res://scenes/cogs/ticking_arm.gd")
const _ARM := "res://assets/buildings/boss/metronome_roof_arm.glb"
const _BALL := "res://assets/buildings/boss/groundbreaker_ball.glb"
## Where the rope hangs from the crane, in the shop's own axes: X across, Y back, Z up.
const _ROPE_AT := Vector3(5.0, -8.0, 56.0)
const _LAMP_AT := Vector3(14.0, -4.6, 15.2)
## The giant metronome on the roof of the studio, and the red light over its door.
const _ARM_AT := Vector3(14.5, 0.75, 40.8)
const _RECORDING_AT := Vector3(15.0, -11.4, 12.3)
## The parts a Toon can't walk through, as [middle, size].
const _SOLID: Array = [
	[Vector3(-2.1, -5.7, 13.0), Vector3(5.6, 4.4, 26.0)],
	[Vector3(26.0, -7.6, 1.0), Vector3(5.6, 4.0, 2.4)],
]
const _STUDIO_SOLID: Array = [
	[Vector3(3.0, -7.4, 3.3), Vector3(3.8, 3.2, 6.6)],
	[Vector3(24.8, -7.0, 3.0), Vector3(6.4, 3.6, 6.0)],
	[Vector3(7.4, -9.6, 3.0), Vector3(1.4, 1.4, 6.0)],
]

var _ball: Node3D
var _glow: MeshInstance3D
var _red: MeshInstance3D
var _age := 0.0


## Dresses the shop up, once.
static func put_on(building: Node3D, id: String) -> void:
	if building == null or building.has_meta("boss_place"):
		return
	building.set_meta("boss_place", id)
	var front := (load("res://scenes/buildings/boss_front.gd") as GDScript).new() as Node3D
	front.name = "BossFront"
	building.add_child(front)
	front.call("_build", id)


func _build(id: String) -> void:
	_add(String(_PLACES.of(id)["front"]))
	if id == _PLACES.METRONOME:
		_build_studio()
	if id != _PLACES.GROUNDBREAKER:
		return
	_ball = _add(_BALL)
	if _ball != null:
		_ball.position = _ROPE_AT
	_glow = MeshInstance3D.new()
	var bulb := SphereMesh.new()
	bulb.radius = 1.7
	bulb.height = 3.4
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	light.albedo_color = Color(1.0, 0.5, 0.08, 0.35)
	bulb.material = light
	_glow.mesh = bulb
	_glow.position = _LAMP_AT
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glow)
	_block(_SOLID)


## The arm on the roof swings and ticks, and the recording light blinks.
func _build_studio() -> void:
	var arm := _TICKER.new()
	arm.name = "RoofArm"
	add_child(arm)
	arm.position = _ARM_AT
	arm.out = Vector3(0.0, -1.0, 0.0)
	arm.lean = -0.136
	arm.seconds = 1.2
	arm.add_voice(90.0, -4.0)
	arm.add_child((load(_ARM) as PackedScene).instantiate())
	_red = MeshInstance3D.new()
	var pane := BoxMesh.new()
	pane.size = Vector3(9.4, 0.5, 2.8)
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	light.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	light.albedo_color = Color(1.0, 0.12, 0.05, 0.4)
	pane.material = light
	_red.mesh = pane
	_red.position = _RECORDING_AT
	_red.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_red)
	_block(_STUDIO_SOLID)


func _block(rows: Array) -> void:
	var body := StaticBody3D.new()
	body.name = "BossFrontSolid"
	body.collision_mask = 0
	add_child(body)
	for row: Array in rows:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = row[1]
		shape.shape = box
		shape.position = row[0]
		body.add_child(shape)


func _add(path: String) -> Node3D:
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var model := packed.instantiate() as Node3D
	add_child(model)
	return model


func _process(delta: float) -> void:
	_age += delta
	if _ball != null:
		_ball.rotation = Vector3(0.05 * sin(_age * 0.9), 0.16 * sin(_age * 1.15), 0.0)
	if _glow != null:
		_glow.scale = Vector3.ONE * (0.55 + 0.45 * maxf(sin(_age * 4.2), 0.0))
	if _red != null:
		_red.visible = fmod(_age, 1.2) < 0.75
