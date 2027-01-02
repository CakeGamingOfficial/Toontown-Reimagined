extends "res://scenes/cog_nation/nation_place.gd"

## The Cog Nation city (zone 20400): the balcony by the gate of Red Tape Row, the stairs and
## the escalators down from it, the plaza with Chairman Tower and the empty lot. The model and
## its plan come from tools/pipeline_pass/city.py.

## How far apart the steps of the escalators are along the slope.
const _STEP_GAP := 2.95
const _STEP_MODEL := "escalator_step.glb"
## How fast the oil in the fountain creeps in the pool and falls from the heads.
const _OIL: Dictionary[String, float] = {"oil_pool": 0.015, "oil_fall": -0.7}

## The empty lot: where its middle is, how it turns and how long its sides are. The building
## that comes to stand on it can hang its door, its elevator and its mark on the map on these.
var plot_center := Vector3.ZERO
var plot_turn := 0.0
var plot_size := 0.0

## The airship: how wide and how high it goes round, and how many seconds once round takes.
const _AIR_WIDE := 805.0
const _AIR_HIGH := 655.0
const _AIR_LAP := 210.0
const _AIR_BIG := 4.75
## The searchlights: how far they reach and how wide they are at the end.
const _BEAM_LONG := 1400.0
const _BEAM_WIDE := 75.0

## How far off the small things are still drawn.
const _FAR: Dictionary[String, float] = {"rail_": 1300.0, "park_": 1500.0}

## The squares that lamps and trees are kept in, and how far off they are still drawn.
const _SQUARE := 300.0
const _SMALL_FAR := 1250.0

const _SIGHT := 6000.0

## How far over the steps the camera stays.
const _CAMERA_OVER := 1.0

## The districts that are built, by their number in the plan. A crane still stands on the others.
const _DISTRICTS: Dictionary[int, String] = {0: "res://scenes/cog_nation/hard_sell.gd", 1: "res://scenes/cog_nation/penny_place.gd", 2: "res://scenes/cog_nation/objection.gd", 3: "res://scenes/cog_nation/corner_office.gd", 4: "res://scenes/cog_nation/beta_block.gd"}

const _HIDEOUT := preload("res://scenes/cog_nation/hideout_front.gd")

## The view starts a little further from the eye the higher up it is: this much for every foot.
## Seen from the train, the roads and the floor under them would flicker through each other.
const _EYE := 0.002
const _EYE_MOST := 0.8

var _beams: Array[Node3D] = []
var _airship: Node3D
var _stairs: Array[Dictionary] = []
var _oil: Array[StandardMaterial3D] = []
var _oil_speed: Array[float] = []


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	var found: Variant = JSON.parse_string(FileAccess.get_file_as_string(_FOLDER + "cog_city.json"))
	if not (found is Dictionary):
		return
	var plan: Dictionary = found
	for row: Array in plan.get("ramp", []):
		_ramp(row)
	for row: Array in plan.get("escalator", []):
		_moving_stairs(row)
	_pour_oil()
	_hide_far()
	_plant(plan.get("many", {}) as Dictionary)
	_mark_plot(plan.get("plot", []) as Array)
	_build_districts(plan.get("crane", []) as Array)
	_open_hideout()
	_light_beams(plan.get("beam", []) as Array)
	var light := preload("res://scenes/cog_nation/plaza_light.gd").new()
	light.name = "PlazaLight"
	add_child(light)
	var music := preload("res://scenes/cog_nation/city_music.gd").new()
	music.name = "CityMusic"
	add_child(music)
	_raise_sparks(plan.get("moat", []) as Array)
	# The way in is up on a balcony, so most of the city lies far below it.
	get_parent().set_meta("long_drops", true)
	_send_airship()
	var boards: Array[Label3D] = []
	for row: Array in plan.get("station", []):
		var board := _flat_words("NEXT TRAIN  0:00", Vector3(row[2], row[3], row[4]), Vector2(19.0, 3.0), _CREAM_INK)
		board.rotation.y = deg_to_rad(float(row[5]))
		boards.append(board)
	preload("res://scenes/cog_nation/city_train.gd").place(get_parent() as Node3D, plan, boards)
	# Where a Toon stands who did not come by the gate: up on the balcony.
	var drop: Array = plan["drop"]
	set_meta("street_drop", Vector4(drop[0], drop[1], drop[2], drop[3]))


