extends Node3D

## Builds static trimesh collision from the opaque meshes.
## Leaf cards and the sky dome stay non-solid so they don't become invisible walls.
## Street blocks are baked first, in street_batch.gd, so a block is one solid
## instead of a few hundred. The street script calls finish() after it has
## closed doors and hidden the baked shadow cards.

const _BATCH := preload("res://scenes/playgrounds/street_batch.gd")
const _LIQUIDS := preload("res://scenes/liquids/liquids.gd")
const _SEAMS := preload("res://scenes/streets/curb_seams.gd")
const _SOLIDS := "res://assets/neighborhoods/toontown_central/playground_solids.json"
const _WALL_THICK := 1.0
const _WALL_SPAN := 30.0
const _PIER_FLOOR := 0.2

var _built := false
var _loose: Array[Node3D] = []
var _undrawn: Array[Node3D] = []
var _zones: Array[Node3D] = []
var _warmed := 0
var _paint := preload("res://scenes/streets/street_paint.gd").new()
var _lawbot := false
var _pet_record: Dictionary = {}
var _clothes_record: Dictionary = {}


static func finish(host: Node, flat: bool) -> void:
	if host.has_method("build_street"):
		host.call("build_street", flat)
	for child in host.get_children():
		finish(child, flat)


func _ready() -> void:
	if not Engine.is_editor_hint():
		# Streets are baked later, so their tunnels have to be in place by now.
		preload("res://scenes/places/tunnel_gates.gd").install(self, get_parent())
		preload("res://scenes/playgrounds/fishing_shores.gd").dress(get_parent())
	preload("res://scenes/places/tunnel_paint.gd").match_shafts(self)
	if _on_street() and not Engine.is_editor_hint():
		# Folding a street bakes its materials in, so its water is done first.
		_LIQUIDS.dress(self)
		return
	# Closed HQ doors are a painted flat. Hide the leaves before they become solid.
	var host := get_parent()
	if host != null:
		_lawbot = host.scene_file_path.get_file().begins_with("lawbot")
		preload("res://scenes/cog_hq/sellbot_doors.gd").place(host)
		preload("res://scenes/cog_hq/factory_floor.gd").place(host)
		# A made Factory has its rooms in their new places before they are solid.
		load("res://scenes/cog_hq/factory_layout.gd").call("place", self)
		# The VP car has to be in the lobby before these meshes become solid.
		preload("res://scenes/cog_hq/boss_gate.gd").place_car(host)
	_add_collision(self)
	_LIQUIDS.dress(self)
	_place_recorded_solids()
	_place_shells()
	_place_detail_solids()
	_place_kart_walkway()


func build_street(flat: bool) -> void:
	if _built or not _on_street():
		return
	_built = true
	# The pavement's gaps are closed while the pieces are still apart.
	_SEAMS.place(self)
	if flat:
		_BATCH.apply_flat(self)
		_close_street()
		return
	var count := _BATCH.queue_zones(self)
	var host := get_parent()
	if host != null:
		host.set_meta("street_ready", count == 0)
	if count == 0:
		_close_street()


## Called every frame until the street is ready. Each block is folded and made
## solid, then its small cards, then the street's pictures become one texture,
## and then every block is drawn once. Playgrounds never queue a fold, so this
## stays quiet there.
func pump_street(budget_usec: int = 6000) -> void:
	var host := get_parent()
	if not has_meta("batch_queue") or host == null or bool(host.get_meta("street_ready", false)):
		return
	if _BATCH.pump_zones(self, budget_usec):
		return
	if not bool(get_meta("street_closed", false)):
		_close_street()
		return
	var started := Time.get_ticks_usec()
	while Time.get_ticks_usec() - started < budget_usec:
		if not _loose.is_empty():
			var loose: Node3D = _loose.pop_back()
			if is_instance_valid(loose):
				_BATCH.fold_soft(loose)
				_BATCH.gather_paint(loose, _paint)
		elif _paint.load_next():
			continue
		elif not _undrawn.is_empty():
			if not has_meta("street_paint"):
				set_meta("street_paint", _paint)
			var zone: Node3D = _undrawn.pop_back()
			if is_instance_valid(zone):
				_BATCH.draw_zone(zone)
		else:
			break
	if not _undrawn.is_empty() or not _loose.is_empty():
		return
	if _warmed == 0:
		_BATCH.sweep_empty(self)
		_zones = _BATCH.zones_of(self)
		_BATCH.draw_everything(_zones, true)
	_warmed += 1
	# The first look at a block compiles and uploads it. Two frames of that
	# behind the loading screen is a hitch the toon never runs into.
	if _warmed > 3:
		_BATCH.draw_everything(_zones, false)
		host.set_meta("street_ready", true)


func _close_street() -> void:
	if bool(get_meta("street_closed", false)):
		return
	set_meta("street_closed", true)
	_add_collision(self)
	_undrawn = _BATCH.zones_of(self)
	_loose = _undrawn.duplicate()
	_BATCH.forget_solids(_undrawn)


func _factory_interior() -> bool:
	var host := get_parent()
	return host != null and host.scene_file_path.get_file() == "sellbot_factory.tscn"


func _on_street() -> bool:
	var host := get_parent()
	if host == null:
		return false
	return host.scene_file_path.contains("/streets/")


