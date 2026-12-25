extends RefCounted

## The Funny Farm barn tunnel, and the shops, the trolley and the other models that
## farm_playground.gd puts in the playground. One foot is one unit here.
## Shop barns keep the Toontown Central landmark doors so the rooms still open.

const _TT := "res://assets/neighborhoods/toontown_central/toontown_central.glb"
const _PICNIC := "res://assets/neighborhoods/acorn_acres/picnic_tables.glb"


# Panda Z-up on the Central export becomes Godot Y-up.
const _UPRIGHT := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))

static var _central: Node


## The barn from FF_Tunnel_Central_Opening.glb at 50,000 triangles, with a side
## passage the size of the ones in the other tunnels. The toon runs in and
## turns left on every tunnel, so the barn needs somewhere to turn.
const _GATE := "res://assets/neighborhoods/funny_farm/FF_Tunnel_Curved.glb"
const _GATE_SCALE := 18.0
const _CENTRAL_OPENING_SIGN_LIFT := 0.9394
const _SLIDE := "res://assets/neighborhoods/funny_farm/CowSlide.glb"
const _SLIDE_SCALE := 10.0
const _GAG_SHOP := "res://assets/neighborhoods/funny_farm/FF_GagShop.glb"
const _PET_SHOP := "res://assets/neighborhoods/funny_farm/FF_PetShop.glb"
const _CLOTHES := "res://assets/neighborhoods/funny_farm/FF_ClothingShop.glb"
const _HQ_DOORS := preload("res://scenes/interiors/toon_hq_door.gd")
const _DOCK := "res://assets/neighborhoods/funny_farm/haywire/dock.glb"
const _HQ_MODEL := "res://assets/neighborhoods/funny_farm/FF_ToonHQ.glb"
const _GAZEBO := "res://assets/neighborhoods/funny_farm/FF_Gazebo.glb"
const _FLOWERS := "res://assets/neighborhoods/funny_farm/FF_Flowers.glb"
const _WINDMILL := "res://assets/neighborhoods/funny_farm/FF_Windmill.glb"
const _TROLLEY := "res://assets/neighborhoods/funny_farm/FF_Trolley.glb"
const _MILL_SCALE := 14.0
# Meshy export is ~1 m across; playground units are feet, not barn prop scale.
const _TROLLEY_SCALE := 4.0
const _SHOP_SCALE := 16.0
## How high the clothing shop's doorstep is.
const _PORCH := 2.3
# The pieces are modeled in meters. The playground is in feet.
const _FENCE_SCALE := 3.28084
const _PAINT := preload("res://assets/neighborhoods/toontown_central/ttc_paint.gd")


## The modeled barn. Local +Y points out of the mouth, local +Z is up,
## and tunnel_origin sits on the mouth floor so the existing tunnel trip fits.
## The glb is Y-up with its detailed face on +Z. It is turned to face +Y.
static func barn_gate(line_top: String, line_bottom: String) -> Node3D:
	var barn := Node3D.new()
	barn.name = "BarnGate"
	var origin := Node3D.new()
	origin.name = "tunnel_origin"
	barn.add_child(origin)
	var packed := load(_GATE) as PackedScene
	if packed != null:
		var model := packed.instantiate() as Node3D
		if model != null:
			model.name = "FFTunnel"
			model.set_meta("no_solid", true)
			# Right-handed: model up (Y) becomes Z, model front (+Z) becomes +Y.
			model.basis = Basis(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, 1.0, 0.0))
			model.scale = Vector3(_GATE_SCALE, _GATE_SCALE, _GATE_SCALE)
			model.position = Vector3(0.0, -0.58 * _GATE_SCALE, 0.83 * _GATE_SCALE)
			barn.add_child(model)
			# Making every triangle solid froze the way in, so the two sides, the
			# lintel and the back are plain boxes.
			_gate_collision(barn)
	# The larger arch shifts the signboard up without changing sign width.
	var sign_lift := _CENTRAL_OPENING_SIGN_LIFT
	if line_bottom == "":
		_tunnel_line(barn, line_top, 14.4 + sign_lift, 1.5, 13.0)
	else:
		_tunnel_line(barn, line_top, 15.2 + sign_lift, 1.15, 13.0)
		_tunnel_line(barn, line_bottom, 13.6 + sign_lift, 1.15, 12.0)
	return barn


