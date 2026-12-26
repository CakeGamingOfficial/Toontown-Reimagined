extends RefCounted

## What a farm outhouse turns into while Cogs hold a shop beside it: the same
## size and doorway, built from the metal plates and office windows of the
## Cog buildings' own walls, with the department's emblem over the door.
## farm_street.gd swaps it in and swings its door.

const _PLATES := preload("res://assets/buildings/cog/suit_walls_2.png")
const _SHARED := preload("res://scenes/streets/street_buildings.gd")
## Pieces of that picture, in pixels. The edges are left out so nothing bleeds.
const _RIVETS := Rect2(74, 131, 48, 57)
const _RUST := Rect2(134, 134, 52, 52)
const _BRACE := Rect2(6, 68, 54, 58)
const _GLASS := Rect2(73, 3, 63, 56)
const _SHEET := 256.0

const _HINGE := Vector3(-2.3, 0.3, -0.1)
const _DOOR := Vector2(4.58, 9.0)
const _HALF := 3.4
const _FRONT := 0.0
const _BACK := -5.9
const _TOP := 12.6
const _LINTEL := 9.45
const _ICONS := {
	"c": preload("res://assets/gui/cogs/CorpIcon.png"),
	"l": preload("res://assets/gui/cogs/LegalIcon.png"),
	"m": preload("res://assets/gui/cogs/MoneyIcon.png"),
	"s": preload("res://assets/gui/cogs/SalesIcon.png"),
	"p": preload("res://assets/gui/cogs/ProtoIcon.png"),
}
const _TRIM := {
	"c": Color(0.47, 0.33, 0.24),
	"l": Color(0.27, 0.36, 0.54),
	"m": Color(0.27, 0.46, 0.34),
	"s": Color(0.52, 0.24, 0.29),
	"p": Color(0.72, 0.42, 0.18),
}
const _STEEL := Color(0.84, 0.87, 0.95)
const _DARK := Color(0.36, 0.37, 0.42)
const _PANE := Color(0.5, 0.53, 0.58)
## The plates are dark in the picture. A vertex color stops at white, so the
## material does the brightening.
const _BRIGHT := Color(2.1, 2.1, 2.1)

static var _metal: StandardMaterial3D
static var _houses := {}
static var _leaf: ArrayMesh


## The whole outhouse. Its door is the child named Door.
static func build(track: String, mix: String = "") -> Node3D:
	var dept := track if _TRIM.has(track) else "c"
	var root := Node3D.new()
	root.name = "CogOuthouse"
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = _house(dept)
	root.add_child(body)
	var door := Node3D.new()
	door.name = "Door"
	door.position = _HINGE
	root.add_child(door)
	var leaf := MeshInstance3D.new()
	leaf.name = "Leaf"
	leaf.mesh = _door_mesh()
	door.add_child(leaf)
	var emblem := _emblem(dept, mix)
	emblem.position = Vector3(0.0, 11.05, 0.62)
	root.add_child(emblem)
	return root


static func _emblem(dept: String, mix: String) -> Sprite3D:
	var icon := Sprite3D.new()
	icon.name = "Emblem"
	icon.texture = _ICONS[dept]
	if _SHARED._MIXED_EMBLEMS.has(mix):
		icon.texture = load(String(_SHARED._MIXED_EMBLEMS[mix])) as Texture2D
	icon.pixel_size = 2.3 / float(maxi(icon.texture.get_width(), icon.texture.get_height()))
	icon.shaded = false
	icon.double_sided = false
	icon.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	icon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return icon


static func _paint() -> StandardMaterial3D:
	if _metal == null:
		_metal = StandardMaterial3D.new()
		_metal.albedo_texture = _PLATES
		_metal.vertex_color_use_as_albedo = true
		_metal.albedo_color = _BRIGHT
		_metal.roughness = 1.0
	return _metal


