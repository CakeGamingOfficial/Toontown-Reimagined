extends RefCounted

## Folds a street block into one mesh and one solid. The mesh has a surface per
## texture and belongs to the block, so street_view.gd hides the block to hide
## it, and the camera skips it when it is out of view.
## A takeover pulls one shop back out so it can still squish, and only that
## shop's block is folded again.
## Swinging doors, closed door pictures, and signs keep their own nodes.

class Bucket extends RefCounted:
	var material: Material
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var has_uv := false
	var has_color := false
	var picks := PackedVector2Array()


class Job extends RefCounted:
	var faces := PackedVector3Array()
	var buckets: Dictionary = {}


const _PAINT := preload("res://scenes/streets/street_paint.gd")

static var _batch_serial := 0
static var _stale: Array[Node3D] = []


## One visgroup per slice, so opening a street does not build every block
## on the same frame. pump_zones returns true while work is left.
static func zones_of(root: Node) -> Array[Node3D]:
	var zones: Array[Node3D] = []
	_queue_zones(root, zones)
	return zones


static func queue_zones(root: Node) -> int:
	var zones := zones_of(root)
	root.set_meta("batch_queue", zones)
	return zones.size()


static func pump_zones(root: Node, budget_usec: int) -> bool:
	var queued: Variant = root.get_meta("batch_queue", [])
	if not (queued is Array):
		return false
	var zones: Array = queued
	var started := Time.get_ticks_usec()
	while not zones.is_empty() and Time.get_ticks_usec() - started < budget_usec:
		var zone: Variant = zones.pop_back()
		if is_instance_valid(zone):
			_batch(zone as Node3D)
	root.set_meta("batch_queue", zones)
	return not zones.is_empty()


static func _queue_zones(node: Node, zones: Array[Node3D]) -> void:
	if _is_zone(node):
		zones.append(node as Node3D)
		return
	for child in node.get_children():
		_queue_zones(child, zones)


static func apply_flat(root: Node3D) -> void:
	_batch(root)


## A takeover is about to scale this shop, so its triangles have to leave the
## block mesh and draw on the shop again.
static func unfold(node: Node3D) -> void:
	if node.has_meta("street_unfolded"):
		return
	if not _show_folded(node, true):
		return
	node.set_meta("street_unfolded", true)
	touch(node)


## The shop is back to standing still. Hide its own draw and fold it into the block.
static func fold(node: Node3D) -> void:
	if not node.has_meta("street_unfolded"):
		return
	node.remove_meta("street_unfolded")
	_show_folded(node, false)
	touch(node)


static func set_solid(zone: Node, shown: bool) -> void:
	if zone == null:
		return
	var layer := 1 if shown else 0
	var bodies: Array
	if zone.has_meta("street_bodies"):
		bodies = zone.get_meta("street_bodies")
	else:
		bodies = []
		_collect_bodies(zone, bodies)
		# Solids are added after the first visibility pass. Don't remember an
		# empty list from that pass, or the real floor never gets toggled.
		if not bodies.is_empty():
			zone.set_meta("street_bodies", bodies)
	for item in bodies:
		# A shop that was swapped for a Cog building takes its old walls with it.
		if not is_instance_valid(item):
			continue
		var object := item as CollisionObject3D
		# The camera's own walls are not for toons.
		if object == null or object.name == "CameraWall":
			continue
		var use := layer
		# A taken shop is hidden in place. Turning the block back on must not
		# bring that shell back while the cog tower is standing there.
		var host := object.get_parent()
		if shown and host is Node3D and not (host as Node3D).visible:
			use = 0
		if object.collision_layer != use:
			object.collision_layer = use


static func _collect_bodies(node: Node, bodies: Array) -> void:
	if node is CollisionObject3D:
		bodies.append(node)
	for child in node.get_children():
		_collect_bodies(child, bodies)


static func _is_zone(node: Node) -> bool:
	if not (node is Node3D):
		return false
	var node_name := String(node.name)
	return node_name.length() >= 4 and node_name.is_valid_int()


static func _batch(zone: Node3D) -> void:
	var job := Job.new()
	var taken: Array[MeshInstance3D] = []
	_collect(zone, zone, zone.global_transform.affine_inverse(), job, taken)
	if not job.faces.is_empty():
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(job.faces)
		var body := StaticBody3D.new()
		body.name = "ZoneSolid"
		# Match the block's visibility. The vis pass often runs before this
		# body exists, and it does not come back, so a hidden block must not
		# start solid and a shown block must not start hollow.
		body.collision_layer = 1 if zone.visible else 0
		if zone.has_meta("street_bodies"):
			zone.remove_meta("street_bodies")
		var collision := CollisionShape3D.new()
		collision.shape = shape
		body.add_child(collision)
		zone.add_child(body)
	for key in job.buckets:
		var bucket := job.buckets[key] as Bucket
		if _is_zone(zone):
			_store(zone, bucket)
		else:
			_emit(zone, bucket, true)
	# A wall card's triangle is thin enough to walk through. The box stays on
	# the wall node, so hiding the flat for a takeover does not drop it.
	_thicken_walls(taken)
	for mesh in taken:
		mesh.mesh = null


