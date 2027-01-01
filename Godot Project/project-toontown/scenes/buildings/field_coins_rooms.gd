extends RefCounted
## Builds one of Inflation's five rooms from its table in the layouts file: the floor, the
## painted lines, the walls and everything that stands about. The vault's own shell, the exit,
## the machines, slots, coins and pigs stay with field_coins.gd.

const LAYOUTS := preload("res://scenes/buildings/field_coins_layouts.gd")
const PLACE := preload("res://scenes/buildings/field_coins_place.gd")
const _ATLAS := "res://assets/buildings/field_office/cashbot/vault_room_cash_room.jpg"
const _PANELS := "res://assets/catalog/surfaces/wainscotings_neutral.png"
const _PAPER := "res://assets/catalog/surfaces/wall_paper_b4_greyscale.png"
const _COPPER := "res://assets/cog_hq/cashbot_lobby_0.png"
const _SHELVES: Array[String] = ["res://assets/cog_hq/mint/mintShelf_12700.glb", "res://assets/cog_hq/mint/mintShelf_12600.glb", "res://assets/cog_hq/mint/mintShelf_12500.glb"]
const _LIFT := 0.03
const _BOXES: Array[Rect2] = [Rect2(460, 696, 53, 98), Rect2(460, 806, 53, 100), Rect2(617, 727, 46, 98), Rect2(319, 432, 46, 98)]
const _BRASS := Color("d9a032")

var _root: Node3D
var _table: Dictionary
var _place: PLACE
var _look := ""
var _tools: Dictionary[String, SurfaceTool] = {}
var _inks: Dictionary[String, Color] = {}
var _floors: Dictionary[int, SurfaceTool] = {}
var _lights := PackedFloat32Array()
var _cell := 2.0


## What is left to do for the room, a little at a time.
func steps(root: Node3D, place: PLACE) -> Array[Callable]:
	_root = root
	_place = place
	_table = place.table
	_look = String(_table["wall_look"])
	_cell = 1.0 if int(_place.layout) == 5 else 2.0
	var many := int(100.0 / _cell)
	var some := 4 if _cell < 1.5 else 8
	var found: Array[Callable] = []
	for row: int in range(0, many + 1, some):
		found.append(_light_floor.bind(row, mini(row + some, many + 1)))
	for row: int in range(0, many, some):
		found.append(_lay_floor.bind(row, mini(row + some, many)))
	for index: int in (_table["floors"] as Array).size():
		found.append(_show_floor.bind(index))
	found.append(_paint_lines)
	for row: Array in _table["walls"]:
		found.append(_raise.bind(row))
	found.append(_show_walls)
	var things: Array[String] = []
	for row: Array in _table["props"]:
		if not things.has(String(row[0])):
			things.append(String(row[0]))
	for thing: String in things:
		found.append(_stand.bind(thing))
	return found


func _show_walls() -> void:
	for art: String in _tools:
		_show(_tools[art].commit(), _paint(art, _inks.get(art, Color.WHITE)))


func _paint(art: String, ink: Color) -> StandardMaterial3D:
	var skin := StandardMaterial3D.new()
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	skin.albedo_color = ink
	skin.roughness = 1.0
	skin.metallic_specular = 0.0
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	if art != "":
		skin.albedo_texture = load(art) as Texture2D
	return skin


func _show(mesh: ArrayMesh, skin: Material) -> void:
	mesh.surface_set_material(0, skin)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(node)


# ---- Floor ----


## Lamp pools, and darker along the foot of everything solid.
func _light(x: float, z: float) -> float:
	var bright := float(_table["dark"])
	for lamp: Array in _table["lamps"]:
		var away := Vector2(float(lamp[0]) - x, float(lamp[1]) - z).length() / float(lamp[2])
		if away < 1.0:
			bright += (1.0 - bright) * (1.0 - away * away)
	var gap := 50.0 - maxf(absf(x), absf(z))
	for index: int in _place.near(x, z):
		gap = minf(gap, _place.away(index, x, z).z)
	return bright * lerpf(0.55, 1.0, clampf(gap / 2.6, 0.0, 1.0))


static func _eight(x: float, z: float) -> float:
	return maxf(maxf(absf(x), absf(z)), (absf(x) + absf(z)) * 0.70711)


