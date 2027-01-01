extends RefCounted
## Makes the walls, floors and big props of layouts 2 to 5 of the Lawbot flying game out of
## the tables in field_flight_layouts.gd. All the parts of one thing become one mesh, with a
## surface for each paint, so a whole section of wall and floor is one thing to draw.

const _RULES := preload("res://scenes/buildings/field_flight_rules.gd")
const _LAYOUTS := preload("res://scenes/buildings/field_flight_layouts.gd")
const _SIDES := 12
## How light each side of a box is: its top, underside, front, back and the other two.
const _LIGHT: Array[float] = [1.0, 0.5, 0.88, 0.7, 0.76, 0.76]
## A color in a mesh stops at 1, and some paints are brighter than their picture.
const _BRIGHT := 3.0
const _OUT: Array[Vector3] = [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, -1, 0), Vector3(0, 1, 0)]
const _CORNERS: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]

var look: Dictionary = {}
## By picture. Paints from one picture share a material, and their colors are in the mesh.
var skins: Dictionary[String, Material] = {}
var ghosts: Dictionary[String, Material] = {}
var _art: Dictionary[String, Array] = {}
var _pictures: Dictionary[String, String] = {}
var _tints: Dictionary[String, Color] = {}
## How much lower the outer side of the box being drawn is. Only a sloping roof has this.
var _drop := 0.0
## True when only the underside slopes: the gable between a sloping roof and a pocket's.
var _level_top := false


## How the room of one section is shaped. The turns are tan(half the turn), more than 0 to
## the right, and `more_` is how much longer the straight walls are than the rounded way.
class Form:
	var lean_in := 0.0
	var lean_out := 0.0
	var more_in := 0.0
	var more_out := 0.0
	## Turn for each unit along, for walls that follow a curve.
	var curve := 0.0
	var starts_curve := false
	## [side, from, to, how deep]
	var bays: Array = []
	var heaps: Dictionary[String, Heap] = {}


## What is being drawn, by paint.
class Heap:
	var spots := PackedVector3Array()
	var normals := PackedVector3Array()
	var turns := PackedVector2Array()
	var shades := PackedColorArray()
	var order := PackedInt32Array()


static func files(wanted: Dictionary) -> PackedStringArray:
	var found := PackedStringArray()
	for skin: Array in (wanted.get("skins", {}) as Dictionary).values():
		if String(skin[0]) != "" and not found.has(String(skin[0])):
			found.append(String(skin[0]))
	for model: Array in (wanted.get("art", {}) as Dictionary).values():
		if not found.has(String(model[0])):
			found.append(String(model[0]))
	return found


## One paint, and the same see-through. True when its picture is a new one.
func read_skin(wanted: String) -> Variant:
	var row: Array = (look["skins"] as Dictionary)[wanted]
	var picture_key := String(row[0]) + (str(row[3]) if row.size() > 3 else "")
	_pictures[wanted] = picture_key
	var ink := (row[2] as Color).srgb_to_linear()
	_tints[wanted] = Color(ink.r / _BRIGHT, ink.g / _BRIGHT, ink.b / _BRIGHT)
	if skins.has(picture_key):
		return null
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.albedo_color = Color(_BRIGHT, _BRIGHT, _BRIGHT).linear_to_srgb()
	if String(row[0]) != "":
		var picture := load(String(row[0])) as Texture2D
		if row.size() > 3 and picture != null:
			# Only a piece of this picture can be laid side by side.
			var piece := picture.get_image()
			if piece.is_compressed():
				piece.decompress()
			piece = piece.get_region(row[3] as Rect2i)
			piece.convert(Image.FORMAT_RGB8)
			piece.generate_mipmaps()
			picture = ImageTexture.create_from_image(piece)
		paint.albedo_texture = picture
	_keep(picture_key, paint)
	return true