static func _collect(node: Node, zone: Node3D, into_zone: Transform3D, job: Job, taken: Array[MeshInstance3D]) -> void:
	# A shop stays one surface on its own node. Hiding that node is the
	# takeover. Leaving every wall as its own object is what dropped the frame rate.
	# A shop used to keep its own surface. A block full of those was still a
	# few hundred draws, and the same wall texture was in most of them. The
	# triangles fold into the block. A takeover pulls that one shop back out.
	if node != zone and node is Node3D and _toon_shop(String(node.name)):
		_flatten_landmark(node as Node3D)
		return
	# Swinging doors stay on their joints. The shell still needs a solid, or the
	# front can be walked through.
	if node != zone and node is Node3D and _animated_facade(String(node.name)):
		_solid_facade(node as Node3D)
		return
	# Hydrants, mailboxes, and trash cans play their own reels. Folding them
	# into the block mesh would leave the bind pose behind.
	if node != zone and String(node.name).to_lower().begins_with("interactive_prop_"):
		return
	# A flat is one block of the shop. Takeover hides that node and shows the
	# suit wall that was measured while these meshes still existed.
	if node != zone and node is Node3D and _flat_root(node):
		preload("res://scenes/streets/street_buildings.gd").capture_flat(node as Node3D)
		_flatten_landmark(node as Node3D)
		return
	if node != zone and _leave_alone(String(node.name)):
		return
	# The farm barn tunnel is 1.7 million triangles and has walls of its own.
	# Folding it held Sleep Street still for eight seconds on the way in.
	if node != zone and node.has_meta("no_solid"):
		return
	if node is MeshInstance3D and node != zone:
		var mesh := node as MeshInstance3D
		if mesh.visible and _take(mesh, into_zone, job):
			taken.append(mesh)
	for child in node.get_children():
		_collect(child, zone, into_zone, job, taken)


static func _toon_shop(node_name: String) -> bool:
	return node_name.to_lower().contains("toon_landmark")


## tb12_random_DNARoot, not the landmark and not the internal wrapper under it.
static func _flat_root(node: Node) -> bool:
	var node_name := String(node.name)
	if not node_name.begins_with("tb") or _landmark(node_name):
		return false
	if not node_name.contains("DNARoot"):
		return false
	var parent := node.get_parent()
	if parent != null and String(parent.name).begins_with("tb"):
		return false
	return true


static func _animated_facade(node_name: String) -> bool:
	return node_name.to_lower().contains("animated_building")


static func _landmark(node_name: String) -> bool:
	var lowered := node_name.to_lower()
	return lowered.contains("toon_landmark") or lowered.contains("animated_building")


## A factory zone is one surface per texture and one solid. Leaving every
## pipe and door as its own object is what drops the frame rate, and a hidden
## MeshInstance is still walked by the renderer.
static func flatten_room(zone: Node3D) -> void:
	if zone == null or zone.has_meta("room_flat"):
		return
	var job := Job.new()
	var taken: Array[MeshInstance3D] = []
	_collect_room(zone, zone, zone.global_transform.affine_inverse(), job, taken)
	if not job.faces.is_empty():
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(job.faces)
		var body := StaticBody3D.new()
		body.name = "ZoneSolid"
		body.collision_layer = 0
		body.collision_mask = 0
		var collision := CollisionShape3D.new()
		collision.shape = shape
		body.add_child(collision)
		zone.add_child(body)
	for key in job.buckets:
		_emit(zone, job.buckets[key] as Bucket, true)
	for mesh in taken:
		mesh.mesh = null
	zone.set_meta("room_flat", true)


static func _collect_room(node: Node, zone: Node3D, into_zone: Transform3D, job: Job, taken: Array[MeshInstance3D]) -> void:
	if node != zone and _skip_room_piece(node):
		return
	if node is MeshInstance3D and node != zone:
		var mesh := node as MeshInstance3D
		if mesh.visible and _take(mesh, into_zone, job, true):
			taken.append(mesh)
	for child in node.get_children():
		_collect_room(child, zone, into_zone, job, taken)


## The factory things that move or go away. factory_props.gd makes them solid itself.
const _MOVING: PackedStringArray = ["stomper-", "lift-", "crate-", "goon-", "gagBarrel-", "healBarrel-", "beanBarrel-", "paintMixer-", "gear-", "conveyorBelt-"]


static func _skip_room_piece(node: Node) -> bool:
	# A new facility room is already folded, and brings its own solids.
	if node.has_meta("own_solid"):
		return true
	var node_name := String(node.name)
	for start in _MOVING:
		if node_name.begins_with(start):
			return true
	# The elevator, the handshake doors, and the floor buttons stay separate
	# so they can still move. A combined room cannot slide a door.
	if node_name.begins_with("Factory"):
		return true
	if node_name.begins_with("door-") or node_name.begins_with("button-") or node_name == "HelperArrow":
		return true
	if node_name == "ZoneSolid" or node_name.begins_with("ZoneBatch"):
		return true
	return false


static func flatten_prop(root: Node3D) -> void:
	if root == null:
		return
	_flatten_landmark(root)


