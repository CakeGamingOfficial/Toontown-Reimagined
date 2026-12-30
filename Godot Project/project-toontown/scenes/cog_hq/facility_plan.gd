extends RefCounted

## Reads the rooms of whatever Cog facility this is, and traces the floor of each one
## from above. facility_map.gd draws what comes out. Every facility is built differently
## each trip, so the map has to be made from the rooms that are really standing.
##
## Places on the map are X across and Z down, in the world's own units.

const _PIECES := preload("res://scenes/cog_hq/factory_pieces.gd")
const _NEW := preload("res://scenes/cog_hq/new_rooms.gd")

const FACTORY := "sellbot_factory.tscn"
const MINT := "cashbot_mint.tscn"
const OFFICE := "lawbot_office.tscn"
const COURSE := "bossbot_course.tscn"
## The empty top of the third silo. Toons only ever see it from across the yard.
const _FAR_SILO := 32
const PROTO: Array[String] = ["protobot_blueprint.tscn", "protobot_works.tscn", "protobot_chamber.tscn", "protobot_concept.tscn"]

## How much ground one dot of a traced room covers.
const _DOT := 1.0
## A triangle has to face up this much to be floor.
const _FLAT := 0.5
## Rooms bigger than this are scenery that got in by mistake.
const _MOST := 1400.0


## The letter of the Cogs who own this place, or nothing when it has no map.
static func owner_of(file: String) -> String:
	match file:
		FACTORY:
			return "s"
		MINT:
			return "m"
		OFFICE:
			return "l"
		COURSE:
			return "c"
	return "p" if file in PROTO else ""


## The rooms in walking order: "nodes" that stand in it, "title" and "kind", which is
## start, hall, room or end.
static func rooms(host: Node) -> Array[Dictionary]:
	if host == null:
		return []
	match host.scene_file_path.get_file():
		FACTORY:
			return _factory(host.get_node_or_null("FactoryRooms"))
		MINT:
			return _floor(host.get_node_or_null("MintFloor"))
		OFFICE:
			return _floor(host.get_node_or_null("OfficeFloor"))
		COURSE:
			return _floor(host.get_node_or_null("CourseFloor"))
	if owner_of(host.scene_file_path.get_file()) == "p":
		return _protobots(host)
	return []


static func _factory(keeper: Node) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if keeper == null:
		return found
	var nodes: Dictionary = keeper.get("_nodes")
	var made: Array = keeper.get("_pieces")
	if made.is_empty():
		# The original map, where every room is always in the same spot.
		for id: String in _PIECES.ROOMS:
			var spec: Dictionary = _PIECES.ROOMS[id]
			if not spec.has("new"):
				_add(found, _zones(nodes, spec["zones"]), String(spec["title"]), _factory_kind(String(spec["kind"])))
		return found
	for index: int in made.size():
		var spec: Dictionary = _PIECES.ROOMS[String(made[index]["id"])]
		_add(found, _zones(nodes, made[index]["zones"]), String(spec["title"]), _factory_kind(String(spec["kind"])))
	return found


static func _factory_kind(kind: String) -> String:
	match kind:
		"start":
			return "start"
		"ending":
			return "end"
		"join":
			return "hall"
	return "room"


static func _zones(nodes: Dictionary, wanted: Array) -> Array[Node3D]:
	var found: Array[Node3D] = []
	for number: Variant in wanted:
		var node := nodes.get(int(number)) as Node3D
		if node != null and int(number) != _FAR_SILO:
			found.append(node)
	return found


## Mints, Offices and Golf Courses all keep a row of pieces, a hallway after each room.
static func _floor(keeper: Node) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if keeper == null:
		return found
	var pieces: Array[Node3D] = keeper.get("_pieces")
	for index: int in pieces.size():
		var hall := index % 2 == 1
		var kind := "hall" if hall else ("start" if index == 0 else ("end" if index == pieces.size() - 1 else "room"))
		_add(found, [pieces[index]] as Array[Node3D], "Hallway" if hall else ("Way In" if index == 0 else _called(pieces[index])), kind)
	return found


## True for a room with a solid roof over it. The new rooms are built that way.
static func roofed(room: Dictionary) -> bool:
	for node: Node3D in room["nodes"]:
		if is_instance_valid(node) and _called(node) != "":
			return true
	return false


