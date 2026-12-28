extends Node

## DistributedCountryClub.gotAllRooms. Rooms past an undefeated challenge stay
## stashed, the same way camEnterRoom uses blockedRooms.

const _NEW := preload("res://scenes/cog_hq/new_rooms.gd")
const _RUN := preload("res://scenes/cog_hq/course_run.gd")

var _pieces: Array[Node3D] = []
var _blocked: Array[int] = []
var _shown := -1


static func place(host: Node) -> void:
	if Engine.is_editor_hint() or host == null:
		return
	if host.scene_file_path.get_file() != "bossbot_course.tscn":
		return
	if host.get_node_or_null("CourseFloor") != null:
		return
	var script := load("res://scenes/cog_hq/course_floor.gd") as GDScript
	var node := script.new() as Node
	node.name = "CourseFloor"
	host.add_child(node)


func _ready() -> void:
	var plan: Dictionary = _RUN.floor_plan()
	var rooms: Dictionary = _RUN.book().get("rooms", {})
	var halls: Array = _RUN.book().get("halls", [])
	var host := get_parent() as Node3D
	if host == null:
		return
	var index := 0
	var spawn_id := 0
	for item in plan.get("pieces", []):
		if not (item is Dictionary):
			continue
		var piece: Dictionary = item
		var path := ""
		var room_id := 0
		if str(piece.get("kind", "")) == "hall":
			room_id = -1
			var hall_index := int(piece.get("hall", 0))
			if hall_index >= 0 and hall_index < halls.size():
				path = str(halls[hall_index])
		else:
			room_id = int(piece.get("room", 0))
			var spec: Variant = rooms.get(str(room_id), {})
			if spec is Dictionary:
				path = str((spec as Dictionary).get("file", ""))
				if spawn_id == 0:
					spawn_id = int((spec as Dictionary).get("spawn", 0))
		var own_room := _NEW.is_new(room_id)
		if own_room:
			path = _NEW.path(room_id)
		if path.is_empty() or not FileAccess.file_exists(path):
			index += 1
			continue
		var packed := load(path) as PackedScene if not own_room else null
		if packed == null and not own_room:
			index += 1
			continue
		var pivot := Node3D.new()
		pivot.name = "Piece%d" % index
		pivot.transform = _xform(piece.get("mat", []))
		pivot.set_meta("room", room_id)
		pivot.set_meta("piece", index)
		host.add_child(pivot)
		var model := _NEW.make(room_id, int(piece.get("version", 0))) if own_room else packed.instantiate()
		if own_room:
			model.name = "Room%d" % room_id
		pivot.add_child(model)
		pivot.set_meta("box", _mesh_box(pivot))
		if not _pieces.is_empty() and _NEW.is_new(int(_pieces[-1].get_meta("room"))):
			# Where the helper button goes.
			var frame := Node3D.new()
			frame.name = "DoorFrame"
			pivot.add_child(frame)
			frame.global_transform = _pieces[-1].global_transform * (_NEW.facts(int(_pieces[-1].get_meta("room")))["WAY_OUT"] as Transform3D)
		_pieces.append(pivot)
		if spawn_id != 0 and host.get_node_or_null("CourseSpawn") == null:
			var entrance := _find(pivot, "ent-%d" % spawn_id)
			if entrance != null:
				var mark := Marker3D.new()
				mark.name = "CourseSpawn"
				host.add_child(mark)
				mark.global_transform = entrance.global_transform
		index += 1
	var room_index := 0
	for piece in _pieces:
		if int(piece.get_meta("room", -1)) < 0:
			continue
		if room_index > 0:
			_blocked.append(room_index)
		room_index += 1
	_show(0)
	_collide(_pieces[0] if not _pieces.is_empty() else null)


func _process(_delta: float) -> void:
	var toon := _toon()
	if toon == null or _pieces.is_empty():
		return
	_unblock()
	var here := toon.global_position
	var best := _shown
	var best_dist := INF
	var inside := false
	for piece in _pieces:
		var plan := int(piece.get_meta("piece", 0))
		var box: AABB = piece.get_meta("box", AABB())
		if not box.grow(1.5).has_point(here):
			continue
		inside = true
		var dist := box.get_center().distance_squared_to(here)
		if dist < best_dist:
			best_dist = dist
			best = plan
	# The outdoor rooms have hills far past their edges, so their boxes overlap.
	# The ground underfoot says which one this really is.
	var ground := _underfoot(toon)
	if ground >= 0:
		inside = true
		best = ground
	if not inside:
		best = 0
		best_dist = INF
		for piece in _pieces:
			var plan := int(piece.get_meta("piece", 0))
			var box: AABB = piece.get_meta("box", AABB())
			var dist := box.get_center().distance_squared_to(here)
			if dist < best_dist:
				best_dist = dist
				best = plan
	if best != _shown:
		_show(best)


