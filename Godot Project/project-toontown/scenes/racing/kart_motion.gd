extends Node

## What a kart does while it drives, and how it sounds. DistributedVehicle's
## __animate: the wheels spin and steer, the body leans out of a corner, shakes on
## rough ground and bumps when it lands, and a long drift smokes and squeals.

const _AUDIO := "res://assets/racing/audio/"
const _SMOKE := preload("res://assets/racing/maps/drift_smoke.png")
const _SPARK := preload("res://assets/racing/maps/spark.png")
const _SHADOW := preload("res://assets/neighborhoods/toontown_central/props/drop_shadow.png")
const _WALLS: PackedStringArray = ["KART_Hitting_Wood_Fence", "KART_Hitting_Wood_Fence_1", "KART_Hitting_Metal_Fence", "KART_Hitting_Wall"]
## surfaceModifiers' shake.
const _SHAKE: Dictionary[String, float] = {"asphalt": 0.1, "gravel": 0.2, "dirt": 0.4, "grass": 0.8, "ice": 0.0}
## Where the body rocks from, and where the driver sits, before the kart is doubled.
const _PIVOT := Vector3(0.0, 0.8219, 0.0)
const _SEAT := Vector3(0.0, 0.1555, -0.1238)
const _SKID := 8.0

## How far through banana spin the kart is, in turns.
var spun := 0.0
## An anvil presses the kart flat, then it springs back up.
var squash := Vector3.ONE

var _kart: Node3D
var _own := false
var _body: Node3D
var _seat: Node3D
var _springs: Node3D
var _springs_rest := Transform3D.IDENTITY
var _wheels: Array[Dictionary] = []
var _shadow: MeshInstance3D
var _smokes: Array[CPUParticles3D] = []
var _sparks: Array[CPUParticles3D] = []
var _lean := 0.0
var _roll := 0.0
var _turn := 0.0
var _up := Vector3.UP
var _in_air := 0
var _bump := 0.0
var _engine: Node
var _engine_pitch := 0.5
var _skid_road: AudioStreamPlayer
var _skid_grass: AudioStreamPlayer
var _turbo: AudioStreamPlayer
var _hit_wait := 0.0


func setup(kart: Node3D, body_type: int, own: bool) -> void:
	_kart = kart
	_own = own
	_body = kart.get_node_or_null("Kart") as Node3D
	_seat = kart.get_node_or_null("ToonSeat") as Node3D
	if _body != null:
		_springs = _body.find_child("suspensionNode", true, false) as Node3D
		if _springs != null:
			_springs_rest = _springs.transform
		for number: int in range(1, 5):
			_add_wheel(number)
	_add_shadow()
	_add_effects()
	_add_sounds(clampi(body_type, 0, 2))


## One step of driving. steer is positive to the left. up is the road's own slope,
## and gap is how far the kart is above it.
func tick(delta: float, speed: float, steer: float, grounded: bool, up: Vector3, gap: float, surface: String) -> void:
	# leanAmount grows while a corner is held, and only at speed.
	_lean = clampf((_lean - steer * delta * 40.0) * pow(minf(absf(speed), 150.0) / 162.0, delta * 60.0), -10.0, 10.0)
	_show(delta, speed, steer, grounded, up, gap, surface)


## The other racers send where they are and how fast, so their lean comes from how
## quickly they are turning.
func tick_other(delta: float, speed: float, turning: float, up: Vector3, gap: float) -> void:
	_lean = lerpf(_lean, clampf(-speed * turning / 500.0, -10.0, 10.0), 1.0 - exp(-6.0 * delta))
	_show(delta, speed, clampf(turning / 60.0, -1.0, 1.0), true, up, gap, "gravel")