func _add_collision(node: Node) -> void:
	# The factory combines each zone into one solid. A trimesh on every pipe
	# is the frame-rate drop, so those bodies are never created.
	if _factory_interior():
		return
	if "sky" in node.name.to_lower():
		return
	if node.has_meta("no_solid"):
		return
	if node is MeshInstance3D:
		_collide_mesh(node as MeshInstance3D)
	for child in node.get_children():
		_add_collision(child)


func _collide_mesh(mesh: MeshInstance3D) -> void:
	if not mesh.visible or mesh.mesh == null or mesh.has_meta("street_batched") or mesh.has_meta("drawn_only"):
		return
	# Shop and cog fronts get one solid from their wall triangles. A trimesh
	# on the door slab would close the opening the player has to walk up to.
	if _facade_piece(mesh):
		return
	# A flat-building wall is one quad. The concave triangle is thin enough
	# that the toon walks through it. A box along that quad is the solid.
	# Estate walls are thicker than that quad, so a rejected box falls
	# through and the wall mesh itself becomes the solid.
	if not _on_street() and _flat_wall(mesh) and _thicken_wall(mesh):
		return
	# Fishing piers over the pond are open slats. The trimesh drops the toon
	# through the deck, so the walkway gets the original floor polygon instead.
	if _pier_board(mesh):
		_solid_pier(mesh)
		return
	var material := mesh.get_active_material(0)
	var cutout := false
	if material is BaseMaterial3D:
		cutout = (material as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
	elif material != null and material.has_meta("see_through"):
		# A street's water already has its new look by now. Toons swim in it.
		cutout = true
	# Party gates are masked cards. The tunnel, stairs, and signs still need to stop a toon.
	# Lawbot floors are translucent so the reflection shows through. They are still the floor.
	# The estate fence is an alpha card. The original collision_fence is a
	# solid wall behind it, and that node was not exported.
	if cutout and not _party_piece(mesh) and not _party_grounds(mesh) and not _estate_fence(mesh) and not (_lawbot and _lawbot_floor(mesh)) and not _speedway_ground(mesh):
		return
	var both_sides := _flat_wall(mesh) or _estate_fence(mesh) or _party_grounds(mesh)
	var before := mesh.get_child_count()
	mesh.create_trimesh_collision()
	# The witness chair's bump box in the C.J. room, spelled this way in the model. It showed as
	# a pink square. It is still solid.
	if String(mesh.name).begins_with("collisison"):
		mesh.layers = 0
	if not both_sides:
		return
	for index in range(before, mesh.get_child_count()):
		for child in mesh.get_child(index).get_children():
			if child is CollisionShape3D:
				var shape := (child as CollisionShape3D).shape
				if shape is ConcavePolygonShape3D:
					(shape as ConcavePolygonShape3D).backface_collision = true


func _facade_piece(mesh: MeshInstance3D) -> bool:
	var current: Node = mesh
	while current != null:
		var low := String(current.name).to_lower()
		if low.contains("toon_landmark") or low.contains("animated_building") or low.contains("suit_landmark"):
			return true
		current = current.get_parent()
	return false


func _lawbot_floor(mesh: MeshInstance3D) -> bool:
	var lower := str(mesh.name).to_lower()
	if lower.contains("shadow") or lower.contains("shad") or lower.contains("refl"):
		return false
	return lower.contains("floor") or lower.contains("ground")


## The grass around the kart shop and the dirt road are see-through cards too. Without them
## a Toon stood on the plain far below, up to the shins in the ground.
func _speedway_ground(mesh: MeshInstance3D) -> bool:
	return mesh.name == &"KA_groundPlane" or mesh.name == &"CS_dirtRoad"


## The kart shop's walkway is part of the building, and a building only gets walls. Its
## floor pieces are what Toons walk on between the two doors and the grass.
func _place_kart_walkway() -> void:
	for shop: Node in find_children("*_kart_shop_DNARoot", "Node3D", true, false):
		var faces := PackedVector3Array()
		var low := Vector3.INF
		var high := -Vector3.INF
		for piece: String in ["door1Frame", "KSExt_ground_center2"]:
			var mesh := shop.find_child(piece, true, false) as MeshInstance3D
			if mesh == null or mesh.mesh == null:
				continue
			var corners := mesh.mesh.get_faces()
			for at in range(0, corners.size() - 2, 3):
				var a := mesh.global_transform * corners[at]
				var b := mesh.global_transform * corners[at + 1]
				var c := mesh.global_transform * corners[at + 2]
				if absf((b - a).cross(c - a).normalized().y) > 0.7 and maxf(a.y, maxf(b.y, c.y)) < 0.5:
					faces.append_array(PackedVector3Array([a, b, c]))
					if minf(a.y, minf(b.y, c.y)) > 0.0:
						for corner: Vector3 in [a, b, c]:
							low = low.min(corner)
							high = high.max(corner)
		if faces.is_empty():
			continue
		if high.x > low.x:
			# The walkway is a small step up from the grass. A slope at its edge lets a Toon walk on.
			var top: Array[Vector3] = [Vector3(low.x, high.y, low.z), Vector3(high.x, high.y, low.z), Vector3(high.x, high.y, high.z), Vector3(low.x, high.y, high.z)]
			var foot: Array[Vector3] = [Vector3(low.x - 1.2, -0.42, low.z - 1.2), Vector3(high.x + 1.2, -0.42, low.z - 1.2), Vector3(high.x + 1.2, -0.42, high.z + 1.2), Vector3(low.x - 1.2, -0.42, high.z + 1.2)]
			for side in 4:
				var next := (side + 1) % 4
				faces.append_array(PackedVector3Array([top[side], top[next], foot[next], top[side], foot[next], foot[side]]))
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(faces)
		shape.backface_collision = true
		var held := CollisionShape3D.new()
		held.shape = shape
		var body := StaticBody3D.new()
		body.name = "WalkwaySolid"
		body.collision_mask = 0
		body.add_child(held)
		shop.add_child(body)
		body.global_transform = Transform3D.IDENTITY


## The party grounds are painted on see-through cards, but the grass is still the
## floor and the brick wall around it still keeps everyone in.
func _party_grounds(mesh: MeshInstance3D) -> bool:
	return mesh.name == &"partyGrounds_ground" or mesh.name == &"partyGrounds_wall"


## partyGate_TT and the other playground gates. Hats, clocks, and pole balls are
## flat cards. The walls, stairs, floor, and sign posts are the solid parts.
func _party_piece(mesh: MeshInstance3D) -> bool:
	var inside := false
	var current: Node = mesh
	while current != null:
		var the_name := str(current.name)
		var lower := the_name.to_lower()
		if the_name == "clock_flat" or lower.contains("billboard") or lower.contains("shadow"):
			return false
		if the_name == "partyGate_grp" or the_name == "partyGateSignGroup" or the_name.begins_with("prop_party_gate"):
			inside = true
		current = current.get_parent()
	if not inside:
		return false
	var leaf := str(mesh.name)
	return not leaf.begins_with("hatFlat") and not leaf.begins_with("hatTop")


## The landmark models ship with hidden collision the export skipped. The
## recorded solids are those polygons, in the landmark node's local space.
func _place_recorded_solids() -> void:
	if _on_street():
		return
	if not FileAccess.file_exists(_SOLIDS):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_SOLIDS))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var buildings: Dictionary = parsed
	_pet_record = _record(buildings, "sz22_toon_landmark_TT_pet_shop_DNARoot")
	_clothes_record = _record(buildings, "sz21_toon_landmark_TT_clothes_shop_DNARoot")
	for building_name in buildings.keys():
		var landmark := find_child(String(building_name), true, false) as Node3D
		if landmark == null or landmark.get_node_or_null("LandmarkSolid") != null:
			continue
		var record: Variant = buildings[building_name]
		if typeof(record) != TYPE_DICTIONARY:
			continue
		_add_recorded_solid(landmark, record)


