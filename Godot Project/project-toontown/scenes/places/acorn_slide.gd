extends Node3D

## The slide on the Great Oak in Acorn Acres. Walk through the gap in the rail and the Toon
## sits down, slides to the bottom and lands in the leaf pile. playground_toon.gd asks
## holds_camera() and aim(), the same as it does for the geyser in Chip 'n Dale's Park.

const _REACH := 2.3
const _HOP_TIME := 0.62
const _HOP := 3.4
const _PILE := 5.2
## How far past the pile the Toon pops back out.
const _OUT := 9.0
const _LEAVES: Array[Color] = [Color("ee7a26"), Color("f5a22e"), Color("dc4b2a"), Color("f7c43c")]

var _path := Curve3D.new()
var _pile := Vector3.ZERO
var _host: Node
var _rider: CharacterBody3D
var _along := 0.0
var _speed := 0.0
var _hop := -1.0
var _hop_from := Vector3.ZERO
var _hop_to := Vector3.ZERO
var _heading := 0.0
var _wait := 0.0
var _in_pile := false
var _popping := false
var _spray: CPUParticles3D
var _near_view := Vector3.ZERO
var _aboard := 0.0
var _eyes := 4.0


static func place(host: Node3D, points: Array, pile: Vector3) -> void:
	if host == null or host.has_node("AcornSlide"):
		return
	var slide := (load("res://scenes/places/acorn_slide.gd") as GDScript).new() as Node3D
	slide.name = "AcornSlide"
	slide.call("lay", points, pile)
	host.add_child(slide)


func lay(points: Array, pile: Vector3) -> void:
	for row: Array in points:
		_path.add_point(Vector3(float(row[0]), float(row[1]) + 0.1, float(row[2])))
	_pile = pile


func _ready() -> void:
	# The toon's own step places the camera, so the ride has to move first.
	process_priority = -5
	_spray = CPUParticles3D.new()
	_spray.name = "Leaves"
	_spray.emitting = false
	_spray.one_shot = true
	_spray.explosiveness = 0.92
	_spray.amount = 70
	_spray.lifetime = 1.9
	_spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_spray.emission_sphere_radius = 2.6
	_spray.direction = Vector3.UP
	_spray.spread = 62.0
	_spray.initial_velocity_min = 7.0
	_spray.initial_velocity_max = 15.0
	_spray.gravity = Vector3.DOWN * 15.0
	_spray.damping_min = 1.5
	_spray.damping_max = 3.5
	_spray.angular_velocity_min = -240.0
	_spray.angular_velocity_max = 240.0
	_spray.angle_max = 360.0
	_spray.scale_amount_min = 0.7
	_spray.scale_amount_max = 1.3
	var tints := Gradient.new()
	tints.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	tints.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
	tints.colors = PackedColorArray(_LEAVES)
	_spray.color_initial_ramp = tints
	_spray.mesh = _leaf()
	_spray.visibility_aabb = AABB(Vector3(-20.0, -5.0, -20.0), Vector3(40.0, 30.0, 40.0))
	_spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_spray)
	_spray.position = _pile + Vector3.UP * 1.8


func _leaf() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: Vector3 in [Vector3(0.0, 0.5, 0.0), Vector3(0.24, 0.0, 0.05), Vector3(0.0, -0.5, 0.0), Vector3(0.0, 0.5, 0.0), Vector3(0.0, -0.5, 0.0), Vector3(-0.24, 0.0, 0.05)]:
		tool.add_vertex(corner)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(paint)
	return tool.commit()


func holds_camera() -> bool:
	return _rider != null


func _process(delta: float) -> void:
	if _host == null or not is_instance_valid(_host):
		_host = get_parent().get_node_or_null("PlaygroundToon")
	if _host == null:
		return
	_wait = maxf(_wait - delta, 0.0)
	if _rider != null:
		_ride(delta)
		return
	var toon := _host.call("local_toon") as Node3D
	var body := toon.get_parent() as CharacterBody3D if toon != null else null
	if body == null:
		return
	var feet := body.global_position
	var deep := Vector2(feet.x - _pile.x, feet.z - _pile.z).length() < _PILE and feet.y < _pile.y + 4.0
	if deep and not _in_pile:
		_burst()
	_in_pile = deep
	if _wait <= 0.0 and bool(_host.call("may_be_carried")) and not bool(_host.call("is_held")):
		var top := _path.get_point_position(0)
		if absf(feet.y - top.y) < 2.5 and Vector2(feet.x - top.x, feet.z - top.z).length() < _REACH:
			_board(body)