func _zone(x: float, z: float) -> int:
	var zones: Array = _table["floors"]
	for index: int in range(zones.size() - 1, 0, -1):
		var zone: Dictionary = zones[index]
		if zone.has("ring"):
			var away := Vector2(x, z).length()
			if away >= float(zone["ring"][0]) and away < float(zone["ring"][1]):
				return index
		elif zone.has("octagon"):
			if _eight(x, z) < float(zone["octagon"]):
				return index
		else:
			for rect: Array in zone["rects"]:
				if Rect2(float(rect[0]), float(rect[1]), float(rect[2]), float(rect[3])).has_point(Vector2(x, z)):
					return index
	return 0


## One floor in one piece, so no tile is cut down the middle as the model's own floor is.
func _light_floor(from: int, to: int) -> void:
	for row: int in range(from, to):
		for column: int in int(100.0 / _cell) + 1:
			_lights.append(_light(float(column) * _cell - 50.0, float(row) * _cell - 50.0))


func _lay_floor(from: int, to: int) -> void:
	var zones: Array = _table["floors"]
	var cell := _cell
	var many := int(100.0 / cell)
	var tools := _floors
	for row: int in range(from, to):
		for column: int in many:
			var x := float(column) * cell - 50.0
			var z := float(row) * cell - 50.0
			var index := _zone(x + cell * 0.5, z + cell * 0.5)
			if not tools.has(index):
				tools[index] = SurfaceTool.new()
				tools[index].begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[index].set_normal(Vector3.UP)
			var zone: Dictionary = zones[index]
			var tiles := float(zone.get("tiles", 2.0))
			var check := float(zone.get("check", 2)) * (1.0 if cell == 1.0 else 2.0)
			var inks: Array = zone["inks"]
			var ink: Color = inks[posmod(floori((x + 50.0) / check) + floori((z + 50.0) / check), inks.size())]
			var region: Rect2 = zone.get("region", Rect2(0, 0, 1, 1))
			var low := Vector2(fposmod(x + 50.0, tiles), fposmod(z + 50.0, tiles)) / tiles
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var lit := ink * _lights[(row + corner.y) * (many + 1) + column + corner.x]
				lit.a = 1.0
				tools[index].set_color(lit)
				tools[index].set_uv(region.position + region.size * (low + Vector2(corner) * cell / tiles))
				tools[index].add_vertex(Vector3(x + cell * corner.x, _LIFT, z + cell * corner.y))


func _show_floor(index: int) -> void:
	var zones: Array = _table["floors"]
	if _floors.has(index):
		_show(_floors[index].commit(), _paint(String((zones[index] as Dictionary)["art"]), (zones[index] as Dictionary).get("glow", Color.WHITE)))


func _paint_lines() -> void:
	var rows: Array = (_table["lines"] as Array).duplicate()
	for ring: Array in _table.get("rings", []):
		for step: int in 64:
			var one := Vector2.from_angle(TAU * step / 64.0) * float(ring[0])
			var two := Vector2.from_angle(TAU * (step + 1) / 64.0) * float(ring[0])
			if _eight(one.x, one.y) > 20.5:
				rows.append([one.x, one.y, two.x, two.y, ring[1], ring[2]])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for row: Array in rows:
		var from := Vector3(float(row[0]), _LIFT + 0.03, float(row[1]))
		var to := Vector3(float(row[2]), _LIFT + 0.03, float(row[3]))
		var ahead := (to - from).normalized() * float(row[4]) * 0.5
		var side := ahead.cross(Vector3.UP)
		from -= ahead
		to += ahead
		for point: Vector3 in [from - side, to - side, to + side, from - side, to + side, from + side]:
			var lit := (row[5] as Color) * _light(point.x, point.z)
			lit.a = 1.0
			tool.set_color(lit)
			tool.add_vertex(point)
	_show(tool.commit(), _paint("", Color.WHITE))


# ---- Walls ----


func _tool(art: String) -> SurfaceTool:
	if not _tools.has(art):
		_tools[art] = SurfaceTool.new()
		_tools[art].begin(Mesh.PRIMITIVE_TRIANGLES)
	return _tools[art]


## A flat piece: its bottom left corner, the way along it and the way up it.
func _quad(art: String, low: Vector3, along: Vector3, up: Vector3, uv: Rect2, foot: Color, head: Color, turned: bool = false) -> void:
	var tool := _tool(art)
	tool.set_normal(along.cross(up).normalized())
	for point: Vector2 in [Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)]:
		tool.set_color(foot.lerp(head, point.y))
		var spot := Vector2(1.0 - point.y, point.x) if turned else Vector2(point.x, 1.0 - point.y)
		tool.set_uv(uv.position + uv.size * spot)
		tool.add_vertex(low + along * point.x + up * point.y)