func _show(delta: float, speed: float, steer: float, grounded: bool, up: Vector3, gap: float, surface: String) -> void:
	_hit_wait = maxf(_hit_wait - delta, 0.0)
	_turn = move_toward(_turn, steer * 10.0, delta * 80.0)
	for wheel: Dictionary in _wheels:
		wheel["spin"] = fposmod(float(wheel["spin"]) + speed * 6.0 * delta, 360.0)
		var middle := wheel["middle"] as Vector3
		var facing := Basis(Vector3(0.0, 0.0, 1.0), deg_to_rad(_turn if bool(wheel["front"]) else 0.0))
		var turned := facing * Basis(Vector3.RIGHT, deg_to_rad(float(wheel["spin"])))
		(wheel["node"] as Node3D).transform = Transform3D(turned, middle - turned * middle)
	if grounded:
		if _in_air > 10:
			_land()
		_in_air = 0
	else:
		_in_air += 1
	var shake := (float(_SHAKE.get(surface, 0.2)) * absf(speed) / 50.0) if grounded else 0.0
	_roll = lerpf(_roll, _lean * -1.5, 1.0 - exp(-14.0 * delta))
	var roll := deg_to_rad(_roll + randf_range(-0.5, 0.5) * shake)
	var pitch := deg_to_rad(randf_range(-0.5, 0.5) * shake)
	var local_up := (_kart.global_basis.orthonormalized().inverse() * up).normalized() if grounded else Vector3.UP
	_up = _up.lerp(local_up, 1.0 - exp(-10.0 * delta)).normalized()
	var tilt := Basis(Quaternion(Vector3.UP, _up)) if _up.dot(Vector3.UP) < 0.99999 else Basis.IDENTITY
	var frame := Transform3D(tilt * Basis(Vector3.UP, spun * TAU) * Basis.from_scale(squash), Vector3.ZERO)
	if _body != null:
		_body.transform = frame * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	# The kart is modeled lying the original's way: its nose is -Y and up is +Z.
	if _springs != null:
		_springs.transform = Transform3D(Basis(Vector3(0.0, -1.0, 0.0), roll) * Basis(Vector3.LEFT, pitch) * _springs_rest.basis, _springs_rest.origin + Vector3(0.0, 0.0, _bump))
	if _seat != null:
		var rocked := Basis(Vector3.FORWARD, roll) * Basis(Vector3.RIGHT, pitch)
		_seat.transform = frame * Transform3D(rocked * Basis.from_scale(Vector3.ONE * 0.5), _PIVOT + rocked * (_SEAT - _PIVOT) + Vector3.UP * _bump)
	_shadow.transform = Transform3D(tilt * Basis(Vector3.UP, spun * TAU), Vector3(0.0, 0.05 - gap * 0.5, 0.0))
	_shadow.visible = gap < 60.0
	var skidding := absf(_lean) > _SKID and grounded and absf(speed) > 30.0
	for smoke: CPUParticles3D in _smokes:
		smoke.emitting = skidding
	_hum(delta, speed)
	if _own:
		_loop(_skid_grass, skidding and surface == "grass")
		_loop(_skid_road, skidding and surface != "grass" and surface != "ice")


## __wallCollisionStart. side is positive when the wall is on the kart's right.
func hit_wall(speed: float, side: float) -> void:
	if _hit_wait > 0.0 or absf(speed) < 10.0:
		return
	_hit_wait = 0.35
	_play(_AUDIO + _WALLS[randi() % _WALLS.size()] + ".ogg", clampf(absf(speed) / 160.0, 0.0, 1.0))
	var spark := _sparks[0] if side > 0.0 else _sparks[1]
	spark.restart()


func start_turbo() -> void:
	_play(_AUDIO + "KART_turboStart.ogg", 1.0)
	_loop(_turbo, true)


func stop_turbo() -> void:
	_loop(_turbo, false)


## The race is over for this kart.
func hush() -> void:
	set_physics_process(false)
	for smoke: CPUParticles3D in _smokes:
		smoke.emitting = false
	if not _own:
		return
	_loop(_turbo, false)
	_loop(_skid_grass, false)
	_loop(_skid_road, false)
	var loop := _engine as AudioStreamPlayer
	if loop != null and loop.playing:
		create_tween().tween_property(loop, "volume_db", -60.0, 1.0)


func _play(path: String, volume: float) -> void:
	var player := ToonAudio.effect_player()
	player.stream = ToonAudio.stream(path)
	player.volume_db = linear_to_db(maxf(volume, 0.001))
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()


func _loop(player: AudioStreamPlayer, on: bool) -> void:
	if player != null and player.playing != on:
		player.playing = on


func _hum(delta: float, speed: float) -> void:
	_engine_pitch = lerpf(_engine_pitch, clampf(absf(speed) / 120.0, 0.5, 15.0), 1.0 - exp(-10.0 * delta))
	if _engine is AudioStreamPlayer:
		(_engine as AudioStreamPlayer).pitch_scale = _engine_pitch
	elif _engine is AudioStreamPlayer3D:
		(_engine as AudioStreamPlayer3D).pitch_scale = _engine_pitch


func _land() -> void:
	var fall := create_tween()
	fall.tween_property(self, "_bump", -0.095, 0.1)
	fall.tween_property(self, "_bump", 0.0, 0.15)
	fall.tween_property(self, "_bump", -0.038, 0.5)
	fall.tween_property(self, "_bump", 0.0, 0.7)


