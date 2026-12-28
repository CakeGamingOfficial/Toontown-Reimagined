extends Node3D

## Tom shows off the first two gags over his counter, then tosses each one to the new toon.

const _STAGE := preload("res://scenes/interiors/tutorial_stage.gd")
const _SFX := "res://assets/audio/sfx/"
const _START := Vector3(0.9, 0.02, -11.0)
const _STAND := Vector3(0.9, 0.02, -16.0)
# Over the counter, between the two of them.
const _SHOW := Vector3(0.6, 3.7, -18.1)
const _SPARK := Color(1.0, 0.88, 0.4)
const _WATER := Color(0.3, 0.62, 1.0)

var _host: Node3D
var _tom: ToonActor
var _toon: ToonActor
var _camera: Camera3D
var _walking := false
var _prop: Node3D
var _spinning := false
var _glow: MeshInstance3D
var _clock := 0.0
static var _dot: GradientTexture2D


func setup(host: Node3D, tom: ToonActor, camera: Camera3D) -> void:
	_host = host
	_tom = tom
	_camera = camera
	_toon = host.call("local_toon") as ToonActor
	_glow = MeshInstance3D.new()
	var card := QuadMesh.new()
	card.size = Vector2(2.9, 2.9)
	_glow.mesh = card
	_glow.material_override = _shine(Color(1.0, 0.95, 0.65, 0.85))
	_glow.visible = false
	add_child(_glow)


## The new toon comes up to the counter.
func walk_up() -> void:
	_host.call("set_cutscene", true, false)
	_STAGE.cut(_camera, Vector3(-9.6, 5.2, -14.2), Vector3(1.4, 2.7, -17.8), 54.0)
	_STAGE.glide(self, _camera, Vector3(-8.4, 4.7, -16.4), Vector3(1.4, 3.0, -19.2), 2.6, 52.0)
	_toon.visible = true
	_walking = true
	var walk := create_tween()
	walk.tween_method(func(at: Vector3) -> void: _host.call("place_player", at, 0.0), _START, _STAND, 0.9)
	await walk.finished
	_walking = false