## Only the new rooms have a name. It is the name of their script.
static func _called(piece: Node3D) -> String:
	var models: Array[Node] = [piece]
	models.append_array(piece.get_children())
	for model: Node in models:
		var script := model.get_script() as GDScript
		if script != null and script.resource_path.contains("/new_rooms/"):
			return script.resource_path.get_file().get_basename().capitalize()
	return ""


static func _protobots(host: Node) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for child: Node in host.get_children():
		if not (child.get("_run") is Array) or child.get("lead") != child:
			continue
		var run: Array = child.get("_run")
		var standing: Array[Node3D] = child.get("_rooms")
		var maker := child.get("MAKER") as GDScript
		for index: int in mini(run.size(), standing.size()):
			var specs: Array = (maker.get_script_constant_map()["ROOMS"] as Array)[int(run[index]["building"])]
			var spec: Dictionary = specs[int(run[index]["room"])]
			var kind := String(spec["kind"])
			var title := "Way In" if kind == "start" else String(spec["name"]).capitalize()
			_add(found, [standing[index]] as Array[Node3D], title, kind if kind in ["start", "end"] else "room")
		return found
	return found


static func _add(found: Array[Dictionary], nodes: Array[Node3D], title: String, kind: String) -> void:
	if not nodes.is_empty():
		found.append({"nodes": nodes, "title": title, "kind": kind})


## Every triangle of a room, three corners at a time. This part has to happen on the
## main thread. trace() after it doesn't.
static func corners(room: Dictionary, others: Array[Node3D]) -> PackedVector3Array:
	var found := PackedVector3Array()
	for node: Node3D in room["nodes"]:
		if is_instance_valid(node):
			_gather(node, _stand(node), found, others)
	return found


## Where a node stands. A Factory takes the pictures of a hidden room out of the scene,
## so this can't ask for its global transform.
static func _stand(node: Node) -> Transform3D:
	var at := Transform3D.IDENTITY
	var current := node
	while current != null:
		if current is Node3D:
			at = (current as Node3D).transform * at
		current = current.get_parent()
	return at


static func _gather(node: Node3D, at: Transform3D, found: PackedVector3Array, others: Array[Node3D]) -> void:
	if _is_air(String(node.name)):
		return
	var picture := node as MeshInstance3D
	if picture != null and picture.mesh != null:
		found.append_array(at * picture.mesh.get_faces())
	for child: Node in node.get_children():
		if child is Node3D and (child as Node3D).visible and not (child in others):
			_gather(child as Node3D, at * (child as Node3D).transform, found, others)
	for held: Node in node.get_meta("stashed_meshes", []):
		if is_instance_valid(held) and held is Node3D and held.get_parent() == null:
			var parent := held.get_meta("stash_parent") as Node
			_gather(held as Node3D, _stand(parent) * (held as Node3D).transform, found, others)


## A copy of what stands in a room, to be photographed from above in a world of its own.
## The room itself may be hidden or out of the scene.
static func copy(room: Dictionary, others: Array[Node3D]) -> Node3D:
	var holder := Node3D.new()
	for node: Node3D in room["nodes"]:
		if is_instance_valid(node):
			_copy(node, _stand(node), holder, others)
	return holder


static func _copy(node: Node3D, at: Transform3D, holder: Node3D, others: Array[Node3D]) -> void:
	if _is_air(String(node.name)):
		return
	var picture := node as MeshInstance3D
	if picture != null and picture.mesh != null:
		var twin := MeshInstance3D.new()
		twin.mesh = picture.mesh
		twin.material_override = picture.material_override
		for index: int in picture.get_surface_override_material_count():
			twin.set_surface_override_material(index, picture.get_surface_override_material(index))
		twin.transform = at
		if (at * picture.mesh.get_aabb()).size.y > 20.0:
			_open_roof(twin)
		holder.add_child(twin)
	for child: Node in node.get_children():
		if child is Node3D and (child as Node3D).visible and not (child in others):
			_copy(child as Node3D, at * (child as Node3D).transform, holder, others)
	for held: Node in node.get_meta("stashed_meshes", []):
		if is_instance_valid(held) and held is Node3D and held.get_parent() == null:
			var parent := held.get_meta("stash_parent") as Node
			_copy(held as Node3D, _stand(parent) * (held as Node3D).transform, holder, others)