func _add_recorded_solid(landmark: Node3D, record: Dictionary) -> void:
	var body := StaticBody3D.new()
	body.name = "LandmarkSolid"
	body.collision_layer = 1 if landmark.visible else 0
	body.collision_mask = 0
	var raw: Array = record.get("faces", [])
	var faces := PackedVector3Array()
	var gag := String(landmark.name).to_lower().contains("gag_shop")
	var index := 0
	while index + 8 < raw.size():
		var a := Vector3(float(raw[index]), float(raw[index + 1]), float(raw[index + 2]))
		var b := Vector3(float(raw[index + 3]), float(raw[index + 4]), float(raw[index + 5]))
		var c := Vector3(float(raw[index + 6]), float(raw[index + 7]), float(raw[index + 8]))
		index += 9
		# That quad is the line between the awning supports, from the ground
		# to above the canvas. A toon who steps into it cannot step back out.
		# The supports and the canvas are solid on their own.
		if gag and _tent_mouth(a, b, c):
			continue
		faces.append(a)
		faces.append(b)
		faces.append(c)
	if String(landmark.name).to_lower().contains("clothes_shop"):
		# The recorded steps start a foot off the ground, and a Toon who walked up to them
		# was stopped by that edge. The same slope carries on down to the sidewalk.
		var low_left := Vector3(-8.9, -7.7, -0.2)
		var low_right := Vector3(-0.6, -7.7, -0.2)
		var top_left := Vector3(-8.9, -6.3, 1.0)
		var top_right := Vector3(-0.6, -6.3, 1.0)
		faces.append_array(PackedVector3Array([low_right, top_right, top_left, low_right, top_left, low_left]))
	if faces.size() >= 3 and _shop_landmark(String(landmark.name)):
		_thicken_faces(body, faces)
	elif faces.size() >= 3:
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(faces)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		body.add_child(collision)
	var capsules: Array = record.get("capsules", [])
	for item in capsules:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var spec: Dictionary = item
		body.add_child(_capsule_shape(_point(spec.get("a")), _point(spec.get("b")), float(spec.get("r", 1.0))))
	if body.get_child_count() == 0:
		return
	landmark.add_child(body)


## Toon Hall, the library, the bank, the school, HQ, the clothes shop, and the
## pet shop. The recorded wall is one flat polygon, and a toon walks through it.
func _record(buildings: Dictionary, building_name: String) -> Dictionary:
	var record: Variant = buildings.get(building_name, {})
	if typeof(record) != TYPE_DICTIONARY:
		return {}
	return record


