extends Node3D

## The second storey of an estate house: one big room over the front room, and a hall beside
## both with the stairs in it. The walls and floors are made here, with the same pictures and
## the same names as the walls downstairs, so wallpaper and windows work on them too. The
## stairs and the trim come from tools/estate_rooms.

const LIFT := 15.5
## The middle of each way through to the stairs, on the front room's left-hand wall.
const ARCH := Vector3(-19.0, 0.0, 3.0)
const UP_ARCH := Vector3(-19.0, LIFT, 21.0)
const _HALF := 4.0
const _TALL := 14.0
const _ROOM: PackedVector2Array = [
	Vector2(-19, 26), Vector2(7, 26), Vector2(10, 25), Vector2(14, 22), Vector2(16, 17), Vector2(16, 7),
	Vector2(13.7, 1.8), Vector2(10, -1), Vector2(7, -2), Vector2(-19, -2), Vector2(-19, 26),
]
const _HALL: PackedVector2Array = [Vector2(-32, 30), Vector2(-20, 30), Vector2(-20, -2), Vector2(-32, -2), Vector2(-32, 30)]
## The window holes: which one, its middle along the floor, and the way into the room. They
## follow on from the six downstairs in house_furniture.gd.
const _ROOM_HOLES: Array[Array] = [
	["g", Vector2(1, -2)], ["h", Vector2(-11, -2)], ["i", Vector2(16, 12)],
	["j", Vector2(-1, 26)], ["k", Vector2(-11, 26)], ["l", Vector2(-19, 7)],
]
const _HALL_HOLES: Array[Array] = [["m", Vector2(-26, 30)]]
## Strips of wall: the name, how high it starts and ends, and the picture's size on it.
const _STRIPS: Array[Array] = [
	["bottom", 0.0, 2.5, 0.1667], ["middle_border", 2.5, 4.5, 0.542],
	["middle", 4.5, 12.2, 0.542], ["top", 12.2, 14.0, 0.2132],
]
const _SILL := 3.0
const _HEAD := 8.0
const _STAIR_FOOT := 2.0
const _STAIR_TOP := 24.0
const _FENCE := 3.6

## What belongs to the upper floor only, and what is the upper half of the hall.
var room: Node3D
var hall: Node3D
## The way through is closed to furniture while the owner decorates.
var gates: StaticBody3D
var _made: Dictionary = {}


static func is_up(at: Vector3) -> bool:
	return at.y > LIFT - 3.0


## Whether something hung here would cover a window upstairs.
static func on_window(at: Vector3) -> bool:
	if not is_up(at) or at.y - LIFT > _HEAD + 2.0:
		return false
	for hole: Array in _ROOM_HOLES:
		if Vector2(at.x, at.z).distance_to(hole[1]) < 6.0:
			return true
	return false


func build(scene: Node) -> void:
	name = "Upstairs"
	_cut(scene)
	room = _branch("UpRoom")
	hall = _branch("UpHall")
	var low := _branch("LowHall")
	var gap := [[Vector2(-20, ARCH.z), _HALF]]
	var up_gap := [[Vector2(-20, UP_ARCH.z), _HALF]]
	_walls(low, "low", _HALL, 0.0, [], gap)
	_walls(hall, "high", _HALL, LIFT, _HALL_HOLES, up_gap)
	_walls(room, "up", _ROOM, LIFT, _ROOM_HOLES, [[Vector2(-19, UP_ARCH.z), _HALF]])
	_slab(low, "floor_hall", [[Vector2(-32, -2), Vector2(-20, -2), Vector2(-20, 30), Vector2(-32, 30)], _sill(ARCH.z)], 0.0, true)
	_slab(hall, "floor_landing", [
		[Vector2(-26, 16), Vector2(-20, 16), Vector2(-20, 30), Vector2(-26, 30)],
		[Vector2(-32, 24), Vector2(-26, 24), Vector2(-26, 30), Vector2(-32, 30)],
	], LIFT, true)
	_slab(hall, "ceiling_landing", [[Vector2(-26, 16), Vector2(-20, 16), Vector2(-20, 30), Vector2(-26, 30)]], _TALL, false)
	_slab(hall, "ceiling_hall", [[Vector2(-32, -2), Vector2(-20, -2), Vector2(-20, 30), Vector2(-32, 30)]], LIFT + _TALL, false)
	var wide: Array = []
	for corner in _ROOM.size() - 1:
		wide.append(_ROOM[corner])
	_slab(room, "floor_up", [wide, _sill(UP_ARCH.z)], LIFT, true)
	_slab(room, "ceiling_up", [wide], LIFT + _TALL, false)
	_solids()


