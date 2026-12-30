extends Node3D

## The geyser in the corner of Acorn Acres. OZSafeZoneLoader.setGeyserAnim: it goes off every
## 20 seconds and carries whoever is within 7 feet up on top of it for about 13 seconds.
## Here toons ride the water itself. They can look around up there, leap off whenever
## they like, and climb on a little late. The clock is the same for everyone.

const _PLACE := Vector3(114.379, 19.41, 147.445)
const _PROPS := "res://assets/neighborhoods/acorn_acres/props/"
const _SOUNDS := "res://assets/neighborhoods/acorn_acres/audio/"
const _KEYS := preload("res://scenes/shticker/keybinds.gd")
const _GUIDE := preload("res://scenes/interiors/tutorial_guide.gd")
const _FOAM: Array[Color] = [Color(0.95, 1.0, 1.0), Color(0.55, 0.86, 0.98)]

const _CYCLE := 20.0
## Bubbles start this long before it goes off.
const _WARN := 5.0
const _HIGH := 38.0
const _RISEN := 3.0
const _SINKS := 10.0
const _OVER := 13.0
const _REACH := 7.0
## Late toons have to touch the water, and there has to be some ride left.
const _TOUCH := 4.4
const _LAST_CALL := 8.5
const _BACK := 21.0
const _TURN := 95.0
const _GRAVITY := 34.0
const _HOP := 15.0

## Moves the clock, for testing.
static var shift := 0.0

var _paint: ShaderMaterial
var _spout: MeshInstance3D
var _spray: CPUParticles3D
var _steam: CPUParticles3D
var _blast: AudioStreamPlayer3D
var _calm: AudioStreamPlayer3D
var _card: Control
var _hud: CanvasLayer
var _host: Node
var _play: Node3D
var _was := -1.0
var _tick := 0.0

var _rider: CharacterBody3D
var _heading := 0.0
var _turning := 0.0
var _aboard := 0.0
var _from := Vector3.ZERO
var _seat := Vector3.ZERO
var _near_view := Vector3.ZERO
var _look_y := 0.0
var _wide := 0.0
var _eyes := 3.5
var _jump_was := true
var _leaping := false
var _leap := 0.0
var _leap_time := 1.0
var _leap_from := Vector3.ZERO
var _leap_to := Vector3.ZERO
var _on_pad := false


static func place(host: Node3D) -> void:
	if host == null or host.has_node("AcornGeyser"):
		return
	var geyser: Node3D = load("res://scenes/places/acorn_geyser.gd").new()
	geyser.name = "AcornGeyser"
	host.add_child(geyser)


func _ready() -> void:
	position = _PLACE
	# The toon's own step places the camera, so the ride has to move first.
	process_priority = -5
	_add_prop("geyser_rocks", Vector3.ZERO, 0.0)
	_add_sign()
	_spout = MeshInstance3D.new()
	_spout.name = "Spout"
	_spout.mesh = _spout_mesh()
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://scenes/liquids/geyser.gdshader")
	_paint.set_shader_parameter("water", load(_PROPS + "geyser_water.png"))
	_paint.set_shader_parameter("ripples", load("res://assets/liquids/ripples.png"))
	_paint.render_priority = 5
	_spout.material_override = _paint
	_spout.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spout.custom_aabb = AABB(Vector3(-9.0, -3.0, -9.0), Vector3(18.0, 48.0, 18.0))
	_spout.visible = false
	add_child(_spout)
	_spray = _drops(110, 1.7, 0.34)
	_spray.emission_ring_radius = 6.4
	_spray.emission_ring_inner_radius = 4.0
	_spray.direction = Vector3.UP
	_spray.spread = 50.0
	_spray.initial_velocity_min = 5.0
	_spray.initial_velocity_max = 12.0
	_spray.gravity = Vector3.DOWN * 34.0
	_steam = _drops(14, 2.6, 4.6)
	_soften(_steam)
	_steam.emission_ring_radius = 3.6
	_steam.direction = Vector3.UP
	_steam.spread = 14.0
	_steam.initial_velocity_min = 1.0
	_steam.initial_velocity_max = 2.4
	_steam.gravity = Vector3.UP * 0.5
	_steam.color = Color(1.0, 1.0, 1.0, 0.3)
	_blast = _sound("OZ_Geyser_No_Toon.ogg")
	_calm = _sound("OZ_Geyser_BuildUp_Loop.ogg")
	(_calm.stream as AudioStreamOggVorbis).loop = true
	_calm.play()
	_hud = CanvasLayer.new()
	_hud.layer = 24
	add_child(_hud)
	_card = _GUIDE.Card.new()
	_card.visible = false
	_hud.add_child(_card)


