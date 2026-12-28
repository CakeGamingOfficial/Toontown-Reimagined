extends RefCounted

## What the Gemstone Mint keeps on its shelves and crates, where the other Mints keep
## coins, bills and gold. Every room has its own gem, and every gem has its own cut.

## Name, color, and how many sides the cut has.
const GEMS: Array = [
	["RUBY", Color(1.0, 0.16, 0.22), 6],
	["SAPPHIRE", Color(0.25, 0.45, 1.0), 24],
	["EMERALD", Color(0.15, 0.9, 0.4), 4],
	["TOPAZ", Color(1.0, 0.78, 0.15), 3],
	["AMETHYST", Color(0.72, 0.35, 1.0), 5],
	["DIAMOND", Color(0.86, 0.95, 1.0), 8],
	["PERIDOT", Color(0.72, 0.95, 0.2), 7],
]
const _STEEL := Color(0.36, 0.39, 0.5)
const _TRIM := Color(0.85, 0.7, 0.32)

static var _made: Dictionary[String, ArrayMesh] = {}


## A shelf, a crate or a pile, the same size as the gold ones. {} kinds give null.
static func make(kind: String, room: int) -> Node3D:
	var gem: Array = GEMS[posmod(room, GEMS.size())]
	var key := "%s:%s" % [kind, gem[0]]
	if not _made.has(key):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var dice := RandomNumberGenerator.new()
		dice.seed = hash(key)
		if kind == "mintShelf":
			_shelf(tool, dice, gem)
		elif kind == "mintProductPallet":
			_pallet(tool, dice, gem)
		elif kind == "mintProduct":
			_pile(tool, dice, gem, Vector3.ZERO, Vector2(2.7, 1.8), 1.15)
		else:
			return null
		_made[key] = tool.commit()
	var mesh := MeshInstance3D.new()
	mesh.mesh = _made[key]
	mesh.material_override = paint(Color.WHITE, 0.0)
	return mesh


static func paint(color: Color, glow := 0.45) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = color
	made.vertex_color_use_as_albedo = true
	made.roughness = 0.15
	made.metallic_specular = 0.8
	if glow > 0.0:
		made.emission_enabled = true
		made.emission = color
		made.emission_energy_multiplier = glow
	return made