static func _tunnel_line(barn: Node3D, text: String, high: float, tall: float, wide: float) -> void:
	if text == "":
		return
	var label := Label3D.new()
	label.name = "StreetName"
	label.text = text
	label.font = ToonGui.sign_font()
	label.font_size = 110
	label.pixel_size = 0.01
	label.modulate = Color(0.22, 0.13, 0.06, 1.0)
	label.outline_size = 0
	label.shaded = false
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.double_sided = true
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ascent: float = label.font.get_ascent(110)
	var measured: Vector2 = label.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 110)
	var by_height := tall / maxf(ascent * label.pixel_size, 0.001)
	var by_width := wide / maxf(measured.x * label.pixel_size, 0.001)
	var fit := minf(by_height, by_width)
	# Outside the mouth is local +Y. The negative width keeps the line left to right.
	label.basis = Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, -1.0, 0.0))
	label.scale = Vector3(-fit, fit, 1.0)
	# The board face is recessed just inside the trim. Sit the letters on it.
	label.position = Vector3(0.0, -0.85, high)
	barn.add_child(label)


static func _gate_collision(barn: Node3D) -> void:
	var s := _GATE_SCALE
	var half_w := 0.95 * s
	var hole := 8.0
	var depth := 26.6
	var height := 1.66 * s
	var thick := half_w - hole
	barn.add_child(_solid(Vector3(thick, depth, height), Vector3(-(hole + thick * 0.5), -depth * 0.5, height * 0.5)))
	barn.add_child(_solid(Vector3(thick, depth, height), Vector3(hole + thick * 0.5, -depth * 0.5, height * 0.5)))
	var header_h := height * 0.42
	barn.add_child(_solid(Vector3(hole * 2.0, depth, header_h), Vector3(0.0, -depth * 0.5, height - header_h * 0.5)))
	barn.add_child(_solid(Vector3(hole * 2.0, 1.6, height), Vector3(0.0, -depth + 0.8, height * 0.5)))
	# Some streets have no ground inside the arch.
	barn.add_child(_solid(Vector3(half_w * 2.0, depth, 1.0), Vector3(0.0, -depth * 0.5, -0.45)))


## tip is the doorway, on the ground, and the front turns toward look.
static func place_hq(zone: Node3D, tip: Vector3, look: Vector3) -> void:
	_modeled_shop(zone, "sz20_toon_landmark_hqTT_DNARoot", tip, _HQ_MODEL, 0.49, 1.21, 1.90, -0.49, 0.50, false, 0.0, 0.0, look)


static func place_gag_shop(zone: Node3D, tip: Vector3, look: Vector3) -> void:
	_modeled_shop(zone, "sz19_toon_landmark_TT_gag_shop_DNARoot", tip, _GAG_SHOP, 0.30, 1.41, 1.90, -0.87, 0.58, false, 0.0, 0.0, look)


## The doorway is left of the middle of the shell.
static func place_clothes_shop(zone: Node3D, tip: Vector3, look: Vector3) -> void:
	_modeled_shop(zone, "sz21_toon_landmark_TT_clothes_shop_DNARoot", tip, _CLOTHES, 0.467, 1.684, 1.90, -0.816, 0.36, false, -0.215, -0.215, look)


static func place_pet_shop(zone: Node3D, tip: Vector3, look: Vector3) -> void:
	_modeled_shop(zone, "sz22_toon_landmark_TT_pet_shop_DNARoot", tip, _PET_SHOP, 0.42, 1.42, 1.90, -0.46, 0.45, false, 0.0, 0.0, look)


## The Toontown Central tree. farm_playground.gd puts a post around the trunk.
static func place_tree(zone: Node3D, at: Vector3, size: float, yaw: float) -> void:
	var tree := _pull("prop_tree_large_ur_DNARoot")
	if tree == null:
		return
	tree.name = "FarmTree"
	tree.set_meta("no_solid", true)
	tree.basis = (Basis(Vector3.UP, yaw) * _UPRIGHT).scaled(Vector3.ONE * size)
	tree.position = at
	zone.add_child(tree)


