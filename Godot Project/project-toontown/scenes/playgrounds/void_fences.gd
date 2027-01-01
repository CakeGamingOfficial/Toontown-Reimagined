extends RefCounted

## Invisible walls along the edges where the ground stops and nothing is below.
##
## The original had hidden walls there that the models came without, so a toon
## could walk behind a tunnel, or jump a fence, and drop out of the world.
## tools/build_void_fences.gd finds those edges and writes them down, one file
## for each place. Only the toon feels these walls. The camera, the Cogs and
## anything that looks for the floor do not.

const LAYER := 1 << 17
const _FOLDER := "res://assets/void_fences/"


## Every estate uses the same yard.
static func path_for(scene_path: String) -> String:
	var file := scene_path.get_file().get_basename()
	if file.begins_with("toon_estate"):
		file = "toon_estate"
	return _FOLDER + file + ".json"


## All the edges of a place are one solid. Each is [x, z, x, z, bottom, top]. An
## edge behind a shop also has the path to the shop, and is part of its solid. That
## one is off while a Cog building stands there, so its elevator has no wall in it.
static func place(holder: Node, scene_path: String) -> void:
	var path := path_for(scene_path)
	if holder.has_node("VoidFences") or not FileAccess.file_exists(path):
		return
	# A street's shops become solid a moment after the toon is there.
	while not bool(holder.get_meta("street_ready", true)):
		await Engine.get_main_loop().process_frame
		if not is_instance_valid(holder) or not holder.is_inside_tree():
			return
	var edges: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if edges is Array and not (edges as Array).is_empty():
		put_up(holder, edges)


static func put_up(holder: Node, edges: Array) -> void:
	var sets: Dictionary[String, PackedVector3Array] = {"": PackedVector3Array()}
	for edge: Variant in edges:
		var low := float(edge[4])
		var high := float(edge[5])
		var a := Vector3(float(edge[0]), low, float(edge[1]))
		var b := Vector3(float(edge[2]), low, float(edge[3]))
		var c := Vector3(b.x, high, b.z)
		var d := Vector3(a.x, high, a.z)
		var shop := String(edge[6]) if edge.size() > 6 else ""
		var faces: PackedVector3Array = sets.get(shop, PackedVector3Array())
		faces.append_array(PackedVector3Array([a, b, c, a, c, d]))
		sets[shop] = faces
	var wall := StaticBody3D.new()
	wall.name = "VoidFences"
	wall.collision_layer = LAYER
	wall.collision_mask = 0
	wall.top_level = true
	holder.add_child(wall)
	for shop: String in sets:
		if sets[shop].is_empty():
			continue
		var solid := wall if shop.is_empty() else holder.get_node_or_null(shop) as StaticBody3D
		# Toon HQ has no solid of its own, and no Cog building ever takes it.
		if solid == null:
			solid = wall
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(solid.global_transform.affine_inverse() * sets[shop])
		var held := CollisionShape3D.new()
		held.name = "VoidFence"
		held.shape = shape
		solid.add_child(held)
