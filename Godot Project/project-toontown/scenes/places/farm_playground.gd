extends RefCounted

## The Funny Farm playground. The ground, the terrace, the fence and the scenery are
## one model, and funny_playground.json lists what is solid and where the rest goes.
## tools/funny_farm_playground builds both. East is +X and north is -Z.
## Toon HQ, the Gag Shop and the Clothing Shop share the terrace. The pond, the
## orchard, the crops, the slide and the trolley are on the lower lawn.

const _GROUND := preload("res://assets/neighborhoods/funny_farm/playground_new/funny_playground.glb")
const _PLAN := "res://assets/neighborhoods/funny_farm/playground_new/funny_playground.json"
const _YARD := preload("res://scenes/places/farm_yard.gd")
const _SPIN := preload("res://scenes/places/farm_mill_spin.gd")
const _UPRIGHT := Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0))
## The shops on the terrace turn toward the middle of it.
const _SQUARE := Vector3(0.0, 0.0, -46.0)
const _TERRACE := 4.0
## Where each tunnel opens, and the way out of it into the playground.
const GATES := [
	["linktunnel_ff_7100_DNARoot", Vector3(0.0, 0.0, 128.0), Vector3(0.0, 0.0, -1.0), "BARNYARD BOULEVARD"],
	["linktunnel_ff_7200_DNARoot", Vector3(-120.0, 0.0, 8.0), Vector3(1.0, 0.0, 0.0), "HAYWIRE HIGHWAY"],
	["linktunnel_ff_7300_DNARoot", Vector3(120.0, 0.0, 8.0), Vector3(-1.0, 0.0, 0.0), "PITCHFORK PLACE"],
]


static func build(zone: Node3D) -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_PLAN))
	if not (parsed is Dictionary):
		push_error("The Funny Farm layout did not load.")
		return
	var plan: Dictionary = parsed
	_ground(zone, plan)
	_solids(zone, plan)
	_pond(zone, plan)
	_shops(zone)
	_YARD.place_trolley(zone, _at(plan["trolley"]), deg_to_rad(float(plan["trolley"][3])))
	_YARD.place_windmill(zone, _at(plan["mill"]))
	_YARD.place_slide(zone, _at(plan["slide"]))
	_YARD.place_gazebo(zone, _at(plan["gazebo"]), PI * -0.25)
	for row: Array in plan["picnic"]:
		_picnic(zone, _at(row), deg_to_rad(float(row[3])))
	for row: Array in plan["tree"]:
		_YARD.place_tree(zone, _at(row), float(row[3]), deg_to_rad(float(row[4])))
	var beds: Array = plan["flower"]
	for index in beds.size():
		_YARD._flower_bed(zone, _at(beds[index]), index)
	for row: Dictionary in plan["label"]:
		_label(zone, row)


static func _at(row: Array) -> Vector3:
	return Vector3(float(row[0]), float(row[1]), float(row[2]))


