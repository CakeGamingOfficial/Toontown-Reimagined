extends RefCounted

## Cuts the one big Sellbot Factory map into rooms that stand on their own. Each
## room keeps its own zones, so its Cogs, Goons, barrels and buttons stay with it.
## A room has one way in and one way out. Doorways that used to lead elsewhere get
## a steel shutter, and rooms that were dead ends get a new doorway cut in a wall.
##
## Places are written in the map's own coordinates. A facing is the way a Toon
## walks when leaving the room through that doorway: n is -Z, s is +Z, e is +X.

const _MODEL := preload("res://assets/cog_hq/cog_door_handshake.glb")
const _TURNS := {"s": 0.0, "e": PI * 0.5, "n": PI, "w": -PI * 0.5}
## The original doorway hole.
const _WIDE := 15.2
const _TALL := 15.0
## How far from the doorway a wall may stand and still be cut.
const _NEAR := 2.0

## The yard, the silos and the buildings' outsides, seen from the catwalks.
const YARD: Array[int] = [25, 26, 33, 34, 35, 36, 37, 40, 41, 53, 200]

## Where each original doorway stands.
const DOORS: Dictionary[int, Vector3] = {
	105: Vector3(-471.767, 8.726, -595.793),
	106: Vector3(-606.663, 8.726, -370.793),
	107: Vector3(-404.162, 23.739, -558.293),
	108: Vector3(-114.162, 18.726, -333.293),
	109: Vector3(88.335, 8.684, -250.772),
	110: Vector3(155.838, 18.726, -318.293),
	112: Vector3(208.338, 18.726, -340.793),
	113: Vector3(20.838, 3.726, -198.293),
	114: Vector3(20.838, 3.726, -63.293),
	115: Vector3(72.607, 23.726, -495.293),
	116: Vector3(20.838, 3.726, -243.293),
	117: Vector3(-46.662, 8.726, -250.793),
	118: Vector3(20.838, 3.726, -258.293),
	119: Vector3(-181.662, 18.726, -370.543),
	120: Vector3(-62.393, 23.726, -495.293),
	121: Vector3(-451.662, 18.726, -370.793),
	122: Vector3(5.108, 28.726, -442.793),
	123: Vector3(5.108, 28.751, -502.931),
	124: Vector3(72.607, 43.726, -540.293),
	125: Vector3(-62.393, 43.726, -540.793),
	126: Vector3(-516.662, 8.726, -370.793),
	127: Vector3(-396.662, 23.739, -595.793),
	128: Vector3(-127.048, 208.935, -644.966),
	129: Vector3(-2.565, 208.935, -726.389),
	130: Vector3(123.525, 208.935, -630.518),
	131: Vector3(-494.162, 8.726, -573.293),
	222: Vector3(110.107, 43.726, -563.007),
}
## The doorways that open onto the yard, and the way they face it.
const YARD_DOORS: Array[String] = ["108n", "110n", "112w", "115e", "119e", "120w", "124e", "125w", "127e"]