func _tent_mouth(a: Vector3, b: Vector3, c: Vector3) -> bool:
	var top_y := maxf(a.y, maxf(b.y, c.y))
	var low_y := minf(a.y, minf(b.y, c.y))
	if top_y - low_y > 0.2 or low_y < 8.0:
		return false
	var span_x := maxf(a.x, maxf(b.x, c.x)) - minf(a.x, minf(b.x, c.x))
	var span_z := maxf(a.z, maxf(b.z, c.z)) - minf(a.z, minf(b.z, c.z))
	return span_x > 6.0 and span_z > 8.0


func _shop_landmark(node_name: String) -> bool:
	var low := node_name.to_lower()
	if not low.contains("toon_landmark"):
		return false
	return low.contains("toonhall") or low.contains("library") or low.contains("school_house") or low.contains("_bank") or low.contains("clothes_shop") or low.contains("pet_shop") or low.contains("hq")


## The same shops in the other playgrounds never had a recorded solid.
func _place_shells() -> void:
	if _on_street():
		return
	_walk_shells(self)


## The bank column capsules are round, so the corners of the green bases stay
## open. The gag shop record is a flat wall, so the facade, the weight, the
## broken tent, and the crates are not in it. Those pieces are solid here,
## from the model itself. Door flats and paper signs stay open.
func _place_detail_solids() -> void:
	if _on_street():
		return
	_walk_detail_solids(self)


func _walk_detail_solids(node: Node) -> void:
	if node is Node3D and _detail_landmark(String(node.name)):
		_add_detail_solid(node as Node3D)
		return
	for child in node.get_children():
		_walk_detail_solids(child)


func _detail_landmark(node_name: String) -> bool:
	var low := node_name.to_lower()
	if not low.contains("toon_landmark"):
		return false
	return low.contains("_bank") or low.contains("gag_shop")


func _add_detail_solid(landmark: Node3D) -> void:
	if landmark.get_node_or_null("DetailSolid") != null:
		return
	var body := StaticBody3D.new()
	body.name = "DetailSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	var into := landmark.global_transform.affine_inverse()
	var bank := String(landmark.name).to_lower().contains("_bank")
	var bag := {"faces": PackedVector3Array()}
	_collect_detail(landmark, landmark, into, into.basis * Vector3.UP, bank, body, bag)
	var faces: PackedVector3Array = bag["faces"]
	if faces.size() >= 3:
		var shape := ConcavePolygonShape3D.new()
		# The bank bases need both sides. The shop shell points outward, and
		# the inside has to stay open or a toon who touches it is locked in.
		shape.backface_collision = bank
		shape.set_faces(faces)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		body.add_child(collision)
	if body.get_child_count() == 0:
		return
	landmark.add_child(body)


## decal_base on the gag shop is the building front, not a paper picture.
## Door flats, signs, and billboards still stay open.
func _blocked_detail(node: Node) -> bool:
	if String(node.name).to_lower().contains("decal"):
		return false
	return _skip_shell(node)


func _collect_detail(node: Node, landmark: Node3D, into: Transform3D, local_up: Vector3, bank: bool, body: StaticBody3D, bag: Dictionary) -> void:
	if node != landmark and _blocked_detail(node):
		return
	if node is MeshInstance3D and node != landmark:
		var mesh := node as MeshInstance3D
		if mesh.visible and mesh.mesh != null:
			var the_to_local := into * mesh.global_transform
			for surface in mesh.mesh.get_surface_count():
				_detail_surface(mesh, surface, the_to_local, local_up, bank, body, bag)
	for child in node.get_children():
		_collect_detail(child, landmark, into, local_up, bank, body, bag)


func _detail_surface(mesh: MeshInstance3D, surface: int, the_to_local: Transform3D, local_up: Vector3, bank: bool, body: StaticBody3D, bag: Dictionary) -> void:
	if _cutout_surface(mesh, surface):
		return
	var arrays: Array = mesh.mesh.surface_get_arrays(surface)
	var source: Variant = arrays[Mesh.ARRAY_VERTEX]
	if not (source is PackedVector3Array):
		return
	var verts := source as PackedVector3Array
	if verts.is_empty():
		return
	var ids := PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
		ids = arrays[Mesh.ARRAY_INDEX]
	var box := _world_bounds(mesh, verts)
	var size := box.size
	if bank:
		if _column_piece(size):
			_append_surface(bag, verts, ids, the_to_local)
		return
	var thin := minf(size.x, minf(size.y, size.z))
	# Thickness in the mesh's own space. A turned wall has a fat world box
	# and still no depth, so the world box cannot decide this.
	var local_thin := _local_thin(mesh, verts)
	# A closed piece (the weight, the tent, a crate, a support) keeps its shape.
	# Both sides of that shape turn the hollow inside into a cage.
	if local_thin >= 0.18:
		if _shop_shell(size):
			_append_surface(bag, verts, ids, the_to_local)
		else:
			_add_hull(body, verts, ids, the_to_local)
		return
	# The storefront is one flat wall. A floor card or a small picture is not.
	if size.y <= thin + 0.001:
		return
	var wide_a := size.x
	var wide_b := size.z
	if size.x <= thin + 0.001:
		wide_a = size.y
		wide_b = size.z
	elif size.z <= thin + 0.001:
		wide_a = size.x
		wide_b = size.y
	if wide_a < 2.0 or wide_b < 2.0:
		return
	_thicken_surface(body, verts, ids, the_to_local, local_up)