## The modeled barn faces the plaza. Its doorway is local +Z at door_z, and the
## landmark door is parked there so the shop still opens. The landmark itself stays hidden.
static func _modeled_shop(zone: Node3D, source_name: String, tip: Vector3, path: String, door_z: float, _wide: float, _tall: float, _back: float, _opening: float, flip_front: bool = false, door_x: float = 0.0, _opening_x: float = 0.0, look: Vector3 = Vector3.ZERO) -> void:
	var packed := load(path) as PackedScene
	if packed == null:
		return
	var model := packed.instantiate() as Node3D
	if model == null:
		return
	var facing := _face(tip - look)
	var aim := facing.z
	model.name = "FarmShop"
	model.set_meta("no_solid", true)
	if flip_front:
		model.basis = Basis(-facing.x, facing.y, -facing.z)
	else:
		model.basis = facing
	# Scale after this. Reading basis once scale is set would apply the doorway offset twice.
	var door_local := Vector3(door_x, 0.0, door_z)
	model.position = tip - model.basis * (door_local * _SHOP_SCALE)
	model.scale = Vector3(_SHOP_SCALE, _SHOP_SCALE, _SHOP_SCALE)
	_PAINT.paint(model)
	_mesh_solid(model)
	zone.add_child(model)
	var landmark := _pull(source_name)
	if landmark == null:
		return
	landmark.basis = facing * _UPRIGHT
	if source_name.contains("clothes_shop"):
		# shop_door hangs the clothing door on this local point. Park that point on the new doorway.
		var pivot := Vector3(-4.672, -0.77, 3.827)
		landmark.position = tip - landmark.basis * pivot
		# The porch keeps a Toon 1.6 from the doorway, and shop_door.gd listens within 1.
		landmark.set_meta("farm_mouth", tip + aim * 0.9 + Vector3.UP * _PORCH)
		landmark.set_meta("farm_forward", aim)
	else:
		landmark.position = tip
	zone.add_child(landmark)
	var door := _landmark_door(landmark)
	if door != null and not source_name.contains("clothes_shop"):
		var shift := tip - door.global_position
		shift.y = 0.0
		landmark.global_position += shift
		# The pet shop and gag shop interiors look this door up. Point it out of the new doorway.
		if source_name.contains("pet_shop") or source_name.contains("gag_shop"):
			door.set_meta("shop_mouth", tip)
			door.set_meta("shop_forward", aim)
			door.set_meta("shop_shell", 0.0)
		door.visible = false
	if door != null and source_name.contains("clothes_shop"):
		# A Toon coming back out is stood in front of this door, not the swinging one.
		door.global_position = tip
		door.set_meta("shop_mouth", landmark.get_meta("farm_mouth"))
		door.set_meta("shop_forward", aim)
	if source_name.contains("toon_landmark_hq"):
		_seat_hq_doors(landmark, tip, facing)
	_hide_meshes(landmark)


static func _landmark_door(node: Node) -> Node3D:
	if node is Node3D:
		var node_name := str(node.name)
		if node_name.begins_with("door_double_") and not node_name.contains("flat") and not node_name.contains("hole") and not node_name.ends_with("_left") and not node_name.ends_with("_right"):
			return node as Node3D
	for child in node.get_children():
		var found := _landmark_door(child)
		if found != null:
			return found
	return null


static func _seat_hq_doors(landmark: Node3D, tip: Vector3, facing: Basis) -> void:
	var index := 0
	while index < 2:
		# The door hangs on this marker, so the marker goes first.
		var origin := _named(landmark, "door_origin_%d" % index)
		if origin != null:
			origin.global_position = tip
			# Y is the way out. The second door is on the side of the building this
			# came from, so leaving by it put a Toon behind the barn.
			origin.global_basis = Basis(-facing.x, facing.z, Vector3.UP)
		var door := _named(landmark, "door_%d" % index)
		if door != null:
			# Each leaf has its door's number after its name.
			var left: Node3D = _HQ_DOORS._find_starting(door, "leftDoor")
			var right: Node3D = _HQ_DOORS._find_starting(door, "rightDoor")
			if left != null and right != null:
				var mid := (left.global_position + right.global_position) * 0.5
				door.global_position += tip - mid
			else:
				door.global_position = tip
		index += 1


static func _named(node: Node, wanted: String) -> Node3D:
	if node is Node3D and str(node.name) == wanted:
		return node as Node3D
	for child in node.get_children():
		var found := _named(child, wanted)
		if found != null:
			return found
	return null


