extends RefCounted

## The meshes a firework is drawn with. Each spark is one quad that only carries which way
## it flies; the shaders beside this do the moving. Every mesh is made once and kept.

const _DIGITS: Dictionary[String, PackedStringArray] = {
	"0": ["111", "101", "101", "101", "111"],
	"1": ["010", "110", "010", "010", "111"],
	"2": ["111", "001", "111", "100", "111"],
	"3": ["111", "001", "111", "001", "111"],
	"4": ["101", "101", "111", "001", "001"],
	"5": ["111", "100", "111", "001", "111"],
	"6": ["111", "100", "111", "101", "111"],
	"7": ["111", "001", "010", "010", "010"],
	"8": ["111", "101", "111", "101", "111"],
	"9": ["111", "101", "111", "001", "111"],
}

static var _made: Dictionary[String, ArrayMesh] = {}


## "ball", "wide", "ring", "crown", "comet", "stars", a picture, or a number to spell out.
static func mesh(shape: String) -> ArrayMesh:
	if _made.has(shape):
		return _made[shape]
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(shape)
	var ways := PackedVector3Array()
	var notes := PackedColorArray()
	match shape:
		"ball":
			_ball(ways, notes, dice, 96, 0.9)
		"wide":
			_ball(ways, notes, dice, 150, 0.8)
		"ring":
			for index: int in 64:
				var turn := TAU * float(index) / 64.0
				_add(ways, notes, dice, Vector3(cos(turn), sin(turn), 0.0) * dice.randf_range(0.96, 1.04), 0.2)
		"crown":
			for index: int in 110:
				var way := _any_way(dice)
				way.y = absf(way.y) * 0.7 + 0.25
				_add(ways, notes, dice, way * dice.randf_range(0.7, 1.0), 0.5)
		"comet":
			for index: int in 60:
				ways.append(_any_way(dice))
				notes.append(Color(float(index) / 60.0, 0.0, dice.randf(), dice.randf_range(0.5, 1.0)))
			ways.append(Vector3.ZERO)
			notes.append(Color(0.0, 1.0, 0.5, 2.6))
		"stars":
			for index: int in 260:
				var way := _any_way(dice)
				way.y = absf(way.y) + 0.04
				ways.append(way.normalized())
				notes.append(Color(dice.randf(), pow(dice.randf(), 3.0), 0.0, 1.0))
		_:
			for spot: Vector2 in _picture(shape):
				_add(ways, notes, dice, Vector3(spot.x, spot.y, dice.randf_range(-0.05, 0.05)), 0.15)
	_made[shape] = _quads(ways, notes)
	return _made[shape]


static func _add(ways: PackedVector3Array, notes: PackedColorArray, dice: RandomNumberGenerator, way: Vector3, mixed: float) -> void:
	ways.append(way)
	notes.append(Color(dice.randf(), dice.randf_range(0.72, 1.0), dice.randf() * mixed, dice.randf_range(0.7, 1.15)))


static func _ball(ways: PackedVector3Array, notes: PackedColorArray, dice: RandomNumberGenerator, count: int, inner: float) -> void:
	# Even steps around a ball look round from every side. Random ones clump.
	for index: int in count:
		var up := 1.0 - 2.0 * (float(index) + 0.5) / float(count)
		var turn := float(index) * PI * (3.0 - sqrt(5.0))
		var flat := sqrt(1.0 - up * up)
		_add(ways, notes, dice, Vector3(cos(turn) * flat, up, sin(turn) * flat) * dice.randf_range(inner, 1.0), 0.35)


static func _any_way(dice: RandomNumberGenerator) -> Vector3:
	var up := dice.randf_range(-1.0, 1.0)
	var turn := dice.randf() * TAU
	var flat := sqrt(1.0 - up * up)
	return Vector3(cos(turn) * flat, up, sin(turn) * flat)


