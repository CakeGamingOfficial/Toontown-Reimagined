extends Node3D

## What a mini-boss has put on the front of the shop it moved into. See boss_places.gd.

const _PLACES := preload("res://scenes/buildings/boss_places.gd")
const _BALL := "res://assets/buildings/boss/groundbreaker_ball.glb"
## Where the rope hangs from the crane, in the shop's own axes: X across, Y back, Z up.
const _ROPE_AT := Vector3(5.0, -8.0, 56.0)
const _LAMP_AT := Vector3(14.0, -4.6, 15.2)
## The parts a Toon can't walk through, as [middle, size].
const _SOLID: Array = [
	[Vector3(-2.1, -5.7, 13.0), Vector3(5.6, 4.4, 26.0)],
	[Vector3(26.0, -7.6, 1.0), Vector3(5.6, 4.0, 2.4)],
]

var _ball: Node3D
var _glow: MeshInstance3D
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
	var body := StaticBody3D.new()
	body.name = "BossFrontSolid"
	body.collision_mask = 0
	add_child(body)
	for row: Array in _SOLID:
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