## A cut stone standing on its edge. `sides` gives the cut and Z goes through it.
static func cut(sides: int, wide: float, deep: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	stone(tool, sides, wide, deep, Transform3D.IDENTITY, Color.WHITE)
	return tool.commit()


static func stone(tool: SurfaceTool, sides: int, wide: float, deep: float, at: Transform3D, color: Color) -> void:
	var turn := PI * 0.25 if sides == 4 else PI * 0.5
	for way: float in [-1.0, 1.0]:
		var middle := Vector3(0.0, 0.0, way * deep)
		for index: int in sides:
			var a := turn + TAU * index / sides
			var b := turn + TAU * (index + 1) / sides
			var low := Vector3(cos(a), sin(a), 0.0) * wide
			var next := Vector3(cos(b), sin(b), 0.0) * wide
			var top := low * 0.62 + middle
			var top_next := next * 0.62 + middle
			# The cut shows as lighter and darker faces.
			var shade := 0.72 + 0.28 * absf(sin(a * 1.5 + way))
			tool.set_color(Color(color.r * shade, color.g * shade, color.b * shade))
			for row: Array in [[low, next, top_next], [low, top_next, top], [top, top_next, middle]]:
				var one: Vector3 = row[0]
				var normal := ((row[1] as Vector3) - one).cross((row[2] as Vector3) - one).normalized()
				tool.set_normal(at.basis.orthonormalized() * (normal if way > 0.0 else -normal))
				for pick: int in ([0, 2, 1] if way > 0.0 else [0, 1, 2]):
					tool.add_vertex(at * (row[pick] as Vector3))


static func _box(tool: SurfaceTool, size: Vector3, at: Vector3, color: Color) -> void:
	var half := size * 0.5
	for face: Array in [[Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.LEFT, Vector3.FORWARD, Vector3.UP], [Vector3.UP, Vector3.RIGHT, Vector3.FORWARD], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK], [Vector3.BACK, Vector3.LEFT, Vector3.UP], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP]]:
		var out: Vector3 = face[0]
		var side: Vector3 = (face[1] as Vector3) * half
		var up: Vector3 = (face[2] as Vector3) * half
		var corners: Array[Vector3] = [out * half - side - up, out * half - side + up, out * half + side + up, out * half + side - up]
		if (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(out) > 0.0:
			corners.reverse()
		var shade := 1.0 if out.y > 0.5 else (0.82 if absf(out.z) > 0.5 else 0.68)
		tool.set_color(Color(color.r * shade, color.g * shade, color.b * shade))
		tool.set_normal(out)
		for pick: int in [0, 1, 2, 0, 2, 3]:
			tool.add_vertex(at + corners[pick])


## Loose gems, fewer in each layer.
static func _pile(tool: SurfaceTool, dice: RandomNumberGenerator, gem: Array, at: Vector3, half: Vector2, size: float) -> void:
	for layer: int in 3:
		var shrink := 1.0 - layer * 0.33
		var across := maxi(1, roundi(half.x * 2.0 * shrink / (size * 1.25)))
		var back := maxi(1, roundi(half.y * 2.0 * shrink / (size * 1.25)))
		for x: int in across:
			for z: int in back:
				var spot := at + Vector3(((x + 0.5) / across * 2.0 - 1.0) * half.x * shrink, size * (0.55 + layer * 0.85), ((z + 0.5) / back * 2.0 - 1.0) * half.y * shrink)
				var turn := Basis.from_euler(Vector3(dice.randf_range(-0.7, 0.7), dice.randf() * TAU, dice.randf_range(-0.7, 0.7)))
				stone(tool, int(gem[2]), size * 0.75, size * 0.5, Transform3D(turn, spot), gem[1])


## Glass-topped steel shelves with a row of big stones on each board.
static func _shelf(tool: SurfaceTool, dice: RandomNumberGenerator, gem: Array) -> void:
	for x: float in [-6.4, 6.6]:
		_box(tool, Vector3(0.5, 14.0, 4.6), Vector3(x, 7.1, -0.9), _STEEL)
	_box(tool, Vector3(13.0, 14.0, 0.3), Vector3(0.1, 7.1, -3.2), _STEEL * 0.7)
	for y: float in [2.4, 6.7, 10.6, 14.0]:
		_box(tool, Vector3(13.0, 0.3, 4.6), Vector3(0.1, y, -0.9), _STEEL)
		_box(tool, Vector3(13.0, 0.36, 0.15), Vector3(0.1, y, 1.45), _TRIM)
	for y: float in [2.55, 6.85, 10.75]:
		for index: int in 4:
			var x := -4.6 + index * 3.1
			_box(tool, Vector3(1.6, 0.7, 1.6), Vector3(x, y + 0.35, -0.6), Color(0.16, 0.17, 0.24))
			var turn := Basis(Vector3.UP, dice.randf_range(-0.4, 0.4))
			stone(tool, int(gem[2]), 1.05, 0.6, Transform3D(turn, Vector3(x, y + 1.7, -0.6)), gem[1])


## An open steel crate, heaped with gems.
static func _pallet(tool: SurfaceTool, dice: RandomNumberGenerator, gem: Array) -> void:
	_box(tool, Vector3(11.8, 0.5, 13.8), Vector3(0.0, 0.95, 0.0), Color(0.42, 0.33, 0.24))
	for x: float in [-5.0, 0.0, 5.0]:
		_box(tool, Vector3(1.2, 0.7, 13.8), Vector3(x, 0.35, 0.0), Color(0.34, 0.27, 0.2))
	for way: float in [-1.0, 1.0]:
		_box(tool, Vector3(11.2, 6.4, 0.4), Vector3(0.0, 4.4, way * 6.4), _STEEL)
		_box(tool, Vector3(0.4, 6.4, 13.0), Vector3(way * 5.4, 4.4, 0.0), _STEEL)
		_box(tool, Vector3(11.8, 0.5, 0.8), Vector3(0.0, 7.6, way * 6.4), _TRIM)
		_box(tool, Vector3(0.8, 0.5, 13.6), Vector3(way * 5.4, 7.6, 0.0), _TRIM)
	_box(tool, Vector3(10.6, 0.2, 12.6), Vector3(0.0, 6.4, 0.0), (gem[1] as Color).darkened(0.5))
	_pile(tool, dice, gem, Vector3(0.0, 6.4, 0.0), Vector2(4.8, 5.8), 2.4)