func _underfoot(toon: Node3D) -> int:
	var from := toon.global_position + Vector3.UP * 2.0
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 40.0, 1)
	var body := toon as CollisionObject3D
	if body != null:
		query.exclude = [body.get_rid()]
	var hit := toon.get_world_3d().direct_space_state.intersect_ray(query)
	var node: Node = hit.get("collider")
	while node != null and node != self:
		if node.get_parent() == self or node in _pieces:
			return int(node.get_meta("piece", -1))
		node = node.get_parent()
	return -1


func _show(room_num: int) -> void:
	_shown = room_num
	var min_vis := room_num - 1
	var max_vis := room_num + 1
	if room_num % 2 == 1:
		min_vis = room_num - 2
		max_vis = room_num + 2
	var limit := 999
	if not _blocked.is_empty():
		limit = _blocked[0] * 2
	for piece in _pieces:
		var index := int(piece.get_meta("piece", 0))
		var show := index >= min_vis and index <= max_vis and index <= limit
		piece.visible = show
		if show:
			_collide(piece)


func _unblock() -> void:
	var puzzles := get_parent().get_node_or_null("CoursePuzzles")
	var cogs := get_parent().get_node_or_null("StreetSuits")
	var kept: Array[int] = []
	var changed := false
	for room_index in _blocked:
		var piece_index := room_index * 2
		var cog_busy := true
		if cogs != null and cogs.has_method("piece_clear"):
			cog_busy = not bool(cogs.call("piece_clear", piece_index))
		var puzzle_busy := false
		if puzzles != null and puzzles.has_method("piece_busy"):
			puzzle_busy = bool(puzzles.call("piece_busy", piece_index))
		if cog_busy or puzzle_busy:
			kept.append(room_index)
		else:
			changed = true
	if changed:
		_blocked = kept
		_show(_shown)


func _collide(piece: Node3D) -> void:
	if piece == null or bool(piece.get_meta("solid", false)):
		return
	piece.set_meta("solid", true)
	_add_mesh(piece)


func _add_mesh(node: Node) -> void:
	if node.has_meta("own_solid") or node.has_meta("not_solid"):
		return
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		var lower := str(mesh.name).to_lower()
		# The ground itself is called groundshadow in the hallways and the mazes.
		var shade := lower.contains("shad") and not lower.begins_with("groundshadow")
		if mesh.mesh != null and mesh.visible and not shade:
			if mesh.get_node_or_null(String(mesh.name) + "_col") == null:
				mesh.create_trimesh_collision()
	for child in node.get_children():
		_add_mesh(child)


func _mesh_box(root: Node) -> AABB:
	var found: Array = [AABB(), false]
	_merge_box(root, found)
	if not bool(found[1]):
		var origin := Vector3.ZERO
		if root is Node3D:
			origin = (root as Node3D).global_position
		return AABB(origin, Vector3.ONE)
	return found[0]


func _merge_box(node: Node, found: Array) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		if mesh.mesh != null and mesh.visible:
			var global_box := mesh.global_transform * mesh.mesh.get_aabb()
			if not bool(found[1]):
				found[0] = global_box
				found[1] = true
			else:
				found[0] = (found[0] as AABB).merge(global_box)
	for child in node.get_children():
		_merge_box(child, found)


static func _xform(raw: Variant) -> Transform3D:
	var values: Array = raw if raw is Array else []
	if values.size() < 12:
		return Transform3D.IDENTITY
	var formed := Transform3D()
	formed.basis.x = Vector3(float(values[0]), float(values[1]), float(values[2]))
	formed.basis.y = Vector3(float(values[3]), float(values[4]), float(values[5]))
	formed.basis.z = Vector3(float(values[6]), float(values[7]), float(values[8]))
	formed.origin = Vector3(float(values[9]), float(values[10]), float(values[11]))
	return formed


func _toon() -> Node3D:
	var host := get_parent()
	if host == null:
		return null
	var body := host.get_node_or_null("Player")
	if body is Node3D:
		return body as Node3D
	return null


static func _find(node: Node, node_name: String) -> Node3D:
	if node == null:
		return null
	if node is Node3D and str(node.name) == node_name:
		return node as Node3D
	for child in node.get_children():
		var found := _find(child, node_name)
		if found != null:
			return found
	return null
