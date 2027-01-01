extends RefCounted

## Builds one of the maze's layouts 2 to 5 from its table. Each step is a few milliseconds,
## and everything that repeats is one MultiMesh for each quarter of the office.

const _LAYOUTS := preload("res://scenes/buildings/field_maze_layouts.gd")
const _HIGH := 10.5
## One piece of floor is this many cells across.
const _PATCH := 10

var _root: Node3D
var _plan: Dictionary
var _table: Dictionary
var _cells: PackedByteArray
var _lamps: Array[Vector3] = []
var _groups: Dictionary[String, Array] = {}


## The steps, in order. Whoever calls them decides how many fit in a frame.
func steps(root: Node3D, plan: Dictionary) -> Array[Callable]:
	_root = root
	_plan = plan
	_table = _LAYOUTS.LAYOUTS[int(plan["layout"])]
	_cells = plan["cells"]
	for row: Array in _table["lamps"]:
		var x := float(row[0])
		_lamps.append(Vector3(float(_LAYOUTS.SPAN) - x if plan["mirrored"] == true else x, float(row[1]), float(row[2])))
	var found: Array[Callable] = []
	for y in range(1, 51, _PATCH):
		for x in range(1, 51, _PATCH):
			found.append(_lay_floor.bind(x, y))
	found.append(_paint_lines)
	found.append(_raise_walls)
	for prop: Dictionary in plan["props"]:
		var at: Vector3 = prop["at"]
		var turn := Transform3D(Basis(Vector3.UP, PI * 0.5 * float(prop["turns"])), at)
		var quarter := int(at.x > 0.0) + 2 * int(at.z > 0.0)
		var key := "%s|%d" % [prop["thing"], quarter]
		if not _groups.has(key):
			_groups[key] = []
			found.append(_scatter.bind(key))
		_groups[key].append(turn)
	found.append(_stand_coolers)
	return found


func _solid(x: int, y: int) -> bool:
	return x < 0 or y < 0 or x >= _LAYOUTS.SPAN or y >= _LAYOUTS.SPAN or _cells[y * _LAYOUTS.SPAN + x] == 1


## How bright the floor is at the corner of a cell: lamp pools, and dark along the furniture.
func _light(x: int, y: int) -> float:
	var bright := float(_table["dark"])
	for lamp in _lamps:
		var away := Vector2(lamp.x - float(x), lamp.y - float(y)).length() / lamp.z
		if away < 1.0:
			bright += (1.0 - bright) * (1.0 - away * away)
	var near := 0
	for cell: Vector2i in [Vector2i(x, y), Vector2i(x - 1, y), Vector2i(x, y - 1), Vector2i(x - 1, y - 1)]:
		if _solid(cell.x, cell.y):
			near += 1
	return bright * [1.0, 0.62, 0.5, 0.42, 0.35][near]


## The last zone that covers a cell wins. [zone index, color]
func _zone(x: int, y: int) -> Array:
	var zones: Array = _table["floors"]
	var across := _LAYOUTS.SPAN - 1 - x if _plan["mirrored"] == true else x
	var found := 0
	for index in zones.size():
		var zone: Dictionary = zones[index]
		if zone.has("ring"):
			var away := Vector2(float(across) - 25.5, float(y) - 25.5).length()
			var ring: Array = zone["ring"]
			if away >= float(ring[0]) and away < float(ring[1]):
				found = index
		elif zone.has("rects"):
			for rect: Array in zone["rects"]:
				if across >= int(rect[0]) and y >= int(rect[1]) and across < int(rect[0]) + int(rect[2]) and y < int(rect[1]) + int(rect[3]):
					found = index
		else:
			found = index
	var inks: Array = (zones[found] as Dictionary)["inks"]
	var check := int((zones[found] as Dictionary).get("check", 2))
	return [found, inks[posmod(int(floor(float(across + 1) / check)) + int(floor(float(y + 1) / check)), inks.size())]]


func _lay_floor(from_x: int, from_y: int) -> void:
	var tools: Dictionary[int, SurfaceTool] = {}
	var lights: Dictionary[Vector2i, float] = {}
	for y in range(from_y, from_y + _PATCH + 1):
		for x in range(from_x, from_x + _PATCH + 1):
			lights[Vector2i(x, y)] = _light(x, y)
	for y in range(from_y, from_y + _PATCH):
		for x in range(from_x, from_x + _PATCH):
			var zone := _zone(x, y)
			var index := int(zone[0])
			if not tools.has(index):
				tools[index] = SurfaceTool.new()
				tools[index].begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[index].set_normal(Vector3.UP)
			var ink: Color = zone[1]
			var look: Dictionary = (_table["floors"] as Array)[index]
			var tiles := float(look.get("tiles", 2))
			var region: Rect2 = look.get("region", Rect2(0, 0, 1, 1))
			var low := Vector2(fposmod(float(x), tiles), fposmod(float(y), tiles)) / tiles
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0)]:
				var lit := ink * lights[Vector2i(x, y) + corner]
				lit.a = 1.0
				var uv := low + Vector2(corner) / tiles
				tools[index].set_color(lit)
				tools[index].set_uv(region.position + region.size * Vector2(uv.x, 1.0 - uv.y))
				tools[index].add_vertex(_LAYOUTS.spot(float(x + corner.x), float(y + corner.y)))
	var mesh := ArrayMesh.new()
	for index: int in tools:
		tools[index].commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _paint(String(((_table["floors"] as Array)[index] as Dictionary)["art"]), Color.WHITE))
	_show(mesh)