const ROOMS := {
	"main_entrance": {"title": "Main Entrance", "kind": "start", "zones": [3], "out": "114n"},
	"side_entrance": {"title": "Side Entrance", "kind": "start", "zones": [16], "out": "106e"},
	"lobby": {"title": "Lobby", "kind": "battle", "zones": [4], "in": "114s", "out": "113n"},
	"boiler": {"title": "Boiler Room", "kind": "battle", "zones": [8], "in": "117e", "out": "108n"},
	"gear": {"title": "Gear Room", "kind": "battle", "zones": [7], "in": "109w", "out": "110n"},
	"duct": {"title": "Duct Room", "kind": "battle", "zones": [15], "in": "106w", "out": "126e"},
	"oil": {"title": "Oil Room", "kind": "battle", "zones": [22], "in": "107n", "out": [-389.0, 23.74, -485.9, "s"], "cut": true, "hide": ["WallLight1", "pPlane5"]},
	"pipe": {"title": "Pipe Room", "kind": "battle", "zones": [13], "in": "119e", "out": "121w"},
	"lookout": {"title": "Lookout", "kind": "battle", "zones": [23], "in": "118s", "out": [27.7, 58.7, -372.0, "e"], "cut": true, "scenery": [24, 39]},
	"warehouse": {"title": "Warehouse", "kind": "battle", "zones": [24, 39, 122, 123], "in": "120w", "out": "124e", "shut": ["115e", "125w"], "scenery": [23]},
	"stompers": {"title": "Stomper Alley", "kind": "obstacle", "zones": [17], "in": "126w", "out": "131n", "shut": [[-487.0, 8.74, -371.0, "e"]]},
	"lava": {"title": "Lava Room", "kind": "obstacle", "zones": [18, 19, 20], "in": "131s", "out": [-666.8, 8.74, -588.0, "w"], "cut": true, "shut": ["105e"]},
	"paint": {"title": "Paint Mixer", "kind": "obstacle", "zones": [10, 11], "in": "112w", "out": [341.1, 18.74, -325.0, "e"], "cut": true, "move": {"gagBarrel-10026": Vector3(0.0, 0.0, -20.0)}},
	"east_catwalk": {"title": "East Catwalk", "kind": "obstacle", "zones": [9], "in": "110s", "out": "115w", "shut": ["112e"], "yard": true},
	"west_catwalk": {"title": "West Catwalk", "kind": "obstacle", "zones": [21], "in": "108s", "out": "127w", "shut": ["119w", "120e"], "yard": true},
	"pump": {"title": "Pump Room", "kind": "obstacle", "zones": [600], "in": [0.0, 0.0, 0.0, "s"], "out": [0.0, 0.0, -170.0, "n"], "new": 1004},
	"climb": {"title": "Clockwork Climb", "kind": "obstacle", "zones": [601], "in": [0.0, 0.0, 0.0, "s"], "out": [0.0, 24.0, -112.0, "n"], "new": 1014},
	"live": {"title": "Live Floor", "kind": "obstacle", "zones": [602], "in": [0.0, 0.0, 0.0, "s"], "out": [0.0, 0.0, -122.0, "n"], "new": 1015},
	"racks": {"title": "Body Racks", "kind": "battle", "zones": [603], "in": [0.0, 0.0, 0.0, "s"], "out": [0.0, 0.0, -124.0, "n"], "new": 1016},
	"east_silo": {"title": "East Silo", "kind": "ending", "zones": [38, 61, 30, 32, 222], "in": "124w", "yard": true},
	"west_silo": {"title": "West Silo", "kind": "ending", "zones": [12, 60, 31, 32], "in": "125e", "yard": true},
	"hall": {"title": "Hallway", "kind": "join", "zones": [5], "in": "113s", "out": "116n"},
	"hall_right": {"title": "Hallway, right turn", "kind": "join", "zones": [6], "in": "116s", "out": "109e", "shut": ["118n", [12.0, 3.74, -250.8, "w"]]},
	"hall_left": {"title": "Hallway, left turn", "kind": "join", "zones": [6], "in": "116s", "out": "117w", "shut": ["118n", [29.4, 3.74, -250.8, "e"]]},
	"stairs": {"title": "Stairs", "kind": "join", "zones": [14], "in": [-487.0, 8.74, -371.0, "w"], "out": "121e"},
	"long_stairs": {"title": "Long stairs", "kind": "join", "zones": [27], "in": "105w", "out": "127e", "shut": ["107s"]},
	"turn_stairs": {"title": "Stairs with a turn", "kind": "join", "zones": [27], "in": "105w", "out": "107s", "shut": ["127e"]},
}


## Every zone in the map, by number.
static func zones_of(root: Node) -> Dictionary[int, Node3D]:
	var found: Dictionary[int, Node3D] = {}
	_find_zones(root, found)
	return found


static func _find_zones(node: Node, found: Dictionary[int, Node3D]) -> void:
	var called := String(node.name)
	if called.begins_with("ZONE") and node is Node3D:
		# Three doorways have a longer name, like ZONE128_doorway_wss_top.
		found[called.trim_prefix("ZONE").get_slice("_", 0).to_int()] = node as Node3D
	for child in node.get_children():
		_find_zones(child, found)


## Where a doorway stands, in the map's coordinates. +Z points out of the room.
static func doorway(spec: Variant) -> Transform3D:
	var at := Vector3.ZERO
	var way := ""
	if spec is Array:
		var parts: Array = spec
		at = Vector3(float(parts[0]), float(parts[1]), float(parts[2]))
		way = String(parts[3])
	else:
		var text := String(spec)
		way = text.right(1)
		at = DOORS[text.left(-1).to_int()]
	return Transform3D(Basis(Vector3.UP, float(_TURNS[way])), at)