func read_art(wanted: String, paint_of: Callable) -> void:
	var row: Array = (look["art"] as Dictionary)[wanted]
	var packed := load(String(row[0])) as PackedScene
	if packed == null:
		push_warning("The Lawbot Field Office is missing %s." % String(row[0]))
		return
	var model := packed.instantiate() as Node3D
	var shown := model.find_child(String(row[1]), true, false) as MeshInstance3D
	if shown != null:
		var at := Transform3D.IDENTITY
		var above: Node = shown
		while above != model:
			at = (above as Node3D).transform * at
			above = above.get_parent()
		# Every model stands on the middle of its own foot.
		var box := at * shown.mesh.get_aabb()
		var foot := Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
		_art[wanted] = [shown.mesh.surface_get_arrays(0), Transform3D(Basis.IDENTITY, foot) * at]
		var paint := paint_of.call(shown.get_active_material(0), wanted) as Material
		_keep("art:" + wanted, paint)
	model.free()


func _keep(wanted: String, paint: Material) -> void:
	skins[wanted] = paint
	var ghost := paint.duplicate() as BaseMaterial3D
	if ghost != null:
		ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ghost.albedo_color.a = 0.3
		ghosts[wanted] = ghost


## The third number of a corner may say "the floor" or "the roof".
func _real(corner: Vector3, at: Vector3) -> Vector3:
	var high := corner.z + at.z
	if corner.z == _LAYOUTS.FLOOR:
		high = float(look["floor"])
	elif corner.z == _LAYOUTS.ROOF:
		high = float(look["roof"])
	return Vector3(corner.x + at.x, corner.y + at.y, high)


## The solid boxes of a block, as [low, high].
func solids(kind: String, at: Vector3) -> Array:
	var found := []
	for box: Array in ((look["kinds"] as Dictionary)[kind] as Dictionary)["solid"]:
		found.append([_real(box[0], at), _real(box[1], at)])
	return found


## One block as one mesh. `names` learns the paint of each surface. `walls` is where the two
## walls are, for a thing that goes from wall to wall.
func block(kind: String, at: Vector3, names: PackedStringArray, walls: Vector2) -> ArrayMesh:
	var heaps: Dictionary[String, Heap] = {}
	for row: Array in ((look["kinds"] as Dictionary)[kind] as Dictionary)["parts"]:
		_part(heaps, to_walls(row, walls), at)
	return _finish(heaps, names)


static func to_walls(row: Array, walls: Vector2) -> Array:
	var made := row
	for index in row.size():
		if row[index] is Vector3 and absf((row[index] as Vector3).y) == 34.0:
			if made == row:
				made = row.duplicate()
			var corner := row[index] as Vector3
			corner.y = walls.x if corner.y < 0.0 else walls.y
			made[index] = corner
	return made


## The walls and floor of one kind of room, a few rows at a time, so that no frame of the
## ride takes long.
func scene_rows(form: Form, first: int, count: int) -> void:
	var rows: Array = look["scene"]
	for number in range(first, mini(first + count, rows.size())):
		var row: Array = rows[number]
		var times := int(row[1])
		# A pattern goes on into the corner of a turn, where the walls are longer.
		var more := 5 if times > 1 and form.curve == 0.0 else 0
		for index in range(-more, times + more):
			var at := Vector3(float(row[2]) * float(index), 0.0, 0.0)
			_scene_part(form, row[0], at, times == 1)
			if int(row[3]) == 1:
				_scene_part(form, _other_side(row[0]), at, times == 1)


func scene_done(form: Form, names: PackedStringArray) -> ArrayMesh:
	_drop = 0.0
	_signs(form)
	var made := _finish(form.heaps, names)
	form.heaps.clear()
	return made