func _add_prop(title: String, at: Vector3, turn: float) -> Node3D:
	var prop := (load(_PROPS + title + ".glb") as PackedScene).instantiate() as Node3D
	prop.name = title
	add_child(prop)
	prop.position = at
	prop.rotation_degrees.y = turn
	return prop


func _add_sign() -> void:
	# On the bank, facing toons who come over from the middle of the playground.
	var the_sign := _add_prop("geyser_sign", _SIGN, _SIGN_TURN)
	for row: Array in [["Geyser", 5.35, 150], ["Ride!", 4.4, 150], ["Swim to the middle", 3.35, 62], ["and hold on!", 2.8, 62]]:
		var words := Label3D.new()
		words.text = String(row[0])
		words.font = ToonGui.font()
		words.font_size = int(row[2])
		words.outline_size = int(int(row[2]) * 0.22)
		words.pixel_size = 0.0062
		words.modulate = Color(1.0, 0.98, 0.88)
		words.outline_modulate = Color(0.30, 0.17, 0.09)
		words.position = Vector3(1.0, float(row[1]), 0.12)
		the_sign.add_child(words)
	var solid := StaticBody3D.new()
	solid.collision_layer = 1
	solid.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6.7, 8.0, 0.8)
	shape.shape = box
	shape.position = Vector3(0.0, 3.0, -0.2)
	solid.add_child(shape)
	the_sign.add_child(solid)


const _SIGN := Vector3(-15.5, 0.55, -13.5)
const _SIGN_TURN := 215.0


func _sound(file: String) -> AudioStreamPlayer3D:
	var player := ToonAudio.effect_3d()
	player.stream = ToonAudio.stream(_SOUNDS + file)
	player.unit_size = 22.0
	player.max_distance = 150.0
	player.position.y = 4.0
	add_child(player)
	return player


func _drops(count: int, life: float, wide: float) -> CPUParticles3D:
	var drops := CPUParticles3D.new()
	drops.amount = count
	drops.lifetime = life
	drops.emitting = false
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	drops.emission_ring_axis = Vector3.UP
	drops.emission_ring_height = 0.6
	drops.scale_amount_min = 0.5
	drops.scale_amount_max = 1.0
	var card := QuadMesh.new()
	card.size = Vector2(wide, wide)
	drops.mesh = card
	var dot := GradientTexture2D.new()
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	dot.gradient = Gradient.new()
	dot.gradient.offsets = PackedFloat32Array([0.0, 0.5, 0.86, 1.0])
	dot.gradient.colors = PackedColorArray([Color.WHITE, Color(0.86, 0.97, 1.0), Color(0.62, 0.88, 0.98), Color(0.62, 0.88, 0.98, 0.0)])
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.vertex_color_use_as_albedo = true
	paint.albedo_texture = dot
	paint.render_priority = 6
	drops.material_override = paint
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drops.visibility_aabb = AABB(Vector3(-20.0, -45.0, -20.0), Vector3(40.0, 60.0, 40.0))
	add_child(drops)
	return drops


## Steam has no edge, unlike drops.
func _soften(puffs: CPUParticles3D) -> void:
	var paint := puffs.material_override as StandardMaterial3D
	var gradient := (paint.albedo_texture as GradientTexture2D).gradient
	gradient.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.5), Color(1.0, 1.0, 1.0, 0.0)])
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	fade.colors = PackedColorArray([Color(1.0, 1.0, 1.0, 0.0), Color.WHITE, Color(1.0, 1.0, 1.0, 0.0)])
	puffs.color_ramp = fade