## The storefront is one hollow shell from the sidewalk to the roof.
## Filling that shell would brick the building. The weight and the tent are smaller.
func _shop_shell(size: Vector3) -> bool:
	return size.y > 20.0 and size.x > 14.0 and size.z > 14.0


## Green bases are wider than the column shaft. A round capsule leaves the
## corners of that base open. The cap is the flat top of the same base.
func _column_piece(size: Vector3) -> bool:
	if size.x < 2.0 or size.z < 2.0 or size.x > 8.0 or size.z > 8.0:
		return false
	if size.y > 6.0:
		return true
	return size.y < 0.3


func _cutout_surface(mesh: MeshInstance3D, surface: int) -> bool:
	var material: Material = mesh.get_active_material(surface)
	if material == null and mesh.mesh != null:
		material = mesh.mesh.surface_get_material(surface)
	if material is BaseMaterial3D:
		var mode := (material as BaseMaterial3D).transparency
		return mode != BaseMaterial3D.TRANSPARENCY_DISABLED and mode != BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	return false


func _local_thin(mesh: MeshInstance3D, verts: PackedVector3Array) -> float:
	var low := Vector3(INF, INF, INF)
	var high := Vector3(-INF, -INF, -INF)
	for point in verts:
		low = low.min(point)
		high = high.max(point)
	var span := high - low
	var thin := minf(span.x, minf(span.y, span.z))
	var the_scale := mesh.global_transform.basis.get_scale()
	return thin * minf(the_scale.x, minf(the_scale.y, the_scale.z))


func _world_bounds(mesh: MeshInstance3D, verts: PackedVector3Array) -> AABB:
	var low := Vector3(INF, INF, INF)
	var high := Vector3(-INF, -INF, -INF)
	for point in verts:
		var world: Vector3 = mesh.global_transform * point
		low = low.min(world)
		high = high.max(world)
	return AABB(low, high - low)


func _append_surface(bag: Dictionary, verts: PackedVector3Array, ids: PackedInt32Array, the_to_local: Transform3D) -> void:
	var faces: PackedVector3Array = bag["faces"]
	var cursor := 0
	var limit := verts.size()
	if ids.size() >= 3:
		limit = ids.size()
	while cursor + 2 < limit:
		var i0 := cursor
		var i1 := cursor + 1
		var i2 := cursor + 2
		if ids.size() >= 3:
			i0 = ids[cursor]
			i1 = ids[cursor + 1]
			i2 = ids[cursor + 2]
		cursor += 3
		if i0 < 0 or i1 < 0 or i2 < 0 or i0 >= verts.size() or i1 >= verts.size() or i2 >= verts.size():
			continue
		faces.append(the_to_local * verts[i0])
		faces.append(the_to_local * verts[i1])
		faces.append(the_to_local * verts[i2])
	bag["faces"] = faces


## The outside of the prop. A toon is pushed away from it, never into the hollow.
func _add_hull(body: StaticBody3D, verts: PackedVector3Array, ids: PackedInt32Array, the_to_local: Transform3D) -> void:
	var points := PackedVector3Array()
	var seen := {}
	if ids.size() >= 3:
		for index in ids:
			if index < 0 or index >= verts.size() or seen.has(index):
				continue
			seen[index] = true
			points.append(the_to_local * verts[index])
	else:
		for point in verts:
			points.append(the_to_local * point)
	if points.size() < 4:
		return
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)


func _thicken_surface(body: StaticBody3D, verts: PackedVector3Array, ids: PackedInt32Array, the_to_local: Transform3D, local_up: Vector3) -> void:
	var cursor := 0
	var limit := verts.size()
	if ids.size() >= 3:
		limit = ids.size()
	while cursor + 2 < limit:
		var i0 := cursor
		var i1 := cursor + 1
		var i2 := cursor + 2
		if ids.size() >= 3:
			i0 = ids[cursor]
			i1 = ids[cursor + 1]
			i2 = ids[cursor + 2]
		cursor += 3
		if i0 < 0 or i1 < 0 or i2 < 0 or i0 >= verts.size() or i1 >= verts.size() or i2 >= verts.size():
			continue
		var a := the_to_local * verts[i0]
		var b := the_to_local * verts[i1]
		var c := the_to_local * verts[i2]
		var cross := (b - a).cross(c - a)
		var span := cross.length()
		if span < 1.0:
			continue
		var normal := cross / span
		if absf(normal.dot(local_up)) > 0.72:
			continue
		_add_slab(body, a, b, c, normal)


func _walk_shells(node: Node) -> void:
	if node is Node3D and _shop_landmark(String(node.name)) and node.get_node_or_null("LandmarkSolid") == null:
		var low := String(node.name).to_lower()
		if low.contains("pet_shop") and not _pet_record.is_empty():
			_add_recorded_solid(node as Node3D, _pet_record)
		elif low.contains("clothes_shop") and not _clothes_record.is_empty():
			_add_recorded_solid(node as Node3D, _clothes_record)
		else:
			_add_shell(node as Node3D)
		return
	for child in node.get_children():
		_walk_shells(child)


