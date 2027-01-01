extends RefCounted
## Many flat pieces of one material, gathered up and drawn as one mesh. Trial and Error's rooms
## are made of these, so that a whole floor costs a handful of draw calls.

var verts := PackedVector3Array()
var marks := PackedVector2Array()
var inks := PackedColorArray()


## Corners go round from the top left. `low` is the ink of the last two.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, part: Rect2, ink: Color, low: Color) -> void:
	verts.append_array(PackedVector3Array([a, b, c, a, c, d]))
	var far := part.end
	marks.append_array(PackedVector2Array([part.position, Vector2(far.x, part.position.y), far, part.position, far, Vector2(part.position.x, far.y)]))
	inks.append_array(PackedColorArray([ink, ink, low, ink, low, low]))


## A flat piece of one color on the floor or standing up.
func plain(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ink: Color) -> void:
	quad(a, b, c, d, Rect2(), ink, ink)


## A straight stripe on the floor.
func bar(a: Vector2, b: Vector2, wide: float, y: float, ink: Color) -> void:
	var along := (b - a).normalized() * wide * 0.5
	var out := Vector2(-along.y, along.x)
	plain(Vector3(a.x + out.x, y, a.y + out.y), Vector3(b.x + out.x, y, b.y + out.y), Vector3(b.x - out.x, y, b.y - out.y), Vector3(a.x - out.x, y, a.y - out.y), ink)


## The outline of a box on the floor.
func frame(low: Vector2, high: Vector2, wide: float, y: float, ink: Color) -> void:
	bar(low, Vector2(high.x, low.y), wide, y, ink)
	bar(Vector2(high.x, low.y), high, wide, y, ink)
	bar(high, Vector2(low.x, high.y), wide, y, ink)
	bar(Vector2(low.x, high.y), low, wide, y, ink)


## A ring on the floor, or part of one.
func ring(at: Vector2, inner: float, outer: float, y: float, ink: Color, from: float = 0.0, to: float = TAU, steps: int = 64) -> void:
	soft_ring(at, inner, outer, y, ink, ink, from, to, steps)


func soft_ring(at: Vector2, inner: float, outer: float, y: float, near: Color, edge: Color, from: float = 0.0, to: float = TAU, steps: int = 64) -> void:
	var count := maxi(1, int(float(steps) * (to - from) / TAU))
	for index: int in count:
		var p := Vector2.from_angle(lerpf(from, to, float(index) / count))
		var q := Vector2.from_angle(lerpf(from, to, float(index + 1) / count))
		quad(_on(at + p * outer, y), _on(at + q * outer, y), _on(at + q * inner, y), _on(at + p * inner, y), Rect2(), edge, near)


func _on(at: Vector2, y: float) -> Vector3:
	return Vector3(at.x, y, at.y)


## A standing can, or a cone when its top is another size. Its near side is the lightest.
func can(at: Vector3, low: float, top: float, tall: float, ink: Color, steps: int = 20) -> void:
	for index: int in steps:
		var p := Vector2.from_angle(TAU * index / steps)
		var q := Vector2.from_angle(TAU * (index + 1) / steps)
		var shade := Color(ink * (0.72 + 0.28 * (p.y * 0.5 + 0.5)), ink.a)
		plain(at + Vector3(p.x * top, tall, p.y * top), at + Vector3(q.x * top, tall, q.y * top), at + Vector3(q.x * low, 0.0, q.y * low), at + Vector3(p.x * low, 0.0, p.y * low), shade)
		plain(at + Vector3(0.0, tall, 0.0), at + Vector3(p.x * top, tall, p.y * top), at + Vector3(q.x * top, tall, q.y * top), at + Vector3(0.0, tall, 0.0), ink)


func ball(at: Vector3, size: Vector3, ink: Color, steps: int = 12) -> void:
	var rows := maxi(steps / 2, 3)
	for row: int in rows:
		var high := PI * row / rows
		var low := PI * (row + 1) / rows
		for index: int in steps:
			var p := TAU * index / steps
			var q := TAU * (index + 1) / steps
			var shade := Color(ink * (0.78 + 0.22 * cos(high)), ink.a)
			plain(at + _round(high, p) * size, at + _round(high, q) * size, at + _round(low, q) * size, at + _round(low, p) * size, shade)


func _round(down: float, across: float) -> Vector3:
	return Vector3(sin(down) * cos(across), cos(down), sin(down) * sin(across))


func show_in(parent: Node3D, paint: Material) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = mesh(paint)
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(made)
	return made


func mesh(paint: Material) -> ArrayMesh:
	var made := ArrayMesh.new()
	if verts.is_empty():
		return made
	var rows := []
	rows.resize(Mesh.ARRAY_MAX)
	rows[Mesh.ARRAY_VERTEX] = verts
	rows[Mesh.ARRAY_TEX_UV] = marks
	rows[Mesh.ARRAY_COLOR] = inks
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, rows)
	made.surface_set_material(0, paint)
	return made