func _branch(called: String) -> Node3D:
	var branch := Node3D.new()
	branch.name = called
	add_child(branch)
	return branch


## The floor in the thickness of the wall.
func _sill(z: float) -> Array:
	return [Vector2(-20, z - 3.1), Vector2(-19, z - 3.1), Vector2(-19, z + 3.1), Vector2(-20, z + 3.1)]


func _piece(under: Node3D, called: String, made: SurfaceTool) -> void:
	var piece := MeshInstance3D.new()
	piece.name = called
	piece.mesh = made.commit()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	piece.mesh.surface_set_material(0, paint)
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Windows are seated in the house model's own space, which has z up.
	piece.basis = Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	under.add_child(piece)


func _start() -> SurfaceTool:
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	return made


func _point(made: SurfaceTool, at: Vector3, facing: Vector3, uv: Vector2) -> void:
	made.set_uv(uv)
	made.set_normal(Vector3(facing.x, -facing.z, facing.y))
	made.add_vertex(Vector3(at.x, -at.z, at.y))


## Walls along a path with the room on its right-hand side, in four strips from floor to
## ceiling. Window holes get their own plug in each strip they cross.
func _walls(under: Node3D, tag: String, path: PackedVector2Array, base: float, holes: Array, gaps: Array) -> void:
	for strip: Array in _STRIPS:
		var kind := String(strip[0])
		var low: float = strip[1]
		var high: float = strip[2]
		var scale: float = strip[3]
		var made := _start()
		var gone := 0.0
		for index in path.size() - 1:
			var a := path[index]
			var b := path[index + 1]
			var far := a.distance_to(b)
			var way := (b - a) / far
			var facing := Vector3(way.y, 0.0, -way.x)
			var cuts: Array = []
			for gap: Array in gaps:
				if _on(gap[0], a, b):
					cuts.append([a.distance_to(gap[0]) - float(gap[1]), a.distance_to(gap[0]) + float(gap[1]), low, high, ""])
			for hole: Array in holes:
				if _on(hole[1], a, b) and kind.begins_with("middle"):
					var middle := a.distance_to(hole[1])
					cuts.append([middle - 4.0, middle + 4.0, maxf(low, _SILL), minf(high, _HEAD), String(hole[0])])
			cuts.sort_custom(func(one: Array, two: Array) -> bool: return float(one[0]) < float(two[0]))
			var at := 0.0
			for cut: Array in cuts + [[far, far, 0.0, 0.0, ""]]:
				_face(made, a, way, at, float(cut[0]), low, high, base, facing, strip, gone)
				if float(cut[1]) > float(cut[0]):
					_face(made, a, way, float(cut[0]), float(cut[1]), low, float(cut[2]), base, facing, strip, gone)
					_face(made, a, way, float(cut[0]), float(cut[1]), float(cut[3]), high, base, facing, strip, gone)
					if String(cut[4]) != "":
						var plug := _start()
						_face(plug, a, way, float(cut[0]), float(cut[1]), float(cut[2]), float(cut[3]), base, facing, strip, gone)
						_piece(under, "windowcut_" + String(cut[4]) + ("_border" if kind == "middle_border" else ""), plug)
				at = float(cut[1])
			gone += far
		_piece(under, "wall_" + tag + "_" + kind, made)