## A round column, and the crown the water spills over. geyser.gdshader gives them their size.
func _spout_mesh() -> ArrayMesh:
	const SIDES := 28
	var rows: Array[Vector4] = []   # radius, height, 1 on the crown, how far out on the crown
	for step: int in 25:
		rows.append(Vector4(1.0, pow(step / 24.0, 0.8), 0.0, 0.0))
	var crown: Array[Vector2] = [Vector2(0.0, 1.0), Vector2(1.6, 1.1), Vector2(3.0, 1.25), Vector2(4.4, 1.3), Vector2(5.6, 0.9), Vector2(6.4, 0.0), Vector2(6.8, -1.3), Vector2(6.9, -2.8), Vector2(6.9, -4.4)]
	for step: int in crown.size():
		rows.append(Vector4(crown[step].x, crown[step].y, 1.0, step / float(crown.size() - 1)))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: Vector4 in rows:
		for side: int in SIDES + 1:
			var turn := TAU * side / SIDES
			tool.set_uv(Vector2(side / float(SIDES), row.w if row.z > 0.5 else row.y))
			tool.set_uv2(Vector2(row.z, row.w))
			tool.add_vertex(Vector3(cos(turn) * row.x, row.y, sin(turn) * row.x))
	for row: int in rows.size() - 1:
		if rows[row].z != rows[row + 1].z:
			continue
		for side: int in SIDES:
			var a := row * (SIDES + 1) + side
			var b := a + SIDES + 1
			for corner: int in [a, b, b + 1, a, b + 1, a + 1]:
				tool.add_index(corner)
	return tool.commit()


func _now() -> float:
	return fposmod(Time.get_unix_time_from_system() + shift, _CYCLE)


## How high the water stands, this long after it goes off.
static func height(at: float) -> float:
	if at <= 0.2 or at >= _OVER:
		return 0.0
	if at < _RISEN:
		var left := 1.0 - (at - 0.2) / (_RISEN - 0.2)
		return _HIGH * (1.0 - left * left)
	if at < _SINKS:
		return _HIGH - 2.6 * (1.0 - cos((at - _RISEN) * TAU / 3.5))
	return _HIGH * (1.0 - smoothstep(_SINKS, _OVER, at))


## Where a ToonTask points.
func place_of() -> Vector3:
	return _PLACE


func holds_camera() -> bool:
	return _rider != null


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		_on_pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		_on_pad = false


func _process(delta: float) -> void:
	var at := _now()
	var tall := height(at)
	_spout.visible = tall > 0.05
	_paint.set_shader_parameter("tall", tall)
	_spray.position.y = tall
	_spray.emitting = tall > 6.0
	_steam.emitting = at < _OVER or at > _CYCLE - _WARN
	if _host == null or not is_instance_valid(_host):
		_host = get_parent().get_node_or_null("PlaygroundToon")
		_play = _host.get_node_or_null("LiquidPlay") as Node3D if _host != null else null
	if at < _was or (_was < 0.0 and at < _OVER):
		_go_off(at)
	_was = at
	_calm.volume_db = lerpf(_calm.volume_db, 2.0 if at > _CYCLE - _WARN else (-24.0 if at < _OVER else -8.0), 1.0 - exp(-3.0 * delta))
	_churn(at, tall, delta)
	if _rider != null:
		_carry(at, tall, delta)
	elif at < _LAST_CALL:
		_pick_up(at, tall)
	_card.visible = _rider != null and not _leaping and _aboard > 0.8 and at < _OVER - 1.5
	if _card.visible:
		var turn: PackedStringArray = ["Left Stick"] if _on_pad else [_KEYS.label("left"), _KEYS.label("right")]
		var hop: PackedStringArray = [_KEYS.pad_label("jump") if _on_pad else _KEYS.label("jump")]
		(_card as _GUIDE.Card).put(get_viewport().get_visible_rect().size, "Riding the geyser!", 0, [[turn, "Look around"], [hop, "Leap off"]], false, 0.5)


func _go_off(at: float) -> void:
	var crowd := false
	for toon: Node3D in _toons():
		crowd = crowd or _flat_gap(toon.global_position) < _REACH
	_blast.stream = ToonAudio.stream(_SOUNDS + ("OZ_Geyser.ogg" if crowd else "OZ_Geyser_No_Toon.ogg"))
	_blast.play(at)


func _toons() -> Array[Node3D]:
	var all: Array[Node3D] = []
	if _host == null:
		return all
	var own := _host.call("local_toon") as Node3D
	if own != null:
		all.append(own)
	var others := _host.get_node_or_null("RemoteToons")
	if others != null:
		all.append_array(others.call("shown_toons") as Array[Node3D])
	return all


func _flat_gap(point: Vector3) -> float:
	return Vector2(point.x - _PLACE.x, point.z - _PLACE.z).length()