func _paint(art: String, ink: Color) -> StandardMaterial3D:
	var skin := StandardMaterial3D.new()
	skin.vertex_color_use_as_albedo = true
	skin.albedo_color = ink
	skin.roughness = 1.0
	skin.metallic_specular = 0.0
	if art != "":
		skin.albedo_texture = load(art) as Texture2D
	return skin


func _show(mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(node)
	return node


## Flat stripes a hair over the floor: [x, y, x, y, wide, color], the first four in cells.
func _paint_lines() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for row: Array in _table["lines"]:
		var from := _LAYOUTS.spot(float(row[0]), float(row[1]))
		var to := _LAYOUTS.spot(float(row[2]), float(row[3]))
		if _plan["mirrored"] == true:
			from.x = -from.x
			to.x = -to.x
		var side := (to - from).normalized().cross(Vector3.UP) * float(row[4]) * 0.5
		var lift := Vector3(0.0, 0.04, 0.0)
		tool.set_color(row[5])
		for point: Vector3 in [from - side, to - side, to + side, from - side, to + side, from + side]:
			tool.add_vertex(point + lift)
	var skin := _paint("", Color.WHITE)
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh := tool.commit()
	if mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, skin)
		_show(mesh)
	if _table.get("litter", false) == true:
		var litter := load(_LAYOUTS.LITTER) as Mesh
		for index in 9:
			var node := _show(litter)
			node.transform = Transform3D(Basis(Vector3.UP, PI * 0.5 * float(index % 4)), Vector3(float(index % 3 - 1) * 51.0, 0.03, float(int(index / 3.0) - 1) * 51.0))


## The rooms' own wall picture, 19.5 across and 10.5 high, on every wall of the plan.
func _raise_walls() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for wall: Rect2i in _plan["walls"]:
		_wall_box(tool, _LAYOUTS.spot(float(wall.position.x), float(wall.end.y)), _LAYOUTS.spot(float(wall.end.x), float(wall.position.y)))
	# Round the edge, with a gap for the exit and one for the elevator.
	for side: float in [-1.0, 1.0]:
		_wall_box(tool, Vector3(minf(side * 75.0, side * 76.5), 0.0, -76.5), Vector3(maxf(side * 75.0, side * 76.5), 0.0, 76.5))
		_wall_box(tool, Vector3(-75.0, 0.0, minf(side * 75.0, side * 76.5)), Vector3(-6.0, 0.0, maxf(side * 75.0, side * 76.5)))
		_wall_box(tool, Vector3(6.0, 0.0, minf(side * 75.0, side * 76.5)), Vector3(75.0, 0.0, maxf(side * 75.0, side * 76.5)))
	var mesh := tool.commit()
	mesh.surface_set_material(0, _paint(_LAYOUTS.WALL_ART, _table["wall_ink"]))
	_show(mesh)


func _wall_box(tool: SurfaceTool, low: Vector3, high: Vector3) -> void:
	var corners: Array[Vector3] = [Vector3(low.x, 0, high.z), Vector3(high.x, 0, high.z), Vector3(high.x, 0, low.z), Vector3(low.x, 0, low.z)]
	for index in 4:
		var from := corners[index]
		var to := corners[(index + 1) % 4]
		var out := (to - from).normalized().cross(Vector3.UP)
		var long := from.distance_to(to)
		var done := 0.0
		while done < long - 0.01:
			var piece := minf(long - done, 19.5)
			_quad(tool, from + (to - from) / long * done, from + (to - from) / long * (done + piece), out, Rect2(0.58, 0.076, 0.363 * piece / 19.5, 0.408))
			done += piece
	var lift := Vector3(0.0, _HIGH, 0.0)
	tool.set_normal(Vector3.UP)
	tool.set_color(Color(0.8, 0.8, 0.8))
	tool.set_uv(Vector2(0.75, 0.03))
	for corner: int in [0, 2, 1, 0, 3, 2]:
		tool.add_vertex(corners[corner] + lift)


func _quad(tool: SurfaceTool, from: Vector3, to: Vector3, out: Vector3, art: Rect2) -> void:
	var lift := Vector3(0.0, _HIGH, 0.0)
	tool.set_normal(out)
	for point: Array in [[from, 0.0, 1.0], [from + lift, 0.0, 0.0], [to + lift, 1.0, 0.0], [from, 0.0, 1.0], [to + lift, 1.0, 0.0], [to, 1.0, 1.0]]:
		tool.set_color(Color.WHITE if float(point[2]) == 0.0 else Color(0.55, 0.55, 0.55))
		tool.set_uv(art.position + art.size * Vector2(float(point[1]), float(point[2])))
		tool.add_vertex(point[0])


## One thing in one quarter of the office, however often it stands there.
func _scatter(key: String) -> void:
	var places := _groups[key]
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = load(_LAYOUTS.model(key.get_slice("|", 0))) as Mesh
	many.instance_count = places.size()
	for index in places.size():
		many.set_instance_transform(index, places[index])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(node)


## The stand of the original's cooler. field_maze.gd puts the bottle on it.
func _stand_coolers() -> void:
	var mesh := load(_LAYOUTS.STAND) as Mesh
	for cooler: Dictionary in _plan["coolers"]:
		var node := _show(mesh)
		node.name = "CoolerStand"
		node.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(cooler["h"]))), cooler["at"])
