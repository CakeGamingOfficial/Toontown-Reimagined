extends Node3D

## What a mini-boss has put on the front of the shop it moved into. See boss_places.gd.

const _PLACES := preload("res://scenes/buildings/boss_places.gd")
const _BATCH := preload("res://scenes/playgrounds/street_batch.gd")
const _TICKER := preload("res://scenes/cogs/ticking_arm.gd")
const _ARM := "res://assets/buildings/boss/metronome_roof_arm.glb"
const _THUMB := "res://assets/buildings/boss/critic_thumb.glb"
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
## The giant thumb over the sign of the theater, and what stands in front of it.
const _THUMB_AT := Vector3(7.6, 0.4, 56.2)
const _THEATER_SOLID: Array = [
	[Vector3(-4.8, -12.6, 5.0), Vector3(6.6, 6.0, 10.0)],
	[Vector3(23.2, -11.5, 2.4), Vector3(3.6, 2.2, 4.8)],
	[Vector3(0.4, -7.3, 15.0), Vector3(5.2, 5.2, 30.0)],
	[Vector3(29.6, -7.3, 15.0), Vector3(5.2, 5.2, 30.0)],
	[Vector3(7.2, -6.6, 6.0), Vector3(4.6, 3.6, 12.0)],
	[Vector3(22.8, -6.6, 6.0), Vector3(4.6, 3.6, 12.0)],
]
## What stands on the sidewalk in front of the insurance office, and its two pillars.
const _OFFICE_SOLID: Array = [
	[Vector3(2.3, -6.6, 2.6), Vector3(4.2, 3.4, 5.2)],
	[Vector3(10.0, -4.3, 3.5), Vector3(1.4, 1.4, 7.0)],
	[Vector3(6.9, -7.5, 2.4), Vector3(4.2, 2.8, 4.8)],
	[Vector3(28.6, -8.2, 2.4), Vector3(3.6, 5.0, 4.8)],
	[Vector3(1.8, -2.4, 12.0), Vector3(4.6, 4.6, 24.0)],
	[Vector3(28.2, -2.4, 12.0), Vector3(4.6, 4.6, 24.0)],
]
## The four columns of the court, the snowman, the board, and the jokes on ice.
const _COURT_SOLID: Array = [
	[Vector3(1.6, -6.4, 8.0), Vector3(3.4, 4.6, 16.0)],
	[Vector3(5.0, -7.2, 8.0), Vector3(2.0, 3.0, 16.0)],
	[Vector3(11.4, -7.2, 8.0), Vector3(2.0, 3.0, 16.0)],
	[Vector3(14.8, -6.4, 8.0), Vector3(3.4, 4.6, 16.0)],
	[Vector3(-3.7, -10.6, 3.0), Vector3(3.4, 3.4, 6.0)],
	[Vector3(20.6, -10.4, 2.7), Vector3(5.0, 2.4, 5.4)],
	[Vector3(24.6, -7.6, 3.4), Vector3(4.2, 4.2, 6.8)],
	[Vector3(-7.6, -7.9, 1.9), Vector3(3.8, 3.8, 3.8)],
]
## The Branch Manager's treehouse is a whole building, in the street's own axes with Y up. These are
## its roots, the things in front of it, the balcony the bucket hangs from, and his bird.
const _TREE_SOLID: Array = [
	[Vector3(-8.2, 3.0, 0.4), Vector3(8.6, 6.0, 5.4)],
	[Vector3(8.2, 3.0, 0.4), Vector3(8.6, 6.0, 5.4)],
	[Vector3(-3.8, 3.0, 0.9), Vector3(1.8, 6.0, 2.6)],
	[Vector3(3.8, 3.0, 0.9), Vector3(1.8, 6.0, 2.6)],
	[Vector3(-6.6, 2.4, 4.4), Vector3(4.6, 4.8, 0.9)],
	[Vector3(6.4, 2.5, 4.2), Vector3(2.8, 5.0, 2.0)],
]
## The Mastermind's barn: the hay and the sign on its left, his mailbox and the socket on its right,
## and the scarecrow that watches the street.
const _BARN_SOLID: Array = [
	[Vector3(-12.0, 1.7, 3.0), Vector3(8.0, 3.4, 3.4)],
	[Vector3(11.6, 1.8, 2.6), Vector3(3.6, 3.6, 3.0)],
	[Vector3(17.6, 3.5, 5.2), Vector3(2.6, 7.0, 2.2)],
]
const _CROW_AT := Vector3(17.6, 0.0, 5.2)
const _CROW_SIZE := 1.1
const _CLOUD_AT := Vector3(0.0, 40.0, -4.0)
const _MIND := "res://assets/buildings/boss/mastermind_%s.glb"
const _BUCKET_AT := Vector3(-10.6, 20.4, -1.6)
const _BIRD_AT := Vector3(3.4, 9.3, 1.25)
const _FOG := preload("res://scenes/battle/snow_show.gd")