func _add_wheel(number: int) -> void:
	var hub := _body.find_child("wheellNode%d" % number, true, false) as Node3D
	if hub == null or hub.get_child_count() == 0:
		return
	var wheel := hub.get_child(0) as Node3D
	if wheel == null:
		return
	var whole := AABB()
	var any := false
	for node: Node in wheel.find_children("*", "MeshInstance3D", true, false):
		var box := (node as MeshInstance3D).transform * (node as MeshInstance3D).get_aabb()
		whole = whole.merge(box) if any else box
		any = true
	if any:
		_wheels.append({"node": wheel, "middle": whole.get_center(), "front": number <= 2, "spin": 0.0})


func _add_shadow() -> void:
	var card := PlaneMesh.new()
	card.size = Vector2(3.0, 4.6)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = Color(0.0, 0.0, 0.0, 0.5)
	paint.albedo_texture = _SHADOW
	_shadow = MeshInstance3D.new()
	_shadow.name = "KartShadow"
	_shadow.mesh = card
	_shadow.material_override = paint
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_kart.add_child(_shadow)


func _puff(art: Texture2D, size: float) -> CPUParticles3D:
	var puff := CPUParticles3D.new()
	var card := QuadMesh.new()
	card.size = Vector2(size, size)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.vertex_color_use_as_albedo = true
	paint.albedo_texture = art
	card.material = paint
	puff.mesh = card
	puff.emitting = false
	puff.local_coords = false
	_kart.add_child(puff)
	return puff


func _add_effects() -> void:
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 1.0, 1.0, 0.5))
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var swell := Curve.new()
	swell.add_point(Vector2(0.0, 0.45))
	swell.add_point(Vector2(1.0, 1.0))
	# drift.ptf. A quick little cloud that is thrown back and up, and stays with the wheel.
	for side: float in [-1.0, 1.0]:
		var smoke := _puff(_SMOKE, 0.75)
		smoke.position = Vector3(side * 0.62, 0.15, 1.0)
		smoke.local_coords = true
		smoke.amount = 36
		smoke.lifetime = 0.28
		smoke.direction = Vector3(0.0, 0.5, 1.0)
		smoke.spread = 38.0
		smoke.gravity = Vector3(0.0, 6.0, 12.0)
		smoke.initial_velocity_min = 1.0
		smoke.initial_velocity_max = 5.0
		smoke.angle_min = -45.0
		smoke.angle_max = 45.0
		smoke.color_ramp = fade
		smoke.scale_amount_curve = swell
		_smokes.append(smoke)
	for side: float in [1.0, -1.0]:
		var spark := _puff(_SPARK, 0.7)
		spark.position = Vector3(side * 1.0, 0.5, -0.2)
		spark.amount = 18
		spark.lifetime = 0.6
		spark.one_shot = true
		spark.explosiveness = 0.85
		spark.direction = Vector3(-side, 0.9, 0.3)
		spark.spread = 40.0
		spark.gravity = Vector3(0.0, -32.0, 0.0)
		spark.initial_velocity_min = 8.0
		spark.initial_velocity_max = 20.0
		_sparks.append(spark)


func _add_sounds(body_type: int) -> void:
	var hum := ToonAudio.stream(_AUDIO + "KART_Engine_loop_%d.ogg" % body_type) as AudioStreamOggVorbis
	if hum == null:
		return
	hum.loop = true
	if not _own:
		var far := ToonAudio.effect_3d()
		far.stream = hum
		far.volume_db = linear_to_db(0.4)
		far.unit_size = 25.0
		far.max_distance = 350.0
		_kart.add_child(far)
		far.play()
		_engine = far
		return
	var near := ToonAudio.effect_player()
	near.stream = hum
	near.volume_db = -60.0
	add_child(near)
	near.play()
	_engine = near
	# The starter turns over first, and the engine comes up under it.
	_play(_AUDIO + "KART_Engine_start_%d.ogg" % body_type, 1.0)
	create_tween().tween_property(near, "volume_db", linear_to_db(0.4), 1.5)
	_skid_road = _looped("KART_Skidding_On_Asphalt.ogg", 0.5)
	_skid_grass = _looped("KART_Skidding_On_Grass.ogg", 0.5)
	_turbo = _looped("KART_turboLoop.ogg", 0.7)


func _looped(file: String, volume: float) -> AudioStreamPlayer:
	var player := ToonAudio.effect_player()
	var stream := ToonAudio.stream(_AUDIO + file) as AudioStreamOggVorbis
	if stream != null:
		stream.loop = true
	player.stream = stream
	player.volume_db = linear_to_db(volume)
	add_child(player)
	return player
