extends Node3D

## Everything that makes an estate somebody's home: a gate at each house with its Toon's
## name on it, the garden sheds, the fishing hole, the beach, and the things to do.
## tools/estate_yard models the pieces and picks the places. This puts them down on the
## ground, so the yard follows its hills.

const _VISIT := preload("res://scenes/estate/estate_visit.gd")
const _MODEL := "res://assets/estate/yard/estate_yard.glb"
const _PLAN := "res://assets/estate/yard/estate_yard.json"
const _BOING := "res://assets/audio/sfx/target_trampoline_2.ogg"
## The top of the pond.
const _WATER := -0.83
const _AFLOAT: PackedStringArray = ["boat", "duck", "lily"]
## These move, so each is a node of its own.
const _LOOSE: PackedStringArray = ["boat", "duck"]
const _ABOVE := 2.4
const _PAD_REACH := 2.7
const _PAD_TOP := 1.15
const _SPRING := 38.0
const _INK := Color(0.36, 0.2, 0.08)

var _meshes: Dictionary = {}
var _paints: Dictionary = {}
var _solids: StaticBody3D
var _time := 0.0
var _afloat: Array[Node3D] = []
var _swings: Array[Node3D] = []
var _spins: Array[Node3D] = []
var _flames: Array[Node3D] = []
var _fire: OmniLight3D
var _lamps: Array[Node3D] = []
var _look := 0.0
var _glow_art: GradientTexture2D
var _spray: Node3D
var _pad: Node3D
var _skin: Node3D
var _dent := 0.0
var _boing: AudioStreamPlayer
## Both sides of each gate, by the seat of the Toon who lives behind it.
var _names: Dictionary[Label3D, int] = {}
var _dog_houses: Array[Transform3D] = []


static func place(host: Node) -> void:
	if host.get_node_or_null("EstateYard") != null:
		return
	var yard := (load("res://scenes/estate/estate_yard.gd") as GDScript).new() as Node3D
	yard.name = "EstateYard"
	host.add_child(yard)


func _ready() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_PLAN))
	var packed := load(_MODEL) as PackedScene
	if not (parsed is Dictionary) or packed == null:
		push_error("The estate yard did not load.")
		return
	var plan: Dictionary = parsed
	_read_meshes(packed)
	var flags: Dictionary = plan["flags"]
	var solid: Dictionary = plan["solid"]
	var rows: Array = plan["yard"]
	# The ground is read before anything here is solid, or one piece would stand on another.
	var kinds: Dictionary = {}
	for row: Array in rows:
		var kind := String(row[0])
		var at := _seat(row, String(flags.get(kind, "")).contains("L"))
		if not kinds.has(kind):
			kinds[kind] = []
		(kinds[kind] as Array).append(at)
		if kind == "sign":
			_write(at, String(row[6]), 5.0, 1.0, Vector3(0.0, 3.1, 0.46))
		elif kind == "doghouse":
			_dog_houses.append(at)
			if row.size() > 6:
				_write(at, _doodle_line(int(row[6])), 2.3, 0.62, Vector3(0.0, 3.27, 2.64)).modulate = Color.WHITE
		elif kind == "arch":
			var seat := int(row[6])
			for side: float in [0.0, PI]:
				_names[_write(at * Transform3D(Basis(Vector3.UP, side), Vector3.ZERO), _owner_line(seat), 7.0, 1.15, Vector3(0.0, 8.35, 0.23))] = seat
	_solids = StaticBody3D.new()
	_solids.name = "YardSolid"
	_solids.collision_layer = 1
	_solids.collision_mask = 0
	add_child(_solids)
	for kind: String in kinds:
		_stand(kind, kinds[kind], not String(flags.get(kind, "")).contains("S"))
		for shape: Array in solid.get(kind, []):
			for at: Transform3D in kinds[kind]:
				_wall(shape, at)
	_liven(kinds)


