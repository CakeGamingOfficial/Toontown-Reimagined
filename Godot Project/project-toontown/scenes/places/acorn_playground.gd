extends RefCounted

## The Acorn Acres playground, off Donald's Dock. The ground, the Great Oak, the fence and
## the scenery are one model, and acorn_playground.json lists what is solid and where the
## rest goes. tools/acorn_playground builds both. East is +X and north is -Z.
## Chip 'n Dale's Park (zone 6000) is a different place and has its own scene.

const _FOLDER := "res://assets/neighborhoods/acorn_playground/"
const _PLAN := _FOLDER + "acorn_playground.json"
const _PLACES := _FOLDER + "acorn_places.json"
const _YARD := preload("res://scenes/places/farm_yard.gd")
const _FARM := preload("res://scenes/places/farm_playground.gd")
const _LINK := preload("res://scenes/places/farm_link.gd")
const _SLIDE := preload("res://scenes/places/acorn_slide.gd")
const _CENTER := Vector3(0.0, 0.0, 0.0)
const _SHOP_ZONE := 19521
const _TROLLEY_SCALE := 4.0
const TO_ACORN := "linktunnel_dd_1400_DNARoot"
## Where the new tunnel opens at the Dock, between the party gate and Lighthouse Lane, and
## the way out of it. Two pieces of the Dock's fence stood in this gap, and a palm in front.
const DOCK_MOUTH := Vector3(66.6, 3.7, -100.0)
const DOCK_OUT := Vector3(-0.858, 0.0, 0.514)
const _DOCK_FENCE: Array[String] = ["o68", "o211"]
const _DOCK_PALM := "prop_palm_tree_topflat5"
const _PALM_MOVES := Vector3(4.0, 0.0, 10.5)

static var _words: Dictionary = {}


static func build(zone: Node3D) -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_PLAN))
	if not (parsed is Dictionary):
		push_error("The Acorn Acres layout did not load.")
		return
	var plan: Dictionary = parsed
	_ground(zone)
	_FARM._solids(zone, plan)
	_FARM._pond(zone, plan)
	_shop(zone, "sz20_toon_landmark_hqTT_DNARoot", Vector3(0.0, 0.0, -98.0), "acorn_hq")
	_shop(zone, "sz19_toon_landmark_TT_gag_shop_DNARoot", Vector3(-62.0, 0.0, -60.0), "acorn_gag_shop")
	_shop(zone, "sz21_toon_landmark_TT_clothes_shop_DNARoot", Vector3(62.0, 0.0, -60.0), "acorn_clothing_shop")
	_shop(zone, "sz22_toon_landmark_TT_pet_shop_DNARoot", Vector3(-84.0, 0.0, 55.0), "acorn_pet_shop")
	_trolley(zone, _FARM._at(plan["trolley"]), deg_to_rad(float(plan["trolley"][3])))
	_party(zone, _FARM._at(plan["party"]), deg_to_rad(float(plan["party"][3])))
	for row: Array in plan["picnic"]:
		_FARM._picnic(zone, _FARM._at(row), deg_to_rad(float(row[3])))
	for row: Dictionary in plan["label"]:
		_FARM._label(zone, row)
	gate(zone, "linktunnel_aa_19200_DNARoot", Vector3(0.0, 0.0, 128.0), Vector3(0.0, 0.0, -1.0), "S'MORE STREET", false)
	gate(zone, "linktunnel_aa_19100_DNARoot", Vector3(-120.0, 0.0, 8.0), Vector3(1.0, 0.0, 0.0), "HICKORY HOLLOW", false)
	gate(zone, "linktunnel_aa_19300_DNARoot", Vector3(120.0, 0.0, 8.0), Vector3(-1.0, 0.0, 0.0), "PANCAKE PASS", false)
	_SLIDE.place(zone.get_parent() as Node3D, plan["slide"], _FARM._at(plan["pile"]))


## The second tunnel at the Dock.
static func open_dock(host: Node3D) -> void:
	if host.find_child(TO_ACORN, true, false) != null:
		return
	gate(host, TO_ACORN, DOCK_MOUTH, DOCK_OUT.normalized(), "DRIFTWOOD DRIVE", false)
	var fence := host.find_child("large_fence", true, false)
	if fence != null:
		for title: String in _DOCK_FENCE:
			var piece := fence.get_node_or_null(title)
			if piece != null:
				piece.free()
	var palm := host.find_child(_DOCK_PALM, true, false) as Node3D
	if palm != null:
		palm.global_position += _PALM_MOVES
	var the_log := host.find_child(TO_ACORN, true, false) as Node3D
	if the_log == null:
		return
	# It hangs off the Dock itself, not off the Dock's numbered zone, so it says where it is.
	the_log.set_meta("link_from_zone", 1000)
	var bushes := host.find_child("background_foliage", true, false)
	if bushes == null:
		return
	for found: Node in bushes.find_children("*", "MeshInstance3D", true, false):
		_clear_way(found as MeshInstance3D, the_log.global_transform.affine_inverse())


