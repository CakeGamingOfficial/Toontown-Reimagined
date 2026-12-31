extends Node3D

## Everything around the road: the cloudy sky, and for the two city tracks the
## haze, the towns along the sides and the skyline that never gets closer.
## tools/build_race_towns.py makes the towns from the original's own plans.

const _SKY := preload("res://scenes/sky/toontown_sky.gd")
const _DAY := preload("res://scenes/sky/day_cycle.gd")
const _TRACKS := "res://assets/racing/tracks/"
## DistributedRace.fogColor, and where its haze starts and ends.
const _HAZE := Color(0.6, 0.7, 0.8)
const _HAZE_NEAR := 200.0
const _HAZE_FAR := 650.0

var _skyline: Node3D
var _skyline_home := Vector3.ZERO
## Flags and signs that turn to face whoever is looking.
var _turning: Array[Dictionary] = []


func dress(slug: String, track: Node3D) -> void:
	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(0.45, 0.7, 0.95)
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.7, 0.7, 0.7)
	var city := ResourceLoader.exists(_TRACKS + slug + "_town.glb")
	if city:
		air.fog_enabled = true
		air.fog_mode = Environment.FOG_MODE_DEPTH
		air.fog_light_color = _HAZE
		air.fog_density = 1.0
		air.fog_depth_begin = _HAZE_NEAR
		air.fog_depth_end = _HAZE_FAR
		air.fog_depth_curve = 1.0
		air.fog_sky_affect = 0.0
	world.environment = air
	add_child(world)
	_SKY.ensure(self, "tt")
	# The road and the karts are not part of the scenery, and lamps along the road light up too.
	set_meta("night_town", get_parent())
	if track != null:
		_find_turning(track)
	if not city:
		return
	_build_town(slug)
	_plant_cards(slug)
	if track != null and slug == "urban_a":
		_lift_skyline(track)


## The camera has moved. The skyline keeps its distance from it.
func follow(camera: Camera3D) -> void:
	if camera == null:
		return
	_DAY.attend(self)
	if _skyline != null:
		_skyline.global_position = _skyline_home + Vector3(camera.global_position.x, 0.0, camera.global_position.z)
	for item: Dictionary in _turning:
		var card := item["node"] as Node3D
		var away := camera.global_position - card.global_position
		away.y = 0.0
		if away.length_squared() < 1.0 or away.length_squared() > 1000000.0:
			continue
		var turned := card.global_transform
		turned.basis = (item["rest"] as Basis).rotated(Vector3.UP, (item["face"] as Vector3).signed_angle_to(away, Vector3.UP))
		card.global_transform = turned


func _build_town(slug: String) -> void:
	var packed := load(_TRACKS + slug + "_town.glb") as PackedScene
	if packed == null:
		return
	var town := packed.instantiate()
	add_child(town)
	# Past the haze nothing shows, so nothing past it is drawn.
	for node: Node in town.find_children("*", "MeshInstance3D", true, false):
		var stretch := node as MeshInstance3D
		stretch.visibility_range_end = _HAZE_FAR + stretch.get_aabb().size.length() * 0.5
		stretch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Tree tops, street lamps and chimneys. All of one kind are drawn together.
func _plant_cards(slug: String) -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_TRACKS + "town_cards.json"))
	var packed := load(_TRACKS + "town_cards.glb") as PackedScene
	if not (parsed is Dictionary) or packed == null:
		return
	var places: Dictionary[String, Array] = {}
	var stretches: Dictionary = (parsed as Dictionary).get(slug, {})
	for stretch: String in stretches:
		for row: Array in stretches[stretch]:
			var kind := String(row[0])
			if not places.has(kind):
				places[kind] = []
			places[kind].append(row)
	var book := packed.instantiate()
	for kind: String in places:
		var holder := book.find_child(kind, true, false)
		if holder == null:
			continue
		for node: Node in holder.find_children("*", "MeshInstance3D", true, false):
			_plant(node as MeshInstance3D, places[kind])
	book.free()


func _plant(card: MeshInstance3D, rows: Array) -> void:
	var turned := Transform3D.IDENTITY
	var step: Node = card
	while step is Node3D:
		turned = (step as Node3D).transform * turned
		step = step.get_parent()
	var mesh := card.mesh.duplicate() as Mesh
	for surface: int in mesh.get_surface_count():
		var paint := mesh.surface_get_material(surface) as StandardMaterial3D
		if paint == null:
			continue
		paint = paint.duplicate() as StandardMaterial3D
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		paint.alpha_scissor_threshold = 0.4
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		paint.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		paint.billboard_keep_scale = true
		mesh.surface_set_material(surface, paint)
	# The billboard throws the model's own turn away, so that turn goes into the mesh.
	mesh = _baked(mesh, turned)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = rows.size()
	for index: int in rows.size():
		var row: Array = rows[index]
		many.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3.ONE * float(row[4])), Vector3(float(row[1]), float(row[2]), float(row[3]))))
	var grove := MultiMeshInstance3D.new()
	grove.multimesh = many
	grove.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grove)


func _baked(mesh: Mesh, turned: Transform3D) -> ArrayMesh:
	var made := ArrayMesh.new()
	for surface: int in mesh.get_surface_count():
		var tool := SurfaceTool.new()
		tool.append_from(mesh, surface, turned)
		made = tool.commit(made)
		made.surface_set_material(surface, mesh.surface_get_material(surface))
	return made


## DistributedRace moves the skyline with the player and keeps the haze off it.
func _lift_skyline(track: Node3D) -> void:
	_skyline = track.find_child("polySurface8", true, false) as Node3D
	if not (_skyline is MeshInstance3D):
		_skyline = null
		return
	_skyline_home = _skyline.global_position
	var shape := _skyline as MeshInstance3D
	for surface: int in shape.mesh.get_surface_count():
		var paint := shape.mesh.surface_get_material(surface) as StandardMaterial3D
		if paint == null:
			continue
		paint = paint.duplicate() as StandardMaterial3D
		paint.disable_fog = true
		shape.set_surface_override_material(surface, paint)


func _find_turning(track: Node3D) -> void:
	for node: Node in track.find_children("*__billboard*", "MeshInstance3D", true, false):
		var card := node as MeshInstance3D
		var rest := card.global_transform.basis
		# A card is flat along one of its sides, and that is the way it faces.
		var size := card.get_aabb().size
		var face := -rest.y if size.y <= size.x else rest.x
		face.y = 0.0
		if face.length_squared() < 0.0001:
			continue
		_turning.append({"node": card, "rest": rest, "face": face.normalized()})
		for surface: int in card.mesh.get_surface_count():
			var paint := card.mesh.surface_get_material(surface) as StandardMaterial3D
			if paint != null:
				paint = paint.duplicate() as StandardMaterial3D
				paint.cull_mode = BaseMaterial3D.CULL_DISABLED
				card.set_surface_override_material(surface, paint)