var _thumb: Node3D
var _bucket: Node3D
var _bird: Node3D
var _crow_head: Node3D
var _cloud: Node3D
var _bolt: Node3D
var _ball: Node3D
var _glow: MeshInstance3D
var _red: MeshInstance3D
var _age := 0.0
## The shop this front stands in for, until the street stops drawing it.
var _shop: Node3D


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
	if String(_PLACES.of(id)["front"]) != "":
		_add(String(_PLACES.of(id)["front"]))
	if id == _PLACES.MANAGER:
		set_meta("no_solid", true)
		_bucket = _add("res://assets/buildings/boss/branch_bucket.glb")
		_bucket.position = _BUCKET_AT
		_bird = _add("res://assets/buildings/boss/branch_bird.glb")
		_bird.position = _BIRD_AT
		_bird.scale = Vector3.ONE * 0.62
		_block(_TREE_SOLID)
	if id == _PLACES.MASTERMIND:
		set_meta("no_solid", true)
		var crow := _add(_MIND % "crow")
		crow.position = _CROW_AT
		crow.rotation.y = -0.3
		crow.scale = Vector3.ONE * _CROW_SIZE
		_crow_head = _add(_MIND % "crow_head")
		_crow_head.reparent(crow, false)
		_crow_head.position = Vector3(0.0, 5.9, 0.05)
		_crow_head.scale = Vector3.ONE * 0.78
		_cloud = _add(_MIND % "cloud")
		_cloud.position = _CLOUD_AT
		_bolt = _add(_MIND % "bolt")
		_bolt.position = _CLOUD_AT + Vector3(0.0, -3.0, 2.0)
		_bolt.scale = Vector3(5.0, 5.4, 5.0)
		_block(_BARN_SOLID)
	if id == _PLACES.METRONOME:
		_build_studio()
	if id == _PLACES.AUDITOR:
		set_meta("no_solid", true)
		_shop = get_parent() as Node3D
		_cover_shop()
		_block(_OFFICE_SOLID)
	if id == _PLACES.LAWBOT:
		set_meta("no_solid", true)
		_shop = get_parent() as Node3D
		_cover_shop()
		_block(_COURT_SOLID)
		_add_fog()
	if id == _PLACES.CRITIC:
		# The street would merge this with the shop, and then both would go.
		set_meta("no_solid", true)
		_shop = get_parent() as Node3D
		_cover_shop()
		_thumb = _add(_THUMB)
		if _thumb != null:
			_thumb.position = _THUMB_AT
		_block(_THEATER_SOLID)
	if id != _PLACES.GROUNDBREAKER:
		return
	_ball = _add(_BALL)
	if _ball != null:
		_ball.position = _ROPE_AT
		# The street leaves these out when it merges the shop, so they can still move.
		_ball.set_meta("no_solid", true)
	_glow = MeshInstance3D.new()
	_glow.set_meta("no_solid", true)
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


## The new building stands where the shop was, so the shop is not drawn. Its door still works.
## The street draws all its shops as one, so this one has to come out of that first.
func _cover_shop() -> void:
	_BATCH.unfold(_shop)
	for part: Node in _shop.find_children("*", "GeometryInstance3D", true, false):
		if not is_ancestor_of(part):
			(part as GeometryInstance3D).layers = 0
	if _shop.has_meta("street_unfolded"):
		_shop = null