static func sweep_empty(root: Node) -> void:
	# Batching nulls the source meshes and leaves the nodes. A street is a few
	# thousand of those, and the renderer still walks every one.
	var guard := 0
	while guard < 6:
		guard += 1
		var drop: Array[Node] = []
		_gather_empty(root, drop)
		if drop.is_empty():
			return
		for item in drop:
			if is_instance_valid(item) and item != root:
				item.free()


static func _gather_empty(node: Node, drop: Array[Node]) -> void:
	for child in node.get_children():
		_gather_empty(child, drop)
	if node is MeshInstance3D and (node as MeshInstance3D).mesh == null and node.get_child_count() == 0 and not node.has_meta("street_batched") and not "door" in String(node.name).to_lower():
		drop.append(node)


static func _flatten_landmark(landmark: Node3D) -> void:
	if landmark.has_meta("landmark_flat"):
		return
	var job := Job.new()
	var taken: Array[MeshInstance3D] = []
	var into := landmark.global_transform.affine_inverse()
	for child in landmark.get_children():
		_collect(child, landmark, into, job, taken)
	for key in job.buckets:
		var mesh := _mesh_from(job.buckets[key] as Bucket)
		if mesh == null:
			continue
		_instance(landmark, mesh)
	_thicken_walls(taken)
	for mesh in taken:
		# Keep the node visible. Door cards are children of the wall, and
		# hiding the wall hides the door even though its own mesh is still there.
		mesh.mesh = null
	# The faces are the wall triangles, in this node's space. Door nodes are
	# not collected, so the doorway stays open for the shop and the elevator.
	if job.faces.is_empty():
		_walls_under_shadow(landmark, into, job, false)
	_add_landmark_solid(landmark, job.faces)
	# A cog tower is not in a street cell, so it has to keep drawing itself.
	# A shop in a cell is drawn with the sidewalk until a takeover squishes it.
	if _under_zone(landmark):
		_fold_draws(landmark)
	landmark.set_meta("landmark_flat", true)


## One Melodyland shop hangs from its own drop shadow. Shadows are left alone, so
## the whole shop was, and toons walked through its front. It draws as it did.
static func _walls_under_shadow(node: Node, into: Transform3D, job: Job, under: bool) -> void:
	for child in node.get_children():
		var lowered := String(child.name).to_lower()
		if "door" in lowered or "__billboard" in lowered:
			continue
		var card := "shadow" in lowered
		if under and not card and child is MeshInstance3D and (child as MeshInstance3D).visible:
			_take(child as MeshInstance3D, into, job)
		if under or card:
			_walls_under_shadow(child, into, job, true)


## The animated front keeps its joints. Only the shell becomes solid.
static func _solid_facade(building: Node3D) -> void:
	if building.get_node_or_null("LandmarkSolid") != null:
		return
	var job := Job.new()
	var taken: Array[MeshInstance3D] = []
	var into := building.global_transform.affine_inverse()
	for child in building.get_children():
		_collect(child, building, into, job, taken)
	_thicken_walls(taken)
	_add_landmark_solid(building, job.faces)


static func _add_landmark_solid(landmark: Node3D, faces: PackedVector3Array) -> void:
	if faces.is_empty() or landmark.get_node_or_null("LandmarkSolid") != null:
		return
	# A suit slot is narrower than the mesh. A concave shape ignores that
	# non-uniform scale, so the wall would stay full width and miss the model.
	var scale := landmark.scale
	var baked := PackedVector3Array()
	baked.resize(faces.size())
	for index in faces.size():
		var point := faces[index]
		baked[index] = Vector3(point.x * scale.x, point.y * scale.y, point.z * scale.z)
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(baked)
	var body := StaticBody3D.new()
	body.name = "LandmarkSolid"
	# A Cog building may have taken this shop before its walls were made. Solid
	# walls in a hidden shop would keep toons out of the elevator.
	body.collision_layer = 1 if landmark.visible else 0
	body.collision_mask = 0
	body.scale = Vector3(1.0 / scale.x, 1.0 / scale.y, 1.0 / scale.z)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	landmark.add_child(body)


static func _street_group(lowered: String) -> bool:
	if not lowered.begins_with("streets"):
		return false
	var tail := lowered.substr(7)
	return tail.is_empty() or tail.is_valid_int()


static func _leave_alone(node_name: String) -> bool:
	var lowered := node_name.to_lower()
	# Street.doEnterZone stashes the whole visgroup. The pavement has to stay
	# inside it. Folding the street out left the trees and hydrants on the
	# sky, because that group's ground was no longer drawn with the block.
	# The importer numbers duplicate names, so the groups are streets, streets2,
	# streets3, and so on. Only the first one used to stay with its block.
	if _street_group(lowered):
		return true
	if _landmark(lowered):
		return true
	# A prop shadow is a soft card. Folding it into the shop and then laying the
	# takeover tint on that mesh draws the whole card solid, a black box on every prop.
	if lowered.contains("__billboard") or lowered.contains("shadow") or lowered.contains("sky"):
		return true
	# The painted door and its frame sit on the wall mesh. Folding them into
	# that mesh and then hiding the wall node removes the door and leaves a hole.
	if "door" in lowered:
		return true
	while lowered.ends_with("_") or (lowered.length() > 0 and lowered.substr(lowered.length() - 1, 1).is_valid_int()):
		lowered = lowered.substr(0, lowered.length() - 1)
	return lowered == "leftdoor" or lowered == "rightdoor" or lowered.begins_with("doorframehole") or lowered == "door_flat" or lowered.ends_with("_flat") or lowered == "def_left_door" or lowered == "def_right_door"