## The name over a dog house's door, for the Toon who lives there.
func _doodle_line(seat: int) -> String:
	if _VISIT.visiting() or seat != ToonRoster.selected_index():
		return "DOODLE"
	var called := String((load("res://scenes/pets/doodle_kennel.gd") as GDScript).call("current").get("name", ""))
	return called.to_upper() if called != "" else "DOODLE"


## Whether a spot is at the door of any dog house.
func at_dog_house(spot: Vector3, reach: float) -> bool:
	for at: Transform3D in _dog_houses:
		var door := at * Vector3(0.0, 0.0, 4.2)
		if Vector2(door.x - spot.x, door.z - spot.z).length() < reach and absf(door.y - spot.y) < 4.0:
			return true
	return false


func _read_meshes(packed: PackedScene) -> void:
	var model := packed.instantiate()
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		for surface in piece.mesh.get_surface_count():
			piece.mesh.surface_set_material(surface, _paint(piece.mesh.surface_get_material(surface)))
		_meshes[String(piece.name)] = piece.mesh
	model.free()


## The model is painted with its own light. Taking the yard's light as well lets it
## go blue in the evening with the grass it stands on.
func _paint(from: Material) -> Material:
	var base := from as StandardMaterial3D
	if base == null:
		return from
	var key := base.resource_name
	if not _paints.has(key):
		var paint := base.duplicate() as StandardMaterial3D
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.roughness = 1.0
		paint.metallic_specular = 0.0
		_paints[key] = paint
	return _paints[key]


func _seat(row: Array, leans: bool) -> Transform3D:
	var kind := String(row[0])
	var at := Vector3(float(row[1]), 0.0, float(row[2]))
	var turn := Basis(Vector3.UP, deg_to_rad(float(row[3])))
	var size := Vector3.ONE * float(row[4])
	if _AFLOAT.has(kind):
		return Transform3D(turn.scaled(size), Vector3(at.x, _WATER, at.z))
	var high := float(row[5]) + _ABOVE
	var middle := _ground(at, high)
	if leans:
		var up: Vector3 = middle["normal"]
		var tilt := Basis(Quaternion(Vector3.UP, up)) if up.y < 0.9999 else Basis.IDENTITY
		return Transform3D((tilt * turn).scaled(size), Vector3(at.x, middle["y"], at.z))
	# Something upright on a slope sinks in a little sooner than it floats.
	var low := float(middle["y"])
	for side: Vector3 in [Vector3(1.4, 0, 0), Vector3(-1.4, 0, 0), Vector3(0, 0, 1.4), Vector3(0, 0, -1.4)]:
		low = minf(low, maxf(float(_ground(at + side, high)["y"]), low - 0.4))
	return Transform3D(turn.scaled(size), Vector3(at.x, low, at.z))


## The search starts just over the ground, under the eaves of the houses.
func _ground(at: Vector3, from := 40.0) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(at.x, from, at.z), Vector3(at.x, -20.0, at.z))
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		return {"y": 0.0, "normal": Vector3.UP}
	return {"y": (hit["position"] as Vector3).y, "normal": hit["normal"]}


func _stand(kind: String, places: Array, shades: bool) -> void:
	var mesh := _meshes.get(kind) as Mesh
	if mesh == null:
		return
	if _LOOSE.has(kind):
		for at: Transform3D in places:
			_afloat.append(_one(kind, at))
		return
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = places.size()
	for index in places.size():
		many.set_instance_transform(index, places[index])
	var drawn := MultiMeshInstance3D.new()
	drawn.name = kind.capitalize().replace(" ", "")
	drawn.multimesh = many
	if not shades:
		drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drawn)


func _one(kind: String, at: Transform3D) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = kind.capitalize()
	piece.mesh = _meshes.get(kind) as Mesh
	piece.transform = at
	add_child(piece)
	return piece


