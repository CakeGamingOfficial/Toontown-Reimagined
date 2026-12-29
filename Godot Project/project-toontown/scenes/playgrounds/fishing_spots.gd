extends Node

## DistributedFishingTarget. The original ponds kept two
## spots and the estate three. Every pond here has three. A spot is the
## pool with fish in it plus Bubbles. The pool is drawn smaller than a bob can miss by and
## still catch, and fish come over to a bob that lands near them. setState glides it with
## an easeInOut lerp.
## The glide lasts somewhere from StepTime (5) to 10 seconds, then the spot
## holds still for another 2.5 to 5 seconds before the next point.
## The point is getDestPos: center + (radius * cos(angle), radius * sin(angle))
## with the angle in radians. Streets that were slid onto the origin use that
## same slide, so the circle stays on the water.

const _POOL := "res://scenes/liquids/fish_spot.gdshader"
const _LIQUIDS := preload("res://scenes/liquids/liquids.gd")
const _BUBBLE := "res://assets/neighborhoods/toontown_central/props/bubble.png"
const _SHADOW_SIZE := 5.6
const _COUNT := 3

const _PONDS := {
	"toontown_central.tscn": {"center": Vector3(-81, -4.8, -31), "radius": 14.0},
	"silly_street.tscn": {"center": Vector3(20, -1.4, 664), "radius": 14.0},
	"loopy_lane.tscn": {"center": Vector3(-234, -1.4, -175), "radius": 14.0},
	"punchline_place.tscn": {"center": Vector3(529, -1.4, 70), "radius": 13.0},
	"donalds_dock.tscn": {"center": Vector3(-17, 1.73, -130), "radius": 15.0},
	"barnacle_boulevard.tscn": {"center": Vector3(137.793, -2, 231.832), "radius": 14.0},
	"seaweed_street.tscn": {"center": Vector3(-186.753, -2, -56.559), "radius": 14.0},
	"lighthouse_lane.tscn": {"center": Vector3(34.965, -2, -136.856), "radius": 14.0},
	"daisy_gardens.tscn": {"center": Vector3(50, -1.48, -47), "radius": 13.0},
	"elm_street.tscn": {"center": Vector3(-141.439, -1.43, 59.754), "radius": 13.0},
	"maple_street.tscn": {"center": Vector3(-155.83, -1.43, -75.173), "radius": 13.0},
	"oak_street.tscn": {"center": Vector3(184.965, -1.5, 145.56), "radius": 13.0},
	"minnies_melodyland.tscn": {"center": Vector3(-0.2, -14.65, 20.2), "radius": 14.0},
	"alto_avenue.tscn": {"center": Vector3(-191.821, -0.87, 126.366), "radius": 14.0},
	"baritone_boulevard.tscn": {"center": Vector3(-192.712, -0.87, 95.237), "radius": 14.0},
	"tenor_terrace.tscn": {"center": Vector3(263.783, -0.87, 63.178), "radius": 14.0},
	"the_burrrgh.tscn": {"center": Vector3(-58, 1.7, 26), "radius": 10.0},
	"walrus_way.tscn": {"center": Vector3(190.562, -2, -0.362), "radius": 13.0},
	"sleet_street.tscn": {"center": Vector3(100.764, -2, -175.684), "radius": 13.0},
	"polar_place.tscn": {"center": Vector3(-201.762, -2, 154.954), "radius": 13.0},
	"donalds_dreamland.tscn": {"center": Vector3(159, -17.1, -0.2), "radius": 14.0},
	"lullaby_lane.tscn": {"center": Vector3(223.988, -2.1, -21.045), "radius": 14.0},
	"sleep_street.tscn": {"center": Vector3(223.988, -2.1, -21.045), "radius": 14.0},
	"pajama_place.tscn": {"center": Vector3(90.966, -2.1, 270.577), "radius": 14.0},
	"acorn_acres.tscn": {"center": Vector3(-66, 19.45, -3), "radius": 14.0},
	"toon_estate.tscn": {"center": Vector3(30, -0.3, 126), "radius": 16.0},
	# The farm water is not see-through, so its spots ride just above it.
	# Four docks in a row need a spot each.
	"driftwood_drive.tscn": {"center": Vector3(-131, -1.56, 28), "radius": 6.0, "centers": [Vector3(-131.0, -1.56, 28), Vector3(-80.0, -1.56, 24), Vector3(97.0, -1.56, 25), Vector3(142.0, -1.56, 20)]},
	"acorn_oaks.tscn": {"center": Vector3(80, -1.56, 62), "radius": 8.0},
	"hickory_hollow.tscn": {"center": Vector3(-58, -1.56, 49), "radius": 8.0},
	"smore_street.tscn": {"center": Vector3(-164.5, -1.56, -27.6), "radius": 6.0, "centers": [Vector3(-164.5, -1.56, -27.6), Vector3(-160.3, -1.56, -10.1), Vector3(-160.3, -1.56, 10.1), Vector3(-164.5, -1.56, 27.6)]},
	"pancake_pass.tscn": {"center": Vector3(0, 16.44, 8.5), "radius": 5.0},
	"funny_farm.tscn": {"center": Vector3(-66, -1.56, 66), "radius": 9.0},
	"barnyard_boulevard.tscn": {"center": Vector3(83, 0.27, 165), "radius": 14.0},
	"haywire_highway.tscn": {"center": Vector3(-54, 0.29, 246), "radius": 12.0},
	"pitchfork_place.tscn": {"center": Vector3(10, 0.29, 199), "radius": 12.0},
}