func _add_shell(landmark: Node3D) -> void:
	var body := StaticBody3D.new()
	body.name = "LandmarkSolid"
	body.collision_layer = 1 if landmark.visible else 0
	body.collision_mask = 0
	var into := landmark.global_transform.affine_inverse()
	var bag := {"faces": PackedVector3Array()}
	_collect_shell(landmark, landmark, into, body, bag)
	var faces: PackedVector3Array = bag["faces"]
	if faces.size() >= 3:
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(faces)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		body.add_child(collision)
	if body.get_child_count() == 0:
		return
	landmark.add_child(body)


func _collect_shell(node: Node, landmark: Node3D, into: Transform3D, body: StaticBody3D, bag: Dictionary) -> void:
	if node != landmark and _skip_shell(node):
		return
	if node is MeshInstance3D and node != landmark:
		var mesh := node as MeshInstance3D
		if mesh.visible and mesh.mesh != null:
			var the_to_local := into * mesh.global_transform
			var the_floor := _floor_piece(String(mesh.name))
			for surface in mesh.mesh.get_surface_count():
				_shell_surface(mesh, surface, the_to_local, body, the_floor, bag)
	for child in node.get_children():
		_collect_shell(child, landmark, into, body, bag)


func _skip_shell(node: Node) -> bool:
	var low := String(node.name).to_lower()
	return low.contains("door") or low.contains("sign") or low.contains("billboard") or low.contains("decal") or low.contains("baseline") or low.contains("kelp") or low.contains("flag") or low.contains("pig") or low.contains("fish") or low.contains("telescope") or low.contains("periscope")


func _floor_piece(node_name: String) -> bool:
	var low := node_name.to_lower()
	return low.contains("porch") or low.contains("stair") or low.contains("stoop")


func _shell_surface(mesh: MeshInstance3D, surface: int, the_to_local: Transform3D, body: StaticBody3D, the_floor: bool, bag: Dictionary) -> void:
	var arrays: Array = mesh.mesh.surface_get_arrays(surface)
	var source: Variant = arrays[Mesh.ARRAY_VERTEX]
	if not (source is PackedVector3Array):
		return
	var verts := source as PackedVector3Array
	var ids := PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
		ids = arrays[Mesh.ARRAY_INDEX]
	var cursor := 0
	var limit := verts.size()
	if ids.size() >= 3:
		limit = ids.size()
	while cursor + 2 < limit:
		var i0 := cursor
		var i1 := cursor + 1
		var i2 := cursor + 2
		if ids.size() >= 3:
			i0 = ids[cursor]
			i1 = ids[cursor + 1]
			i2 = ids[cursor + 2]
		cursor += 3
		if i0 < 0 or i1 < 0 or i2 < 0 or i0 >= verts.size() or i1 >= verts.size() or i2 >= verts.size():
			continue
		var a := the_to_local * verts[i0]
		var b := the_to_local * verts[i1]
		var c := the_to_local * verts[i2]
		var cross := (b - a).cross(c - a)
		var span := cross.length()
		if span < 1.0:
			continue
		var normal := cross / span
		if not the_floor and absf(normal.y) > 0.72:
			continue
		var faces: PackedVector3Array = bag["faces"]
		faces.append(a)
		faces.append(b)
		faces.append(c)
		bag["faces"] = faces
		# A single flat quad does not stop a toon. Only the big wall faces need a box.
		if span >= 80.0:
			_add_slab(body, a, b, c, normal)


func _thicken_faces(body: StaticBody3D, faces: PackedVector3Array) -> void:
	var index := 0
	while index + 2 < faces.size():
		var a := faces[index]
		var b := faces[index + 1]
		var c := faces[index + 2]
		index += 3
		var cross := (b - a).cross(c - a)
		var span := cross.length()
		if span < 0.2:
			continue
		_add_slab(body, a, b, c, cross / span)