## [0, x, z, radius, height] is a post and [1, x, y, z, wide, tall, deep] is a box.
func _wall(shape: Array, at: Transform3D) -> void:
	var node := CollisionShape3D.new()
	var grow := at.basis.get_scale().x
	var local := Vector3.ZERO
	if int(shape[0]) == 0:
		var post := CylinderShape3D.new()
		post.radius = float(shape[3]) * grow
		post.height = float(shape[4]) * grow + 1.0
		node.shape = post
		local = Vector3(float(shape[1]), (post.height * 0.5 - 1.0) / grow, float(shape[2]))
	else:
		var box := BoxShape3D.new()
		box.size = Vector3(float(shape[4]), float(shape[5]), float(shape[6])) * grow
		node.shape = box
		local = Vector3(float(shape[1]), float(shape[2]), float(shape[3]))
	node.transform = Transform3D(at.basis.orthonormalized(), at * local)
	_solids.add_child(node)


## The bulb and its halo. The light on the grass around it comes from night_lights.gd.
func _light_lamps() -> void:
	var day := get_parent().get_node_or_null("DayCycle")
	var bright := float(day.get("_painted_day")) if day != null else -1.0
	var glow := 1.0 - clampf(bright * 2.2, 0.0, 1.0) if bright >= 0.0 else 0.0
	for lamp in _lamps:
		lamp.visible = glow > 0.02
		(lamp.get_child(0) as Sprite3D).modulate.a = glow


## The pieces that light up, move, or say something.
func _liven(kinds: Dictionary) -> void:
	for at: Transform3D in kinds.get("lamp", []):
		var bulb := _one("bulb", at * Transform3D(Basis.IDENTITY, Vector3(0.0, 6.62, 0.0)))
		bulb.material_override = _bright()
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lamp := Node3D.new()
		lamp.add_to_group("night_lamp")
		lamp.position = at.origin + Vector3.UP * 6.4
		lamp.visible = false
		add_child(lamp)
		_lamps.append(lamp)
		var halo := Sprite3D.new()
		halo.texture = _halo()
		halo.pixel_size = 0.09
		halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		halo.render_priority = 91
		halo.position.y = 0.8
		lamp.add_child(halo)
	for at: Transform3D in kinds.get("swing", []):
		for side: float in [-1.0, 1.0]:
			_swings.append(_one("seat", at * Transform3D(Basis.IDENTITY, Vector3(side * 2.0, 8.2, 0.0))))
	for at: Transform3D in kinds.get("pinwheelpost", []):
		_spins.append(_one("pinwheel", at * Transform3D(Basis.IDENTITY, Vector3(0.0, 4.8, 0.2))))
	for at: Transform3D in kinds.get("ring", []):
		var flame := _one("flame", at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.25, 0.0)))
		flame.material_override = _bright()
		_flames.append(flame)
		_fire = OmniLight3D.new()
		_fire.light_color = Color(1.0, 0.62, 0.25)
		_fire.omni_range = 13.0
		_fire.light_specular = 0.0
		_fire.position = at.origin + Vector3.UP * 3.0
		add_child(_fire)
	for at: Transform3D in kinds.get("fountain", []):
		_spray = _one("spray", at)
	for at: Transform3D in kinds.get("trampoline", []):
		_pad = Node3D.new()
		_pad.transform = at
		add_child(_pad)
		_skin = _one("skin", at * Transform3D(Basis.IDENTITY, Vector3(0.0, _PAD_TOP + 0.02, 0.0)))
		_boing = ToonAudio.effect_player()
		_boing.stream = load(_BOING) as AudioStream
		add_child(_boing)