## The bushes behind the fence are one long mesh. This takes out the ones inside the log.
static func _clear_way(bushes: MeshInstance3D, to_log: Transform3D) -> void:
	if bushes.mesh == null:
		return
	var place := to_log * bushes.global_transform
	var cut := ArrayMesh.new()
	var dropped := false
	for surface: int in bushes.mesh.get_surface_count():
		var arrays := bushes.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var kept := PackedInt32Array()
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
		for corner: int in range(0, order.size(), 3):
			var box := AABB(place * points[order[corner]], Vector3.ZERO)
			box = box.expand(place * points[order[corner + 1]]).expand(place * points[order[corner + 2]])
			if box.intersects(AABB(Vector3(-13.0, -34.0, -5.0), Vector3(26.0, 38.0, 24.0))):
				dropped = true
				continue
			kept.append_array([order[corner], order[corner + 1], order[corner + 2]])
		if kept.is_empty():
			continue
		arrays[Mesh.ARRAY_INDEX] = kept
		cut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		cut.surface_set_material(cut.get_surface_count() - 1, bushes.get_active_material(surface))
	if not dropped:
		return
	bushes.mesh = cut
	var solid := false
	for child: Node in bushes.get_children():
		if child is StaticBody3D:
			solid = true
			child.free()
	if solid and cut.get_surface_count() > 0:
		bushes.create_trimesh_collision()


static func _ground(zone: Node3D) -> void:
	var model := (load(_FOLDER + "acorn_playground.glb") as PackedScene).instantiate() as Node3D
	model.name = "AcornGround"
	model.set_meta("no_solid", true)
	zone.add_child(model)
	preload("res://scenes/liquids/liquids.gd").dress(model)
	for part: Node in model.get_children():
		var title := String(part.name)
		if title.begins_with("ground_"):
			_YARD._mesh_solid(part)
		elif title.begins_with("far_") or title == "land":
			# Nobody gets close enough to see what these shade.
			(part as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _place_words(title: String) -> Dictionary:
	if _words.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_PLACES))
		if parsed is Dictionary:
			_words = parsed
	return _words.get(title, {})


## tip is the doorway, on the ground. Every front turns toward the Great Oak.
static func _shop(zone: Node3D, landmark: String, tip: Vector3, title: String) -> void:
	var about := _place_words(title)
	_YARD._modeled_shop(zone, landmark, tip, _FOLDER + title + ".glb", float(about.get("door", 0.0)) / _YARD._SHOP_SCALE, 0.0, 0.0, 0.0, 0.0, false, 0.0, 0.0, _CENTER)
	var facing: Basis = _YARD._face(tip - _CENTER)
	var back := tip - facing.z * float(about.get("door", 0.0))
	for row: Dictionary in about.get("label", []):
		var line := row.duplicate()
		var at := back + facing * _FARM._at(row["p"])
		line["p"] = [at.x, at.y, at.z]
		line["yaw"] = rad_to_deg(atan2(facing.z.x, facing.z.z))
		_FARM._label(zone, line)
	var building := zone.find_child(landmark, false, false) as Node3D
	if building == null:
		return
	_hang_leaves(zone, building, tip)
	if not landmark.contains("clothes_shop"):
		return
	# There is no porch here, so the doorstep is on the ground.
	var mouth := tip + facing.z * 0.9
	building.set_meta("own_zone", _SHOP_ZONE)
	building.set_meta("farm_mouth", mouth)
	var door: Node3D = _YARD._landmark_door(building)
	if door != null:
		door.set_meta("shop_mouth", mouth)