func _scene_part(form: Form, row: Array, at: Vector3, alone: bool) -> void:
	_drop = float(row[4]) if String(row[0]) == "slope" else 0.0
	if String(row[0]) != "box" and String(row[0]) != "slope":
		var spot: Vector3 = (row[2] as Vector3) + at
		for bay: Array in form.bays:
			if spot.y * float(bay[0]) > 30.0 and spot.x > float(bay[1]) - 3.0 and spot.x < float(bay[2]) + 3.0:
				if spot.x < float(bay[1]) + 3.0 or spot.x > float(bay[2]) - 3.0:
					return
				at.y += float(bay[0]) * float(bay[3])
		if spot.x < _starts(form, spot.y) + 3.0 and form.more_in > 0.0 or spot.x > _ends(form, spot.y) - 3.0 and form.more_out > 0.0 or spot.x < 0.0 and form.more_in == 0.0 or spot.x > 170.0 and form.more_out == 0.0:
			return
		_part(form.heaps, row, at, form.curve)
		return
	var paint := String(row[1])
	var low := _real(row[2], at)
	var high := _real(row[3], at)
	var opens_in := alone and low.x < 0.7
	var opens_out := alone and high.x > 169.3
	for bay: Array in form.bays:
		var side := float(bay[0])
		var from := float(bay[1])
		var to := float(bay[2])
		var deep := Vector3(0.0, side * float(bay[3]), 0.0)
		var near := low.y if side > 0.0 else -high.y
		var far := high.y if side > 0.0 else -low.y
		if near < 30.0:
			if _drop != 0.0 and near >= 0.0 and far > 30.0 and low.x < to and high.x > from:
				# A roof that slopes stays high over a pocket, so that the view never rises through it.
				var slope := _drop
				var back := 36.0 + float(bay[3])
				var deepest_low := low.y if side > 0.0 else -back
				var deepest_high := back if side > 0.0 else high.y
				if low.x >= from and high.x <= to:
					_drop = 0.0
					_scene_box(form, paint, Vector3(low.x, deepest_low, low.z), Vector3(high.x, deepest_high, high.z), false, false)
					_drop = slope
					return
				if low.x <= from and high.x >= to:
					_scene_box(form, paint, low, Vector3(from, high.y, high.z), opens_in, false)
					_scene_box(form, paint, Vector3(to, low.y, low.z), high, false, opens_out)
					if slope > 4.0:
						var gable := "plaster" if (look["skins"] as Dictionary).has("plaster") else "wall"
						_level_top = true
						_scene_box(form, gable, Vector3(from - 1.0, low.y, low.z), Vector3(from, high.y, high.z), false, false)
						_scene_box(form, gable, Vector3(to, low.y, low.z), Vector3(to + 1.0, high.y, high.z), false, false)
						_level_top = false
						_drop = 0.0
						_scene_box(form, paint, Vector3(from - 1.0, deepest_low, low.z), Vector3(to + 1.0, deepest_high, high.z), false, false)
						_drop = slope
					else:
						_scene_box(form, paint, Vector3(from, low.y, low.z), Vector3(to, high.y, high.z), false, false)
					return
			if near <= -34.0 and far > 30.0 and far < 34.0 + float(bay[3]):
				# The floor and the roof go on into the bay.
				_scene_box(form, paint, Vector3(from - 2.0, minf(side * far, side * (36.0 + float(bay[3]))), low.z), Vector3(to + 2.0, maxf(side * far, side * (36.0 + float(bay[3]))), high.z), false, false)
			continue
		if low.x >= from - 0.7 and high.x <= to + 0.7:
			low += deep
			high += deep
		elif low.x < to and high.x > from:
			if low.x > from or high.x < to:
				return
			var proud := maxf(34.0 - near, 0.0)
			var inner := minf(side * near, side * (near + float(bay[3]) + 1.0))
			var outer := maxf(side * near, side * (near + float(bay[3]) + 1.0))
			_scene_box(form, paint, low, Vector3(from, high.y, high.z), opens_in, false)
			_scene_box(form, paint, Vector3(from - 2.0, inner, low.z), Vector3(from + proud, outer, high.z), false, false)
			_scene_box(form, paint, Vector3(to - proud, inner, low.z), Vector3(to + 2.0, outer, high.z), false, false)
			_scene_box(form, paint, Vector3(to, low.y, low.z), high, false, opens_out)
			_scene_box(form, paint, Vector3(from, low.y, low.z) + deep, Vector3(to, high.y, high.z) + deep, false, false)
			return
	_scene_box(form, paint, low, high, opens_in, opens_out)