## A dock's origin is where a Toon stands to cast, three units short of the end
## over the water. A row is x, y, z and the way it faces in degrees.
static func place_docks(zone: Node3D, rows: Array) -> void:
	var packed := load(_DOCK) as PackedScene
	if packed == null:
		return
	for row: Array in rows:
		var dock := packed.instantiate() as Node3D
		dock.name = "PondDock"
		dock.set_meta("no_solid", true)
		dock.position = Vector3(float(row[0]), float(row[1]), float(row[2]))
		dock.rotation_degrees.y = float(row[3])
		zone.add_child(dock, true)
		var body := StaticBody3D.new()
		body.name = "DockSolid"
		dock.add_child(body)
		var hull := ConvexPolygonShape3D.new()
		var points := PackedVector3Array()
		for side: float in [-2.4, 2.4]:
			points.append(Vector3(side, 0.0, -3.0))
			points.append(Vector3(side, 0.0, 8.8))
			points.append(Vector3(side, -0.9, 10.6))
			points.append(Vector3(side, -0.9, -3.0))
		hull.points = points
		var deck := CollisionShape3D.new()
		deck.shape = hull
		body.add_child(deck)
		# A rail across the end and one down each side, over the water.
		body.add_child(_shape(Vector3(5.4, 3.0, 0.8), Vector3(0.0, 1.5, -2.9)))
		for side: float in [-2.6, 2.6]:
			body.add_child(_shape(Vector3(0.5, 3.0, 8.0), Vector3(side, 1.5, 1.2)))


static func place_gazebo(zone: Node3D, at: Vector3, yaw: float) -> void:
	var packed := load(_GAZEBO) as PackedScene
	if packed == null:
		return
	var model := packed.instantiate() as Node3D
	if model == null:
		return
	model.name = "Gazebo"
	model.set_meta("no_solid", true)
	model.position = at
	model.rotation.y = yaw
	model.scale = Vector3(12.0, 12.0, 12.0)
	_PAINT.paint(model)
	_mesh_solid(model)
	zone.add_child(model)


static func _shape(size: Vector3, at: Vector3) -> CollisionShape3D:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	return shape


static func _hide_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).visible = false
	if node is StaticBody3D:
		var body := node as StaticBody3D
		body.collision_layer = 0
		body.collision_mask = 0
	for child in node.get_children():
		_hide_meshes(child)


static func place_trolley(zone: Node3D, at: Vector3, yaw: float) -> void:
	var packed := load(_TROLLEY) as PackedScene
	if packed == null:
		return
	var station := Node3D.new()
	station.name = "FarmTrolley"
	var car := Node3D.new()
	car.name = "trolley_car"
	# Boarding, travel, and bench offsets in trolley.gd assume Toon Central size (~11 ft).
	car.set_meta("trolley_unit", _TROLLEY_SCALE / 11.0)
	car.set_meta("trolley_skip_enter", true)
	car.set_meta("trolley_reach", 7.0)
	car.set_meta("trolley_y_up", true)
	# trolley.gd rolls the car along the station's X, which is the way it is long.
	station.add_child(car)
	var model := packed.instantiate() as Node3D
	if model == null:
		return
	model.name = "FunnyFarmsTrolley"
	model.set_meta("no_solid", true)
	# Y-up glTF. Do not use _seat/_UPRIGHT here; that basis is only for Central DNA props.
	model.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * _TROLLEY_SCALE), Vector3.ZERO)
	_PAINT.paint(model)
	car.add_child(model)
	var board := Marker3D.new()
	board.name = "trolley_board"
	board.position = Vector3(0.15, 0.35, 1.25)
	model.add_child(board)
	var step := Marker3D.new()
	step.name = "trolley_step"
	step.position = Vector3(0.05, 0.35, 0.85)
	model.add_child(step)
	var seat := Marker3D.new()
	seat.name = "trolley_seat"
	seat.position = Vector3(-0.05, 0.65, 0.55)
	model.add_child(seat)
	var exit := Marker3D.new()
	exit.name = "trolley_exit"
	# Past the boarding trigger. The door reach is 7 ft; this is about 10 ft out on the step side.
	exit.position = Vector3(0.15, 0.35, 3.8)
	model.add_child(exit)
	var cam := Marker3D.new()
	cam.name = "trolley_cam"
	# Boarding side (+Z on the glTF). Pull back toward the plaza, not down the track.
	cam.position = Vector3(0.0, 2.0, 2.6)
	model.add_child(cam)
	var cam_look := Marker3D.new()
	cam_look.name = "trolley_cam_look"
	cam_look.position = Vector3(0.0, 1.35, 0.55)
	model.add_child(cam_look)
	_mesh_solid(model)
	station.position = at
	station.rotation.y = yaw
	zone.add_child(station)