static func _ground(zone: Node3D, plan: Dictionary) -> void:
	var model := _GROUND.instantiate() as Node3D
	model.name = "FarmGround"
	model.set_meta("no_solid", true)
	zone.add_child(model)
	preload("res://scenes/liquids/liquids.gd").dress(model)
	for part in model.get_children():
		if String(part.name).begins_with("ground_"):
			_YARD._mesh_solid(part)
		elif String(part.name).begins_with("far_") or part.name == &"land":
			# Nobody gets close enough to see what these shade.
			(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for row: Dictionary in plan["move"]:
		var blades := model.find_child(String(row["n"]), true, false) as Node3D
		if blades == null:
			continue
		var axis: Array = row["axis"]
		blades.set_script(_SPIN)
		blades.set("axis", _at(axis).normalized())
		blades.set("speed", float(row["speed"]))


static func _solids(zone: Node3D, plan: Dictionary) -> void:
	var body := StaticBody3D.new()
	body.name = "FarmSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	zone.add_child(body)
	for row: Array in plan["solid"]:
		var box := BoxShape3D.new()
		box.size = Vector3(float(row[3]), float(row[4]), float(row[5]))
		_add(body, box, _at(row), deg_to_rad(float(row[6])))
	for row: Array in plan["post"]:
		var post := CylinderShape3D.new()
		post.radius = float(row[3])
		post.height = float(row[4])
		_add(body, post, _at(row) + Vector3.UP * post.height * 0.5, 0.0)
	# Thick enough that a Toon at full speed never gets through.
	for row: Array in plan["wall"]:
		var from := Vector2(float(row[0]), float(row[1]))
		var to := Vector2(float(row[2]), float(row[3]))
		var wall := BoxShape3D.new()
		wall.size = Vector3(from.distance_to(to) + 0.3, float(row[5]), 1.4)
		var middle := (from + to) * 0.5
		_add(body, wall, Vector3(middle.x, float(row[4]) + wall.size.y * 0.5, middle.y), -(to - from).angle())
	for row: Array in plan["hull"]:
		var points := PackedVector3Array()
		for corner: Array in row:
			points.append(_at(corner))
		var hull := ConvexPolygonShape3D.new()
		hull.points = points
		_add(body, hull, Vector3.ZERO, 0.0)


static func _add(body: StaticBody3D, shape: Shape3D, at: Vector3, yaw: float) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = at
	node.rotation.y = yaw
	body.add_child(node)


## fishing_spots.gd hangs the fish on fishing_pond, which lies the way the original
## ponds do. The water itself is in the ground model.
static func _pond(zone: Node3D, plan: Dictionary) -> void:
	var pond := Node3D.new()
	pond.name = "fishing_pond"
	pond.basis = _UPRIGHT
	zone.add_child(pond)
	_YARD.place_docks(zone, plan["dock"])
	var stand := Node3D.new()
	stand.name = "npc_fisherman_origin_0"
	stand.transform = Transform3D(_UPRIGHT.rotated(Vector3.UP, deg_to_rad(float(plan["fisher"][3]))), _at(plan["fisher"]))
	zone.add_child(stand)


static func _shops(zone: Node3D) -> void:
	_YARD.place_hq(zone, Vector3(0.0, _TERRACE, -98.0), _SQUARE)
	_YARD.place_gag_shop(zone, Vector3(-56.0, _TERRACE, -80.0), _SQUARE)
	_YARD.place_clothes_shop(zone, Vector3(56.0, _TERRACE, -80.0), _SQUARE)
	_YARD.place_pet_shop(zone, Vector3(98.0, 0.0, 59.0), Vector3(0.0, 0.0, 40.0))


## Acorn Acres keeps all its tables in one file. This takes the first one.
static func _picnic(zone: Node3D, at: Vector3, yaw: float) -> void:
	var tables := (load(_YARD._PICNIC) as PackedScene).instantiate()
	var table := tables.find_child("game_table_1", true, false) as Node3D
	if table != null:
		var place := Transform3D.IDENTITY
		var above: Node = table
		while above is Node3D:
			place = (above as Node3D).transform * place
			above = above.get_parent()
		table.get_parent().remove_child(table)
		table.owner = null
		var holder := Node3D.new()
		holder.name = "FarmPicnic"
		holder.position = at
		holder.rotation.y = yaw
		zone.add_child(holder)
		holder.add_child(table)
		table.transform = place
		var middle := _middle(holder)
		table.position -= Vector3(middle.x, middle.y, middle.z)
	tables.free()


## The middle of everything in it, on the ground.
static func _middle(holder: Node3D) -> Vector3:
	var box := AABB()
	var first := true
	for node in holder.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var part := holder.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		box = part if first else box.merge(part)
		first = false
	return Vector3(box.get_center().x, box.position.y, box.get_center().z)


static func _label(zone: Node3D, row: Dictionary) -> void:
	var label := Label3D.new()
	label.name = "FarmLetters"
	label.text = String(row["t"])
	label.font = ToonGui.sign_font()
	label.font_size = 120
	label.outline_size = 0
	label.shaded = false
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	var ink: Array = row["c"]
	label.modulate = Color(ink[0], ink[1], ink[2])
	var size := label.font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size)
	label.pixel_size = minf(float(row["w"]) / size.x, float(row["h"]) / size.y)
	label.position = _at(row["p"])
	label.rotation.y = deg_to_rad(float(row["yaw"]))
	zone.add_child(label)