## Shuts a room's spare doorways and opens its new one. The room has to be standing
## where the map has it.
static func prepare(zones: Dictionary[int, Node3D], id: String) -> void:
	var room: Dictionary = ROOMS[id]
	var own: Array = room["zones"]
	var first := zones[int(own[0])]
	for spec: Variant in room.get("shut", []):
		put(first, shuttered(doorway(spec)))
	for number: int in own:
		for called: String in room.get("hide", []):
			var extra := zones[number].find_child(called, true, false) as Node3D
			if extra != null:
				extra.free()
		# A barrel stood where the new doorway is.
		for called: String in room.get("move", {}):
			var thing := zones[number].find_child(called, true, false) as Node3D
			if thing != null:
				var above := in_map(thing.get_parent() as Node3D)
				thing.transform = above.affine_inverse() * Transform3D(Basis.IDENTITY, room["move"][called]) * above * thing.transform
		if bool(room.get("cut", false)):
			_cut_walls(zones[number], doorway(room["out"]))


## Hangs something on a zone without moving it from where the map has it.
static func put(zone: Node3D, thing: Node3D) -> void:
	thing.transform = in_map(zone).affine_inverse() * thing.transform
	zone.add_child(thing)


## Leaves only this room showing, for looking at one room on its own.
static func cut(map: Node3D, id: String) -> Dictionary:
	var room: Dictionary = ROOMS[id]
	var zones := zones_of(map)
	var own: Array = room["zones"]
	var seen: Array = own.duplicate()
	seen.append_array(room.get("scenery", []))
	if bool(room.get("yard", false)):
		seen.append_array(YARD)
	for number in zones:
		zones[number].visible = seen.has(number)
	prepare(zones, id)
	var ways := {}
	for key: String in ["in", "out"]:
		if room.has(key):
			ways[key] = doorway(room[key])
	return {"ways": ways, "zones": own}


static func in_map(node: Node3D) -> Transform3D:
	var where := node.transform
	var above := node.get_parent() as Node3D
	while above != null and above.name != &"Geometry" and above.scene_file_path.is_empty():
		where = above.transform * where
		above = above.get_parent() as Node3D
	return where


## The original doorway with nothing in it but itself: walls, posts and lintel.
static func empty_doorway(where: Transform3D) -> Node3D:
	var model := _MODEL.instantiate() as Node3D
	# The model is drawn with Z up.
	model.transform = where * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)
	var drop: Array[Node] = []
	for child in model.find_children("*", "", true, false):
		var called := String(child.name)
		if called.begins_with("Slide_") or called.begins_with("locator") or called in ["doorLeft", "doorRight", "doortop", "doorbottom"]:
			drop.append(child)
	for child in drop:
		if is_instance_valid(child):
			child.free()
	return model


static func shuttered(where: Transform3D) -> Node3D:
	var holder := Node3D.new()
	holder.name = "ShutDoorway"
	holder.add_child(empty_doorway(where))
	var shutter := MeshInstance3D.new()
	shutter.name = "Shutter"
	shutter.mesh = _shutter_mesh()
	shutter.transform = where
	holder.add_child(shutter)
	return holder


## A rolled steel shutter, ribbed on both sides, with a striped bar at the foot.
static func _shutter_mesh() -> ArrayMesh:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := _WIDE * 0.5
	var ribs := 14
	var foot := 1.5
	var tall := (_TALL + 0.2 - foot) / ribs
	for side: float in [1.0, -1.0]:
		for rib in ribs:
			var low := foot + tall * rib
			var steps: Array[Vector2] = [Vector2(low, 0.15), Vector2(low + tall * 0.25, 0.42), Vector2(low + tall * 0.75, 0.42), Vector2(low + tall, 0.15)]
			for step in 3:
				var shade: float = [0.34, 0.5, 0.62][step]
				_band(made, -half, half, steps[step], steps[step + 1], side, Color(shade, shade * 1.02, shade * 1.08))
		var stripes := 10
		var wide := _WIDE / stripes
		for stripe in stripes:
			var tint := Color(0.93, 0.73, 0.1) if stripe % 2 == 0 else Color(0.13, 0.12, 0.12)
			var left := -half + wide * stripe
			_band(made, left, left + wide, Vector2(0.0, 0.6), Vector2(foot, 0.6), side, tint)
		_band(made, -half, half, Vector2(foot, 0.6), Vector2(foot + 0.01, 0.1), side, Color(0.3, 0.3, 0.33))
	made.generate_normals()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	made.set_material(paint)
	return made.commit()