## Bubbles that come faster as it gets ready, then spray around the foot of it.
func _churn(at: float, tall: float, delta: float) -> void:
	if _play == null or not is_instance_valid(_play):
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_to(_PLACE) > 170.0:
		return
	_tick -= delta
	if _tick > 0.0:
		return
	var turn := randf() * TAU
	var way := Vector3(cos(turn), 0.0, sin(turn))
	if tall > 1.0:
		_tick = 0.09
		_play.call("ring", _PLACE, _FOAM[0], randf_range(8.0, 12.0), 1.1)
		_play.call("_throw", _PLACE + way * 3.6, _FOAM[1], 4, 13.0, 0.6, way * 5.0)
		return
	var the_ready := clampf(1.0 - (_CYCLE - at) / _WARN, 0.0, 1.0) if at > _OVER else 0.0
	_tick = lerpf(0.5, 0.06, the_ready)
	var spot := _PLACE + way * randf_range(0.0, 1.6 + the_ready * 1.8)
	_play.call("bubble", spot + Vector3.DOWN * 2.4, _PLACE.y, randf_range(0.12, 0.3) * (1.0 + the_ready))
	_play.call("ring", spot, _FOAM[0], randf_range(0.7, 1.4) + the_ready * 2.2, 0.7)
	if the_ready > 0.35:
		_play.call("_throw", spot, _FOAM[1], 2 + int(the_ready * 3.0), 4.0 + the_ready * 9.0, 0.35, Vector3.ZERO)


func _pick_up(at: float, tall: float) -> void:
	if _host == null or not _host.has_method("may_be_carried") or not bool(_host.call("may_be_carried")):
		return
	var toon := _host.call("local_toon") as Node3D
	if toon == null:
		return
	var body := toon.get_parent() as CharacterBody3D
	if body == null:
		return
	var feet := body.global_position
	if _flat_gap(feet) > (_REACH if at < 0.8 else _TOUCH) or feet.y > _PLACE.y + 3.0 or feet.y < _PLACE.y - 6.0:
		return
	_host.call("hold_for_race", true)
	_host.call("_show_shadow", false)
	_rider = body
	_heading = float(_host.call("facing"))
	_turning = 0.0
	_aboard = 0.0
	_from = feet
	# Toons who go up together keep to their own side of it.
	var side := Vector3(feet.x - _PLACE.x, 0.0, feet.z - _PLACE.z)
	_seat = side.limit_length(2.0)
	_leaping = false
	_jump_was = true
	_wide = 0.0
	_eyes = float(_host.get("_eye_height"))
	_look_y = feet.y
	var camera := get_viewport().get_camera_3d()
	_near_view = Basis(Vector3.UP, -deg_to_rad(_heading)) * (camera.global_position - feet) if camera != null else Vector3(0.0, 4.0, 10.0)
	if _play != null and is_instance_valid(_play):
		_play.call("splash", Vector3(feet.x, _PLACE.y, feet.z), _FOAM, 0.8)
	if tall > 3.0:
		ToonGui.play_sfx(self, "res://assets/audio/sfx/TT_splash1.ogg")


func _carry(at: float, tall: float, delta: float) -> void:
	if not is_instance_valid(_rider) or _host == null or not is_instance_valid(_host):
		_rider = null
		return
	_aboard += delta
	var side := _KEYS.amount("left") * float(_KEYS.held("left")) - _KEYS.amount("right") * float(_KEYS.held("right"))
	_turning = lerpf(_turning, side * _TURN, 1.0 - exp(-7.0 * delta))
	if _leaping:
		_fly(delta)
		return
	_heading += _turning * delta
	var jump := _KEYS.held("jump")
	if jump and not _jump_was and _aboard > 0.8 and tall > 9.0:
		_start_leap()
		return
	_jump_was = jump
	# On top of the water, and down into it again at the very end.
	var top := _PLACE + _seat + Vector3.UP * (tall + lerpf(-2.4, 1.1, smoothstep(0.0, 7.0, tall)))
	var on := smoothstep(0.0, 0.7, _aboard)
	var point := Vector3(lerpf(_from.x, top.x, on), lerpf(_from.y, top.y, on), lerpf(_from.z, top.z, on))
	_pose(point, delta)
	if at >= _OVER - 0.05 or at < _aboard - 1.0:
		_let_go(false)


