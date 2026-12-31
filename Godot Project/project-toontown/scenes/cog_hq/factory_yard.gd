extends RefCounted

## The four Factories in the yard at Sellbot HQ. The building was made with a front and a
## side doorway. The Oil Factory keeps the front one, the Gear Factory has the side one,
## and the Wire and Body Factories get a small entrance on each side of the front door.
## Each door has the Factory's name on it.

## How far a new entrance is from the front door: to the side, and out from the wall.
const SIDE := 27.5
const OUT := 13.0
const _WALL := preload("res://assets/cog_hq/hd/sellbot_factory_52.png")
const _BRASS := Color(0.86, 0.66, 0.2)


## Moves a car that was stood in the front door to its own entrance, and builds that.
static func add_entrance(geom: Node3D, front: Node3D, car: Node3D, way: float) -> void:
	var from := _frame_of(front)
	var frame := _doorway(geom, front)
	if frame == null:
		return
	var move := from.basis.x * way * SIDE + from.basis.z * OUT
	car.global_position += move
	var copy := frame.duplicate() as Node3D
	copy.name = "FactoryDoor%d" % (2 if way < 0.0 else 3)
	frame.get_parent().add_child(copy)
	copy.global_transform = frame.global_transform
	copy.global_position += move
	var box := _bounds(frame, from)
	var made := StaticBody3D.new()
	made.name = "FactoryPorch%d" % (2 if way < 0.0 else 3)
	made.collision_layer = 1
	made.collision_mask = 0
	geom.add_child(made)
	made.global_transform = Transform3D(from.basis, from.origin + move)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = _WALL
	paint.uv1_triplanar = true
	paint.uv1_scale = Vector3.ONE * 0.08
	paint.roughness = 1.0
	paint.metallic_specular = 0.0
	paint.albedo_color = Color(0.8, 0.8, 0.82)
	var wide := box.size.x
	var middle := box.get_center().x
	var tall := box.end.y - 0.2
	var deep := OUT + 3.0
	# The porch goes back into the building's wall, and the car stands inside it.
	for side: float in [-1.0, 1.0]:
		_slab(made, Vector3(1.0, tall, deep + box.get_center().z), Vector3(middle + side * (wide * 0.5 - 0.7), tall * 0.5, (box.get_center().z - deep) * 0.5), paint)
	_slab(made, Vector3(wide - 0.4, 1.0, deep + box.get_center().z), Vector3(middle, tall - 0.4, (box.get_center().z - deep) * 0.5), paint)
	var trim := StandardMaterial3D.new()
	trim.albedo_color = Color(0.36, 0.3, 0.28)
	_slab(made, Vector3(wide + 1.0, 0.8, deep + box.get_center().z + 0.6), Vector3(middle, tall + 0.4, (box.get_center().z - deep) * 0.5), trim)
	# The door frame was solid in the map. The copy brings its own solids.
	for side: float in [-1.0, 1.0]:
		var jamb := (wide - 13.0) * 0.5
		_solid(made, Vector3(jamb, tall, box.size.z), Vector3(middle + side * (wide - jamb) * 0.5, tall * 0.5, box.get_center().z))


## The name goes on the beam over the door.
static func add_sign(geom: Node3D, car: Node3D, door: Node3D, title: String, which := -1) -> void:
	var at := _frame_of(car)
	var frame := door if door != null else _doorway(geom, car)
	if frame == null:
		return
	var box := _bounds(frame, at)
	var the_sign := Node3D.new()
	the_sign.name = "FactorySign"
	geom.add_child(the_sign)
	the_sign.global_transform = Transform3D(at.basis, at * Vector3(box.get_center().x, box.end.y - 2.0, box.end.z + 0.15))
	var rim := StandardMaterial3D.new()
	rim.albedo_color = _BRASS
	var back := StandardMaterial3D.new()
	back.albedo_color = Color(0.13, 0.13, 0.16)
	_plate(the_sign, Vector3(17.0, 3.4, 0.4), Vector3.ZERO, rim)
	_plate(the_sign, Vector3(16.4, 2.8, 0.4), Vector3(0.0, 0.0, 0.1), back)
	var label := Label3D.new()
	label.text = title.to_upper()
	label.font = ToonGui.suit_font()
	label.font_size = 96
	label.pixel_size = minf(15.0 / label.font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x, 0.022)
	label.outline_size = 0
	label.modulate = Color(1.0, 0.85, 0.4)
	label.shaded = false
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.position.z = 0.34
	the_sign.add_child(label)
	preload("res://scenes/cog_hq/facility_rank.gd").hang(geom, "sellbot_factory_exterior.tscn", which, 8.4, the_sign.global_transform, Vector3(0.0, 3.4, 0.2))


## A car's place with Y up and Z pointing out of the door.
static func _frame_of(car: Node3D) -> Transform3D:
	var out := -car.global_transform.basis.y
	out.y = 0.0
	out = out.normalized()
	return Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), car.global_position)


## The riveted frame in the map that is nearest to a car.
static func _doorway(geom: Node3D, car: Node3D) -> Node3D:
	var best: Node3D = null
	var near := 30.0
	for node: Node in geom.find_children("doorway*", "Node3D", true, false):
		var box := _bounds(node as Node3D, Transform3D.IDENTITY)
		if box.size == Vector3.ZERO:
			continue
		var middle := box.get_center()
		var gap := Vector2(middle.x - car.global_position.x, middle.z - car.global_position.z).length()
		if gap < near:
			near = gap
			best = node as Node3D
	return best


static func _bounds(node: Node3D, from: Transform3D) -> AABB:
	var found := AABB()
	var into := from.affine_inverse()
	var meshes: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for mesh: MeshInstance3D in meshes:
		var box := into * mesh.global_transform * mesh.get_aabb()
		found = box if found.size == Vector3.ZERO else found.merge(box)
	return found


static func _slab(onto: StaticBody3D, size: Vector3, at: Vector3, paint: Material) -> void:
	_plate(onto, size, at, paint)
	_solid(onto, size, at)


static func _plate(onto: Node3D, size: Vector3, at: Vector3, paint: Material) -> void:
	var box := BoxMesh.new()
	box.size = size
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	mesh.material_override = paint
	mesh.position = at
	onto.add_child(mesh)


static func _solid(onto: StaticBody3D, size: Vector3, at: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = at
	onto.add_child(shape)
