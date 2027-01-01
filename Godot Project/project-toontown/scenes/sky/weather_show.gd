extends Node3D

## Draws the rain and the snow around the camera, and plays the sound of the rain. day_cycle.gd
## tells it every frame what the weather is. See weather.gd.

const _AUDIO := preload("res://scenes/audio/toon_audio.gd")
const _FALL := preload("res://scenes/sky/weather_fall.gdshader")
const _SPLASH := preload("res://scenes/sky/weather_splash.gdshader")
const _RAIN := "res://assets/audio/sfx/weather_rain_loop.ogg"
const _WIND := "res://assets/audio/sfx/target_wind_fly_loop.ogg"
const _DROPS := 1500
const _FLAKES := 1300
const _RINGS := 72
## Rings are looked for this far around the camera.
const _NEAR := 22.0

var _rain: MultiMeshInstance3D
var _snow: MultiMeshInstance3D
var _rings: MultiMeshInstance3D
var _sound: AudioStreamPlayer
var _sound_path := ""
var _clock := 0.0
var _next := 0
var _owed := 0.0


func follow(camera: Camera3D, kind: String, much: float) -> void:
	var delta := get_process_delta_time()
	_clock += delta
	var raining := camera != null and kind == "rain" and much > 0.01
	var snowing := camera != null and kind == "snow" and much > 0.01
	if raining and _rain == null:
		_rain = _curtain(_DROPS, {"much": 0.0})
		_rings = _ring_mesh()
	if snowing and _snow == null:
		_snow = _curtain(_FLAKES, {
			"flake": true, "box": Vector3(46.0, 26.0, 46.0), "fall": Vector3(0.9, -2.6, 0.5),
			"tint": Color(1.0, 1.0, 1.0, 0.92), "size": Vector2(0.26, 0.26),
		})
	if _rain != null:
		_rain.visible = raining
		_rings.visible = raining
	if _snow != null:
		_snow.visible = snowing
	if raining:
		(_rain.material_override as ShaderMaterial).set_shader_parameter("much", much)
		(_rings.material_override as ShaderMaterial).set_shader_parameter("now", _clock)
		_land(camera, much, delta)
	if snowing:
		(_snow.material_override as ShaderMaterial).set_shader_parameter("much", much)
	_sing(_RAIN if raining else _WIND if snowing and much > 0.6 else "", much * (0.3 if raining else 0.08), delta)


func _curtain(count: int, looks: Dictionary) -> MultiMeshInstance3D:
	var paint := ShaderMaterial.new()
	paint.shader = _FALL
	# Under the light of the hour, so it goes dark with the town.
	paint.render_priority = 60
	for part: String in looks:
		paint.set_shader_parameter(part, looks[part])
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	var dice := RandomNumberGenerator.new()
	dice.seed = count
	var shown := _many(card, count, paint)
	for index: int in count:
		shown.multimesh.set_instance_transform(index, Transform3D.IDENTITY)
		shown.multimesh.set_instance_custom_data(index, Color(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
	return shown


func _ring_mesh() -> MultiMeshInstance3D:
	var paint := ShaderMaterial.new()
	paint.shader = _SPLASH
	paint.render_priority = 59
	var card := PlaneMesh.new()
	card.size = Vector2(0.62, 0.62)
	var shown := _many(card, _RINGS, paint)
	for index: int in _RINGS:
		shown.multimesh.set_instance_transform(index, Transform3D.IDENTITY)
		shown.multimesh.set_instance_custom_data(index, Color(-9.0, 0.0, 0.0, 0.0))
	return shown


func _many(mesh: Mesh, count: int, paint: ShaderMaterial) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = count
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	shown.material_override = paint
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.custom_aabb = AABB(Vector3.ONE * -8000.0, Vector3.ONE * 16000.0)
	add_child(shown)
	return shown


## Some of the drops land where they can be seen.
func _land(camera: Camera3D, much: float, delta: float) -> void:
	_owed = minf(_owed + delta * 110.0 * much, 6.0)
	var space := get_world_3d().direct_space_state
	var ahead := -camera.global_basis.z
	ahead.y = 0.0
	while _owed >= 1.0:
		_owed -= 1.0
		var spot := camera.global_position + ahead.normalized() * _NEAR * 0.7 + Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)) * _NEAR
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 14.0, spot + Vector3.DOWN * 40.0))
		if hit.is_empty() or (hit["normal"] as Vector3).y < 0.7:
			continue
		var up: Vector3 = hit["normal"]
		var side := up.cross(Vector3.FORWARD).normalized()
		_rings.multimesh.set_instance_transform(_next, Transform3D(Basis(side, up, side.cross(up)), (hit["position"] as Vector3) + up * 0.05))
		_rings.multimesh.set_instance_custom_data(_next, Color(_clock, 0.0, 0.0, 0.0))
		_next = (_next + 1) % _RINGS


func _sing(path: String, loud: float, delta: float) -> void:
	if path == "" and _sound == null:
		return
	if _sound == null:
		_sound = _AUDIO.weather_player()
		_sound.volume_linear = 0.0
		add_child(_sound)
	if path != "" and path != _sound_path:
		_sound_path = path
		var song := _AUDIO.stream(path)
		if song is AudioStreamOggVorbis:
			song = song.duplicate()
			(song as AudioStreamOggVorbis).loop = true
		_sound.stream = song
	_sound.volume_linear = move_toward(_sound.volume_linear, loud if path != "" else 0.0, delta * 0.5)
	if _sound.volume_linear <= 0.001 and path == "":
		_sound.stop()
	elif not _sound.playing and _sound.stream != null:
		_sound.play()