func _process(delta: float) -> void:
	# The far wall of the cavern is further off than a Toon can see anywhere else.
	var camera := get_viewport().get_camera_3d()
	if camera != null and camera.far < _SIGHT:
		camera.far = _SIGHT
	super(delta)
	if Engine.is_editor_hint():
		return
	if camera != null:
		camera.near = clampf(to_local(camera.global_position).y * _EYE, 0.05, _EYE_MOST)
	for stairs: Dictionary in _stairs:
		_work_stairs(stairs)
	for index: int in _oil.size():
		_oil[index].uv1_offset.y = fposmod(_age * _oil_speed[index], 1.0)
	for index: int in _beams.size():
		var phase := float(index) * 1.7
		_beams[index].rotation = Vector3(0.62 + sin(_age * 0.23 + phase) * 0.3, _age * (0.16 if index % 2 == 0 else -0.13) + phase, 0.0)
	if _airship != null:
		var turn := _age * TAU / _AIR_LAP
		_airship.position = Vector3(sin(turn) * _AIR_WIDE, _AIR_HIGH + sin(_age * 0.5) * 3.0, cos(turn) * _AIR_WIDE)
		_airship.rotation = Vector3(0.0, turn + PI * 0.5, sin(_age * 0.37) * 0.03)


## A slope. The row says where its top and its foot are, how wide it is and how fast it carries a
## Toon down it, or up it when that is less than nothing.
func _ramp(row: Array) -> void:
	var top := Vector3(row[0], row[1], row[2])
	var foot := Vector3(row[3], row[4], row[5])
	var along := foot - top
	var body := StaticBody3D.new()
	body.name = "Ramp"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var box := BoxShape3D.new()
	box.size = Vector3(float(row[6]), 2.0, along.length())
	var shape := CollisionShape3D.new()
	shape.shape = box
	var tilt := Basis.looking_at(along.normalized(), Vector3.UP)
	shape.transform = Transform3D(tilt, (top + foot) * 0.5 - tilt.y)
	body.add_child(shape)
	_camera_slab(box.size, Transform3D(tilt, shape.transform.origin + tilt.y * _CAMERA_OVER))
	if absf(float(row[7])) > 0.0:
		body.constant_linear_velocity = along.normalized() * float(row[7])


func _moving_stairs(row: Array) -> void:
	var packed := load(_FOLDER + _STEP_MODEL) as PackedScene
	if packed == null:
		return
	var model := packed.instantiate()
	var found := model.find_children("*", "MeshInstance3D", true, false)
	if found.is_empty():
		model.free()
		return
	var top := Vector3(row[0], row[1], row[2])
	var foot := Vector3(row[3], row[4], row[5])
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = (found[0] as MeshInstance3D).mesh
	many.instance_count = ceili(top.distance_to(foot) / _STEP_GAP)
	var steps := MultiMeshInstance3D.new()
	steps.name = "MovingStairs"
	steps.multimesh = many
	steps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for index: int in many.mesh.get_surface_count():
		var paint := many.mesh.surface_get_material(index) as BaseMaterial3D
		if paint != null:
			paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			paint.vertex_color_use_as_albedo = true
			paint.vertex_color_is_srgb = true
	model.free()
	add_child(steps)
	_stairs.append({"many": many, "top": top, "foot": foot, "speed": float(row[6]), "turn": Basis.looking_at(Vector3(foot.x - top.x, 0.0, foot.z - top.z), Vector3.UP)})


func _work_stairs(stairs: Dictionary) -> void:
	var many := stairs["many"] as MultiMesh
	var top: Vector3 = stairs["top"]
	var foot: Vector3 = stairs["foot"]
	var count := many.instance_count
	var slid := fposmod(_age * float(stairs["speed"]) / top.distance_to(foot) * float(count), 1.0)
	for index: int in count:
		var spot := top.lerp(foot, (float(index) + slid) / float(count))
		many.set_instance_transform(index, Transform3D(stairs["turn"] as Basis, spot))