func _on(spot: Vector2, a: Vector2, b: Vector2) -> bool:
	return absf(a.distance_to(spot) + spot.distance_to(b) - a.distance_to(b)) < 0.01


func _face(made: SurfaceTool, a: Vector2, way: Vector2, from: float, to: float, low: float, high: float, base: float, facing: Vector3, strip: Array, gone: float) -> void:
	if to - from < 0.01 or high - low < 0.01:
		return
	var corners: Array[Vector2] = [Vector2(from, low), Vector2(to, high), Vector2(from, high), Vector2(from, low), Vector2(to, low), Vector2(to, high)]
	for corner in corners:
		var spot := a + way * corner.x
		var tall := inverse_lerp(float(strip[2]), float(strip[1]), corner.y)
		if String(strip[0]) == "middle":
			tall = (8.48 - corner.y) * 0.504
		_point(made, Vector3(spot.x, base + corner.y, spot.y), facing, Vector2((gone + corner.x) * float(strip[3]), tall))


func _slab(under: Node3D, called: String, shapes: Array, high: float, up: bool) -> void:
	var made := _start()
	for shape: Array in shapes:
		var outline := PackedVector2Array(shape)
		var order := Geometry2D.triangulate_polygon(outline)
		for index in range(0, order.size(), 3):
			var three: Array[Vector2] = [outline[order[index]], outline[order[index + 1]], outline[order[index + 2]]]
			var turn := (three[1] - three[0]).cross(three[2] - three[0])
			if (turn > 0.0) != up:
				three.reverse()
			for spot in three:
				_point(made, Vector3(spot.x, high, spot.y), Vector3.UP if up else Vector3.DOWN, Vector2(spot.x * 0.191, spot.y * -0.166))
	_piece(under, called, made)


## Takes the wall out from behind the downstairs archway.
func _cut(scene: Node) -> void:
	var geometry := scene.get_node_or_null("Geometry")
	if geometry == null:
		return
	for node in geometry.find_children("wall_side_*", "MeshInstance3D", true, false):
		var wall := node as MeshInstance3D
		if wall.mesh == null or not _open_wall(wall):
			continue
		var bodies := 0
		for child in wall.get_children():
			if child is CollisionObject3D:
				wall.remove_child(child)
				child.free()
				bodies += 1
		if bodies > 0:
			wall.create_trimesh_collision()
			for shape in wall.find_children("*", "CollisionShape3D", true, false):
				var solid := (shape as CollisionShape3D).shape as ConcavePolygonShape3D
				if solid != null:
					solid.backface_collision = true


func _open_wall(wall: MeshInstance3D) -> bool:
	var source := MeshDataTool.new()
	var whole := SurfaceTool.new()
	whole.create_from(wall.mesh, 0)
	source.create_from_surface(whole.commit(), 0)
	var made := _start()
	var changed := false
	for face in source.get_face_count():
		var corners: Array[Array] = []
		var flat := true
		for side in 3:
			var at := source.get_face_vertex(face, side)
			var spot := wall.global_transform * source.get_vertex(at)
			flat = flat and absf(spot.x - ARCH.x) < 0.1
			corners.append([spot, source.get_vertex(at), source.get_vertex_normal(at), source.get_vertex_uv(at), source.get_vertex_color(at)])
		var pieces: Array = [corners]
		if flat:
			pieces = [_keep(corners, ARCH.z - _HALF, -1.0), _keep(corners, ARCH.z + _HALF, 1.0)]
			changed = true
		for piece: Array in pieces:
			for index in range(1, piece.size() - 1):
				for corner: Array in [piece[0], piece[index], piece[index + 1]]:
					made.set_normal(corner[2])
					made.set_uv(corner[3])
					made.set_color(corner[4])
					made.add_vertex(corner[1])
	if not changed:
		return false
	var paint := wall.mesh.surface_get_material(0)
	wall.mesh = made.commit()
	wall.mesh.surface_set_material(0, paint)
	return true