## The hidden landmark door still runs the trip. It is told which leaves to swing.
static func _hang_leaves(zone: Node3D, building: Node3D, tip: Vector3) -> void:
	var model: Node3D = null
	var gap := INF
	for child: Node in zone.get_children():
		# Godot renames every shop after the first, so they are known by their leaves.
		if child is Node3D and child.has_node("leaf_right"):
			var far := (child as Node3D).position.distance_to(tip)
			if far < gap:
				gap = far
				model = child as Node3D
	if model == null:
		return
	for leaf: Node in model.find_children("leaf_*", "MeshInstance3D", true, false):
		# A swinging leaf must not push the Toon. The wall behind it is solid.
		for child: Node in leaf.get_children():
			if child is StaticBody3D:
				child.free()
	# shop_door.gd hangs a door of its own on the Clothing Shop, and looks here for this.
	building.set_meta("own_leaves", model)
	for title: String in ["door_0", "door_1"]:
		var hq_door := building.find_child(title, true, false)
		if hq_door != null:
			hq_door.set_meta("own_leaves", model)
	var door: Node3D = _YARD._landmark_door(building)
	if door != null:
		door.set_meta("own_leaves", model)


static func _trolley(zone: Node3D, at: Vector3, yaw: float) -> void:
	var station := Node3D.new()
	station.name = "AcornTrolley"
	var car := Node3D.new()
	car.name = "trolley_car"
	# trolley.gd measures everything from the eleven-foot Toontown Central car.
	car.set_meta("trolley_unit", _TROLLEY_SCALE / 11.0)
	car.set_meta("trolley_skip_enter", true)
	car.set_meta("trolley_reach", 7.0)
	car.set_meta("trolley_y_up", true)
	station.add_child(car)
	var model := (load(_FOLDER + "acorn_trolley.glb") as PackedScene).instantiate() as Node3D
	model.name = "AcornTrolleyCar"
	model.set_meta("no_solid", true)
	model.scale = Vector3.ONE * _TROLLEY_SCALE
	car.add_child(model)
	var spots: Dictionary[String, Vector3] = {
		"trolley_board": Vector3(0.15, 0.35, 1.25), "trolley_step": Vector3(0.05, 0.38, 0.62),
		"trolley_seat": Vector3(-0.05, 0.62, 0.24), "trolley_exit": Vector3(0.15, 0.35, 3.8),
		"trolley_cam": Vector3(0.0, 2.0, 2.6), "trolley_cam_look": Vector3(0.0, 1.35, 0.55),
	}
	for title: String in spots:
		var spot := Marker3D.new()
		spot.name = title
		spot.position = spots[title]
		model.add_child(spot)
	_YARD._mesh_solid(model)
	station.position = at
	station.rotation.y = yaw
	zone.add_child(station)


## The Toontown Central party gate, which toon_party.gd and party_people.gd look for by name.
static func _party(zone: Node3D, at: Vector3, yaw: float) -> void:
	var party: Node3D = _YARD._pull("prop_party_gate_DNARoot")
	if party == null:
		return
	party.basis = Basis(Vector3.UP, yaw) * _YARD._UPRIGHT
	party.position = at
	zone.add_child(party)
	_YARD._PAINT.paint(party)
	_LINK._solidify(party)


## The hollow log. A closed one has boards across it, and nothing behind them yet.
static func gate(parent: Node3D, title: String, mouth: Vector3, out: Vector3, words: String, closed: bool) -> void:
	var the_log := Node3D.new()
	the_log.name = title
	var origin := Node3D.new()
	origin.name = "tunnel_origin"
	the_log.add_child(origin)
	var kind := "acorn_tunnel_closed" if closed else "acorn_tunnel"
	var model := (load(_FOLDER + kind + ".glb") as PackedScene).instantiate() as Node3D
	model.name = "HollowLog"
	model.set_meta("no_solid", true)
	# Model up becomes local Z, and the front becomes local Y, the way out.
	model.basis = Basis(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, 1.0, 0.0))
	the_log.add_child(model)
	var side := 5.4
	for way: float in [-1.0, 1.0]:
		the_log.add_child(_YARD._solid(Vector3(side, 26.0, 28.0), Vector3(way * (8.0 + side * 0.5), -13.0, 14.0)))
	the_log.add_child(_YARD._solid(Vector3(16.0, 26.0, 13.0), Vector3(0.0, -13.0, 21.5)))
	the_log.add_child(_YARD._solid(Vector3(16.0, 1.6, 28.0), Vector3(0.0, -0.4 if closed else -26.0, 14.0)))
	the_log.add_child(_YARD._solid(Vector3(26.0, 28.0, 1.0), Vector3(0.0, -14.0, -0.45)))
	for row: Dictionary in _place_words(kind).get("label", []):
		var line := row.duplicate()
		line["t"] = words
		line["yaw"] = 0.0
		_FARM._label(model, line)
	parent.add_child(the_log)
	_LINK._seat_mouth(the_log, mouth, out)