## Where a wall this far across starts and ends: at the line through the corner of a turn.
static func _starts(form: Form, across: float) -> float:
	return -form.more_in + across * form.lean_in


static func _ends(form: Form, across: float) -> float:
	return 170.0 + form.more_out - across * form.lean_out


func _scene_box(form: Form, paint: String, low: Vector3, high: Vector3, opens_in: bool, opens_out: bool) -> void:
	var slant := Vector2.ZERO
	if form.curve == 0.0:
		var long := high.x - low.x > 20.0
		if low.x < maxf(_starts(form, low.y), _starts(form, high.y)) - 0.01:
			if not long:
				return
			opens_in = true
		if high.x > minf(_ends(form, low.y), _ends(form, high.y)) + 0.01:
			if not long:
				return
			opens_out = true
		if opens_in:
			low.x = -form.more_in
			slant.x = form.lean_in
		if opens_out:
			high.x = 170.0 + form.more_out
			slant.y = -form.lean_out
		for across: float in [low.y, high.y]:
			if high.x + slant.y * across < low.x + slant.x * across + 0.2:
				return
	_box(_heap(form.heaps, _pictures[paint]), paint, low, high, slant, form.curve)


## Lit arrows on the outer wall of a turn. They face whoever flies up to it.
func _signs(form: Form) -> void:
	var side := -signf(form.lean_in + form.curve)
	if side == 0.0 or (form.curve != 0.0 and not form.starts_curve):
		return
	var middle := 62.0 if form.curve != 0.0 else -form.more_in
	var across := side * 30.2
	var heap := _heap(form.heaps, _pictures["arrow"])
	_box(_heap(form.heaps, _pictures["arrow_back"]), "arrow_back", Vector3(middle - 24.0, minf(across, side * 31.0), 1.0), Vector3(middle + 25.0, maxf(across, side * 31.0), 15.0), Vector2.ZERO, form.curve)
	for arrow in 3:
		var from := middle - 20.0 + 14.5 * float(arrow)
		for high: float in [5.2, -5.2]:
			_face(heap, _tints["arrow"], PackedVector3Array([
				Vector3(from, across - side * 0.15, 8.0 + high), Vector3(from + 5.0, across - side * 0.15, 8.0 + high),
				Vector3(from + 11.0, across - side * 0.15, 8.0), Vector3(from + 6.0, across - side * 0.15, 8.0)]),
				PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]), Vector3(0.0, -side, 0.0), 1.0, form.curve)


## Boxes from corner to corner, for whatever has no kind of its own.
func boxes(rows: Array, names: PackedStringArray) -> ArrayMesh:
	var heaps: Dictionary[String, Heap] = {}
	for row: Array in rows:
		_part(heaps, row, Vector3.ZERO)
	return _finish(heaps, names)


static func _other_side(row: Array) -> Array:
	var made := row.duplicate()
	if String(row[0]) == "box" or String(row[0]) == "slope":
		var low: Vector3 = row[2]
		var high: Vector3 = row[3]
		made[2] = Vector3(low.x, -high.y, low.z)
		made[3] = Vector3(high.x, -low.y, high.z)
	else:
		var at: Vector3 = row[2]
		made[2] = Vector3(at.x, -at.y, at.z)
	return made


func _heap(heaps: Dictionary[String, Heap], paint: String) -> Heap:
	if not heaps.has(paint):
		heaps[paint] = Heap.new()
	return heaps[paint]