## The part of a wall piece on one side of a line across the floor.
func _keep(corners: Array, line: float, way: float) -> Array:
	var kept: Array = []
	for index in corners.size():
		var one: Array = corners[index]
		var two: Array = corners[(index + 1) % corners.size()]
		var a := ((one[0] as Vector3).z - line) * way
		var b := ((two[0] as Vector3).z - line) * way
		if a >= 0.0:
			kept.append(one)
		if (a > 0.0 and b < 0.0) or (a < 0.0 and b > 0.0):
			var part := a / (a - b)
			var between: Array = []
			for at in 5:
				between.append(lerp(one[at], two[at], part))
			kept.append(between)
	return kept


## What Toons walk on and bump into. The steps are a smooth ramp underfoot.
func _solids() -> void:
	var low := PackedVector3Array()
	_loop(low, _HALL, 0.0, 2.0 * _TALL + 1.5, [[Vector2(-20, ARCH.z), 0.0], [Vector2(-20, UP_ARCH.z), LIFT]])
	_quad(low, Vector3(-32, 0, -2), Vector3(-19, 0, -2), Vector3(-19, 0, 30), Vector3(-32, 0, 30))
	_quad(low, Vector3(-32, 0, _STAIR_FOOT), Vector3(-26, 0, _STAIR_FOOT), Vector3(-26, LIFT, _STAIR_TOP), Vector3(-32, LIFT, _STAIR_TOP))
	# Beside the stairs: a wall up to the railing, and the back of the cupboard under them.
	_quad(low, Vector3(-26, 0, _STAIR_FOOT), Vector3(-26, _FENCE, _STAIR_FOOT), Vector3(-26, LIFT + _FENCE, _STAIR_TOP), Vector3(-26, 0, _STAIR_TOP))
	_quad(low, Vector3(-32, 0, 24), Vector3(-26, 0, 24), Vector3(-26, _TALL, 24), Vector3(-32, _TALL, 24))
	_jambs(low, ARCH)
	_body("LowSolid", get_node("LowHall") as Node3D, low)
	var landing := PackedVector3Array()
	_quad(landing, Vector3(-26, LIFT, 16), Vector3(-19, LIFT, 16), Vector3(-19, LIFT, 30), Vector3(-26, LIFT, 30))
	_quad(landing, Vector3(-32, LIFT, 24), Vector3(-26, LIFT, 24), Vector3(-26, LIFT, 30), Vector3(-32, LIFT, 30))
	_quad(landing, Vector3(-26, _TALL, 16), Vector3(-20, _TALL, 16), Vector3(-20, LIFT + _FENCE, 16), Vector3(-26, LIFT + _FENCE, 16))
	_quad(landing, Vector3(-26, _TALL, 16), Vector3(-20, _TALL, 16), Vector3(-20, _TALL, 30), Vector3(-26, _TALL, 30))
	_body("LandingSolid", hall, landing)
	var up := PackedVector3Array()
	_loop(up, _ROOM, LIFT, _TALL, [[Vector2(-19, UP_ARCH.z), LIFT]])
	var outline := PackedVector2Array(_ROOM.slice(0, _ROOM.size() - 1))
	for high: float in [LIFT, LIFT + _TALL]:
		for index in Geometry2D.triangulate_polygon(outline):
			up.append(Vector3(outline[index].x, high, outline[index].y))
	_jambs(up, UP_ARCH)
	_body("UpSolid", room, up)
	gates = StaticBody3D.new()
	gates.name = "FurnitureGate"
	gates.collision_layer = 0
	gates.collision_mask = 0
	for arch: Vector3 in [ARCH, UP_ARCH]:
		var shape := CollisionShape3D.new()
		var block := BoxShape3D.new()
		block.size = Vector3(1.0, _TALL, _HALF * 2.0)
		shape.shape = block
		shape.position = arch + Vector3(-0.55, _TALL * 0.5, 0.0)
		gates.add_child(shape)
	add_child(gates)