static func _house(dept: String) -> ArrayMesh:
	if _houses.has(dept):
		return _houses[dept]
	var trim: Color = _TRIM[dept]
	trim = trim * (1.0 / maxf(trim.r, maxf(trim.g, trim.b)))
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The slab, then the walls around the doorway.
	_block(made, Vector3(-3.8, -0.45, -6.3), Vector3(3.8, 0.25, 0.5), _RUST, _STEEL, 3.6)
	_block(made, Vector3(-_HALF, 0.25, _BACK), Vector3(-_HALF + 0.3, _TOP, _FRONT), _RIVETS, _STEEL, 3.1)
	_block(made, Vector3(_HALF - 0.3, 0.25, _BACK), Vector3(_HALF, _TOP, _FRONT), _RIVETS, _STEEL, 3.1)
	_block(made, Vector3(-_HALF, 0.25, _BACK - 0.05), Vector3(_HALF, _TOP, _BACK + 0.25), _RIVETS, _STEEL, 3.4)
	_block(made, Vector3(-_HALF, _LINTEL, _FRONT - 0.3), Vector3(_HALF, _TOP, _FRONT + 0.25), _RIVETS, _STEEL, 3.4)
	# Only seen past the open door.
	_block(made, Vector3(-_HALF + 0.3, 0.25, _BACK + 0.25), Vector3(_HALF - 0.3, 0.32, _FRONT), _RUST, _DARK, 3.0)
	_block(made, Vector3(-1.9, 0.3, _BACK + 0.25), Vector3(1.9, 2.6, _BACK + 2.4), _RUST, _DARK, 3.0)
	# The door's frame and a plate for the emblem, in the department's color.
	_block(made, Vector3(-_HALF - 0.12, 0.25, _FRONT - 0.3), Vector3(_HINGE.x, _LINTEL + 0.1, 0.4), _RUST, trim, 2.6)
	_block(made, Vector3(-_HINGE.x, 0.25, _FRONT - 0.3), Vector3(_HALF + 0.12, _LINTEL + 0.1, 0.4), _RUST, trim, 2.6)
	_block(made, Vector3(-_HALF - 0.12, _LINTEL, _FRONT - 0.3), Vector3(_HALF + 0.12, _LINTEL + 0.35, 0.45), _RUST, trim, 2.6)
	_block(made, Vector3(-1.45, 9.8, _FRONT), Vector3(1.45, 12.35, 0.5), _RUST, trim, 2.9)
	# Office windows down each side.
	for side: float in [-1.0, 1.0]:
		var near := side * _HALF
		var far := side * (_HALF + 0.12)
		_block(made, Vector3(minf(near, far), 3.4, -4.9), Vector3(maxf(near, far), 9.4, -1.1), _GLASS, _PANE, 6.0)
	# A flat office roof with a lip, and a smokestack.
	_block(made, Vector3(-3.95, _TOP, -6.45), Vector3(3.95, _TOP + 0.55, 0.85), _RUST, trim, 3.9)
	_block(made, Vector3(-3.5, _TOP + 0.55, -6.0), Vector3(3.5, _TOP + 0.95, 0.4), _RIVETS, _DARK, 3.5)
	_block(made, Vector3(1.3, _TOP + 0.95, -4.7), Vector3(2.5, 16.2, -3.5), _RIVETS, _STEEL, 1.3)
	_block(made, Vector3(1.1, 16.2, -4.9), Vector3(2.7, 16.65, -3.3), _RUST, trim, 1.6)
	made.set_material(_paint())
	var mesh := made.commit()
	_houses[dept] = mesh
	return mesh


## It hangs from its left edge, the way the wooden ones do.
static func _door_mesh() -> ArrayMesh:
	if _leaf != null:
		return _leaf
	var made := SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	_block(made, Vector3(0.03, 0.05, -0.12), Vector3(_DOOR.x, _DOOR.y, 0.12), _BRACE, Color(0.72, 0.73, 0.78), 4.6)
	_block(made, Vector3(1.15, 5.7, 0.12), Vector3(3.45, 7.75, 0.24), _GLASS, _PANE, 2.3)
	_block(made, Vector3(3.85, 4.0, 0.12), Vector3(4.2, 5.0, 0.5), _RIVETS, Color.WHITE, 1.0)
	made.set_material(_paint())
	_leaf = made.commit()
	return _leaf


## A box covered in one piece of the picture. The piece repeats about every
## tile units, cut to a whole number of times so no plate is sliced.
static func _block(made: SurfaceTool, low: Vector3, high: Vector3, cell: Rect2, tint: Color, tile: float) -> void:
	var size := high - low
	_face(made, Vector3(low.x, low.y, high.z), Vector3(size.x, 0, 0), Vector3(0, size.y, 0), cell, tint, tile)
	_face(made, Vector3(high.x, low.y, low.z), Vector3(-size.x, 0, 0), Vector3(0, size.y, 0), cell, tint, tile)
	_face(made, Vector3(high.x, low.y, high.z), Vector3(0, 0, -size.z), Vector3(0, size.y, 0), cell, tint, tile)
	_face(made, low, Vector3(0, 0, size.z), Vector3(0, size.y, 0), cell, tint, tile)
	_face(made, Vector3(low.x, high.y, high.z), Vector3(size.x, 0, 0), Vector3(0, 0, -size.z), cell, tint, tile)
	_face(made, low, Vector3(size.x, 0, 0), Vector3(0, 0, size.z), cell, tint, tile)


static func _face(made: SurfaceTool, corner: Vector3, along: Vector3, up: Vector3, cell: Rect2, tint: Color, tile: float) -> void:
	var across := maxi(roundi(along.length() / tile), 1)
	var tall := maxi(roundi(up.length() / tile), 1)
	var step := along / float(across)
	var rise := up / float(tall)
	var from := cell.position / _SHEET
	var to := cell.end / _SHEET
	made.set_normal(along.cross(up).normalized())
	made.set_color(tint)
	for column in across:
		for row in tall:
			var at := corner + step * float(column) + rise * float(row)
			var spots: Array[Vector3] = [at, at + rise, at + step + rise, at + step]
			var marks: Array[Vector2] = [Vector2(from.x, to.y), from, Vector2(to.x, from.y), to]
			for index: int in [0, 1, 2, 0, 2, 3]:
				made.set_uv(marks[index])
				made.add_vertex(spots[index])