## A plain box that lies along a wall: how far along and across its middle is, and its size.
func _box(frame: Transform3D, middle: Vector3, size: Vector3, ink: Color) -> void:
	var h := size * 0.5
	var dark := ink * 0.68
	dark.a = 1.0
	for side: float in [-1.0, 1.0]:
		_quad("", frame * (middle + Vector3(-h.x * side, -h.y, h.z * side)), frame.basis.x * size.x * side, Vector3.UP * size.y, Rect2(0, 0, 1, 1), dark, dark.lerp(ink, 0.5))
		_quad("", frame * (middle + Vector3(h.x * side, -h.y, h.z * side)), -frame.basis.z * size.z * side, Vector3.UP * size.y, Rect2(0, 0, 1, 1), dark, dark.lerp(ink, 0.5))
	_quad("", frame * (middle + Vector3(-h.x, h.y, h.z)), frame.basis.x * size.x, -frame.basis.z * size.z, Rect2(0, 0, 1, 1), ink, ink)


## The four sides of a wall, one after another: where it starts, the way along and how long.
func _sides(frame: Transform3D, long: float, thick: float) -> Array:
	return [
		[frame * Vector3(-long, 0, thick), frame.basis.x, long * 2.0], [frame * Vector3(long, 0, thick), -frame.basis.z, thick * 2.0],
		[frame * Vector3(long, 0, -thick), -frame.basis.x, long * 2.0], [frame * Vector3(-long, 0, -thick), frame.basis.z, thick * 2.0],
	]


func _raise(row: Array) -> void:
	var kind := String(row[0])
	var from := Vector3(float(row[1]), 0.0, float(row[2]))
	var to := Vector3(float(row[3]), 0.0, float(row[4]))
	var way := (to - from).normalized()
	var frame := Transform3D(Basis(way, Vector3.UP, way.cross(Vector3.UP)), (from + to) * 0.5)
	var long := from.distance_to(to) * 0.5
	var thick := float(LAYOUTS.WALLS[kind][0])
	var high := float(LAYOUTS.WALLS[kind][1])
	match kind:
		"bars":
			_bars(frame, long, thick, high)
		"counter":
			_counter(frame, long, thick, high)
		"rack":
			_rack(frame, long)
		_:
			_wall(frame, long, thick, high)


func _wall(frame: Transform3D, long: float, thick: float, high: float) -> void:
	var cap := Color("1f6b46")
	for side: Array in _sides(frame, long, thick):
		var start: Vector3 = side[0]
		var along: Vector3 = side[1]
		var wide := float(side[2])
		match _look:
			"boxes":
				# Two rows of the vault's own deposit boxes.
				var many := maxi(1, roundi(wide / 3.6))
				for column: int in many:
					for shelf: int in 2:
						var art: Rect2 = _BOXES[posmod(column * 3 + shelf * 2 + int(wide), 4)]
						var shade := 0.72 if shelf == 0 else 1.0
						_quad(_ATLAS, start + along * (wide / many * column) + Vector3.UP * (0.5 + shelf * 2.1), along * wide / many, Vector3.UP * 2.1, Rect2(art.position / 1024.0, art.size / 1024.0), Color.WHITE * Color(shade, shade, shade) * 0.85, Color(shade, shade, shade), true)
			"copper":
				cap = Color("8a4a2c")
				var many := maxi(1, roundi(wide / 4.6))
				for column: int in many:
					var part := Rect2(0, 0, 1, 1) if wide > 3.0 else Rect2(0.3, 0, 0.35, 1)
					_quad(_COPPER, start + along * (wide / many * column), along * wide / many, Vector3.UP * high, part, Color(0.7, 0.7, 0.7), Color.WHITE)
			"wood":
				cap = Color("6b3d1f")
				_quad(_PANELS, start, along * wide, Vector3.UP * high, Rect2(0, 0, maxf(roundf(wide / 2.5), 1.0), 1), Color("6e3f20"), Color("b87444"))
			_:
				cap = Color("5a2f1c")
				_quad(_PANELS, start, along * wide, Vector3.UP * 2.3, Rect2(0, 0, maxf(roundf(wide / 2.3), 1.0), 1), Color("5a2f1c"), Color("94532f"))
				_quad(_PAPER, start + Vector3.UP * 2.3, along * wide, Vector3.UP * (high - 2.3), Rect2(0, 0, maxf(roundf(wide / 2.6), 1.0), 1), Color("c9a768"), Color("f3dca4"))
	if _look == "copper":
		_inks[_COPPER] = Color(2.3, 1.45, 1.0)
	_box(frame, Vector3(0, high, 0), Vector3(long * 2.0 + 0.5, 0.34, thick * 2.0 + 0.5), GOLD_TOP if _look != "copper" else Color("e0a25c"))
	_box(frame, Vector3(0, high + 0.16, 0), Vector3(long * 2.0 - 0.2, 0.14, thick * 2.0 - 0.2), cap)
	_box(frame, Vector3(0, 0.22, 0), Vector3(long * 2.0 + 0.24, 0.44, thick * 2.0 + 0.24), cap.lightened(0.05))

const GOLD_TOP := Color("eab03a")


## A teller's counter with a brass cage on it. Anyone behind it shows between the bars.
func _counter(frame: Transform3D, long: float, thick: float, high: float) -> void:
	for side: Array in _sides(frame, long, thick):
		var wide := float(side[2])
		_quad(_PANELS, side[0], (side[1] as Vector3) * wide, Vector3.UP * high, Rect2(0, 0, maxf(roundf(wide / 3.0), 1.0), 1), Color("5b2f18"), Color("a5623a"))
	_box(frame, Vector3(0, high - 0.05, 0), Vector3(long * 2.0 + 0.5, 0.4, thick * 2.0 + 0.5), Color("f4e6c4"))
	_box(frame, Vector3(0, 0.2, 0), Vector3(long * 2.0 + 0.2, 0.4, thick * 2.0 + 0.2), _BRASS)
	if long < 5.5 and absf(frame.basis.x.x) < 0.5:
		return
	# Windows: a post every 4, a rail over them and thin bars between, with a gap in the middle.
	var top := 6.0
	var back := -thick + 0.3
	var many := maxi(1, roundi(long * 2.0 / 4.4))
	var step := (long * 2.0 - 0.4) / many
	_box(frame, Vector3(0, top, back), Vector3(long * 2.0, 0.4, 0.55), _BRASS)
	for index: int in many + 1:
		_box(frame, Vector3(-long + 0.2 + step * index, (top + high) * 0.5, back), Vector3(0.4, top - high, 0.5), _BRASS)
		if index < many:
			for bar: float in [0.14, 0.27, 0.73, 0.86]:
				_box(frame, Vector3(-long + 0.2 + step * (index + bar), (top + high) * 0.5, back), Vector3(0.13, top - high, 0.13), _BRASS.lightened(0.15))


func _bars(frame: Transform3D, long: float, thick: float, high: float) -> void:
	var steel := Color("c3ccd6") if _look != "copper" else Color("e0a25c")
	for level: float in [0.3, high * 0.55, high]:
		_box(frame, Vector3(0, level, 0), Vector3(long * 2.0, 0.42, thick * 1.3), _BRASS if level == high else steel)
	var many := maxi(2, roundi(long * 2.0 / 1.0))
	for index: int in many + 1:
		var wide := 0.7 if index == 0 or index == many else 0.26
		_box(frame, Vector3(-long + 0.35 + (long * 2.0 - 0.7) / many * index, high * 0.5, 0), Vector3(wide, high, wide), steel)


## The Mint's shelves, back to back, packed to the top.
func _rack(frame: Transform3D, long: float) -> void:
	var many := maxi(1, roundi(long * 2.0 / 9.0))
	var wide := long * 2.0 / many
	for index: int in many:
		for side: float in [-1.0, 1.0]:
			var kind := posmod(index + int(side > 0.0) + int(absf(frame.origin.x) + frame.origin.z), 3)
			var mesh := merged(_SHELVES[kind], "")
			var size := mesh.get_aabb()
			var fit := Vector3((wide - 0.1) / size.size.x, 4.5 / size.size.y, 1.62 / size.size.z)
			var turn := frame.basis * Basis(Vector3.UP, 0.0 if side > 0.0 else PI)
			var node := MeshInstance3D.new()
			node.mesh = mesh
			node.transform = Transform3D(turn * Basis.from_scale(fit), frame * Vector3(-long + wide * (index + 0.5), 0.0, 0.86 * side)) * Transform3D(Basis.IDENTITY, -Vector3(size.get_center().x, size.position.y, size.get_center().z))
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_root.add_child(node)
	# More of the same on top, so that from above a row reads as full shelves.
	_box(frame, Vector3(0, 4.45, 0), Vector3(long * 2.0 + 0.2, 0.2, 3.5), Color("7c8a96"))
	var loads := maxi(2, roundi(long * 2.0 / 4.6))
	for index: int in loads:
		var mesh := merged(String(LAYOUTS.THINGS[["bars", "cash", "gold"][(index + int(absf(frame.origin.x))) % 3]][0]), String(LAYOUTS.THINGS[["bars", "cash", "gold"][(index + int(absf(frame.origin.x))) % 3]][1]))
		var size := mesh.get_aabb()
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.transform = Transform3D(frame.basis * Basis.from_scale(Vector3(4.0 / size.size.x, 1.5 / size.size.y, 2.9 / size.size.z)), frame * Vector3(-long + long * 2.0 / loads * (index + 0.5), 4.56, 0.0)) * Transform3D(Basis.IDENTITY, -Vector3(size.get_center().x, size.position.y, size.get_center().z))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_root.add_child(node)
	for side: float in [-1.0, 1.0]:
		_box(frame, Vector3(0, 4.55, 1.66 * side), Vector3(long * 2.0 + 0.3, 0.3, 0.3), _BRASS)
		_box(frame, Vector3(long * side, 2.25, 0), Vector3(0.3, 4.5, 3.5), Color("8d9aa6"))


# ---- Things ----

static var _merged: Dictionary[String, ArrayMesh] = {}

## All the pieces of a model in one mesh, one surface for each material, so a shelf of 155
## pieces is drawn in a few calls.
static func merged(path: String, part: String) -> ArrayMesh:
	var key := path + part
	if _merged.has(key):
		return _merged[key]
	var model := (load(path) as PackedScene).instantiate() as Node3D
	var from: Node = model if part in ["", "flat"] else model.find_child(part, true, false)
	var items: Array[Node] = [from]
	items.append_array(from.find_children("*", "MeshInstance3D", true, false))
	var tools: Dictionary[Array, SurfaceTool] = {}
	for item: Node in items:
		var piece := item as MeshInstance3D
		if piece == null or piece.mesh == null:
			continue
		var place := piece.transform
		var above := piece.get_parent()
		while above != null:
			if above is Node3D:
				place = (above as Node3D).transform * place
			above = above.get_parent()
		for surface: int in piece.mesh.get_surface_count():
			# Pieces with and without painted corners can't share a surface.
			var skin: Array = [piece.get_active_material(surface), (piece.mesh as ArrayMesh).surface_get_format(surface) & 0xffff]
			if not tools.has(skin):
				tools[skin] = SurfaceTool.new()
			tools[skin].append_from(piece.mesh, surface, place)
	var made := ArrayMesh.new()
	for skin: Array in tools:
		tools[skin].commit(made)
		made.surface_set_material(made.get_surface_count() - 1, skin[0])
	model.free()
	_merged[key] = made
	return made


func _stand(thing: String) -> void:
	var about: Array = LAYOUTS.THINGS[thing]
	var mesh := merged(String(about[0]), String(about[1]))
	var lie := Basis.IDENTITY
	if thing in ["note", "black_safe"]:
		lie = Basis(Vector3.RIGHT, -PI * 0.5)
	var box := Transform3D(lie, Vector3.ZERO) * mesh.get_aabb()
	var stands: Array[Transform3D] = []
	for row: Array in _table["props"]:
		if String(row[0]) != thing:
			continue
		var high := float(row[4]) + 0.15 if row.size() > 4 else (0.1 if thing == "note" else _LIFT + 0.02)
		var stand := Transform3D(Basis(Vector3.UP, deg_to_rad(float(row[3]))) * Basis.from_scale(Vector3.ONE * float(about[2])), Vector3(float(row[1]), high, float(row[2])))
		stands.append(stand * Transform3D(lie, -Vector3(box.get_center().x, box.position.y, box.get_center().z)))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = stands.size()
	for index: int in many.instance_count:
		many.set_instance_transform(index, stands[index])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(node)