func _burst() -> void:
	_spray.restart()
	_spray.emitting = true
	ToonGui.play_sfx(self, "res://assets/audio/sfx/MG_sfx_vine_game_catch.ogg")


func _board(body: CharacterBody3D) -> void:
	_host.call("hold_for_race", true)
	_rider = body
	_along = _path.get_closest_offset(body.global_position)
	_speed = 7.0
	_hop = -1.0
	_aboard = 0.0
	_heading = _way(_along)
	_eyes = float(_host.get("_eye_height"))
	var camera := get_viewport().get_camera_3d()
	_near_view = camera.global_position - body.global_position if camera != null else Vector3(0.0, 4.0, 10.0)
	ToonGui.play_sfx(self, "res://assets/audio/sfx/MG_sfx_vine_game_jump.ogg")


func _way(at: float) -> float:
	var ahead := _path.sample_baked(minf(at + 1.0, _path.get_baked_length())) - _path.sample_baked(maxf(at - 1.0, 0.0))
	return rad_to_deg(atan2(-ahead.x, -ahead.z))


func _ride(delta: float) -> void:
	if not is_instance_valid(_rider) or not is_instance_valid(_host):
		_rider = null
		return
	_aboard += delta
	var toon := _host.call("local_toon") as ToonActor
	if _hop >= 0.0:
		_hop = minf(_hop + delta / _HOP_TIME, 1.0)
		var point := _hop_from.lerp(_hop_to, _hop)
		point.y += _HOP * 4.0 * _hop * (1.0 - _hop)
		_host.call("visit_friend", point, _heading)
		if toon != null:
			toon.set_locomotion(0.0, false, true, delta)
		_host.call("party_pose", _heading, 0.0, true, "")
		if _hop >= 1.0:
			if _popping:
				_let_go(toon)
			else:
				# Into the leaves, then out the far side.
				_popping = true
				_in_pile = true
				_burst()
				_hop = 0.0
				_hop_from = _pile + Vector3.UP * 0.1
				_hop_to = _hop_from + Basis(Vector3.UP, deg_to_rad(_heading)) * Vector3.FORWARD * _OUT
		return
	_speed = minf(_speed + 26.0 * delta, 30.0)
	_along += _speed * delta
	_heading = _way(_along)
	if _along >= _path.get_baked_length():
		_hop = 0.0
		_popping = false
		_hop_from = _path.sample_baked(_path.get_baked_length())
		_hop_to = _pile + Vector3.UP * 0.1
		if toon != null:
			toon.clear_gesture()
		return
	_host.call("visit_friend", _path.sample_baked(_along), _heading)
	if toon != null:
		toon.play_gesture("sit", 1.0, true)
	_host.call("party_pose", _heading, 0.0, false, "sit")


func _let_go(toon: ToonActor) -> void:
	_rider = null
	_wait = 1.0
	_in_pile = false
	_host.call("hold_for_race", false)
	if toon != null:
		toon.soft_land()


## The view swings in behind the toon and follows it down.
func aim(camera: Camera3D) -> void:
	if camera == null or _rider == null or not is_instance_valid(_rider):
		return
	var feet := _rider.global_position
	var behind := Basis(Vector3.UP, deg_to_rad(_heading)) * Vector3(0.0, _eyes + 3.0, 11.0)
	var seat := _near_view.lerp(behind, smoothstep(0.0, 0.7, _aboard))
	camera.global_position = feet + seat
	var spot := feet + Vector3.UP * _eyes * 0.8
	_host.call("_step_off_walls", spot, get_process_delta_time())
	if camera.global_position.distance_squared_to(spot) > 0.04:
		camera.look_at(spot, Vector3.UP)