func _part(heaps: Dictionary[String, Heap], row: Array, at: Vector3, curve: float = 0.0) -> void:
	var paint := String(row[1])
	match String(row[0]):
		"box":
			_box(_heap(heaps, _pictures[paint]), paint, _real(row[2], at), _real(row[3], at), Vector2.ZERO, curve)
		"cyl":
			_post(_heap(heaps, _pictures[paint]), paint, _real(row[2], at), float(row[3]), float(row[4]), _real(Vector3(0.0, 0.0, float(row[5])), at).z, curve)
		"art":
			if _art.has(paint):
				_model(_heap(heaps, "art:" + paint), paint, _real(row[2], at), float(row[3]), float(row[4]), curve)


## It is darker toward the floor, which shows how deep the shaft is.
func _shade(ink: Color, light: float, high: float) -> Color:
	var deep := lerpf(float(look["dim"]), 1.0, clampf((high - float(look["floor"])) / 44.0, 0.0, 1.0))
	return Color(ink.r * light * deep, ink.g * light * deep, ink.b * light * deep)


## A place in the mesh. With a curve, the mesh bends away from its start.
static func _put(place: Vector3, curve: float) -> Vector3:
	if curve == 0.0:
		return _RULES.spot(place)
	var turned := place.x * curve
	var wide := 1.0 / curve
	return Vector3(wide * (cos(turned) - 1.0) - cos(turned) * place.y, place.z, 27.0 + sin(turned) * (wide - place.y))


## Four corners, seen from the side `out` points to. The corners run round.
func _face(heap: Heap, ink: Color, corners: PackedVector3Array, turns: PackedVector2Array, out: Vector3, light: float, curve: float = 0.0) -> void:
	var from := heap.spots.size()
	var normal := Basis(Vector3.UP, -corners[0].x * curve) * (_RULES.spot(out) - _RULES.spot(Vector3.ZERO))
	for index in 4:
		heap.spots.append(_put(corners[index], curve))
		heap.normals.append(normal)
		heap.turns.append(turns[index])
		heap.shades.append(_shade(ink, light, corners[index].z))
	var one := heap.spots[from]
	var faces_out := (heap.spots[from + 1] - one).cross(heap.spots[from + 2] - one).dot(normal) < 0.0
	heap.order.append_array([from, from + 1, from + 2, from, from + 2, from + 3] if faces_out else [from, from + 2, from + 1, from, from + 3, from + 2])


## `slant` moves the two ends along with how far across a corner is. That cuts a wall to fit
## the corner of a turn.
func _box(heap: Heap, paint: String, low: Vector3, high: Vector3, slant: Vector2 = Vector2.ZERO, curve: float = 0.0) -> void:
	var tile: Vector2 = ((look["skins"] as Dictionary)[paint] as Array)[1]
	var pieces := ceili((high.x - low.x) / 12.0) if curve != 0.0 else 1
	for piece in pieces:
		var near := lerpf(low.x, high.x, float(piece) / float(pieces))
		var far := lerpf(low.x, high.x, float(piece + 1) / float(pieces))
		for side in 6:
			if (side == 2 and piece > 0) or (side == 3 and piece < pieces - 1):
				continue
			var out: Vector3 = _OUT[side]
			var corners := PackedVector3Array()
			var turns := PackedVector2Array()
			for corner: Vector2 in _CORNERS:
				var place := Vector3.ZERO
				var flat := Vector2.ZERO
				if side < 2:
					place = Vector3(corner.y, lerpf(low.y, high.y, corner.x), high.z if side == 0 else low.z)
				elif side < 4:
					place = Vector3(float(side - 2), lerpf(low.y, high.y, corner.x), lerpf(low.z, high.z, corner.y))
				else:
					place = Vector3(corner.x, low.y if side == 4 else high.y, lerpf(low.z, high.z, corner.y))
				if _drop != 0.0 and not (_level_top and place.z == high.z):
					var inner := minf(absf(low.y), absf(high.y))
					place.z -= _drop * (absf(place.y) - inner) / (high.y - low.y)
				place.x = lerpf(near + slant.x * place.y, far + slant.y * place.y, place.x)
				if side < 2:
					flat = Vector2(place.y, -place.x)
				elif side < 4:
					flat = Vector2(place.y, high.z - place.z)
				else:
					flat = Vector2(place.x, high.z - place.z)
				corners.append(place)
				turns.append(flat / tile if tile.x > 0.0 else Vector2(corner.x, 1.0 - corner.y))
			_face(heap, _tints[paint], corners, turns, out, _LIGHT[side], curve)