## Points along the lines of a picture, about one across in each direction.
static func _picture(shape: String) -> PackedVector2Array:
	var found := PackedVector2Array()
	match shape:
		"star":
			var corners := PackedVector2Array()
			for index: int in 11:
				var turn := PI / 2.0 + TAU * float(index) / 10.0
				corners.append(Vector2.from_angle(turn) * (1.0 if index % 2 == 0 else 0.42))
			_line(found, corners, 0.075)
		"flower":
			for index: int in 90:
				var turn := TAU * float(index) / 90.0
				found.append(Vector2(0.0, 0.25) + Vector2.from_angle(turn) * (0.42 + 0.3 * absf(cos(turn * 2.5))))
			_arc(found, Vector2(0.0, 0.25), 0.2, 16)
			_line(found, [Vector2(0.0, -0.3), Vector2(0.03, -0.65), Vector2(0.0, -1.0)], 0.07)
			_line(found, [Vector2(0.02, -0.75), Vector2(0.38, -0.5), Vector2(0.02, -0.85)], 0.08)
		"note":
			_line(found, [Vector2(-0.4, -0.65), Vector2(-0.4, 0.7), Vector2(0.55, 0.95), Vector2(0.55, -0.4)], 0.07)
			_line(found, [Vector2(-0.4, 0.45), Vector2(0.55, 0.7)], 0.07)
			_arc(found, Vector2(-0.6, -0.68), 0.21, 20)
			_arc(found, Vector2(0.35, -0.43), 0.21, 20)
		"snowflake":
			for arm: int in 6:
				var way := Vector2.from_angle(PI / 2.0 + TAU * float(arm) / 6.0)
				_line(found, [Vector2.ZERO, way], 0.075)
				for lean: float in [-0.9, 0.9]:
					_line(found, [way * 0.55, way * 0.55 + way.rotated(lean) * 0.3], 0.08)
		"icecream":
			_line(found, [Vector2(-0.45, 0.05), Vector2(0.0, -1.0), Vector2(0.45, 0.05), Vector2(-0.45, 0.05)], 0.07)
			_line(found, [Vector2(-0.2, 0.0), Vector2(0.18, -0.55)], 0.09)
			_line(found, [Vector2(0.2, 0.0), Vector2(-0.18, -0.55)], 0.09)
			for index: int in 28:
				found.append(Vector2(0.0, 0.1) + Vector2.from_angle(PI * float(index) / 27.0) * Vector2(0.5, 0.65))
			_arc(found, Vector2(0.0, 0.88), 0.11, 9)
		_:
			var wide := float(shape.length()) * 4.0 - 1.0
			for place: int in shape.length():
				var rows: PackedStringArray = _DIGITS.get(shape[place], PackedStringArray())
				for row: int in rows.size():
					for column: int in 3:
						if rows[row][column] != "1":
							continue
						var at := Vector2(float(place * 4 + column) - wide / 2.0 + 0.5, 2.0 - float(row)) / 5.0
						for spot: int in 9:
							found.append(at + Vector2(float(spot % 3) - 1.0, float(int(float(spot) / 3.0)) - 1.0) / 15.0)
	return found


static func _line(found: PackedVector2Array, corners: PackedVector2Array, gap: float) -> void:
	for index: int in corners.size() - 1:
		var steps := maxi(int(corners[index].distance_to(corners[index + 1]) / gap), 1)
		for step: int in steps + 1:
			found.append(corners[index].lerp(corners[index + 1], float(step) / float(steps)))


static func _arc(found: PackedVector2Array, middle: Vector2, wide: float, count: int) -> void:
	for index: int in count:
		found.append(middle + Vector2.from_angle(TAU * float(index) / float(count)) * wide)


static func _quads(ways: PackedVector3Array, notes: PackedColorArray) -> ArrayMesh:
	var spots := PackedVector3Array()
	var colors := PackedColorArray()
	var corners := PackedVector2Array()
	var order := PackedInt32Array()
	for index: int in ways.size():
		var from := spots.size()
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			spots.append(ways[index])
			colors.append(notes[index])
			corners.append(corner)
		order.append_array([from, from + 1, from + 2, from, from + 2, from + 3])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = corners
	arrays[Mesh.ARRAY_INDEX] = order
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	# The shaders move every spark far from where the mesh says it is.
	made.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	return made