static func place_windmill(zone: Node3D, at: Vector3) -> void:
	var packed := load(_WINDMILL) as PackedScene
	if packed == null:
		return
	var mill := packed.instantiate() as Node3D
	if mill == null:
		return
	mill.name = "Windmill"
	mill.set_meta("no_solid", true)
	# The door and the rotor are on the model's +Z, so that face looks toward the plaza.
	mill.basis = _face(at)
	mill.scale = Vector3(_MILL_SCALE, _MILL_SCALE, _MILL_SCALE)
	mill.position = at
	_PAINT.paint(mill)
	var tower := mill.find_child("Tower", true, false)
	if tower != null:
		_mesh_solid(tower)
	var rotor := mill.find_child("Rotor", true, false) as Node3D
	if rotor != null:
		rotor.set_script(load("res://scenes/places/farm_spin.gd") as Script)
	zone.add_child(mill)


static func place_slide(zone: Node3D, at: Vector3) -> void:
	var rig := Node3D.new()
	rig.name = "CowSlide"
	rig.position = at
	rig.basis = _face(rig.position)
	var packed := load(_SLIDE) as PackedScene
	if packed != null:
		var model := packed.instantiate() as Node3D
		if model != null:
			model.name = "CowSlideModel"
			model.set_meta("no_solid", true)
			# The imported node already sits the mesh on y=0. The cow is on local -Z,
			# so leaving this unspun points the chute away from the playground.
			model.rotation.y = 0.0
			model.scale = Vector3(_SLIDE_SCALE, _SLIDE_SCALE, _SLIDE_SCALE)
			rig.add_child(model)
			_mesh_solid(model)
	zone.add_child(rig)


static func _mesh_solid(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		if mesh.mesh != null:
			var before := mesh.get_child_count()
			mesh.create_trimesh_collision()
			var index := before
			while index < mesh.get_child_count():
				var body := mesh.get_child(index) as StaticBody3D
				if body != null:
					body.collision_layer = 1
					body.collision_mask = 0
					var shape_index := 0
					while shape_index < body.get_child_count():
						var shape_node := body.get_child(shape_index) as CollisionShape3D
						if shape_node != null:
							var poly := shape_node.shape as ConcavePolygonShape3D
							if poly != null:
								poly.backface_collision = true
						shape_index += 1
				index += 1
	var next := 0
	while next < node.get_child_count():
		_mesh_solid(node.get_child(next))
		next += 1


static func _seat(node: Node3D, at: Vector3, yaw: float) -> void:
	node.basis = Basis(Vector3.UP, yaw) * _UPRIGHT
	node.position = at


static func _pull(node_name: String) -> Node3D:
	if _central == null or not is_instance_valid(_central):
		var packed := load(_TT) as PackedScene
		if packed == null:
			return null
		_central = packed.instantiate()
	var found := _central.find_child(node_name, true, false) as Node3D
	if found == null:
		return null
	return found.duplicate() as Node3D


static func _face(at: Vector3) -> Basis:
	var aim := Vector3(-at.x, 0.0, -at.z)
	if aim.length_squared() < 1.0:
		aim = Vector3(0.0, 0.0, 1.0)
	aim = aim.normalized()
	var side := Vector3.UP.cross(aim)
	return Basis(side, Vector3.UP, aim)


static func _flower_bed(zone: Node3D, at: Vector3, which: int) -> void:
	var packed := load(_FLOWERS) as PackedScene
	if packed == null:
		return
	var bed := packed.instantiate() as Node3D
	if bed == null:
		return
	bed.name = "FlowerBed"
	bed.set_meta("no_solid", true)
	bed.rotation.y = float(which) * 0.9
	# The mesh floor is at local y=-0.239. The scale is meters to feet.
	bed.scale = Vector3(_FENCE_SCALE, _FENCE_SCALE, _FENCE_SCALE)
	bed.position = at + Vector3(0.0, 0.239 * _FENCE_SCALE, 0.0)
	_PAINT.paint(bed)
	_mesh_solid(bed)
	zone.add_child(bed)


static func _solid(size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = at
	body.name = "GateSolid"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	return body


static func _pad(size: Vector3, at: Vector3, color: Color, node_name: String) -> MeshInstance3D:
	var box := _painted(BoxMesh.new(), color)
	(box.mesh as BoxMesh).size = size
	box.position = at
	box.name = node_name
	return box


static func _painted(shape: Mesh, color: Color) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh
