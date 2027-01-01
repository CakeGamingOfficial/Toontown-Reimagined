extends RefCounted
## Builds Trial and Error's five rooms. The west half of each is a finished lab and the east
## half is still a blueprint. Floors, walls, belts and pools are drawn with the Protobot yard's
## own sheets of tiles. steps() hands out small jobs, so the elevator ride stays smooth.

const _SHEET := preload("res://scenes/buildings/field_trials_sheet.gd")
const _PLACE := preload("res://scenes/buildings/field_trials_place.gd")
const ART := "res://assets/buildings/field_office/protobot/"
const _YARD := "res://assets/cog_hq/protobot/proto_yard_parts.png"
const _CONCEPT := "res://assets/cog_hq/protobot/proto_concept_parts.png"
const _BELT := "res://assets/cog_hq/protobot/proto_works_belt.png"
const _FAN := "res://assets/buildings/field_office/lawbot/wall_fan.glb"
const _GADGETS := "res://assets/cog_hq/prototypes/"
const _WALLS := preload("res://scenes/buildings/field_trials_walls.gdshader")
const _HEADS: PackedStringArray = ["f", "rd", "cl", "p", "bf", "sc", "cc", "mh"]
const _CASED: PackedStringArray = ["freeze", "shrink", "overclock"]

## Squares on the yard's sheet of tiles, and two on the concept hall's.
const _STEEL := 0
const _WHITE := 1
const _BLUE := 2
const _HAZARD := 3
const _GIRDER := 4
const _DARK := 5
const _PLATE := 6
const _ORANGE := 8
const _PLAIN := 9
const _BOX := 10
const _CONSOLE := 12
const _STONE := 15
const _CREAM := 1
const _BOARDS := 2
const _SMALL_TILE := 14

const _PEN := Color(0.933, 0.957, 1.0)
const _GOLD := Color(0.941, 0.714, 0.18)
const _RUST := Color(0.91, 0.447, 0.11)
const _GUNMETAL := Color(0.29, 0.322, 0.361)
const _DIM := Color(0.02, 0.03, 0.08)
const _PANEL := 5.0
const _CHUNK := 1500

var _root: Node3D
var _place: _PLACE
var _theme := ""
var _tiles := _SHEET.new()
var _concept := _SHEET.new()
var _belts := _SHEET.new()
var _flat := _SHEET.new()
var _shade := _SHEET.new()
var _clear := _SHEET.new()
var _walls := _SHEET.new()
## Parts taken out of bigger models, by file and name.
var _parts: Dictionary[String, Array] = {}
var _room: MeshInstance3D
var _booth_mesh: ArrayMesh
var _trim_at := 0
var _trim_kept := PackedInt32Array()
var _trim_rows: Array = []
var wall_paint: ShaderMaterial
var booths: Array[Node3D] = []
var glass: Array[StandardMaterial3D] = []
var coil_ring: Node3D
var blower_fan: Node3D
var ray_barrel: Node3D
var board: Node3D


static func files(layout: int) -> PackedStringArray:
	var found := PackedStringArray([_YARD, _CONCEPT, _BELT, _FAN])
	for called: String in ["test_room", "watch_booth", "trial_board", "lab_table", "penthouse_props", "gravity_coil", "shrink_ray", "ice_blower"]:
		found.append(ART + called + ".glb")
	for called: String in ["freeze", "shrink", "overclock"]:
		found.append(_GADGETS + called + ".glb")
	match layout:
		2:
			for code: String in _HEADS:
				found.append("res://assets/cogs/heads/%s.glb" % code)
			found.append("res://assets/buildings/proto/proto_line.glb")
		4:
			found.append("res://assets/buildings/proto/proto_launch.glb")
	if layout <= 3:
		found.append("res://assets/buildings/proto/proto_lab.glb")
		found.append("res://assets/buildings/proto/proto_line.glb")
	return found


## The jobs, in order. One that returns true has more to do and wants to be called again.
func steps(root: Node3D, place: _PLACE) -> Array[Callable]:
	_root = root
	_place = place
	_theme = String(place.table["theme"])
	var made: Array[Callable] = [_load_shell, _trim_shell, _load_booth]
	for index: int in place.booths.size():
		made.append(_build_booth.bind(index))
	match _theme:
		"chambers":
			made.append_array([_chambers_floor, _chambers_lines])
		"line":
			made.append_array([_line_floor, _line_lines])
		"gear":
			made.append_array([_gear_floor, _gear_lines])
		"office":
			made.append_array([_office_floor, _office_lines])
		_:
			made.append_array([_fish_floor, _fish_lines])
	made.append(_seam)
	var number := 0
	for row: Array in place.table["solids"]:
		if String(row[7]) != "pool":
			made.append(_soften.bind(row))
		if String(row[7]) == "wall":
			made.append(_wall.bind(row, number))
		elif String(row[7]) == "belt":
			made.append(_belt.bind(row))
		number += 1
	made.append(_arches)
	for row: Array in place.table["pools"]:
		made.append(_pool.bind(row))
	made.append(_curbs)
	for row: Array in place.table["props"]:
		made.append(_prop.bind(row))
	made.append(_signs)
	for index: int in 7:
		made.append(_finish.bind(index))
	return made


# ---- The sheets ----


static func paper(path: String, clear: bool) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	made.vertex_color_use_as_albedo = true
	made.vertex_color_is_srgb = true
	made.cull_mode = BaseMaterial3D.CULL_DISABLED
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if path != "":
		made.albedo_texture = load(path) as Texture2D
	if clear:
		made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return made


func _finish(index: int) -> void:
	match index:
		0:
			_tiles.show_in(_root, paper(_YARD, false))
		1:
			_concept.show_in(_root, paper(_CONCEPT, false))
		2:
			_belts.show_in(_root, paper(_BELT, false))
		3:
			_flat.show_in(_root, paper("", false))
		4:
			var dim := paper("", true)
			dim.render_priority = -1
			_shade.show_in(_root, dim)
		5:
			_clear.show_in(_root, paper("", true))
		6:
			wall_paint = ShaderMaterial.new()
			wall_paint.shader = _WALLS
			wall_paint.set_shader_parameter("sheet", load(_YARD))
			_walls.show_in(_root, wall_paint)


## One square of a four by four sheet, or a part of it.
func _square(tile: int, part: Rect2 = Rect2(0.0, 0.0, 1.0, 1.0)) -> Rect2:
	var side := 0.25 - 0.008
	return Rect2(Vector2(float(tile % 4), floorf(float(tile) / 4.0)) * 0.25 + Vector2(0.004, 0.004) + part.position * side, part.size * side)


## A tiled floor from one corner to the other.
func _tiled(sheet: _SHEET, low: Vector2, high: Vector2, y: float, tile: int, ink: Color = Color.WHITE, cell: float = 5.0) -> void:
	var x := low.x
	while x < high.x - 0.01:
		var wide := minf(cell, high.x - x)
		var z := low.y
		while z < high.y - 0.01:
			var deep := minf(cell, high.y - z)
			sheet.quad(Vector3(x, y, z), Vector3(x + wide, y, z), Vector3(x + wide, y, z + deep), Vector3(x, y, z + deep), _square(tile, Rect2(0.0, 0.0, wide / cell, deep / cell)), ink, ink)
			z += deep
		x += wide


func _west(low: Vector2, high: Vector2) -> Array[Vector2]:
	return [low, Vector2(minf(high.x, 0.0), high.y)]


func _east(low: Vector2, high: Vector2) -> Array[Vector2]:
	return [Vector2(maxf(low.x, 0.0), low.y), high]


## Finished on the west side of the seam and a blueprint on the east.
func _both(low: Vector2, high: Vector2, y: float, tile: int, ink: Color, plan_ink: Color = Color.WHITE, cell: float = 5.0) -> void:
	if low.x < 0.0:
		var part := _west(low, high)
		_tiled(_tiles, part[0], part[1], y, tile, ink, cell)
	if high.x > 0.0:
		var part := _east(low, high)
		_tiled(_tiles, part[0], part[1], y, _BLUE, plan_ink)


## A turned box. Its far sides are darker, and every side is darker at the floor.
func _block(sheet: _SHEET, at: Vector3, yaw: float, half: Vector3, side: int, side_ink: Color, top: int, top_ink: Color, panel: float = _PANEL, low: float = 0.72) -> void:
	var turned := Basis(Vector3.UP, deg_to_rad(yaw))
	for face: int in 4:
		var facing := turned * Basis(Vector3.UP, float(face) * PI * 0.5)
		var wide := half.x if face % 2 == 0 else half.z
		var deep := half.z if face % 2 == 0 else half.x
		var lit := 0.62 + 0.38 * clampf((facing * Vector3.BACK).z * 0.5 + 0.5, 0.0, 1.0)
		var ink := Color(side_ink * lit, 1.0)
		var count := maxi(1, roundi(wide * 2.0 / panel))
		for index: int in count:
			var from := lerpf(-wide, wide, float(index) / count)
			var to := lerpf(-wide, wide, float(index + 1) / count)
			sheet.quad(at + facing * Vector3(from, half.y * 2.0, deep), at + facing * Vector3(to, half.y * 2.0, deep), at + facing * Vector3(to, 0.0, deep), at + facing * Vector3(from, 0.0, deep), _square(side), ink, Color(ink * low, 1.0))
	var tops := maxi(1, roundi(half.x * 2.0 / panel))
	for index: int in tops:
		var from := lerpf(-half.x, half.x, float(index) / tops)
		var to := lerpf(-half.x, half.x, float(index + 1) / tops)
		sheet.quad(at + turned * Vector3(from, half.y * 2.0, -half.z), at + turned * Vector3(to, half.y * 2.0, -half.z), at + turned * Vector3(to, half.y * 2.0, half.z), at + turned * Vector3(from, half.y * 2.0, half.z), _square(top), top_ink, top_ink)


## The soft dark edge where something stands on the floor.
func _soften(row: Array) -> void:
	var at := Vector2(float(row[0]), float(row[1]))
	var inner := Color(_DIM, 0.42)
	var outer := Color(_DIM, 0.0)
	var reach := 1.9
	if int(row[6]) == 1:
		_shade.soft_ring(at, float(row[3]) - 0.3, float(row[3]) + reach, 0.075, inner, outer, 0.0, TAU, 24)
		return
	var turned := Basis(Vector3.UP, deg_to_rad(float(row[2])))
	var middle := Vector3(at.x, 0.075, at.y)
	var near := PackedVector3Array()
	var far := PackedVector3Array()
	for corner: int in 5:
		var out := Vector2(1.0 if corner % 4 == 0 or corner % 4 == 3 else -1.0, 1.0 if corner % 4 < 2 else -1.0)
		var edge := Vector3(out.x * float(row[3]), 0.0, out.y * float(row[4]))
		for bend: int in (5 if corner < 4 else 1):
			var way := deg_to_rad(float(corner) * 90.0 + float(bend) * 22.5)
			near.append(middle + turned * (edge * 0.97))
			far.append(middle + turned * (edge + Vector3(cos(way), 0.0, sin(way)) * reach))
	for index: int in near.size() - 1:
		_shade.quad(far[index], far[index + 1], near[index + 1], near[index], Rect2(), outer, inner)


# ---- The shell ----


func _model(path: String, at: Vector3, turn: float, size: float = 1.0) -> Node3D:
	var made := (load(path) as PackedScene).instantiate() as Node3D
	made.position = at
	made.rotation_degrees.y = turn
	made.scale = Vector3.ONE * size
	_root.add_child(made)
	return made


func _load_shell() -> void:
	_room = _model(ART + "test_room.glb", Vector3.ZERO, 0.0).find_child("test_room", true, false) as MeshInstance3D
	_trim_rows = _room.mesh.surface_get_arrays(0)
	_trim_at = 0
	_trim_kept = PackedInt32Array()


## The camera looks down from outside, so the lid, the near wall and the tall things along it
## are left out. There are a lot of triangles to look at, so it takes a few turns.
func _trim_shell() -> bool:
	var spots: PackedVector3Array = _trim_rows[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = _trim_rows[Mesh.ARRAY_INDEX]
	var until := mini(_trim_at + _CHUNK * 3, order.size())
	while _trim_at < until:
		var a := spots[order[_trim_at]]
		var b := spots[order[_trim_at + 1]]
		var c := spots[order[_trim_at + 2]]
		var middle := (a + b + c) / 3.0
		var lid := minf(a.y, minf(b.y, c.y)) > 26.5
		var front := middle.z > 43.2 and middle.y > 0.05
		var inside := middle.y > 0.25 and maxf(absf(middle.x), absf(middle.z)) < 43.9
		if not lid and not front and not inside:
			_trim_kept.append_array(PackedInt32Array([order[_trim_at], order[_trim_at + 1], order[_trim_at + 2]]))
		_trim_at += 3
	if _trim_at < order.size():
		return true
	_room.mesh = _trimmed(_room)
	return false


func _trimmed(shown: MeshInstance3D) -> ArrayMesh:
	_trim_rows[Mesh.ARRAY_INDEX] = _trim_kept
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _trim_rows)
	made.surface_set_material(0, shown.get_active_material(0))
	_trim_rows = []
	return made


## The booth without its roof, so the Think Tank inside can be seen from above.
func _load_booth() -> void:
	var source := (load(ART + "watch_booth.glb") as PackedScene).instantiate()
	var shown := source.find_child("watch_booth", true, false) as MeshInstance3D
	_trim_rows = shown.mesh.surface_get_arrays(0)
	_trim_kept = PackedInt32Array()
	var spots: PackedVector3Array = _trim_rows[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = _trim_rows[Mesh.ARRAY_INDEX]
	for index: int in range(0, order.size(), 3):
		var middle := (spots[order[index]] + spots[order[index + 1]] + spots[order[index + 2]]) / 3.0
		if middle.y <= 11.6 or middle.z >= 6.9:
			_trim_kept.append_array(PackedInt32Array([order[index], order[index + 1], order[index + 2]]))
	_booth_mesh = _trimmed(shown)
	source.free()


func _build_booth(index: int) -> void:
	var at := _place.booths[index]
	var made := _model(ART + "watch_booth.glb", Vector3(at.x, 0.0, at.y), at.z)
	(made.find_child("watch_booth", true, false) as MeshInstance3D).mesh = _booth_mesh
	var pane := StandardMaterial3D.new()
	pane.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	(made.find_child("glass", true, false) as MeshInstance3D).material_override = pane
	glass.append(pane)
	booths.append(made)


func _signs() -> void:
	board = _model(ART + "trial_board.glb", Vector3(-18.3, 10.0, -43.6), 0.0)
	board.rotation_degrees.x = -14.0
	_model(_FAN, Vector3(17.6, 0.0, -45.0), 0.0)


# ---- The floors ----


## Hazard tape where the finished half meets the drawing.
func _seam() -> void:
	for index: int in 30:
		var z := -45.0 + float(index) * 3.0
		var middle := z + 1.5
		if _theme == "office" and middle < 2.5 or _theme == "gear" and absf(middle) < 30.0 or _theme == "chambers" and absf(middle) < 7.0:
			continue
		_tiles.quad(Vector3(-0.55, 0.06, z), Vector3(0.55, 0.06, z), Vector3(0.55, 0.06, z + 3.0), Vector3(-0.55, 0.06, z + 3.0), _square(_HAZARD), Color.WHITE, Color.WHITE)


func _words(text: String, at: Vector2, size: float, ink: Color) -> void:
	var made := Label3D.new()
	made.text = text
	made.font_size = 96
	made.pixel_size = size / 96.0
	made.modulate = ink
	made.outline_size = 0
	made.position = Vector3(at.x, 0.07, at.y)
	made.rotation_degrees.x = -90.0
	_root.add_child(made)


func _chambers_floor() -> void:
	_both(Vector2(-45, -45), Vector2(45, 45), 0.02, _STONE, Color(0.914, 0.925, 0.937))
	_tiled(_tiles, Vector2(-44, -44), Vector2(-10.5, -8.8), 0.03, _WHITE, Color(0.9, 0.957, 1.0))
	_tiled(_tiles, Vector2(-44, 8.8), Vector2(-10.5, 45), 0.03, _PLATE, Color(0.91, 0.918, 0.94))
	_tiled(_tiles, Vector2(10.5, -44), Vector2(44, -8.8), 0.03, _WHITE, Color(0.373, 0.576, 0.9))
	_tiled(_concept, Vector2(10.5, 8.8), Vector2(44, 45), 0.03, _SMALL_TILE, Color(0.353, 0.525, 1.0))


func _chambers_lines() -> void:
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			var x := Vector2(9.3, 10.5) if side > 0.0 else Vector2(-10.5, -9.3)
			var z := Vector2(8.8, 44.0) if end > 0.0 else Vector2(-44.0, -8.8)
			_tiled(_tiles, Vector2(x.x, z.x), Vector2(x.y, z.y), 0.045, _HAZARD, Color.WHITE, 2.4)
			x = Vector2(10.5, 37.0) if side > 0.0 else Vector2(-37.0, -10.5)
			z = Vector2(7.6, 8.8) if end > 0.0 else Vector2(-8.8, -7.6)
			_tiled(_tiles, Vector2(x.x, z.x), Vector2(x.y, z.y), 0.045, _HAZARD, Color.WHITE, 2.4)
	var rooms: Array[Vector2] = [Vector2(-25.0, -18.0), Vector2(37.5, -19.8), Vector2(-22.7, 33.0), Vector2(30.2, 33.2)]
	var inks: Array[Color] = [Color(0.247, 0.525, 0.706), _PEN, _GOLD, _PEN]
	for index: int in rooms.size():
		_flat.ring(rooms[index], 3.3, 3.7, 0.05, inks[index])
		_words(str(index + 1), rooms[index], 5.4, inks[index])
	_flat.ring(Vector2.ZERO, 0.0, 6.4, 0.05, _GUNMETAL, PI * 0.5, PI * 1.5)
	_flat.ring(Vector2.ZERO, 5.4, 6.0, 0.06, _GOLD, PI * 0.5, PI * 1.5)
	_flat.ring(Vector2.ZERO, 6.1, 6.4, 0.06, _PEN, -PI * 0.5, PI * 0.5)
	_flat.ring(Vector2.ZERO, 5.0, 5.2, 0.06, _PEN, -PI * 0.5, PI * 0.5)
	_words("TEST", Vector2(-3.0, 0.0), 1.9, _GOLD)
	_words("AREA", Vector2(3.0, 0.0), 1.9, _PEN)


func _line_floor() -> void:
	_both(Vector2(-45, -45), Vector2(45, 45), 0.02, _PLATE, Color(0.667, 0.698, 0.74), Color(0.663, 0.749, 0.9))
	for row: Array in _place.table["solids"]:
		if String(row[7]) == "belt":
			var at := Vector2(float(row[0]), float(row[1]))
			var half := Vector2(float(row[3]) + 1.6, 4.1)
			_tiled(_tiles, at - half, at + half, 0.04, _HAZARD, Color.WHITE, 2.4)


## Four lanes between the belts, each with arrows the way it runs.
func _line_lines() -> void:
	var middles: Array[float] = [33.2, 11.0, -10.6, -33.3]
	for index: int in middles.size():
		var middle := middles[index]
		var west := -37.0 if index == 1 else -41.0
		var east := 36.0 if index == 2 else 41.0
		_tiled(_tiles, Vector2(west, middle - 3.6), Vector2(0.0, middle + 3.6), 0.03, _DARK)
		_tiled(_tiles, Vector2(0.0, middle - 3.6), Vector2(east, middle + 3.6), 0.03, _BLUE)
		for z: float in [middle - 3.6, middle + 3.6]:
			_flat.bar(Vector2(-41.0, z), Vector2(0.0, z), 0.5, 0.05, _GOLD)
			_flat.bar(Vector2(0.0, z), Vector2(41.0, z), 0.35, 0.05, _PEN)
		var way := 1.5 if index % 2 == 0 else -1.5
		for arrow: int in 9:
			var x := -34.0 + float(arrow) * 8.5
			var ink := _GOLD if x < 0.0 else _PEN
			_flat.bar(Vector2(x - way, middle - 1.7), Vector2(x + way * 0.3, middle), 0.7, 0.05, ink)
			_flat.bar(Vector2(x + way * 0.3, middle), Vector2(x - way, middle + 1.7), 0.7, 0.05, ink)


func _gear_floor() -> void:
	_both(Vector2(-45, -45), Vector2(45, 45), 0.02, _STONE, Color(0.851, 0.706, 0.549))
	for side: float in [1.0, -1.0]:
		var z := Vector2(31.0, 44.0) if side > 0.0 else Vector2(-44.0, -31.0)
		_both(Vector2(-11.2, z.x), Vector2(11.2, z.y), 0.035, _PLATE, Color(0.91, 0.918, 0.94), Color(0.663, 0.749, 0.9))


func _gear_lines() -> void:
	_big_gear()
	var west := PI * 0.5
	var round := PI * 1.5
	_flat.ring(Vector2.ZERO, 0.0, 15.4, 0.07, Color(0.851, 0.412, 0.1), west, round)
	_flat.ring(Vector2.ZERO, 0.0, 15.4, 0.07, Color(0.184, 0.435, 0.816), -west, west)
	_flat.ring(Vector2.ZERO, 14.6, 15.2, 0.08, _GOLD, west, round)
	_flat.ring(Vector2.ZERO, 14.9, 15.2, 0.08, _PEN, -west, west)
	_flat.ring(Vector2.ZERO, 5.0, 5.5, 0.08, _GUNMETAL, west, round)
	_flat.ring(Vector2.ZERO, 5.0, 5.3, 0.08, _PEN, -west, west)
	for index: int in 6:
		var at := Vector2.from_angle(float(index) * TAU / 6.0 + PI / 6.0) * 10.2
		if at.x < 0.0:
			_flat.ring(at, 0.0, 2.1, 0.09, _GUNMETAL, 0.0, TAU, 28)
		else:
			_flat.ring(at, 1.7, 2.1, 0.09, _PEN, 0.0, TAU, 28)
	_small_gear(Vector2(-35, 27), 7.0, 11)
	_small_gear(Vector2(-34, -25), 5.6, 10)
	_small_gear(Vector2(35, 36), 5.6, 10)
	_small_gear(Vector2(36, -22), 6.4, 11)


func _big_gear() -> void:
	var reach := 26.0
	_flat.ring(Vector2.ZERO, 0.0, reach, 0.04, _GUNMETAL, PI * 0.5, PI * 1.5)
	_flat.ring(Vector2.ZERO, reach - 1.0, reach - 0.4, 0.06, _GOLD, PI * 0.5, PI * 1.5)
	_flat.ring(Vector2.ZERO, reach - 0.15, reach + 0.15, 0.05, _PEN, -PI * 0.5, PI * 0.5)
	_flat.ring(Vector2.ZERO, reach - 2.1, reach - 1.9, 0.05, _PEN, -PI * 0.5, PI * 0.5)
	for tooth: int in 20:
		var out := Vector2.from_angle((float(tooth) + 0.5) * TAU / 20.0)
		var side := Vector2(-out.y, out.x) * 2.1
		var a := out * (reach - 0.3) + side
		var b := out * (reach + 3.0) + side * 0.7
		var c := out * (reach + 3.0) - side * 0.7
		var d := out * (reach - 0.3) - side
		if out.x < 0.0:
			_flat.plain(Vector3(a.x, 0.04, a.y), Vector3(b.x, 0.04, b.y), Vector3(c.x, 0.04, c.y), Vector3(d.x, 0.04, d.y), _GUNMETAL)
			_flat.bar(b, c, 0.5, 0.06, _GOLD)
		else:
			_flat.bar(a, b, 0.3, 0.05, _PEN)
			_flat.bar(b, c, 0.3, 0.05, _PEN)
			_flat.bar(c, d, 0.3, 0.05, _PEN)


func _small_gear(at: Vector2, reach: float, teeth: int) -> void:
	var made := at.x < 0.0
	var ink := Color(0.541, 0.416, 0.282) if made else _PEN
	_flat.ring(at, reach * 0.45 if made else reach - 0.25, reach, 0.045, ink, 0.0, TAU, 40)
	if not made:
		_flat.ring(at, reach * 0.4, reach * 0.4 + 0.25, 0.045, ink, 0.0, TAU, 30)
	for tooth: int in teeth:
		var out := Vector2.from_angle(float(tooth) * TAU / teeth)
		if made:
			_flat.bar(at + out * (reach - 0.2), at + out * (reach + 1.4), reach * 0.3, 0.045, ink)
		else:
			var side := Vector2(-out.y, out.x) * reach * 0.16
			_flat.bar(at + out * reach + side, at + out * (reach + 1.4) + side * 0.8, 0.25, 0.045, ink)
			_flat.bar(at + out * (reach + 1.4) + side * 0.8, at + out * (reach + 1.4) - side * 0.8, 0.25, 0.045, ink)
			_flat.bar(at + out * (reach + 1.4) - side * 0.8, at + out * reach - side, 0.25, 0.045, ink)


func _office_floor() -> void:
	var red := Color(0.604, 0.247, 0.22)
	_tiled(_concept, Vector2(-45, -45), Vector2(0, 45), 0.02, _BOARDS, Color(0.702, 0.604, 0.525), 6.0)
	_tiled(_tiles, Vector2(0, -45), Vector2(45, 45), 0.02, _WHITE, Color(0.494, 0.667, 0.94))
	_both(Vector2(-37, 3.8), Vector2(37, 14.2), 0.03, _PLAIN, red)
	_both(Vector2(-9.6, 15.8), Vector2(9.6, 45), 0.03, _PLAIN, red)
	_tiled(_tiles, Vector2(-9.6, -44), Vector2(9.6, 2.2), 0.03, _BLUE)
	_rug(Vector2(-38, 20.5), Vector2(-16, 26.5), Color(0.28, 0.72, 0.62), Color(0.624, 0.878, 0.784))
	_rug(Vector2(-40, -37), Vector2(-22, -31.5), Color(0.28, 0.72, 0.62), Color(0.624, 0.878, 0.784))
	_rug(Vector2(-34, -13), Vector2(-18, -4.5), Color(0.3, 0.47, 0.75), _GOLD)


func _rug(low: Vector2, high: Vector2, ink: Color, edge: Color) -> void:
	_tiled(_concept, low, high, 0.04, _SMALL_TILE, ink, 2.6)
	_flat.frame(low + Vector2(0.7, 0.7), high - Vector2(0.7, 0.7), 0.3, 0.05, edge)


func _office_lines() -> void:
	var trim := Color(1.0, 0.851, 0.541)
	for z: float in [4.6, 13.4]:
		_flat.bar(Vector2(-37, z), Vector2(0, z), 0.35, 0.05, trim)
		_flat.bar(Vector2(0, z), Vector2(37, z), 0.25, 0.05, _PEN)
	_flat.bar(Vector2(-8.8, 13.4), Vector2(-8.8, 44), 0.35, 0.05, trim)
	_flat.bar(Vector2(8.8, 13.4), Vector2(8.8, 44), 0.25, 0.05, _PEN)
	_cog_plan(Vector2(0, -19))
	_flat.frame(Vector2(-8.6, -34), Vector2(8.6, -4.5), 0.3, 0.06, _PEN)
	var ink := Color(0.11, 0.29, 0.627)
	for box: Rect2 in [Rect2(14, 24, 11, 14), Rect2(19, -13, 21, 8.5), Rect2(16, -33, 21, 11)]:
		_flat.frame(box.position, box.end, 0.3, 0.05, ink)
		_flat.bar(box.position, box.end, 0.16, 0.05, ink)
		_flat.bar(Vector2(box.end.x, box.position.y), Vector2(box.position.x, box.end.y), 0.16, 0.05, ink)
	# A ruler along the hallway.
	for mark: int in 46:
		var x := 11.8 + float(mark) * 0.54
		_flat.bar(Vector2(x, 3.9), Vector2(x, 5.3 if mark % 5 == 0 else 4.6), 0.1, 0.055, _PEN)


## A Cog seen from the front, drawn on the floor of the middle room.
func _cog_plan(at: Vector2) -> void:
	_flat.ring(at + Vector2(0, -9), 3.0, 3.25, 0.06, _PEN)
	_line(at, [Vector2(-1.2, -7.6), Vector2(1.2, -7.6)])
	_line(at, [Vector2(-1.6, -6.2), Vector2(-5.2, -4.6), Vector2(-3.4, 4.0), Vector2(3.4, 4.0), Vector2(5.2, -4.6), Vector2(1.6, -6.2)])
	_line(at, [Vector2(-0.9, -6.0), Vector2.ZERO, Vector2(0.9, -6.0)])
	for side: float in [-1.0, 1.0]:
		_line(at, [Vector2(side * 1.6, -9.6), Vector2(side * 0.4, -9.2)])
		_line(at, [Vector2(side * 5.2, -4.6), Vector2(side * 7.0, 2.0)])
		_flat.ring(at + Vector2(side * 7.1, 3.0), 0.8, 1.05, 0.06, _PEN, 0.0, TAU, 20)
		_line(at, [Vector2(side * 1.6, 4.0), Vector2(side * 1.9, 11.0), Vector2(side * 4.0, 11.0)])


func _line(at: Vector2, points: Array[Vector2]) -> void:
	for index: int in points.size() - 1:
		_flat.bar(at + points[index], at + points[index + 1], 0.3, 0.06, _PEN)


func _fish_floor() -> void:
	_tiled(_concept, Vector2(-45, -45), Vector2(0, 45), 0.02, _SMALL_TILE)
	_tiled(_tiles, Vector2(0, -45), Vector2(45, 45), 0.02, _WHITE, Color(0.435, 0.706, 0.933))
	for row: Array in _place.table["pools"]:
		var low := Vector2(maxf(float(row[0]) - 2.2, -44.0), float(row[1]) - 2.2)
		var high := Vector2(minf(float(row[2]) + 2.2, 44.0), float(row[3]) + 2.2)
		var y := 0.03 + 0.0001 * absf(low.x)
		if low.x < 0.0:
			_tiled(_concept, low, Vector2(minf(high.x, 0.0), high.y), y, _CREAM)
		if high.x > 0.0:
			_tiled(_tiles, Vector2(maxf(low.x, 0.0), low.y), high, y, _BLUE, Color(0.812, 0.878, 1.0))


func _fish_lines() -> void:
	var inked := Color(0.059, 0.373, 0.4)
	_fish(Vector2(-30, -2), 3.4, 1.0, inked)
	_fish(Vector2(27, 9), 3.6, 1.0, _PEN)
	_fish(Vector2(6, -9), 2.6, -1.0, _PEN)
	_fish(Vector2(-31, 31), 3.0, 1.0, inked)
	_fish(Vector2(28, 36), 3.2, -1.0, _PEN)
	_fish(Vector2(0, -33), 4.6, 1.0, _PEN)


func _fish(at: Vector2, size: float, way: float, ink: Color) -> void:
	for index: int in 24:
		var p := Vector2.from_angle(float(index) * TAU / 24.0) * size
		var q := Vector2.from_angle(float(index + 1) * TAU / 24.0) * size
		_flat.bar(at + Vector2(p.x, p.y * 0.55), at + Vector2(q.x, q.y * 0.55), 0.28, 0.05, ink)
	var tail := at + Vector2(-size * 0.95 * way, 0.0)
	var up := tail + Vector2(-size * 0.7 * way, -size * 0.5)
	var down := tail + Vector2(-size * 0.7 * way, size * 0.5)
	_flat.bar(tail, up, 0.28, 0.05, ink)
	_flat.bar(up, down, 0.28, 0.05, ink)
	_flat.bar(down, tail, 0.28, 0.05, ink)
	_flat.ring(at + Vector2(size * 0.55 * way, -size * 0.12), 0.0, 0.3, 0.05, ink, 0.0, TAU, 12)


# ---- Walls, belts and pools ----


func _cap_tile() -> int:
	match _theme:
		"chambers":
			return _ORANGE
		"line":
			return _HAZARD
		"gear":
			return _GIRDER
	return _PLAIN


func _cap_ink(plan: bool) -> Color:
	match _theme:
		"office":
			return Color(0.863, 0.925, 1.0) if plan else Color(0.949, 0.929, 0.878)
		"fish":
			return Color(0.749, 0.918, 1.0) if plan else Color(1.0, 0.914, 0.722)
	return Color.WHITE


func _wall(row: Array, number: int) -> void:
	var at := Vector3(float(row[0]), 0.0, float(row[1]))
	var yaw := float(row[2])
	var half := float(row[3])
	var plan := at.x > 0.5
	_block(_walls, at, yaw, Vector3(half, 2.0, 0.62), _BLUE if plan else _STEEL, Color.WHITE, _DARK, Color.WHITE, 4.2, 0.66)
	_block(_walls, at, yaw, Vector3(half + 0.04, 0.3, 0.76), _HAZARD, Color(0.95, 0.95, 0.95), _HAZARD, Color(0.9, 0.9, 0.9), 3.0, 0.8)
	var cap := _cap_ink(plan)
	_block(_walls, at + Vector3(0.0, 3.75, 0.0), yaw, Vector3(half + 0.12, 0.25, 0.86), _cap_tile(), Color(cap * 0.85, 1.0), _cap_tile(), cap, 3.4 if _theme == "gear" else 4.2, 0.9)
	var turned := Basis(Vector3.UP, deg_to_rad(yaw))
	var count := maxi(1, roundi(half * 2.0 / 4.2))
	var wide := 0.09 if plan else 0.28
	for side: float in [1.0, -1.0]:
		var lit := 0.62 + 0.38 * clampf((turned * Vector3(0.0, 0.0, side)).z * 0.5 + 0.5, 0.0, 1.0)
		var ink := Color((_PEN if plan else _RUST) * lit, 1.0)
		for post: int in count + 1:
			var x := clampf(lerpf(-half, half, float(post) / count), -half + wide, half - wide)
			_post(at, turned, x - wide, x + wide, side, ink)
			if plan and post < count:
				_scribble(at, turned, x, lerpf(-half, half, float(post + 1) / count), side, ink, (post + number) % 2 == 0)


func _post(at: Vector3, turned: Basis, from: float, to: float, side: float, ink: Color) -> void:
	var out := 0.68 * side
	_wall_piece(at, turned, [Vector3(from, 3.75, out), Vector3(to, 3.75, out), Vector3(to, 0.6, out), Vector3(from, 0.6, out)], ink)


## The walls' sheet has a white square, so plain colors can share it.
func _wall_piece(at: Vector3, turned: Basis, corners: Array[Vector3], ink: Color) -> void:
	_walls.quad(at + turned * corners[0], at + turned * corners[1], at + turned * corners[2], at + turned * corners[3], _square(_PLAIN, Rect2(0.5, 0.5, 0.0, 0.0)), ink, ink)


## A big X or a circle, as on a drawing that isn't finished.
func _scribble(at: Vector3, turned: Basis, from: float, to: float, side: float, ink: Color, cross: bool) -> void:
	var out := 0.68 * side
	if cross:
		for row: Array in [[3.4, 0.9], [0.9, 3.4]]:
			var a := Vector2(from + 0.3, float(row[0]))
			var b := Vector2(to - 0.3, float(row[1]))
			var along := (b - a).normalized() * 0.07
			_wall_piece(at, turned, [Vector3(a.x - along.y, a.y + along.x, out), Vector3(b.x - along.y, b.y + along.x, out), Vector3(b.x + along.y, b.y - along.x, out), Vector3(a.x + along.y, a.y - along.x, out)], ink)
		return
	var middle := Vector2((from + to) * 0.5, 2.15)
	for index: int in 16:
		var p := Vector2.from_angle(float(index) * TAU / 16.0)
		var q := Vector2.from_angle(float(index + 1) * TAU / 16.0)
		var a := middle + p * 1.15
		var b := middle + q * 1.15
		_wall_piece(at, turned, [Vector3(a.x, a.y, out), Vector3(b.x, b.y, out), Vector3(middle.x + q.x, middle.y + q.y, out), Vector3(middle.x + p.x, middle.y + p.y, out)], ink)


## The wall goes on above a mouse hole.
func _arches() -> void:
	for hole: Vector2 in _place.mouse_holes:
		for row: Array in _place.table["walls"]:
			var a := Vector2(float(row[0]), float(row[1]))
			var b := Vector2(float(row[2]), float(row[3]))
			var at := Geometry2D.get_closest_point_to_segment(hole, a, b)
			if at.distance_to(hole) > 0.9:
				continue
			var yaw := rad_to_deg(-(b - a).angle())
			_block(_walls, Vector3(at.x, 1.9, at.y), yaw, Vector3(0.95, 1.0, 0.64), _ORANGE, Color.WHITE, _ORANGE, Color.WHITE, 3.0)
			_block(_walls, Vector3(at.x, 3.75, at.y), yaw, Vector3(1.0, 0.25, 0.86), _ORANGE, Color.WHITE, _ORANGE, Color.WHITE)
			_flat.ring(at, 0.0, 0.9, 0.08, Color(0.125, 0.141, 0.173), 0.0, TAU, 16)
			break


func _belt(row: Array) -> void:
	var at := Vector3(float(row[0]), 0.0, float(row[1]))
	var half := float(row[3])
	var plan := at.x > 0.0
	_block(_tiles, at, 0.0, Vector3(half, 1.1, 2.5), _BLUE if plan else _STEEL, Color.WHITE, _DARK, Color.WHITE, 5.0, 0.65)
	_block(_tiles, at, 0.0, Vector3(half + 0.05, 0.3, 2.62), _HAZARD, Color.WHITE, _HAZARD, Color.WHITE, 3.0)
	var count := maxi(1, roundi(half * 0.5))
	for index: int in count:
		var from := at.x + lerpf(-half, half, float(index) / count)
		var to := at.x + lerpf(-half, half, float(index + 1) / count)
		_belts.quad(Vector3(from, 2.32, at.z + 2.1), Vector3(from, 2.32, at.z - 2.1), Vector3(to, 2.32, at.z - 2.1), Vector3(to, 2.32, at.z + 2.1), Rect2(0.0, 0.0, 1.0, 1.0), Color.WHITE, Color.WHITE)
	for z: float in [-2.3, 2.3]:
		_block(_tiles, at + Vector3(0.0, 2.2, z), 0.0, Vector3(half + 0.1, 0.25, 0.25), _ORANGE, Color.WHITE, _ORANGE, Color.WHITE, 4.0, 0.9)
	# Boxes, gears and Cog heads, on their way to nowhere.
	var x := -half + 2.4
	var which := int(absf(at.x + at.z))
	while x < half - 1.5:
		var spot := at + Vector3(x, 2.32, 0.0)
		if which % 2 == 1:
			_model("res://assets/cogs/heads/%s.glb" % _HEADS[(which / 2) % _HEADS.size()], spot + Vector3(0.0, 0.2, 0.0), 0.0, 1.3)
		elif which % 4 == 0:
			_block(_tiles, spot, 8.0, Vector3(1.25, 1.25, 1.25), _BOX, Color.WHITE, _BOX, Color.WHITE, 3.0, 0.85)
		else:
			var ink := Color(0.875, 0.918, 1.0) if plan else _RUST
			for tooth: int in 8:
				var out := Vector2.from_angle(float(tooth) * TAU / 8.0) * 1.35
				_flat.can(spot + Vector3(out.x, 0.0, out.y), 0.28, 0.28, 0.45, ink, 4)
			_flat.can(spot, 1.3, 1.3, 0.5, ink)
			_flat.can(spot, 0.5, 0.5, 0.56, Color(0.224, 0.251, 0.298), 12)
		x += 4.6
		which += 1


func _pool(row: Array) -> void:
	var low := Vector2(float(row[0]), float(row[1]))
	var high := Vector2(float(row[2]), float(row[3]))
	if low.x < 0.0:
		var to := minf(high.x, 0.0)
		_flat.plain(Vector3(low.x, 0.35, low.y), Vector3(to, 0.35, low.y), Vector3(to, 0.35, high.y), Vector3(low.x, 0.35, high.y), Color(0.122, 0.706, 0.812))
		_waves(low.x, to, low.y, high.y, Color(0.608, 0.941, 0.961))
	if high.x > 0.0:
		var from := maxf(low.x, 0.0)
		_tiled(_tiles, Vector2(from, low.y), high, 0.35, _BLUE, Color.WHITE, 4.0)
		_waves(from, high.x, low.y, high.y, _PEN)
	var count := 0
	for across: int in range(int(low.x) + 3, int(high.x) - 2, 7):
		var ink := Color(1.0, 0.541, 0.122) if across < 0 else _PEN
		var at := Vector3(float(across), 0.45, low.y + 2.2 + float(count % 2) * (high.y - low.y - 4.4))
		_flat.ball(at, Vector3(1.0, 0.03, 0.55), ink)
		_flat.plain(at + Vector3(-0.8, 0.0, 0.0), at + Vector3(-1.7, 0.0, -0.6), at + Vector3(-1.4, 0.0, 0.0), at + Vector3(-1.7, 0.0, 0.6), ink)
		count += 1


func _waves(west: float, east: float, north: float, south: float, ink: Color) -> void:
	var z := north + 1.6
	var row := 0
	while z < south - 0.8:
		var x := west + 1.2 + float(row % 2) * 1.6
		while x < east - 3.0:
			for index: int in 6:
				var from := Vector2(x + float(index) * 0.4, z + sin(float(index) * PI / 3.0) * 0.28)
				var to := Vector2(x + float(index + 1) * 0.4, z + sin(float(index + 1) * PI / 3.0) * 0.28)
				_flat.bar(from, to, 0.16, 0.4, ink)
			x += 4.2
		z += 1.7
		row += 1


## A low edge round the pools. Pools that touch have none between them.
func _curbs() -> void:
	var boxes: Array[Rect2] = []
	for row: Array in _place.table["pools"]:
		boxes.append(Rect2(float(row[0]), float(row[1]), float(row[2]) - float(row[0]), float(row[3]) - float(row[1])))
	for box: Rect2 in boxes:
		var corners: Array[Vector2] = [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
		for side: int in 4:
			var a := corners[side]
			var b := corners[(side + 1) % 4]
			if absf(a.x) >= 43.99 and a.x == b.x:
				continue
			var out := Vector2((b - a).y, -(b - a).x).normalized() * 0.1
			var cuts: Array[float] = [0.0, 1.0, clampf(inverse_lerp(a.x, b.x, 0.0) if a.x != b.x else 0.0, 0.0, 1.0)]
			for other: Rect2 in boxes:
				for edge: float in ([other.position.x, other.end.x] if a.y == b.y else [other.position.y, other.end.y]):
					cuts.append(clampf(inverse_lerp(a.x, b.x, edge) if a.y == b.y else inverse_lerp(a.y, b.y, edge), 0.0, 1.0))
			cuts.sort()
			for index: int in cuts.size() - 1:
				var from := a.lerp(b, cuts[index])
				var to := a.lerp(b, cuts[index + 1])
				var middle := (from + to) * 0.5
				var shared := from.distance_to(to) < 0.05
				for other: Rect2 in boxes:
					shared = shared or other != box and other.has_point(middle + out)
				if not shared:
					_curb(from, to)


func _curb(a: Vector2, b: Vector2) -> void:
	var middle := (a + b) * 0.5
	var at := Vector3(middle.x, 0.0, middle.y)
	var half := Vector3(a.distance_to(b) * 0.5 + 0.4, 0.65, 0.45)
	var yaw := rad_to_deg(-(b - a).angle())
	if middle.x > 0.1:
		_block(_tiles, at, yaw, half, _BLUE, Color.WHITE, _PLAIN, Color(0.812, 0.902, 1.0), 2.6, 0.75)
	else:
		_block(_tiles, at, yaw, half, _PLAIN, Color(0.93, 0.89, 0.78), _PLAIN, Color(1.0, 0.965, 0.863), 2.6, 0.75)


# ---- Things standing about ----


## One named part of a big model, stood on the floor by the middle of its own box.
func _part(path: String, called: String, at: Vector3, yaw: float, size: float = 1.0) -> void:
	var key := path + called
	if not _parts.has(key):
		var source := (load(path) as PackedScene).instantiate() as Node3D
		var found := source.find_child(called, true, false) as MeshInstance3D
		var from := found.transform
		var up := found.get_parent()
		while up != null and up != source:
			if up is Node3D:
				from = (up as Node3D).transform * from
			up = up.get_parent()
		var paints: Array[Material] = []
		for surface: int in found.mesh.get_surface_count():
			paints.append(found.get_active_material(surface))
		_parts[key] = [found.mesh, from, paints]
		source.free()
	var row := _parts[key]
	var source_mesh := row[0] as Mesh
	var from: Transform3D = row[1]
	var box := from * source_mesh.get_aabb()
	var made := MeshInstance3D.new()
	made.mesh = source_mesh
	var middle := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	made.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled(Vector3.ONE * size), at) * Transform3D(Basis.IDENTITY, -middle) * from
	var paints: Array = row[2]
	for surface: int in paints.size():
		made.set_surface_override_material(surface, paints[surface] as Material)
	_root.add_child(made)


func _prop(row: Array) -> void:
	var at := Vector3(float(row[1]), 0.0, float(row[2]))
	var yaw := float(row[3])
	var plan := at.x > 0.0
	match String(row[0]):
		"lab_table":
			_model(ART + "lab_table.glb", at, yaw)
		"board":
			_part(ART + "penthouse_props.glb", "prop1", at, yaw)
		"heads":
			_part(ART + "penthouse_props.glb", "prop2", at, yaw if absf(yaw) == 90.0 or absf(yaw) > 100.0 and absf(at.z) < 30.0 else 0.0)
		"feeder":
			_part(ART + "penthouse_props.glb", "prop3", at, yaw)
		"crate":
			_block(_tiles, at, yaw, Vector3(2, 2, 2), _BOX, Color.WHITE, _BOX, Color.WHITE, 4.0, 0.8)
		"crates":
			_block(_tiles, at, yaw, Vector3(2, 2, 2), _BOX, Color(0.95, 0.95, 0.95), _BOX, Color(0.8, 0.8, 0.8), 4.0, 0.8)
			_block(_tiles, at + Vector3(0.2, 4.0, -0.1), yaw + 17.0, Vector3(1.5, 1.5, 1.5), _BOX, Color.WHITE, _BOX, Color.WHITE, 3.0, 0.85)
		"console":
			_desk_console(at, yaw)
		"tank":
			_tank(at, plan)
		"buggy":
			_part("res://assets/buildings/proto/proto_lab.glb", "Buggy", at, yaw, 0.8)
		"arm":
			_part("res://assets/buildings/proto/proto_line.glb", "Arm1", at + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(-2.6, 1.0, 0.0), yaw, 0.7)
			_block(_tiles, at, yaw, Vector3(1.5, 0.5, 1.5), _HAZARD, Color.WHITE, _PLATE, Color.WHITE, 3.0)
		"case":
			_block(_tiles, at, yaw, Vector3(2.4, 0.7, 2.4), _BLUE if plan else _STEEL, Color.WHITE, _ORANGE, Color.WHITE, 4.8)
			_model(_GADGETS + _CASED[int(absf(at.x + at.z)) % _CASED.size()] + ".glb", at + Vector3(0.0, 3.0, 0.0), 25.0, 1.7)
			_clear.can(at + Vector3(0.0, 1.4, 0.0), 1.9, 1.9, 4.6, Color(0.749, 0.902, 1.0, 0.28))
			_flat.can(at + Vector3(0.0, 5.95, 0.0), 2.1, 2.1, 0.35, Color(0.604, 0.647, 0.659))
		"bighead":
			_part("res://assets/buildings/proto/proto_launch.glb", "BigHead", at, yaw, 0.62)
		"coil":
			coil_ring = _model(ART + "gravity_coil.glb", at, yaw, 0.8).find_child("ring", true, false) as Node3D
		"ray":
			ray_barrel = _model(ART + "shrink_ray.glb", at, yaw, 0.9).find_child("barrel", true, false) as Node3D
		"blower":
			blower_fan = _model(ART + "ice_blower.glb", at, yaw, 0.85).find_child("fan", true, false) as Node3D
		"clock":
			_block(_tiles, at, yaw, Vector3(3.2, 0.6, 1.5), _BLUE if plan else _STEEL, Color.WHITE, _HAZARD, Color.WHITE, 3.2)
			_model(_GADGETS + "overclock.glb", at + Vector3(0.0, 1.2, 0.0), yaw, 3.9)


func _desk_console(at: Vector3, yaw: float) -> void:
	var turned := Basis(Vector3.UP, deg_to_rad(yaw))
	_block(_tiles, at, yaw, Vector3(3.0, 1.3, 1.2), _DARK, Color.WHITE, _STEEL, Color.WHITE, 3.0)
	for index: int in 2:
		var x := -3.0 + float(index) * 3.0
		var a := at + turned * Vector3(x, 4.4, -0.9)
		var b := at + turned * Vector3(x + 3.0, 4.4, -0.9)
		_tiles.quad(a, b, at + turned * Vector3(x + 3.0, 2.6, 1.2), at + turned * Vector3(x, 2.6, 1.2), _square(_CONSOLE), Color.WHITE, Color.WHITE)
		_tiles.quad(a, b, at + turned * Vector3(x + 3.0, 2.6, -1.2), at + turned * Vector3(x, 2.6, -1.2), _square(_STEEL), Color(0.7, 0.7, 0.7), Color(0.7, 0.7, 0.7))
	for x: float in [-3.0, 3.0]:
		var top := at + turned * Vector3(x, 4.4, -0.9)
		_flat.plain(at + turned * Vector3(x, 2.6, -1.2), top, top, at + turned * Vector3(x, 2.6, 1.2), Color(0.45, 0.48, 0.52))


func _tank(at: Vector3, plan: bool) -> void:
	var fish := _theme == "fish"
	var metal := Color(0.165, 0.384, 0.741) if plan else Color(0.604, 0.647, 0.659)
	_flat.can(at, 2.6, 2.6, 1.1, metal)
	_flat.can(at + Vector3(0.0, 1.1, 0.0), 2.65, 2.65, 0.35, _RUST)
	_clear.can(at + Vector3(0.0, 1.4, 0.0), 2.2, 2.2, 4.9, Color(0.282, 0.839, 0.91, 0.55) if fish else Color(0.373, 0.878, 0.353, 0.55))
	_flat.can(at + Vector3(0.0, 6.25, 0.0), 2.45, 2.45, 0.5, _RUST)
	_flat.can(at + Vector3(0.0, 6.75, 0.0), 2.3, 1.6, 0.7, metal)
	for index: int in 7:
		var turn := float(index) * 2.4
		_clear.ball(at + Vector3(sin(turn) * 1.2, 1.8 + float(index) * 0.62, cos(turn) * 1.2 + 1.2), Vector3.ONE * (0.2 + 0.07 * float(index % 3)), Color(1.0, 1.0, 1.0, 0.7), 8)
	if fish:
		_flat.ball(at + Vector3(0.3, 3.8, 1.3), Vector3(0.98, 0.6, 0.38), Color(1.0, 0.541, 0.122))
		_flat.plain(at + Vector3(-0.5, 3.8, 1.3), at + Vector3(-1.4, 4.4, 1.3), at + Vector3(-1.15, 3.8, 1.3), at + Vector3(-1.4, 3.2, 1.3), Color(1.0, 0.69, 0.227))