func _pose(point: Vector3, delta: float) -> void:
	_host.call("visit_friend", point, _heading)
	var toon := _host.call("local_toon") as ToonActor
	if toon != null:
		toon.set_locomotion(0.0, false, true, delta)
	_host.call("party_pose", _heading, 0.0, true, "")


func _forward() -> Vector3:
	var turn := deg_to_rad(_heading)
	return Vector3(-sin(turn), 0.0, -cos(turn))


## The farthest clear spot ahead. A fence, a hill or the sign in the way makes it a shorter leap.
func _start_leap() -> void:
	var space := get_world_3d().direct_space_state
	var way := _forward()
	_leap_from = _rider.global_position
	_leap_to = _PLACE + way * 9.0 + Vector3.DOWN * 1.5
	for far: float in [30.0, 26.0, 22.0, 18.0, 14.0]:
		var over := _PLACE + way * far
		var wall := PhysicsRayQueryParameters3D.create(_PLACE + Vector3.UP * 2.4, over + way * 3.0 + Vector3.UP * 2.4, 1)
		wall.exclude = [_rider.get_rid()]
		if not space.intersect_ray(wall).is_empty():
			continue
		var down := PhysicsRayQueryParameters3D.create(over + Vector3.UP * 30.0, over + Vector3.DOWN * 8.0, 1)
		down.exclude = [_rider.get_rid()]
		var ground := space.intersect_ray(down)
		if ground.is_empty() or absf((ground["position"] as Vector3).y - _PLACE.y) > 4.0:
			continue
		_leap_to = ground["position"]
		_leap_to.y = maxf(_leap_to.y, _PLACE.y - 1.5) + 0.1
		break
	var drop := _leap_from.y - _leap_to.y
	_leap_time = (_HOP + sqrt(_HOP * _HOP + 2.0 * _GRAVITY * maxf(drop, 0.0))) / _GRAVITY
	_leap = 0.0
	_leaping = true
	ToonGui.play_sfx(self, "res://assets/audio/sfx/MG_sfx_vine_game_jump.ogg")
	if _play != null and is_instance_valid(_play):
		_play.call("_throw", _leap_from, _FOAM[1], 16, 9.0, 0.8, way * 4.0)


func _fly(delta: float) -> void:
	_leap = minf(_leap + delta, _leap_time)
	var part := _leap / _leap_time
	var point := _leap_from.lerp(_leap_to, part)
	point.y = _leap_from.y + _HOP * _leap - 0.5 * _GRAVITY * _leap * _leap
	_pose(point, delta)
	if _leap >= _leap_time:
		_let_go(true)


func _let_go(leapt: bool) -> void:
	_rider = null
	_leaping = false
	_host.call("_show_shadow", true)
	_host.call("hold_for_race", false)
	var toon := _host.call("local_toon") as ToonActor
	if toon != null and leapt and not toon.under_water():
		toon.soft_land()
	# Leaping off is part of the fun, so either way down finishes the ride.
	var tasks := ToonTasks.live()
	if tasks != null:
		tasks.note_play("geyser")


## The view swings out behind the toon on the way up, and is back where it was on the way
## down. It follows the bobbing slowly, so the picture stays steady.
func aim(camera: Camera3D) -> void:
	if camera == null or _rider == null or not is_instance_valid(_rider):
		return
	var delta := get_process_delta_time()
	var at := _now()
	var ending := at > _OVER - 2.2 or (_leaping and _leap > _leap_time - 0.8)
	_wide = move_toward(_wide, 0.0 if ending else 1.0, delta / (0.8 if _leaping else 1.7))
	var out := smoothstep(0.0, 1.0, _wide)
	var feet := _rider.global_position
	var calm := at > _RISEN and at < _SINKS and _aboard > 1.8 and not _leaping
	_look_y = lerpf(_look_y, feet.y, 1.0 - exp(-(2.5 if calm else 14.0) * delta))
	var middle := Vector3(feet.x, _look_y, feet.z)
	var turn := Basis(Vector3.UP, deg_to_rad(_heading))
	var view := _near_view.lerp(Vector3(0.0, _eyes + 7.5, _BACK), out)
	camera.global_position = middle + turn * view
	var spot := middle + Vector3.UP * lerpf(_eyes, _eyes - 1.0, out)
	# Low down, the fence and the sign are in the way again.
	_host.call("_step_off_walls", spot, delta)
	if camera.global_position.distance_squared_to(spot) > 0.04:
		camera.look_at(spot, Vector3.UP)