static func _take(mesh: MeshInstance3D, into_zone: Transform3D, job: Job, all_faces: bool = false) -> bool:
	if mesh.mesh == null or mesh.mesh.get_surface_count() == 0:
		return false
	for surface in mesh.mesh.get_surface_count():
		# Floor cards are QuadMesh. surface_get_primitive_type exists only on ArrayMesh.
		# A primitive mesh is already triangles.
		if mesh.mesh is ArrayMesh:
			if (mesh.mesh as ArrayMesh).surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
				return false
		elif not mesh.mesh is PrimitiveMesh:
			return false
		var arrays: Array = mesh.mesh.surface_get_arrays(surface)
		var verts: Variant = arrays[Mesh.ARRAY_VERTEX]
		if not (verts is PackedVector3Array) or (verts as PackedVector3Array).is_empty():
			return false
		var bones: Variant = arrays[Mesh.ARRAY_BONES]
		if bones is PackedInt32Array and (bones as PackedInt32Array).size() > 0:
			return false
		if bones is PackedFloat32Array and (bones as PackedFloat32Array).size() > 0:
			return false
	var to_local := into_zone * mesh.global_transform
	if absf(to_local.basis.determinant()) < 0.0000001:
		return false
	var copied := 0
	for surface in mesh.mesh.get_surface_count():
		copied += _take_surface(mesh, surface, to_local, job, all_faces)
	return copied > 0