## The lamps and the trees: one model of each, set down many times and tinted by the light that
## falls there. They are in squares, so that the ones out of sight cost nothing.
func _plant(many: Dictionary) -> void:
	var packed := load(_FOLDER + "city_bits.glb") as PackedScene
	if packed == null:
		return
	var model := packed.instantiate()
	for kind: String in many:
		var part := model.find_child(kind, true, false)
		var found: Array[Node] = part.find_children("*", "MeshInstance3D", true, false) if part != null else []
		if part is MeshInstance3D:
			found.push_front(part)
		if found.is_empty():
			continue
		var mesh := (found[0] as MeshInstance3D).mesh
		for index: int in mesh.get_surface_count():
			var paint := mesh.surface_get_material(index) as BaseMaterial3D
			if paint != null:
				paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				paint.vertex_color_use_as_albedo = true
				paint.vertex_color_is_srgb = true
		var squares: Dictionary[Vector2i, Array] = {}
		for row: Array in many[kind]:
			var square := Vector2i(floori(float(row[0]) / _SQUARE), floori(float(row[1]) / _SQUARE))
			if not squares.has(square):
				squares[square] = []
			squares[square].append(row)
		for square: Vector2i in squares:
			_plant_square(kind, mesh, square, squares[square])
	model.free()


func _plant_square(kind: String, mesh: Mesh, square: Vector2i, rows: Array) -> void:
	var middle := Vector3((float(square.x) + 0.5) * _SQUARE, 0.0, (float(square.y) + 0.5) * _SQUARE)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = rows.size()
	for index: int in rows.size():
		var row: Array = rows[index]
		var turn := Basis(Vector3.UP, deg_to_rad(float(row[2]))).scaled(Vector3.ONE * float(row[3]))
		batch.set_instance_transform(index, Transform3D(turn, Vector3(row[0], 0.0, row[1]) - middle))
		batch.set_instance_color(index, Color(row[4], row[5], row[6]))
	var stand := MultiMeshInstance3D.new()
	stand.name = "%s_%d_%d" % [kind, square.x, square.y]
	stand.multimesh = batch
	stand.position = middle
	stand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stand.visibility_range_end = _SMALL_FAR
	stand.visibility_range_end_margin = 30.0
	add_child(stand)


## Keeps the camera over the edges of the steps when a Toon goes down them. Nothing else feels it.
func _camera_slab(size: Vector3, at: Transform3D) -> void:
	var slab := preload("res://scenes/playgrounds/camera_wall.gd").new() as StaticBody3D
	slab.name = "CameraSlab"
	slab.collision_layer = preload("res://scenes/playgrounds/camera_wall.gd").LAYER
	slab.collision_mask = 0
	slab.set("outward", Vector3.ZERO)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.transform = at
	slab.add_child(shape)
	add_child(slab)


## Small things are not drawn from the far side of the city.
func _hide_far() -> void:
	for part: Node in find_children("*", "MeshInstance3D", true, false):
		for kind: String in _FAR:
			if String(part.name).begins_with(kind):
				(part as MeshInstance3D).visibility_range_end = _FAR[kind]
				(part as MeshInstance3D).visibility_range_end_margin = 30.0


func _pour_oil() -> void:
	for title: String in _OIL:
		var part := find_child(title, true, false) as MeshInstance3D
		if part == null or part.mesh == null:
			continue
		var paint := part.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		part.set_surface_override_material(0, paint)
		_oil.append(paint)
		_oil_speed.append(_OIL[title])


## The Lost and Found. Its gates hang on the city itself, which knows where the Toons are.
func _open_hideout() -> void:
	var front := _HIDEOUT.new()
	front.name = "HideoutFront"
	add_child(front)
	for row: Array in front.gates:
		_gate(row)


## Every district that is ready, and a crane where one is still to come.
func _build_districts(cranes: Array) -> void:
	var packed := load(_FOLDER + "city_cranes.glb") as PackedScene
	var models := packed.instantiate() as Node3D if packed != null else null
	var body := StaticBody3D.new()
	body.name = "CraneSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for index: int in cranes.size():
		var crane := models.find_child("crane_%d" % index, true, false) if models != null else null
		if _DISTRICTS.has(index):
			if crane != null:
				crane.free()
			var district := (load(_DISTRICTS[index]) as GDScript).new() as Node3D
			district.name = "District%d" % index
			add_child(district)
			continue
		var row: Array = cranes[index]
		_solid(body, Vector3(row[3], row[4], row[5]), Vector3(row[0], row[1], row[2]), deg_to_rad(float(row[6])))
	if models != null:
		models.name = "Cranes"
		add_child(models)