## The arm on the roof swings and ticks, and the recording light blinks.
func _build_studio() -> void:
	var arm := _TICKER.new()
	arm.name = "RoofArm"
	arm.set_meta("no_solid", true)
	add_child(arm)
	arm.position = _ARM_AT
	arm.out = Vector3(0.0, -1.0, 0.0)
	arm.lean = -0.136
	arm.seconds = 1.2
	arm.add_voice(90.0, -4.0)
	arm.add_child((load(_ARM) as PackedScene).instantiate())
	_red = MeshInstance3D.new()
	_red.set_meta("no_solid", true)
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


## Cold air comes out from under the door and rolls over the step.
func _add_fog() -> void:
	var fog := _FOG.flakes(26, 3.4, 0.2)
	fog.set_meta("no_solid", true)
	fog.one_shot = false
	fog.lifetime = 5.0
	fog.preprocess = 5.0
	fog.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fog.emission_box_extents = Vector3(2.4, 0.2, 0.1)
	fog.direction = Vector3(0.0, -1.0, 0.06)
	fog.spread = 24.0
	fog.initial_velocity_min = 0.8
	fog.initial_velocity_max = 1.7
	fog.position = Vector3(8.2, -3.4, 0.9)
	add_child(fog)
	fog.emitting = true


## The scarecrow turns its head to follow whoever is looking at it. Over the roof there is a storm
## that never goes anywhere.
func _watch_street(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var way := (_crow_head.get_parent() as Node3D).to_local(camera.global_position)
		_crow_head.rotation.y = lerp_angle(_crow_head.rotation.y, clampf(atan2(way.x, way.z), -1.5, 1.5), minf(delta * 2.5, 1.0))
		_crow_head.rotation.z = sin(_age * 0.9) * 0.05
	_cloud.rotation.y = sin(_age * 0.21) * 0.4
	_cloud.position = _CLOUD_AT + Vector3(sin(_age * 0.31) * 1.4, sin(_age * 0.7) * 0.5, 0.0)
	_cloud.scale = Vector3(15.0, 10.5, 12.0) * (1.0 + sin(_age * 1.3) * 0.02)
	var beat := fmod(_age, 5.2)
	_bolt.visible = beat < 0.09 or (beat > 0.17 and beat < 0.3)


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
	if _shop != null:
		_cover_shop()
	if _thumb != null:
		# Two quick jabs down, and then it waits.
		var beat := fmod(_age, 3.2)
		var jab := absf(sin(beat * PI * 2.0)) if beat < 1.0 else 0.0
		_thumb.position = _THUMB_AT + Vector3(0.0, 0.0, -jab * 1.6)
		_thumb.rotation.y = sin(_age * 1.3) * 0.04
	if _crow_head != null:
		_watch_street(delta)
	if _bucket != null:
		# Somebody down below pulls it up a little, and lets it go again.
		_bucket.position.y = _BUCKET_AT.y + sin(_age * 0.7) * 1.1
		_bucket.rotation = Vector3(0.05 * sin(_age * 1.1), _age * 0.25, 0.07 * sin(_age * 0.9))
	if _bird != null:
		var turn := fmod(_age, 5.0)
		_bird.rotation.y = 0.7 * (smoothstep(0.5, 0.7, turn) - smoothstep(2.0, 2.2, turn)) - 0.8 * (smoothstep(3.0, 3.2, turn) - smoothstep(4.2, 4.4, turn))
		_bird.position.y = _BIRD_AT.y + 0.22 * absf(sin(_age * 9.0)) * (1.0 - smoothstep(0.3, 0.45, turn))
	if _ball != null:
		_ball.rotation = Vector3(0.05 * sin(_age * 0.9), 0.16 * sin(_age * 1.15), 0.0)
	if _glow != null:
		_glow.scale = Vector3.ONE * (0.55 + 0.45 * maxf(sin(_age * 4.2), 0.0))
	if _red != null:
		_red.visible = fmod(_age, 1.2) < 0.75