func _post(heap: Heap, paint: String, foot: Vector3, low: float, high: float, top: float, curve: float = 0.0) -> void:
	var tile: Vector2 = ((look["skins"] as Dictionary)[paint] as Array)[1]
	var wide := maxf(tile.x, 1.0)
	var around := maxf(roundf(TAU * maxf(low, high) / wide), 1.0)
	for index in _SIDES:
		var one := TAU * float(index) / float(_SIDES)
		var two := TAU * float(index + 1) / float(_SIDES)
		var out := Vector3(cos((one + two) * 0.5), sin((one + two) * 0.5), 0.0)
		var corners := PackedVector3Array([
			Vector3(foot.x + cos(one) * low, foot.y + sin(one) * low, foot.z), Vector3(foot.x + cos(two) * low, foot.y + sin(two) * low, foot.z),
			Vector3(foot.x + cos(two) * high, foot.y + sin(two) * high, top), Vector3(foot.x + cos(one) * high, foot.y + sin(one) * high, top)])
		var tall := (top - foot.z) / maxf(tile.y, 1.0)
		var turns := PackedVector2Array([
			Vector2(float(index) / _SIDES * around, tall), Vector2(float(index + 1) / _SIDES * around, tall),
			Vector2(float(index + 1) / _SIDES * around, 0.0), Vector2(float(index) / _SIDES * around, 0.0)])
		_face(heap, _tints[paint], corners, turns, out, 0.84 - 0.14 * out.x, curve)
		if high > 0.5:
			var lid := PackedVector3Array([corners[3], corners[2], Vector3(foot.x, foot.y, top), Vector3(foot.x, foot.y, top)])
			_face(heap, _tints[paint], lid, PackedVector2Array([Vector2(corners[3].y, corners[3].x) / wide, Vector2(corners[2].y, corners[2].x) / wide, Vector2(foot.y, foot.x) / wide, Vector2(foot.y, foot.x) / wide]), Vector3(0, 0, 1), 1.0, curve)


func _model(heap: Heap, wanted: String, foot: Vector3, size: float, turned: float, curve: float = 0.0) -> void:
	var source: Array = _art[wanted][0]
	var at := Transform3D(Basis(Vector3.UP, deg_to_rad(turned) - foot.x * curve).scaled(Vector3.ONE * size), _put(foot, curve)) * (_art[wanted][1] as Transform3D)
	var from := heap.spots.size()
	var spots: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	heap.spots.append_array(at * spots)
	var normals: PackedVector3Array = source[Mesh.ARRAY_NORMAL]
	for normal in normals:
		heap.normals.append((at.basis * normal).normalized())
	heap.turns.append_array(source[Mesh.ARRAY_TEX_UV])
	var white := PackedColorArray()
	white.resize(spots.size())
	white.fill(Color.WHITE)
	heap.shades.append_array(white)
	for index: int in source[Mesh.ARRAY_INDEX]:
		heap.order.append(from + index)


func _finish(heaps: Dictionary[String, Heap], names: PackedStringArray) -> ArrayMesh:
	var made := ArrayMesh.new()
	for paint: String in heaps:
		var heap := heaps[paint]
		var rows := []
		rows.resize(Mesh.ARRAY_MAX)
		rows[Mesh.ARRAY_VERTEX] = heap.spots
		rows[Mesh.ARRAY_NORMAL] = heap.normals
		rows[Mesh.ARRAY_TEX_UV] = heap.turns
		rows[Mesh.ARRAY_COLOR] = heap.shades
		rows[Mesh.ARRAY_INDEX] = heap.order
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, rows)
		made.surface_set_material(made.get_surface_count() - 1, skins.get(paint))
		names.append(paint)
	return made