## Three marks on the empty lot: the front door, the elevator behind it and the map's mark.
func _mark_plot(row: Array) -> void:
	if row.size() < 5:
		return
	plot_center = Vector3(row[0], row[1], row[2])
	plot_turn = deg_to_rad(float(row[3]))
	plot_size = float(row[4])
	var lot := Node3D.new()
	lot.name = "EmptyLot"
	lot.position = plot_center
	lot.rotation.y = plot_turn
	add_child(lot)
	var marks: Dictionary[String, Vector3] = {
		"FrontDoor": Vector3(0.0, 0.0, plot_size * 0.5 - 12.0),
		"ElevatorStop": Vector3.ZERO,
		"MapMark": Vector3(0.0, 0.0, plot_size * 0.5),
	}
	for title: String in marks:
		var mark := Marker3D.new()
		mark.name = title
		mark.position = marks[title]
		lot.add_child(mark)


## Searchlights that sweep the dark under the roof. They are only for show.
func _light_beams(rows: Array) -> void:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.5])
	fade.colors = PackedColorArray([Color(1.0, 0.93, 0.7, 0.0), Color(1.0, 0.93, 0.7, 0.2)])
	var wash := GradientTexture2D.new()
	wash.gradient = fade
	wash.fill_from = Vector2(0.0, 0.0)
	wash.fill_to = Vector2(0.0, 1.0)
	wash.width = 4
	wash.height = 128
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.albedo_texture = wash
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cone := CylinderMesh.new()
	cone.top_radius = _BEAM_WIDE
	cone.bottom_radius = 1.6
	cone.height = _BEAM_LONG
	cone.radial_segments = 20
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	cone.material = paint
	for row: Array in rows:
		var lamp := Node3D.new()
		lamp.name = "Searchlight"
		lamp.position = Vector3(row[0], row[1], row[2])
		lamp.rotation_order = EULER_ORDER_YXZ
		add_child(lamp)
		var beam := MeshInstance3D.new()
		beam.mesh = cone
		beam.position.y = _BEAM_LONG * 0.5
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp.add_child(beam)
		_beams.append(lamp)


## Sparks that float up out of the moat.
func _raise_sparks(row: Array) -> void:
	if row.size() < 2:
		return
	var way := ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	way.emission_ring_axis = Vector3.UP
	way.emission_ring_inner_radius = float(row[0]) + 4.0
	way.emission_ring_radius = float(row[1]) - 4.0
	way.emission_ring_height = 2.0
	way.direction = Vector3.UP
	way.spread = 18.0
	way.initial_velocity_min = 8.0
	way.initial_velocity_max = 20.0
	way.gravity = Vector3(0.0, 0.6, 0.0)
	way.scale_min = 0.5
	way.scale_max = 1.5
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 0.7, 1.0])
	fade.colors = PackedColorArray([Color(1.0, 0.85, 0.4, 0.0), Color(1.0, 0.8, 0.35, 1.0), Color(1.0, 0.45, 0.15, 0.8), Color(0.8, 0.2, 0.1, 0.0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	way.color_ramp = ramp
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.vertex_color_use_as_albedo = true
	var dot := SphereMesh.new()
	dot.radius = 0.4
	dot.height = 0.8
	dot.radial_segments = 6
	dot.rings = 3
	dot.material = paint
	var sparks := GPUParticles3D.new()
	sparks.name = "Sparks"
	sparks.amount = 700
	sparks.lifetime = 6.0
	sparks.preprocess = 6.0
	sparks.process_material = way
	sparks.draw_pass_1 = dot
	sparks.position.y = -28.0
	sparks.visibility_aabb = AABB(Vector3(-610.0, -5.0, -610.0), Vector3(1220.0, 160.0, 1220.0))
	add_child(sparks)


func _send_airship() -> void:
	var packed := load(_FOLDER + "airship.glb") as PackedScene
	if packed == null:
		return
	_airship = packed.instantiate() as Node3D
	_airship.scale = Vector3.ONE * _AIR_BIG
	add_child(_airship)
	_use_painted_light()