static func _take_surface(mesh: MeshInstance3D, surface: int, to_local: Transform3D, job: Job, all_faces: bool = false) -> int:
	var material := mesh.get_active_material(surface)
	if _hidden_card(material):
		return 0
	var arrays: Array = mesh.mesh.surface_get_arrays(surface)
	var source_verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var source_norms := PackedVector3Array()
	if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array:
		source_norms = arrays[Mesh.ARRAY_NORMAL]
	var source_uvs := PackedVector2Array()
	if arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array:
		source_uvs = arrays[Mesh.ARRAY_TEX_UV]
	var source_colors := PackedColorArray()
	if arrays[Mesh.ARRAY_COLOR] is PackedColorArray:
		source_colors = arrays[Mesh.ARRAY_COLOR]
	var has_uv := source_uvs.size() == source_verts.size()
	var has_color := source_colors.size() == source_verts.size()
	var bucket := _bucket(job, material, has_uv, has_color)
	var ids := PackedInt32Array()
	if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
		ids = arrays[Mesh.ARRAY_INDEX]
	var normal_basis := to_local.basis.inverse().transposed()
	var tint := Color.WHITE
	var keep_vertex := false
	if material is StandardMaterial3D:
		var std := material as StandardMaterial3D
		tint = std.albedo_color
		keep_vertex = has_color and std.vertex_color_use_as_albedo
	var cursor := 0
	var limit := ids.size() if ids.size() >= 3 else source_verts.size()
	var copied := 0
	var opaque := not (material is BaseMaterial3D) or (material as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
	if material != null and material.has_meta("see_through") or mesh.has_meta("drawn_only"):
		opaque = false
	# Fence pictures are masked, but the wall behind the picture is solid.
	var wall := boundary_wall(mesh)
	# The Oil Room's floor is a grating with holes in its picture. Toons walk on it.
	var solid := opaque or String(mesh.name).begins_with("platform")
	while cursor + 2 < limit:
		var i0 := cursor
		var i1 := cursor + 1
		var i2 := cursor + 2
		if ids.size() >= 3:
			i0 = ids[cursor]
			i1 = ids[cursor + 1]
			i2 = ids[cursor + 2]
		if i0 < 0 or i1 < 0 or i2 < 0 or i0 >= source_verts.size() or i1 >= source_verts.size() or i2 >= source_verts.size():
			cursor += 3
			continue
		var p0 := to_local * source_verts[i0]
		var p1 := to_local * source_verts[i1]
		var p2 := to_local * source_verts[i2]
		bucket.verts.append(p0)
		bucket.verts.append(p1)
		bucket.verts.append(p2)
		if solid and all_faces:
			job.faces.append(p0)
			job.faces.append(p1)
			job.faces.append(p2)
		elif (opaque or wall) and _keep_solid(p0, p1, p2):
			job.faces.append(p0)
			job.faces.append(p1)
			job.faces.append(p2)
		bucket.norms.append(_normal(source_norms, normal_basis, i0, p0, p1, p2))
		bucket.norms.append(_normal(source_norms, normal_basis, i1, p1, p2, p0))
		bucket.norms.append(_normal(source_norms, normal_basis, i2, p2, p0, p1))
		if bucket.has_uv:
			bucket.uvs.append(source_uvs[i0] if has_uv else Vector2.ZERO)
			bucket.uvs.append(source_uvs[i1] if has_uv else Vector2.ZERO)
			bucket.uvs.append(source_uvs[i2] if has_uv else Vector2.ZERO)
		if bucket.has_color:
			bucket.colors.append(_paint(source_colors, i0, tint, keep_vertex))
			bucket.colors.append(_paint(source_colors, i1, tint, keep_vertex))
			bucket.colors.append(_paint(source_colors, i2, tint, keep_vertex))
		copied += 1
		cursor += 3
	return copied


## A flat wall is one quad. The concave triangle does not stop a toon, so the
## quad gets a box on its thin side. Five stories is about 50 feet.
static func _thicken_walls(taken: Array[MeshInstance3D]) -> void:
	for mesh in taken:
		if mesh == null or not is_instance_valid(mesh):
			continue
		if not String(mesh.name).to_lower().begins_with("wall_"):
			continue
		_thicken_wall(mesh)


static func _thicken_wall(mesh: MeshInstance3D) -> void:
	if mesh.mesh == null or mesh.get_node_or_null("WallSolid") != null:
		return
	var aabb := mesh.get_aabb()
	var span := aabb.size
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
	if thin > 0.25 or wide_a > 100.0 or wide_b > 100.0 or wide_a < 0.4 or wide_b < 0.4:
		return
	var size := span
	if axis == 0:
		size.x = 1.0
	elif axis == 1:
		size.y = 1.0
	else:
		size.z = 1.0
	var body := StaticBody3D.new()
	body.name = "WallSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = aabb.get_center()
	body.add_child(collision)
	mesh.add_child(body)


## Flat-building walls, and the playground fence copied along a street edge.
## The texture is a cutout, so the opaque pass used to leave the rectangle out.
static func boundary_wall(mesh: MeshInstance3D) -> bool:
	var low := String(mesh.name).to_lower()
	return low.begins_with("wall_") or "fence" in low


static func _keep_solid(a: Vector3, b: Vector3, c: Vector3) -> bool:
	var cross := (b - a).cross(c - a)
	var span := cross.length()
	if span < 0.08:
		return false
	if absf(cross.y) / span > 0.55:
		return true
	return span > 0.35


static func _hidden_card(material: Material) -> bool:
	if material is StandardMaterial3D:
		return (material as StandardMaterial3D).albedo_color.a < 0.05
	return false


static func _paint(source: PackedColorArray, index: int, tint: Color, keep_vertex: bool) -> Color:
	if keep_vertex and index < source.size():
		return source[index] * tint
	return tint


static func _normal(source: PackedVector3Array, basis: Basis, index: int, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	if index < source.size():
		var turned := basis * source[index]
		if turned.length_squared() > 0.000001:
			return turned.normalized()
	var face := (b - a).cross(c - a)
	if face.length_squared() < 0.000001:
		return Vector3.UP
	return face.normalized()


static func _bucket_shared(job: Job, material: Material, has_uv: bool, has_color: bool) -> Bucket:
	var key := "%s|%s|%s" % [_key(material), 1 if has_uv else 0, 1 if has_color else 0]
	if material is BaseMaterial3D:
		var paint := material as BaseMaterial3D
		key += "|%s|%d" % [paint.vertex_color_is_srgb, paint.render_priority]
	if job.buckets.has(key):
		return job.buckets[key] as Bucket
	var bucket := Bucket.new()
	bucket.has_uv = has_uv
	bucket.has_color = has_color
	bucket.material = material
	_relax_filter(bucket.material)
	job.buckets[key] = bucket
	return bucket


static func _bucket(job: Job, material: Material, has_uv: bool, has_color: bool) -> Bucket:
	var standard: StandardMaterial3D = null
	if material is StandardMaterial3D:
		standard = material as StandardMaterial3D
	var colored := standard != null or has_color
	var key := "%s|%s|%s" % [_key(material), 1 if has_uv else 0, 1 if colored else 0]
	if job.buckets.has(key):
		return job.buckets[key] as Bucket
	var bucket := Bucket.new()
	bucket.has_uv = has_uv
	bucket.has_color = colored
	if standard != null:
		var copy := standard.duplicate() as StandardMaterial3D
		copy.albedo_color = Color.WHITE
		copy.vertex_color_use_as_albedo = true
		bucket.material = copy
	else:
		bucket.material = material
	_relax_filter(bucket.material)
	job.buckets[key] = bucket
	return bucket


## Anisotropic 16 on a sidewalk seen down its length samples the texture many
## times per pixel. The street is that view. Mipmaps without it stay sharp
## enough and the block stops filling the frame rate.
static func _relax_filter(material: Material) -> void:
	if material is BaseMaterial3D:
		(material as BaseMaterial3D).texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


static func _key(material: Material) -> String:
	if material == null:
		return "none"
	if material is StandardMaterial3D:
		var std := material as StandardMaterial3D
		var tex := "0"
		if std.albedo_texture != null:
			tex = str(std.albedo_texture.get_instance_id())
		return "%s|%s|%s|%s|%s|%.3f" % [
			tex,
			int(std.transparency),
			int(std.cull_mode),
			_vec(std.uv1_scale),
			_vec(std.uv1_offset),
			std.alpha_scissor_threshold,
		]
	return "id%d" % material.get_instance_id()


static func _vec(value: Vector3) -> String:
	return "%.3f,%.3f,%.3f" % [value.x, value.y, value.z]


static func _under_zone(node: Node) -> bool:
	var current := node.get_parent()
	while current != null:
		if _is_zone(current):
			return true
		current = current.get_parent()
	return false


static func _fold_draws(node: Node) -> void:
	if node is MeshInstance3D and String(node.name).begins_with("ZoneBatch"):
		node.set_meta("folded_part", true)
		(node as MeshInstance3D).visible = false
	for child in node.get_children():
		_fold_draws(child)


static func _show_folded(node: Node, show: bool) -> bool:
	var changed := false
	if node is MeshInstance3D and node.has_meta("folded_part"):
		var mesh := node as MeshInstance3D
		if mesh.visible != show:
			mesh.visible = show
			changed = true
	for child in node.get_children():
		if _show_folded(child, show):
			changed = true
	return changed


static func _absorb_mesh(mesh: MeshInstance3D, to_geom: Transform3D, job: Job) -> void:
	var xform := to_geom * mesh.global_transform
	var normal_basis := xform.basis.inverse().transposed()
	for surface in mesh.mesh.get_surface_count():
		var arrays := mesh.mesh.surface_get_arrays(surface)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if verts.is_empty():
			continue
		var norms := PackedVector3Array()
		if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array:
			norms = arrays[Mesh.ARRAY_NORMAL]
		var uvs := PackedVector2Array()
		if arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array:
			uvs = arrays[Mesh.ARRAY_TEX_UV]
		var colors := PackedColorArray()
		if arrays[Mesh.ARRAY_COLOR] is PackedColorArray:
			colors = arrays[Mesh.ARRAY_COLOR]
		var has_uv := uvs.size() == verts.size()
		var has_color := colors.size() == verts.size()
		var material := mesh.get_active_material(surface)
		var bucket := _bucket_shared(job, material, has_uv, has_color)
		for index in verts.size():
			bucket.verts.append(xform * verts[index])
			var normal := Vector3.UP
			if index < norms.size():
				normal = normal_basis * norms[index]
			if normal.length_squared() > 0.000001:
				bucket.norms.append(normal.normalized())
			else:
				bucket.norms.append(Vector3.UP)
			if bucket.has_uv:
				bucket.uvs.append(uvs[index] if has_uv else Vector2.ZERO)
			if bucket.has_color:
				bucket.colors.append(colors[index] if has_color else Color.WHITE)


static func _instance(holder: Node3D, mesh: ArrayMesh) -> void:
	var instance := MeshInstance3D.new()
	_batch_serial += 1
	instance.name = "ZoneBatch%d" % _batch_serial
	instance.mesh = mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.set_meta("street_batched", true)
	holder.add_child(instance)


static func _mesh_from(bucket: Bucket, into: ArrayMesh = null) -> ArrayMesh:
	if bucket.verts.is_empty():
		return null
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = bucket.verts
	arrays[Mesh.ARRAY_NORMAL] = bucket.norms
	if bucket.has_uv and bucket.uvs.size() == bucket.verts.size():
		arrays[Mesh.ARRAY_TEX_UV] = bucket.uvs
	if bucket.has_color and bucket.colors.size() == bucket.verts.size():
		arrays[Mesh.ARRAY_COLOR] = bucket.colors
	if bucket.picks.size() == bucket.verts.size():
		arrays[Mesh.ARRAY_TEX_UV2] = bucket.picks
	var combined := into if into != null else ArrayMesh.new()
	combined.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if bucket.material != null:
		combined.surface_set_material(combined.get_surface_count() - 1, bucket.material)
	return combined


static func _emit(zone: Node3D, bucket: Bucket, shown: bool) -> void:
	var mesh := _mesh_from(bucket)
	if mesh == null:
		return
	_instance(zone, mesh)
	zone.get_child(zone.get_child_count() - 1).visible = shown


static func touch(from: Node) -> void:
	var current := from
	while current != null:
		if _is_zone(current):
			if not _stale.has(current as Node3D):
				_stale.append(current as Node3D)
			return
		current = current.get_parent()


## Folds the blocks again that lost or gained a shop.
static func flush() -> void:
	if _stale.is_empty():
		return
	var zones := _stale
	_stale = []
	for zone: Variant in zones:
		# A block without a mesh is still loading, and draws what it finds then.
		if is_instance_valid(zone) and (zone as Node3D).has_node("ZoneDraw"):
			draw_zone(zone as Node3D)


static func show_zone(zone: Node3D, shown: bool) -> void:
	if zone == null:
		return
	if zone.visible != shown:
		zone.visible = shown
	set_solid(zone, shown)


## Makes the renderer draw every block, even the ones behind the camera.
static func draw_everything(zones: Array[Node3D], on: bool) -> void:
	for zone: Node3D in zones:
		if not is_instance_valid(zone):
			continue
		if on:
			zone.set_meta("warm_shown", zone.visible)
			zone.visible = true
		else:
			zone.visible = bool(zone.get_meta("warm_shown", true))
		for found: Node in zone.find_children("*", "GeometryInstance3D", true, false):
			(found as GeometryInstance3D).extra_cull_margin = 16384.0 if on else 0.0


## Solids are made while the street loads. Forget the lists from before that.
static func forget_solids(zones: Array[Node3D]) -> void:
	for zone: Node3D in zones:
		if is_instance_valid(zone) and zone.has_meta("street_bodies"):
			zone.remove_meta("street_bodies")


## The painted wall shadows and the pavement are hundreds of small cards. They
## already have their solids by now, so only their drawing is folded.
static func fold_soft(zone: Node3D) -> void:
	var jobs: Dictionary[Node3D, Job] = {}
	var taken: Array[MeshInstance3D] = []
	_collect_soft(zone, zone, false, jobs, taken)
	for owner: Node3D in jobs:
		for key: String in jobs[owner].buckets:
			var bucket := jobs[owner].buckets[key] as Bucket
			if owner == zone:
				_store(zone, bucket)
				continue
			# A takeover squishes the shop's shadows along with the shop. The
			# name keeps the takeover's dark tint off them.
			var mesh := _mesh_from(bucket)
			if mesh != null:
				_instance(owner, mesh)
				var card := owner.get_child(owner.get_child_count() - 1) as MeshInstance3D
				card.name = "%s_shadow" % card.name
				card.set_meta("folded_part", true)
				card.visible = owner.has_meta("street_unfolded")
	for mesh: MeshInstance3D in taken:
		mesh.mesh = null


static func _collect_soft(node: Node, owner: Node3D, pavement: bool, jobs: Dictionary[Node3D, Job], taken: Array[MeshInstance3D]) -> void:
	for child: Node in node.get_children():
		var low := String(child.name).to_lower()
		if "door" in low or "__billboard" in low or "sky" in low or low.begins_with("interactive_prop_") or _animated_facade(low):
			continue
		if child.has_meta("no_solid") or child.has_meta("folded_part") or child.has_meta("street_batched"):
			continue
		var under := owner
		if child is Node3D and (_toon_shop(low) or _flat_root(child)):
			under = child as Node3D
		var road := pavement or _street_group(low)
		var mesh := child as MeshInstance3D
		if mesh != null and mesh.visible and mesh.mesh != null and (road or "shadow" in low):
			if not jobs.has(under):
				jobs[under] = Job.new()
			if _take_card(mesh, under.global_transform.affine_inverse() * mesh.global_transform, jobs[under]):
				taken.append(mesh)
		_collect_soft(child, under, road, jobs, taken)


## The card's tint goes into its vertex colors, so cards of different tints
## can share one surface and still look the same.
static func _take_card(mesh: MeshInstance3D, into: Transform3D, job: Job) -> bool:
	var source := mesh.mesh as ArrayMesh
	if source == null or absf(into.basis.determinant()) < 0.0000001:
		return false
	for surface: int in source.get_surface_count():
		var paint := mesh.get_active_material(surface) as StandardMaterial3D
		if paint == null or paint.next_pass != null or source.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
			return false
	for surface: int in source.get_surface_count():
		var paint := mesh.get_active_material(surface) as StandardMaterial3D
		if _hidden_card(paint):
			continue
		var arrays: Array = source.surface_get_arrays(surface)
		var verts: PackedVector3Array = into * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var norms := PackedVector3Array()
		if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array:
			norms = Transform3D(into.basis.inverse().transposed(), Vector3.ZERO) * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)
		var uvs := PackedVector2Array()
		if arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array:
			uvs = arrays[Mesh.ARRAY_TEX_UV]
		var colors := PackedColorArray()
		if arrays[Mesh.ARRAY_COLOR] is PackedColorArray and paint.vertex_color_use_as_albedo:
			colors = arrays[Mesh.ARRAY_COLOR]
		var decoded := colors.is_empty() or paint.vertex_color_is_srgb
		if colors.is_empty():
			colors.resize(verts.size())
			colors.fill(paint.albedo_color)
		elif not paint.albedo_color.is_equal_approx(Color.WHITE):
			for index: int in colors.size():
				colors[index] *= paint.albedo_color
		var bucket := _card_bucket(job, paint, not uvs.is_empty(), decoded)
		var ids := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
			ids = arrays[Mesh.ARRAY_INDEX]
		if ids.is_empty():
			ids = PackedInt32Array(range(verts.size()))
		for id: int in ids:
			bucket.verts.append(verts[id])
			bucket.norms.append(norms[id].normalized() if id < norms.size() else Vector3.UP)
			bucket.colors.append(colors[id])
			if bucket.has_uv:
				bucket.uvs.append(uvs[id])
	return true


static func _card_bucket(job: Job, paint: StandardMaterial3D, has_uv: bool, decoded: bool) -> Bucket:
	var key := "%s|%s|%s|%d|%d" % [_key(paint), has_uv, decoded, paint.render_priority, paint.shading_mode]
	if job.buckets.has(key):
		return job.buckets[key] as Bucket
	var copy := paint.duplicate() as StandardMaterial3D
	copy.albedo_color = Color.WHITE
	copy.vertex_color_use_as_albedo = true
	copy.vertex_color_is_srgb = decoded
	_relax_filter(copy)
	var bucket := Bucket.new()
	bucket.has_uv = has_uv
	bucket.has_color = true
	bucket.material = copy
	job.buckets[key] = bucket
	return bucket


## One mesh for the block. Anything see-through gets a mesh of its own, because
## the renderer sorts those by object.
static func draw_zone(zone: Node3D) -> void:
	var holder := zone.get_node_or_null("ZoneDraw") as Node3D
	if holder == null:
		holder = Node3D.new()
		holder.name = "ZoneDraw"
		zone.add_child(holder)
	for old: Node in holder.get_children():
		holder.remove_child(old)
		old.free()
	var job := Job.new()
	var to_zone := zone.global_transform.affine_inverse()
	for child: Node in zone.get_children():
		if child.has_meta("bucket"):
			_absorb_stored(job, child.get_meta("bucket") as Bucket)
		elif child != holder:
			_absorb_folded(child, to_zone, job)
	var solid := ArrayMesh.new()
	var paint: _PAINT = _paint_of(zone)
	var sheets := _sheets(job.buckets, paint) if paint != null else job.buckets
	for key: String in sheets:
		var bucket := sheets[key] as Bucket
		if key.ends_with("|see-through") or bucket.material is BaseMaterial3D and (bucket.material as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
			_instance(holder, _mesh_from(bucket))
		else:
			_mesh_from(bucket, solid)
	if solid.get_surface_count() > 0:
		_instance(holder, solid)


## Puts everything that can share the street's layered texture on one sheet.
static func _sheets(buckets: Dictionary, paint: _PAINT) -> Dictionary:
	var sheets := {}
	for key: String in buckets:
		var bucket := buckets[key] as Bucket
		if not paint.has(bucket.material):
			sheets[key] = bucket
			continue
		var own := bucket.material as StandardMaterial3D
		var name := paint.sheet(own)
		if own.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
			name += "|see-through"
		if not sheets.has(name):
			var fresh := Bucket.new()
			fresh.material = paint.material_for(own)
			fresh.has_uv = true
			fresh.has_color = true
			sheets[name] = fresh
		_lay(sheets[name] as Bucket, bucket, own, paint.pick(own))
	return sheets


static func _lay(sheet: Bucket, source: Bucket, own: StandardMaterial3D, pick: Vector2) -> void:
	var count := source.verts.size()
	sheet.verts.append_array(source.verts)
	sheet.norms.append_array(source.norms)
	var uvs := source.uvs
	if uvs.size() != count:
		uvs = PackedVector2Array()
		uvs.resize(count)
	sheet.uvs.append_array(uvs)
	var picks := PackedVector2Array()
	picks.resize(count)
	picks.fill(pick)
	sheet.picks.append_array(picks)
	var tint := own.albedo_color
	var colors := PackedColorArray()
	colors.resize(count)
	colors.fill(tint)
	if source.colors.size() == count and own.vertex_color_use_as_albedo:
		# Without the copy, a block that is drawn again would be tinted twice.
		colors = source.colors.duplicate()
		if not tint.is_equal_approx(Color.WHITE):
			for index: int in count:
				colors[index] *= tint
	sheet.colors.append_array(colors)


static func _paint_of(node: Node) -> _PAINT:
	var current := node
	while current != null:
		if current.has_meta("street_paint"):
			return current.get_meta("street_paint") as _PAINT
		current = current.get_parent()
	return null


## Asks for the picture on everything that can end up in the block's mesh.
static func gather_paint(node: Node, paint: _PAINT) -> void:
	for child: Node in node.get_children():
		if child.has_meta("bucket"):
			paint.ask((child.get_meta("bucket") as Bucket).material)
		elif child is MeshInstance3D and child.has_meta("folded_part"):
			var mesh := child as MeshInstance3D
			for surface: int in mesh.mesh.get_surface_count():
				paint.ask(mesh.get_active_material(surface))
		gather_paint(child, paint)


static func _store(zone: Node3D, bucket: Bucket) -> void:
	if bucket.verts.is_empty():
		return
	var node := Node3D.new()
	_batch_serial += 1
	node.name = "ZoneBatch%d" % _batch_serial
	node.set_meta("street_batched", true)
	node.set_meta("bucket", bucket)
	zone.add_child(node)


static func _absorb_stored(job: Job, source: Bucket) -> void:
	var bucket := _bucket_shared(job, source.material, source.has_uv, source.has_color)
	bucket.verts.append_array(source.verts)
	bucket.norms.append_array(source.norms)
	bucket.uvs.append_array(source.uvs)
	bucket.colors.append_array(source.colors)


## The folded draw is hidden so it does not draw twice. Its shop decides
## whether those triangles belong in the block.
static func _absorb_folded(node: Node, to_zone: Transform3D, job: Job) -> void:
	if node is MeshInstance3D and node.has_meta("folded_part"):
		var mesh := node as MeshInstance3D
		if mesh.mesh != null:
			_absorb_mesh(mesh, to_zone, job)
		return
	if node is Node3D and not (node as Node3D).visible:
		return
	if node.has_meta("street_unfolded"):
		return
	for child: Node in node.get_children():
		_absorb_folded(child, to_zone, job)