static var _shadow_mesh: QuadMesh
static var _shadow_material: ShaderMaterial
static var _bubble_mesh: QuadMesh
static var _bubble_material: StandardMaterial3D
static var _scale_curve: Curve


static func place(host: Node) -> void:
	preload("res://scenes/playgrounds/fishermen.gd").place(host)
	preload("res://scenes/playgrounds/fishing_shores.gd").place(host)
	if host == null or Engine.is_editor_hint():
		return
	if host.find_child("FishingSpots", true, false) != null:
		return
	var file := host.scene_file_path.get_file()
	if file.begins_with("toon_estate"):
		file = "toon_estate.tscn"
	var info: Dictionary = _PONDS.get(file, {})
	if info.is_empty():
		return
	var pond := host.find_child("fishing_pond*", true, false) as Node3D
	if pond == null:
		pond = host as Node3D
	if pond == null:
		return
	_prepare()
	var holder := Node3D.new()
	holder.name = "FishingSpots"
	# A street is made solid after this. Toons walk and swim right through the fish.
	holder.set_meta("no_solid", true)
	pond.add_child(holder)
	var center: Vector3 = info["center"]
	var radius := float(info["radius"])
	var centers: Array = info.get("centers", [])
	for index: int in maxi(_COUNT, centers.size()):
		var spot := FishSpot.new()
		spot.name = "FishSpot"
		holder.add_child(spot)
		spot.open(centers[index] if index < centers.size() else center, radius, _shadow_mesh, _shadow_material, _bubble_mesh, _bubble_material, _scale_curve)


static func _prepare() -> void:
	if _shadow_mesh != null:
		return
	_shadow_mesh = QuadMesh.new()
	# The pond keeps Panda's Z-up axes. FACE_Z lays the card on the water,
	# the same way the toon shadow lies flat on joint_shadow.
	_shadow_mesh.orientation = PlaneMesh.FACE_Z
	_shadow_mesh.size = Vector2(_SHADOW_SIZE, _SHADOW_SIZE)
	_shadow_material = ShaderMaterial.new()
	_shadow_material.shader = load(_POOL)
	# It lies right on the water, so it has to be drawn after it.
	_shadow_material.render_priority = 3
	_bubble_mesh = QuadMesh.new()
	_bubble_mesh.size = Vector2.ONE
	_bubble_material = StandardMaterial3D.new()
	_bubble_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bubble_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_bubble_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_bubble_material.render_priority = 4
	_bubble_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_bubble_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_bubble_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	var bubble := load(_BUBBLE) as Texture2D
	if bubble != null:
		_bubble_material.albedo_texture = bubble
	_scale_curve = Curve.new()
	_scale_curve.add_point(Vector2(0.0, 0.35))
	_scale_curve.add_point(Vector2(1.0, 1.0))