static func _band(made: SurfaceTool, left: float, right: float, low: Vector2, high: Vector2, side: float, tint: Color) -> void:
	var corners: Array[Vector3] = [
		Vector3(left, low.x, low.y * side), Vector3(left, high.x, high.y * side),
		Vector3(right, high.x, high.y * side), Vector3(right, low.x, low.y * side)]
	var order: Array[int] = [0, 1, 2, 0, 2, 3]
	if side < 0.0:
		order = [0, 2, 1, 0, 3, 2]
	for index in order:
		made.set_color(tint)
		made.add_vertex(corners[index])


## Cuts a doorway out of any wall standing in it.
static func _cut_walls(node: Node3D, way: Transform3D) -> void:
	var into := way.affine_inverse()
	var walls: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		walls.append(node as MeshInstance3D)
	for item in node.find_children("*", "MeshInstance3D", true, false):
		walls.append(item as MeshInstance3D)
	var hole := AABB(Vector3(-_WIDE * 0.5, 0.05, -_NEAR), Vector3(_WIDE, _TALL, _NEAR * 2.0))
	for wall in walls:
		if wall.mesh == null:
			continue
		var to_door := into * in_map(wall)
		if not (to_door * wall.get_aabb()).intersects(hole):
			continue
		var cut_mesh := _cut_mesh(wall.mesh, to_door)
		if cut_mesh != null:
			wall.mesh = cut_mesh


static func _cut_mesh(mesh: Mesh, to_door: Transform3D) -> ArrayMesh:
	var made := ArrayMesh.new()
	var changed := false
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] != null else PackedColorArray()
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for start in range(0, order.size(), 3):
			var corners: Array[Dictionary] = []
			var flat := true
			for step in 3:
				var index := order[start + step]
				var seen := to_door * points[index]
				flat = flat and absf(seen.z) < _NEAR
				corners.append({
					"door": seen, "at": points[index],
					"normal": normals[index] if not normals.is_empty() else Vector3.UP,
					"uv": uvs[index] if not uvs.is_empty() else Vector2.ZERO,
					"color": colors[index] if not colors.is_empty() else Color.WHITE})
			var pieces: Array = [corners]
			if flat:
				pieces = _around_hole(corners)
				changed = true
			for piece: Array in pieces:
				for step in range(1, piece.size() - 1):
					for corner: Dictionary in [piece[0], piece[step], piece[step + 1]]:
						tool.set_normal(corner["normal"])
						tool.set_uv(corner["uv"])
						tool.set_color(corner["color"])
						tool.add_vertex(corner["at"])
		tool.commit(made)
		if made.get_surface_count() > surface:
			made.surface_set_material(surface, mesh.surface_get_material(surface))
	return made if changed else null


## What is left of a triangle once the doorway is taken out: the part to the left,
## the part to the right, and the parts over and under it.
static func _around_hole(corners: Array[Dictionary]) -> Array:
	var half := _WIDE * 0.5
	var left := _clip(corners, 0, -half, false)
	var rest := _clip(corners, 0, -half, true)
	var right := _clip(rest, 0, half, true)
	rest = _clip(rest, 0, half, false)
	var over := _clip(rest, 1, _TALL, true)
	var under := _clip(rest, 1, 0.0, false)
	var kept: Array = []
	for piece: Array in [left, right, over, under]:
		if piece.size() >= 3:
			kept.append(piece)
	return kept


static func _clip(corners: Array[Dictionary], axis: int, edge: float, above: bool) -> Array[Dictionary]:
	var kept: Array[Dictionary] = []
	for index in corners.size():
		var here := corners[index]
		var next := corners[(index + 1) % corners.size()]
		var from := (here["door"] as Vector3)[axis] - edge
		var to := (next["door"] as Vector3)[axis] - edge
		if not above:
			from = -from
			to = -to
		if from >= 0.0:
			kept.append(here)
		if (from > 0.0 and to < 0.0) or (from < 0.0 and to > 0.0):
			var part := from / (from - to)
			var mixed := {}
			for key: String in here:
				mixed[key] = lerp(here[key], next[key], part)
			kept.append(mixed)
	return kept