## A soft round glow, drawn here.
func _halo() -> Texture2D:
	if _glow_art == null:
		var fade := Gradient.new()
		fade.colors = PackedColorArray([Color(1.0, 0.86, 0.5, 0.85), Color(1.0, 0.8, 0.4, 0.28), Color(1.0, 0.8, 0.4, 0.0)])
		fade.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		_glow_art = GradientTexture2D.new()
		_glow_art.gradient = fade
		_glow_art.fill = GradientTexture2D.FILL_RADIAL
		_glow_art.fill_from = Vector2(0.5, 0.5)
		_glow_art.fill_to = Vector2(1.0, 0.5)
	return _glow_art


func _bright() -> StandardMaterial3D:
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	glow.vertex_color_is_srgb = true
	return glow


func _owner_line(seat: int) -> String:
	var called := _VISIT.name_in(seat)
	return "Empty House" if called.is_empty() else _VISIT.possessive(called) + " House"


## The seat of a swing, for a Toon who is sitting on it.
func swing_seat(near: Vector3) -> Node3D:
	var best: Node3D = null
	for swing in _swings:
		if best == null or swing.global_position.distance_squared_to(near) < best.global_position.distance_squared_to(near):
			best = swing
	return best


func _write(at: Transform3D, text: String, wide: float, tall: float, spot: Vector3) -> Label3D:
	var label := Label3D.new()
	label.font = ToonGui.sign_font()
	label.font_size = 110
	label.outline_size = 0
	label.modulate = _INK
	label.shaded = false
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	add_child(label)
	label.transform = at * Transform3D(Basis.IDENTITY, spot)
	_letter(label, text, wide, tall)
	return label


func _letter(label: Label3D, text: String, wide: float, tall: float) -> void:
	label.text = text
	var size := label.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size)
	label.pixel_size = minf(wide / maxf(size.x, 1.0), tall / maxf(size.y, 1.0))


func _process(delta: float) -> void:
	_time += delta
	_look -= delta
	if _look <= 0.0:
		_look = 0.4
		_light_lamps()
		# A guest's game can hear who lives here a moment after the yard is built.
		for label: Label3D in _names:
			var line := _owner_line(_names[label])
			if label.text != line:
				_letter(label, line, 7.0, 1.15)
	for index in _afloat.size():
		var beat := _time * 1.1 + float(index) * 2.0
		_afloat[index].position.y = _WATER + 0.12 * sin(beat)
		_afloat[index].rotation.z = 0.035 * sin(beat * 0.8)
	for index in _swings.size():
		_swings[index].rotation.x = 0.16 * sin(_time * 1.6 + float(index) * 1.3)
	for pinwheel in _spins:
		pinwheel.rotate_object_local(Vector3.BACK, delta * (2.0 + 1.2 * sin(_time * 0.7)))
	for flame in _flames:
		flame.scale = Vector3(1.0 + 0.07 * sin(_time * 9.0), 1.0 + 0.16 * sin(_time * 7.3) * sin(_time * 3.1), 1.0 + 0.07 * cos(_time * 8.0))
		flame.rotation.y = _time * 0.9
	if _fire != null:
		_fire.light_energy = 0.55 + 0.12 * sin(_time * 8.0) * sin(_time * 5.3)
	if _spray != null:
		_spray.rotation.y = _time * 0.8
		_spray.scale.y = 1.0 + 0.03 * sin(_time * 6.0)


func _physics_process(delta: float) -> void:
	if _pad == null:
		return
	_dent = move_toward(_dent, 0.0, delta * 2.4)
	_skin.position.y = _pad.position.y + _PAD_TOP + 0.02 - 0.5 * _dent * absf(cos(_dent * 14.0))
	var body := get_parent().get_node_or_null("Player") as CharacterBody3D
	if body == null or body.has_meta("spring") or not body.is_on_floor():
		return
	var away := body.global_position - _pad.global_position
	if Vector2(away.x, away.z).length() > _PAD_REACH or absf(away.y - _PAD_TOP) > 0.7:
		return
	# playground_toon.gd throws the toon up with this.
	body.set_meta("spring", _SPRING)
	_dent = 1.0
	_boing.play()