## Walls with a doorway six feet wide and ten tall left open.
func _loop(faces: PackedVector3Array, path: PackedVector2Array, base: float, tall: float, doors: Array) -> void:
	for index in path.size() - 1:
		var a := path[index]
		var b := path[index + 1]
		var here := doors.filter(func(door: Array) -> bool: return _on(door[0], a, b))
		here.sort_custom(func(one: Array, two: Array) -> bool: return a.distance_to(one[0]) < a.distance_to(two[0]))
		var way := (b - a).normalized()
		var at := a
		for door: Array in here:
			var start: Vector2 = (door[0] as Vector2) - way * 3.0
			var end: Vector2 = (door[0] as Vector2) + way * 3.0
			_wall(faces, at, start, base, base + tall)
			_wall(faces, start, end, base, float(door[1]))
			_wall(faces, start, end, float(door[1]) + 9.8, base + tall)
			at = end
		_wall(faces, at, b, base, base + tall)


func _wall(faces: PackedVector3Array, a: Vector2, b: Vector2, low: float, high: float) -> void:
	if high - low > 0.01 and a.distance_to(b) > 0.01:
		_quad(faces, Vector3(a.x, low, a.y), Vector3(b.x, low, b.y), Vector3(b.x, high, b.y), Vector3(a.x, high, a.y))


## The sides and the top of a way through.
func _jambs(faces: PackedVector3Array, arch: Vector3) -> void:
	for side: float in [-3.0, 3.0]:
		_wall(faces, Vector2(-20, arch.z + side), Vector2(-19, arch.z + side), arch.y, arch.y + 9.8)
		_wall(faces, Vector2(-19, arch.z + side), Vector2(-19, arch.z + side * 4.0 / 3.0), arch.y, arch.y + _TALL)
	_quad(faces, Vector3(-20, arch.y + 9.8, arch.z - 3), Vector3(-19, arch.y + 9.8, arch.z - 3), Vector3(-19, arch.y + 9.8, arch.z + 3), Vector3(-20, arch.y + 9.8, arch.z + 3))
	_wall(faces, Vector2(-19, arch.z - 3), Vector2(-19, arch.z + 3), arch.y + 9.8, arch.y + _TALL)


func _quad(faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for corner: Vector3 in [a, b, c, a, c, d]:
		faces.append(corner)


func _body(called: String, under: Node3D, faces: PackedVector3Array) -> void:
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	var held := CollisionShape3D.new()
	held.shape = shape
	var body := StaticBody3D.new()
	body.name = called
	body.collision_mask = 0
	body.add_child(held)
	under.add_child(body)


## The trim is the house's own look, so it changes when the owner moves house.
func dress(parts: Dictionary) -> void:
	for called: String in _made:
		(_made[called] as Node).free()
	_made.clear()
	for called: String in parts:
		var under := room if called in ["Trim", "Over", "Shade"] else get_node("LowHall") as Node3D
		under.add_child(parts[called] as Node)
		_made[called] = parts[called]


## Downstairs is decorated with the upper floor lifted off, and upstairs with only the
## ceiling gone. `floor_on_view` is -1 when nobody is decorating.
func show_floor(floor_on_view: int) -> void:
	room.visible = floor_on_view != 0
	hall.visible = floor_on_view != 0
	gates.collision_layer = 0 if floor_on_view < 0 else 1
	for called: String in ["ceiling_up", "ceiling_hall"]:
		var above := find_child(called, true, false) as Node3D
		if above != null:
			above.visible = floor_on_view < 0
	if _made.has("Over"):
		(_made["Over"] as Node3D).visible = floor_on_view < 0


## The solids of the floor that is not being decorated. Nothing is measured against those.
func other_solids(floor_on_view: int) -> Array[RID]:
	var found: Array[RID] = []
	for called: String in (["UpSolid", "LandingSolid"] if floor_on_view == 0 else ["LowSolid"]):
		found.append((find_child(called, true, false) as CollisionObject3D).get_rid())
	return found
