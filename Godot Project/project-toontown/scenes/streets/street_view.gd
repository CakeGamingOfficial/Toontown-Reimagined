@tool
extends RefCounted

## Which blocks of a street are drawn and solid, and when the street is ready.
##
## A street is cut into the original's visgroups. Each block is folded once into
## its own mesh, in street_batch.gd. From then on, walking only turns blocks on
## and off, so nothing is built while a toon runs and no block can be left
## half made. The camera skips blocks that are behind it.
##
## The block under the toon decides what is on. The original list for that
## block comes first. The _sight.json file next to it adds the blocks that list
## leaves out but a camera there can see. tools/build_street_sight.gd makes it.

const _BATCH := preload("res://scenes/playgrounds/street_batch.gd")
## How much of a survey picture a block has to fill before it is worth drawing.
const _SEEN_ENOUGH := 0.004
const _GRID := 16.0
## Time spent folding per frame. Nobody sees a hitch behind the loading screen.
const _BUDGET_USEC := 24000

var _host: Node
var _nodes: Dictionary[String, Node3D] = {}
var _shown_from: Dictionary[String, Dictionary] = {}
var _polygons: Array[PackedVector2Array] = []
var _areas: PackedFloat32Array = []
var _owners: PackedStringArray = []
var _grid: Dictionary[Vector2i, PackedInt32Array] = {}
var _shown: Dictionary = {}
var _current := ""
var _sample := Vector2(INF, INF)


func open(host: Node, zones_path: String) -> void:
	_host = host
	var zones := _read(zones_path)
	var sight := _read(zones_path.replace("_zones.json", "_sight.json"))
	for key: Variant in zones:
		var zone_name := String(key)
		var record: Dictionary = zones[key]
		var from := {zone_name: true}
		for entry: Variant in record.get("vis", []):
			from[String(entry)] = true
		var seen: Dictionary = sight.get(zone_name, {})
		for other: Variant in seen:
			if float(seen[other]) >= _SEEN_ENOUGH:
				from[String(other)] = true
		_shown_from[zone_name] = from
		for source: Array in record.get("polygons", []):
			_add_polygon(zone_name, source)
	_collect(host)


func is_empty() -> bool:
	return _shown_from.is_empty()


## The block the toon is standing in.
func current() -> String:
	return _current


## Folds the street until it is ready, then keeps the right blocks on. True on
## the one frame the street becomes ready, with its new floor already solid.
func follow(camera: Camera3D) -> bool:
	if is_empty():
		return false
	var arrived := false
	if not Engine.is_editor_hint() and not bool(_host.get_meta("street_ready", true)):
		arrived = _load()
	_look(camera)
	return arrived


func _look(camera: Camera3D) -> void:
	var at := _focus(camera)
	if is_inf(at.x) or at.distance_squared_to(_sample) < 0.25:
		return
	_sample = at
	var block := block_at(at)
	if block.is_empty():
		block = _nearest(at)
	if not block.is_empty() and block != _current:
		_current = block
		_show(_shown_from[block])


## Forget the last spot, so the next follow() looks again.
func refresh() -> void:
	_current = ""
	_sample = Vector2(INF, INF)


## The editor saves the scene with every block on.
func show_all() -> void:
	refresh()
	var every := {}
	for zone_name: String in _nodes:
		every[zone_name] = true
	_show(every)


## Cogs and Cog towers are not children of a block, so they ask whether the
## ground they are on is being drawn.
func visible_at(at: Vector3) -> bool:
	if _shown.is_empty():
		return true
	var point := Vector2(at.x, at.z)
	var inside := false
	for index: int in _near(point):
		if _shown.has(_owners[index]):
			if Geometry2D.is_point_in_polygon(point, _polygons[index]):
				return true
		elif not inside:
			inside = Geometry2D.is_point_in_polygon(point, _polygons[index])
	return not inside


## Cells overlap at corners. The smaller one is the more exact answer.
func block_at(point: Vector2) -> String:
	var best := ""
	var best_area := INF
	for index: int in _near(point):
		if _areas[index] < best_area and Geometry2D.is_point_in_polygon(point, _polygons[index]):
			best = _owners[index]
			best_area = _areas[index]
	return best


func _load() -> bool:
	var geom := _host.get_node_or_null("Geometry")
	if geom != null and geom.has_method("pump_street"):
		geom.call("pump_street", _BUDGET_USEC)
	else:
		_host.set_meta("street_ready", true)
	if not bool(_host.get_meta("street_ready", true)):
		return false
	# The solids are new, so every block has to be set again.
	for zone_name: String in _nodes:
		_BATCH.show_zone(_nodes[zone_name], _shown.is_empty() or _shown.has(zone_name))
	refresh()
	return true


func _show(wanted: Dictionary) -> void:
	for zone_name: String in _nodes:
		var on := wanted.has(zone_name)
		if _shown.is_empty() or on != _shown.has(zone_name):
			_BATCH.show_zone(_nodes[zone_name], on)
	_shown = wanted


## The camera sits behind the toon and can hang off the sidewalk. The block
## under the toon is the one that has to stay solid.
func _focus(camera: Camera3D) -> Vector2:
	var feet := _host.get_node_or_null("PlaygroundToon/Player") as Node3D
	if feet == null:
		feet = _host.get_node_or_null("Player") as Node3D
	if feet == null:
		feet = camera
	if feet == null or not feet.is_inside_tree():
		return Vector2(INF, INF)
	return Vector2(feet.global_position.x, feet.global_position.z)


func _nearest(point: Vector2) -> String:
	var best := ""
	var best_distance := INF
	for index: int in _polygons.size():
		var ring := _polygons[index]
		var previous := ring[ring.size() - 1]
		for corner: Vector2 in ring:
			var distance := Geometry2D.get_closest_point_to_segment(point, previous, corner).distance_squared_to(point)
			if distance < best_distance:
				best_distance = distance
				best = _owners[index]
			previous = corner
	return best


func _near(point: Vector2) -> PackedInt32Array:
	return _grid.get(Vector2i((point / _GRID).floor()), PackedInt32Array())


func _add_polygon(zone_name: String, source: Array) -> void:
	if source.size() < 3:
		return
	var ring := PackedVector2Array()
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	var area := 0.0
	for point: Array in source:
		var corner := Vector2(float(point[0]), float(point[1]))
		if not ring.is_empty():
			area += ring[ring.size() - 1].cross(corner)
		ring.append(corner)
		low = low.min(corner)
		high = high.max(corner)
	area += ring[ring.size() - 1].cross(ring[0])
	var index := _polygons.size()
	_polygons.append(ring)
	_areas.append(absf(area) * 0.5)
	_owners.append(zone_name)
	var first := Vector2i((low / _GRID).floor())
	var last := Vector2i((high / _GRID).floor())
	for x: int in range(first.x, last.x + 1):
		for y: int in range(first.y, last.y + 1):
			var cell := Vector2i(x, y)
			var held: PackedInt32Array = _grid.get(cell, PackedInt32Array())
			held.append(index)
			_grid[cell] = held


func _collect(node: Node) -> void:
	var node_name := String(node.name)
	if _shown_from.has(node_name) and node is Node3D:
		_nodes[node_name] = node as Node3D
	for child: Node in node.get_children():
		_collect(child)


static func _read(path: String) -> Dictionary:
	if path.is_empty() or not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed as Dictionary if parsed is Dictionary else {}