## Out of his hand and up over the counter, where it turns around for everyone to see.
func present(prop: Node3D, in_hand: float, shown: float) -> void:
	_prop = prop
	prop.scale = Vector3.ONE * 0.01
	var grow := create_tween()
	grow.tween_property(prop, "scale", Vector3.ONE * in_hand, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ToonGui.play_sfx(self, _SFX + "sparkly.ogg")
	await _tom_does("rstart", 1.6)
	_tom.play_gesture("rhand", 1.0, true)
	await _wait(0.25)
	var held := prop.global_transform
	prop.reparent(_host)
	prop.global_transform = held
	var lift := create_tween()
	lift.tween_method(_carry.bind(prop, held, _upright(_SHOW, shown)), 0.0, 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await lift.finished
	_spinning = true
	_clock = 0.0
	_glow.global_position = _SHOW
	_glow.visible = true
	_glow.scale = Vector3.ONE * 0.2
	create_tween().tween_property(_glow, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_burst(_SHOW, _SPARK, 22, Vector3.UP, 180.0, 4.0, 3.0)
	ToonGui.play_sfx(self, _SFX + "threeSparkles.ogg")


## The flower squirts over the counter.
func squirt() -> void:
	for spurt: int in 2:
		_burst(_SHOW + Vector3(0.0, 0.5, 0.0), _WATER, 60, Vector3(0.0, 1.0, 0.3), 14.0, 5.0, 11.0)
		ToonGui.play_sfx(self, _SFX + "AA_squirt_seltzer_miss.ogg")
		_bounce(1.2)
		await _wait(0.45)
	await _wait(0.35)


## The cupcake goes up, turns over and comes back down.
func toss() -> void:
	_spinning = false
	ToonGui.play_sfx(self, _SFX + "AA_pie_throw_only.ogg")
	var from := _prop.global_transform
	var up := create_tween()
	up.tween_method(func(along: float) -> void:
		if is_instance_valid(_prop):
			var turn := Basis(Vector3(1.0, 0.0, 0.0), along * TAU * 2.0)
			_prop.global_transform = Transform3D(turn * from.basis, from.origin + Vector3.UP * 2.6 * 4.0 * along * (1.0 - along))
	, 0.0, 1.0, 0.9)
	await up.finished
	_bounce(1.25)
	_burst(_SHOW, _SPARK, 12, Vector3.UP, 180.0, 3.0, 3.0)
	await _wait(0.3)


## Across the counter to the toon, who is glad to have it. `caught` is told where it was caught.
func give(cheer: String, caught: Callable) -> void:
	_spinning = false
	create_tween().tween_property(_glow, "scale", Vector3.ONE * 0.01, 0.2)
	var from := _prop.global_transform
	var to := _toon.global_position + Vector3(0.0, _toon.clamped_height() * 0.55, -0.9)
	var fly := create_tween()
	fly.tween_method(func(along: float) -> void:
		if is_instance_valid(_prop):
			var at := from.origin.lerp(to, along) + Vector3.UP * 1.4 * 4.0 * along * (1.0 - along)
			var small := lerpf(1.0, 0.3, along * along)
			_prop.global_transform = Transform3D((Basis(Vector3.UP, along * TAU) * from.basis).scaled(Vector3.ONE * small), at)
	, 0.0, 1.0, 0.6)
	await fly.finished
	_glow.visible = false
	if is_instance_valid(_prop):
		_prop.queue_free()
	_prop = null
	_burst(to, _SPARK, 26, Vector3.UP, 180.0, 5.0, 4.0)
	ToonGui.play_sfx(self, _SFX + "SZ_DD_treasure.ogg")
	caught.call(to)
	_toon.play_gesture(cheer, 1.0, false)
	await _tom_does("rstart", -1.6)
	_tom.clear_gesture()
	await _until_done(_toon, 1.6)
	_toon.clear_gesture()


func _process(delta: float) -> void:
	if is_instance_valid(_toon) and _toon.visible:
		_toon.set_locomotion(12.0 if _walking else 0.0, false, false, delta)
	_clock += delta
	if _spinning and is_instance_valid(_prop):
		_prop.global_basis = Basis(Vector3.UP, delta * 2.2) * _prop.global_basis
		_prop.global_position = _SHOW + Vector3.UP * 0.12 * sin(_clock * 3.0)


func _tom_does(suffix: String, rate: float) -> void:
	_tom.play_gesture(suffix, rate, false)
	await _until_done(_tom, 2.0)


func _until_done(actor: ToonActor, at_most: float) -> void:
	var left := at_most
	while left > 0.0 and is_instance_valid(actor) and not actor.gesture_finished():
		await get_tree().process_frame
		left -= get_process_delta_time()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _bounce(peak: float) -> void:
	if not is_instance_valid(_prop):
		return
	var model := _prop.get_child(0) as Node3D
	if model == null:
		return
	var hop := create_tween()
	hop.tween_property(model, "scale", Vector3.ONE * peak, 0.1)
	hop.tween_property(model, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The gag models are stood on end, the way the original game keeps them.
func _upright(at: Vector3, amount: float) -> Transform3D:
	var stood := Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0))
	return Transform3D(Basis(Vector3.BACK, 0.3) * Basis(Vector3.UP, -PI * 0.5) * stood * Basis.from_scale(Vector3.ONE * amount), at)


func _carry(along: float, prop: Node3D, from: Transform3D, to: Transform3D) -> void:
	if not is_instance_valid(prop):
		return
	var turn := from.basis.orthonormalized().slerp(to.basis.orthonormalized(), along)
	var amount := lerpf(from.basis.get_scale().x, to.basis.get_scale().x, along)
	prop.global_transform = Transform3D(turn.scaled(Vector3.ONE * amount), from.origin.lerp(to.origin, along))


func _burst(at: Vector3, tint: Color, count: int, way: Vector3, spread: float, speed: float, pull: float) -> void:
	var drops := CPUParticles3D.new()
	var bead := QuadMesh.new()
	bead.size = Vector2(0.34, 0.34)
	bead.material = _shine(Color.WHITE)
	drops.mesh = bead
	drops.amount = count
	drops.one_shot = true
	drops.explosiveness = 0.85
	drops.lifetime = 0.9
	drops.direction = way
	drops.spread = spread
	drops.initial_velocity_min = speed * 0.6
	drops.initial_velocity_max = speed
	drops.gravity = Vector3.DOWN * pull
	drops.color = tint
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	drops.scale_amount_curve = shrink
	add_child(drops)
	drops.global_position = at
	drops.finished.connect(drops.queue_free)
	drops.emitting = true


static func _shine(tint: Color) -> StandardMaterial3D:
	if _dot == null:
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		fade.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.75), Color(1.0, 1.0, 1.0, 0.0)])
		_dot = GradientTexture2D.new()
		_dot.gradient = fade
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(0.5, 0.0)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	material.albedo_color = tint
	material.albedo_texture = _dot
	return material