## Some walls and ceilings are one piece that shows from both sides. From above only the
## side that faces up may show, or the ceiling would hide the whole room.
static func _open_roof(twin: MeshInstance3D) -> void:
	for index: int in twin.mesh.get_surface_count():
		var paint := twin.get_active_material(index) as BaseMaterial3D
		if paint == null or paint.cull_mode != BaseMaterial3D.CULL_DISABLED:
			continue
		var own := paint.duplicate() as BaseMaterial3D
		own.cull_mode = BaseMaterial3D.CULL_BACK
		if twin.material_override != null:
			twin.material_override = own
		twin.set_surface_override_material(index, own)


## Skies, lights and the scenery over the hedges are not floor.
static func _is_air(node_name: String) -> bool:
	var low := node_name.to_lower()
	for word: String in ["sky", "glow", "light", "beam", "tree", "billboard", "outsideelements", "clubhouse"]:
		if word in low:
			return true
	return false


## The outline of a room's floor from above, as closed lines. Safe on any thread.
static func trace(triangles: PackedVector3Array) -> Dictionary:
	var flat := PackedVector2Array()
	var heights := Vector2(INF, -INF)
	var least := Vector2(INF, INF)
	var most := Vector2(-INF, -INF)
	for index: int in range(0, triangles.size() - 2, 3):
		var a := triangles[index]
		var b := triangles[index + 1]
		var c := triangles[index + 2]
		var face := (c - a).cross(b - a)
		if face.y <= face.length() * _FLAT or face.y < 0.0001:
			continue
		for corner: Vector3 in [a, b, c]:
			var spot := Vector2(corner.x, corner.z)
			flat.append(spot)
			heights = Vector2(minf(heights.x, corner.y), maxf(heights.y, corner.y))
			least = least.min(spot)
			most = most.max(spot)
	var size := most - least
	if flat.is_empty() or size.x > _MOST or size.y > _MOST:
		return {"lines": [] as Array[PackedVector2Array], "box": Rect2(), "heights": heights}
	least -= Vector2.ONE * 3.0
	var dots := BitMap.new()
	dots.create(Vector2i((size + Vector2.ONE * 6.0) / _DOT) + Vector2i.ONE)
	for index: int in range(0, flat.size(), 3):
		_fill(dots, (flat[index] - least) / _DOT, (flat[index + 1] - least) / _DOT, (flat[index + 2] - least) / _DOT)
	# Growing it and shrinking it back closes the cracks between tiles.
	var whole := Rect2i(Vector2i.ZERO, dots.get_size())
	dots.grow_mask(2, whole)
	dots.grow_mask(-2, whole)
	var lines: Array[PackedVector2Array] = []
	for line: PackedVector2Array in dots.opaque_to_polygons(whole, 1.2):
		if line.size() < 3:
			continue
		var moved := PackedVector2Array()
		for spot: Vector2 in line:
			moved.append(spot * _DOT + least)
		lines.append(moved)
	return {"lines": lines, "box": Rect2(least, size + Vector2.ONE * 6.0), "heights": heights}


## Fills in one triangle, a row of dots at a time.
static func _fill(dots: BitMap, a: Vector2, b: Vector2, c: Vector2) -> void:
	var top := maxi(int(floorf(minf(a.y, minf(b.y, c.y)))), 0)
	var low := mini(int(ceilf(maxf(a.y, maxf(b.y, c.y)))), dots.get_size().y - 1)
	for row: int in range(top, low + 1):
		var from := INF
		var to := -INF
		for side: Array in [[a, b], [b, c], [c, a]]:
			var one: Vector2 = side[0]
			var two: Vector2 = side[1]
			var y := clampf(row + 0.5, minf(one.y, two.y), maxf(one.y, two.y))
			if absf(y - row - 0.5) > 0.5:
				continue
			var x := one.x if is_equal_approx(one.y, two.y) else lerpf(one.x, two.x, (y - one.y) / (two.y - one.y))
			from = minf(from, x)
			to = maxf(to, x)
			if is_equal_approx(one.y, two.y):
				from = minf(from, two.x)
				to = maxf(to, two.x)
		if from > to:
			continue
		var start := clampi(int(from), 0, dots.get_size().x - 1)
		dots.set_bit_rect(Rect2i(start, row, clampi(int(to) - start + 1, 1, dots.get_size().x - start), 1), true)