class FishSpot extends Node3D:
	const _LURE_SPEED := 2.6
	## Closer than this and two spots look like one.
	const _APART := 7.0

	var _center := Vector3.ZERO
	## Where it is, or is on its way to.
	var _goal := Vector3.INF
	var _radius := 0.0
	var _glide: Tween
	var _shadow: MeshInstance3D

	func open(center: Vector3, radius: float, shadow_mesh: QuadMesh, shadow_material: Material, bubble_mesh: QuadMesh, bubble_material: Material, scale_curve: Curve) -> void:
		_center = center
		_radius = radius
		var shadow := MeshInstance3D.new()
		shadow.name = "drop_shadow"
		shadow.mesh = shadow_mesh
		shadow.material_override = shadow_material
		shadow.set_instance_shader_parameter("seed", randf())
		_shadow = shadow
		shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shadow)
		var bubbles := CPUParticles3D.new()
		bubbles.name = "bubbles"
		bubbles.mesh = bubble_mesh
		bubbles.material_override = bubble_material
		bubbles.amount = 7
		bubbles.lifetime = 2.0
		bubbles.lifetime_randomness = 0.25
		bubbles.preprocess = 2.0
		bubbles.local_coords = true
		bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		bubbles.emission_ring_axis = Vector3(0.0, 0.0, 1.0)
		bubbles.emission_ring_height = 0.02
		bubbles.emission_ring_radius = 1.35
		bubbles.emission_ring_inner_radius = 0.0
		bubbles.direction = Vector3(0.0, 0.0, 1.0)
		bubbles.spread = 28.0
		bubbles.initial_velocity_min = 0.075
		bubbles.initial_velocity_max = 0.125
		bubbles.gravity = Vector3(0.0, 0.0, 1.0)
		bubbles.scale_amount_min = 0.15
		bubbles.scale_amount_max = 0.36
		bubbles.scale_amount_curve = scale_curve
		bubbles.visibility_aabb = AABB(Vector3(-4.0, -4.0, -1.0), Vector3(8.0, 8.0, 6.0))
		bubbles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bubbles)
		global_position = _center
		_settle.call_deferred()

	func _settle() -> void:
		# The water is measured once the whole place is in, and some of it a moment later.
		for _step: int in 2:
			if not is_inside_tree():
				return
			await get_tree().physics_frame
		if not is_inside_tree():
			return
		global_position = _destination()
		_float()
		_sail()

	## The fish stay at the depth the catch goes by, but the picture of them lies on top.
	func _float() -> void:
		var pool := _LIQUIDS.pool_at(Vector3(global_position.x, _center.y - 1.5, global_position.z))
		var top := float(pool["y"]) if not pool.is_empty() else _center.y
		_shadow.global_position = Vector3(global_position.x, top + 0.07, global_position.z)

	func _sail() -> void:
		# The glide is uniform(5, 10). The next one waits that long plus
		# uniform(2.5, 5), which is the hold after the spot arrives.
		var glide := randf_range(5.0, 10.0)
		var hold := randf_range(2.5, 5.0)
		_glide = create_tween()
		_glide.set_trans(Tween.TRANS_SINE)
		_glide.set_ease(Tween.EASE_IN_OUT)
		_glide.tween_property(self, "global_position", _destination(), glide)
		_glide.tween_interval(hold)
		_glide.finished.connect(_sail)

	## The fish have seen a bob at `at` and swim to it, look at it for a while, and go on.
	func lure(at: Vector3) -> void:
		var goal := Vector3(at.x, global_position.y, at.z)
		_goal = goal
		if _glide != null:
			_glide.kill()
		_glide = create_tween()
		_glide.set_trans(Tween.TRANS_SINE)
		_glide.set_ease(Tween.EASE_IN_OUT)
		_glide.tween_property(self, "global_position", goal, maxf(global_position.distance_to(goal) / _LURE_SPEED, 0.3))
		_glide.tween_interval(3.0)
		_glide.finished.connect(_sail)

	func _destination() -> Vector3:
		var best := _center
		var room := -1.0
		for _try: int in 24:
			var angle := randf() * TAU
			var reach := randf() * _radius
			var spot := _center + Vector3(cos(angle) * reach, 0.0, -sin(angle) * reach)
			var gap := _gap(spot)
			if gap <= room or not _open_water(spot):
				continue
			best = spot
			room = gap
			if gap >= _APART:
				break
		_goal = best
		return best

	## How far this is from where the pond's other fish are and are going.
	func _gap(at: Vector3) -> float:
		var gap := INF
		for other: Node in get_parent().get_children():
			if other != self and other is FishSpot and (other as FishSpot)._goal != Vector3.INF:
				gap = minf(gap, minf(at.distance_to((other as FishSpot)._goal), at.distance_to((other as FishSpot).global_position)))
		return gap

	## Not every pond is round, and some have docks. Fish nobody can see are no use.
	func _open_water(at: Vector3) -> bool:
		# The farm streets' water is part of the ground and was never measured. The circle fits it.
		if _LIQUIDS.pool_at(_center + Vector3.DOWN * 1.5).is_empty():
			return true
		for step: Vector2 in [Vector2(2.6, 0.0), Vector2(-2.6, 0.0), Vector2(0.0, 2.6), Vector2(0.0, -2.6), Vector2.ZERO]:
			var spot := Vector3(at.x + step.x, at.y - 1.5, at.z + step.y)
			var pool := _LIQUIDS.pool_at(spot)
			if pool.is_empty():
				return false
			var top := float(pool["y"])
			var ray := PhysicsRayQueryParameters3D.create(Vector3(spot.x, top + 5.0, spot.z), Vector3(spot.x, top + 0.2, spot.z), 1)
			if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				return false
		return true