func _add_slab(body: StaticBody3D, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	var tangent := normal.cross(Vector3.UP)
	if tangent.length_squared() < 0.0001:
		tangent = normal.cross(Vector3.RIGHT)
	tangent = tangent.normalized()
	var bitangent := tangent.cross(normal).normalized()
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	var mid := 0.0
	for point in [a, b, c]:
		low = low.min(Vector2(point.dot(tangent), point.dot(bitangent)))
		high = high.max(Vector2(point.dot(tangent), point.dot(bitangent)))
		mid += point.dot(normal)
	mid /= 3.0
	var span := high - low
	if span.x < 0.15 or span.y < 0.15:
		return
	var shape := BoxShape3D.new()
	shape.size = Vector3(span.x, _WALL_THICK, span.y)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	var the_basis := Basis()
	the_basis.x = tangent
	the_basis.y = normal
	the_basis.z = bitangent
	var center := tangent * ((low.x + high.x) * 0.5) + bitangent * ((low.y + high.y) * 0.5) + normal * mid
	collision.transform = Transform3D(the_basis, center)
	body.add_child(collision)


func _point(raw: Variant) -> Vector3:
	if typeof(raw) != TYPE_ARRAY:
		return Vector3.ZERO
	var values: Array = raw
	if values.size() < 3:
		return Vector3.ZERO
	return Vector3(float(values[0]), float(values[1]), float(values[2]))


func _capsule_shape(a: Vector3, b: Vector3, radius: float) -> CollisionShape3D:
	var shape := CapsuleShape3D.new()
	var length := a.distance_to(b)
	shape.radius = radius
	shape.height = maxf(length + radius * 2.0, radius * 2.0 + 0.05)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	var up := Vector3.UP
	if length > 0.001:
		up = (b - a) / length
	var side := up.cross(Vector3.FORWARD)
	if side.length_squared() < 0.0001:
		side = up.cross(Vector3.RIGHT)
	side = side.normalized()
	var the_basis := Basis()
	the_basis.x = side
	the_basis.y = up
	the_basis.z = side.cross(up).normalized()
	collision.transform = Transform3D(the_basis, (a + b) * 0.5)
	return collision


func _flat_wall(mesh: MeshInstance3D) -> bool:
	var low_name := String(mesh.name).to_lower()
	# wall_1 is the playground fence. One box around it would fill the safe zone.
	return low_name.begins_with("wall_") and low_name != "wall_1"


func _estate_fence(mesh: MeshInstance3D) -> bool:
	var current: Node = mesh
	while current != null:
		var leaf := String(current.name)
		if leaf.begins_with("fence"):
			var rest := leaf.substr("fence".length())
			if rest == "" or rest.is_valid_int():
				return true
		current = current.get_parent()
	return false


func _thicken_wall(mesh: MeshInstance3D) -> bool:
	if mesh.mesh == null or mesh.get_node_or_null("WallSolid") != null:
		return mesh.get_node_or_null("WallSolid") != null
	var low := Vector3(INF, INF, INF)
	var high := Vector3(-INF, -INF, -INF)
	var count := 0
	for surface in mesh.mesh.get_surface_count():
		var arrays: Array = mesh.mesh.surface_get_arrays(surface)
		var verts: Variant = arrays[Mesh.ARRAY_VERTEX]
		var points: PackedVector3Array = verts
		for point in points:
			low = low.min(point)
			high = high.max(point)
			count += 1
	if count == 0:
		return false
	var span := high - low
	var axis := 0
	var thin := span.x
	if span.y < thin:
		thin = span.y
		axis = 1
	if span.z < thin:
		thin = span.z
		axis = 2
	var wide_a := span.y
	var wide_b := span.z
	if axis == 1:
		wide_a = span.x
		wide_b = span.z
	elif axis == 2:
		wide_a = span.x
		wide_b = span.y
	if thin > 0.25 or wide_a > _WALL_SPAN or wide_b > _WALL_SPAN or wide_a < 0.4 or wide_b < 0.4:
		return false
	var size := span
	if axis == 0:
		size.x = _WALL_THICK
	elif axis == 1:
		size.y = _WALL_THICK
	else:
		size.z = _WALL_THICK
	var body := StaticBody3D.new()
	body.name = "WallSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = (low + high) * 0.5
	body.add_child(collision)
	mesh.add_child(body)
	return true


func _pier_board(mesh: MeshInstance3D) -> bool:
	# Each dock copies the same pier. Godot names the later walkways board2,
	# board3, and board4. Only an exact "board" match left those docks as
	# open slats, so the toon fell through before the casting sphere.
	var leaf := String(mesh.name)
	if not leaf.begins_with("board"):
		return false
	var rest := leaf.substr("board".length())
	if rest != "" and not rest.is_valid_int():
		return false
	var current: Node = mesh.get_parent()
	while current != null:
		if String(current.name).begins_with("fishing_spot"):
			return true
		current = current.get_parent()
	return false


## piers_tt floor_collision is one polygon on the walkway. The model is Z-up,
## so that surface is local Z max. The bank slopes down under the planks. A
## box filled down through that slope is a wall. The thin top is the floor
## on every dock, including the copies named board2 and up.
func _solid_pier(mesh: MeshInstance3D) -> void:
	if mesh.mesh == null or mesh.get_node_or_null("PierSolid") != null:
		return
	var low := Vector3(INF, INF, INF)
	var high := Vector3(-INF, -INF, -INF)
	var count := 0
	for surface in mesh.mesh.get_surface_count():
		var arrays: Array = mesh.mesh.surface_get_arrays(surface)
		var verts: Variant = arrays[Mesh.ARRAY_VERTEX]
		var points: PackedVector3Array = verts
		for point in points:
			low = low.min(point)
			high = high.max(point)
			count += 1
	if count == 0:
		return
	low.z = high.z - _PIER_FLOOR
	var body := StaticBody3D.new()
	body.name = "PierSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = high - low
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = (low + high) * 0.5
	body.add_child(collision)
	mesh.add_child(body)


func _playground_file() -> String:
	var host := get_parent()
	if host == null:
		return ""
	return host.scene_file_path.get_file()


## The bank is higher than the plank where the other docks meet the shore.
## A ramp from that slope down onto the deck is the walk onto the pier.
func _meet_pier_banks() -> void:
	var ground := _ground_tris()
	if ground.is_empty():
		return
	_ramp_piers(self, ground)


func _ground_tris() -> Array[PackedVector3Array]:
	var found: Array[PackedVector3Array] = []
	_collect_ground(self, found)
	return found


func _collect_ground(node: Node, found: Array[PackedVector3Array]) -> void:
	if node is MeshInstance3D and String(node.name) == "mainFloor":
		var mesh_node := node as MeshInstance3D
		var mesh := mesh_node.mesh
		if mesh != null:
			var xform := mesh_node.global_transform
			for surface in mesh.get_surface_count():
				var arrays: Array = mesh.surface_get_arrays(surface)
				var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var index_data: Variant = arrays[Mesh.ARRAY_INDEX]
				var indices := PackedInt32Array()
				if index_data is PackedInt32Array:
					indices = index_data
				if indices.is_empty():
					for index in verts.size():
						indices.append(index)
				var cursor := 0
				while cursor + 2 < indices.size():
					var a := xform * verts[indices[cursor]]
					var b := xform * verts[indices[cursor + 1]]
					var c := xform * verts[indices[cursor + 2]]
					var tri := PackedVector3Array()
					tri.append(a)
					tri.append(b)
					tri.append(c)
					tri.append((b - a).cross(c - a))
					found.append(tri)
					cursor += 3
	for child in node.get_children():
		_collect_ground(child, found)


func _ramp_piers(node: Node, ground: Array[PackedVector3Array]) -> void:
	if node is MeshInstance3D and _pier_board(node as MeshInstance3D):
		_add_pier_ramp(node as MeshInstance3D, ground)
	for child in node.get_children():
		_ramp_piers(child, ground)


func _add_pier_ramp(mesh: MeshInstance3D, ground: Array[PackedVector3Array]) -> void:
	if mesh.get_node_or_null("PierRamp") != null or mesh.mesh == null:
		return
	var low := Vector3(INF, INF, INF)
	var high := Vector3(-INF, -INF, -INF)
	for surface in mesh.mesh.get_surface_count():
		var arrays: Array = mesh.mesh.surface_get_arrays(surface)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for point in verts:
			low = low.min(point)
			high = high.max(point)
	if low.x == INF:
		return
	var deck_z := high.z
	# The bank meets the plank from the side. A wedge down the middle never
	# reaches that edge, so the toon still steps off and falls past the dock.
	var body := StaticBody3D.new()
	body.name = "PierRamp"
	body.collision_layer = 1
	body.collision_mask = 0
	var y := low.y - 1.6
	var previous := INF
	var guard := 0
	while y < 0.5 and guard < 24:
		guard += 1
		var bank := _shore_span(mesh, ground, y, low.x, high.x, deck_z)
		if bank.is_empty():
			y += 0.5
			continue
		var top := float(bank["top"])
		if previous < 1000.0:
			if top > previous:
				top = previous
			elif previous - top > 0.4:
				top = previous - 0.4
		if top < deck_z + 0.08:
			break
		var x0 := float(bank["x0"])
		var x1 := float(bank["x1"])
		var shape := BoxShape3D.new()
		shape.size = Vector3(maxf(x1 - x0, 0.4), 0.62, 0.4)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = Vector3((x0 + x1) * 0.5, y, top - 0.2)
		body.add_child(collision)
		previous = top
		y += 0.45
	if body.get_child_count() == 0:
		return
	mesh.add_child(body)


func _shore_span(mesh: MeshInstance3D, ground: Array[PackedVector3Array], y: float, board_low: float, board_high: float, deck_z: float) -> Dictionary:
	# The bank the toon steps off is just past the plank. The highest ground
	# farther out is the playground, and a slab at that height is a wall.
	var lip_x := 0.0
	var lip_z := -INF
	var closest := INF
	var x := board_low - 3.0
	while x <= board_high + 3.0:
		var outside := 0.0
		if x < board_low:
			outside = board_low - x
		elif x > board_high:
			outside = x - board_high
		if outside > 0.2:
			var local_z := _surface_z(mesh, ground, x, y, deck_z)
			if not is_nan(local_z) and local_z > deck_z + 0.05 and local_z < deck_z + 1.6 and outside < closest:
				closest = outside
				lip_x = x
				lip_z = local_z
		x += 0.4
	if lip_z < deck_z:
		var center := _surface_z(mesh, ground, 0.0, y, deck_z)
		if is_nan(center) or center < deck_z + 0.08 or center > deck_z + 1.6:
			return {}
		return {"top": center, "x0": board_low, "x1": board_high}
	var x0 := minf(lip_x, board_low) - 0.4
	var x1 := maxf(lip_x, board_high) + 0.4
	return {"top": lip_z, "x0": x0, "x1": x1}


func _surface_z(mesh: MeshInstance3D, ground: Array[PackedVector3Array], x: float, y: float, deck_z: float) -> float:
	var on_deck := mesh.global_transform * Vector3(x, y, deck_z)
	var bank := _height_on(ground, on_deck.x, on_deck.z)
	if is_nan(bank):
		return NAN
	return (mesh.global_transform.affine_inverse() * Vector3(on_deck.x, bank, on_deck.z)).z


func _height_on(ground: Array[PackedVector3Array], x: float, z: float) -> float:
	var best := -INF
	var hit := false
	for tri in ground:
		var normal := tri[3]
		if absf(normal.y) < 0.7 * normal.length():
			continue
		var a := tri[0]
		var b := tri[1]
		var c := tri[2]
		var den := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
		if absf(den) < 0.0000001:
			continue
		var u := ((b.z - c.z) * (x - c.x) + (c.x - b.x) * (z - c.z)) / den
		var v := ((c.z - a.z) * (x - c.x) + (a.x - c.x) * (z - c.z)) / den
		var w := 1.0 - u - v
		if u < -0.02 or v < -0.02 or w < -0.02:
			continue
		var height := u * a.y + v * b.y + w * c.y
		if not hit or height > best:
			best = height
			hit = true
	if not hit:
		return NAN
	return best
