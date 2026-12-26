extends Node3D

## The C.F.O., Chief Justice and C.E.O. elevators. Their lobbies are built with
## an opening and no doors. This adds two sliding doors, and a car behind the
## two openings that have nothing inside. X runs across the opening, Y goes in,
## and Z is up, the same as the V.P.'s car.

const _ART := "res://assets/cog_hq/boss_cars/"
## Measured from the lobbies: "half" and "tall" are the opening, "middle" is how
## far its center sits from the marker, and "deep" is how deep a car to build.
const _ROOMS: Dictionary = {
	"cashbot_lobby.tscn": {
		"art": "cash", "half": 8.47, "middle": -0.11, "tall": 13.62, "deep": 12.0, "floor": -0.08,
		"camera": Vector3(0.0, -17.0, 6.5), "clock": 8.2, "steel": Color(0.62, 0.47, 0.16),
		"across": [2.1, 6.0], "rows": [8.5, 4.0],
	},
	"lawbot_lobby.tscn": {
		"art": "law", "half": 13.7, "middle": -0.48, "tall": 33.7, "deep": 0.0, "floor": 0.05,
		"camera": Vector3(0.0, -19.0, 7.0), "clock": 9.3, "steel": Color(0.6, 0.45, 0.2),
		"across": [2.5, 8.0], "rows": [9.0, 4.0],
	},
	"bossbot_lobby.tscn": {
		"art": "boss", "half": 7.86, "middle": 0.04, "tall": 11.12, "deep": 8.3, "floor": 0.02,
		"camera": Vector3(0.0, -16.0, 5.5), "clock": 7.1, "steel": Color(0.3, 0.31, 0.33),
		"across": [1.9, 5.5], "rows": [6.4, 3.0],
	},
}
## How far in front of the marker the doors run.
const _FRONT := -0.3

var _room: Dictionary = {}
var _leaves: Array[MeshInstance3D] = []
var _edges: Array[MeshInstance3D] = []


static func fits(file: String) -> bool:
	return _ROOMS.has(file)


## Called before the lobby becomes solid, so the car's walls and floor do too.
func build(file: String) -> void:
	_room = _ROOMS[file]
	var deep: float = _room["deep"]
	if deep <= 0.0:
		return
	var half: float = _room["half"]
	var tall: float = _room["tall"]
	var middle: float = _room["middle"]
	var ground: float = _room["floor"]
	var wall: Texture2D = load(_ART + String(_room["art"]) + "_wall.png") as Texture2D
	var up: float = ground + (tall - ground) * 0.5
	var high: float = tall - ground
	_panel("Back", Vector2(half * 2.0, high), Vector3(middle, deep, up), Vector3(0, -1, 0), Vector3(0, 0, 1), _paint(wall, Color.WHITE))
	_panel("Left", Vector2(deep, high), Vector3(middle - half, deep * 0.5, up), Vector3(1, 0, 0), Vector3(0, 0, 1), _paint(wall, Color(0.82, 0.82, 0.82)))
	_panel("Right", Vector2(deep, high), Vector3(middle + half, deep * 0.5, up), Vector3(-1, 0, 0), Vector3(0, 0, 1), _paint(wall, Color(0.82, 0.82, 0.82)))
	_panel("Floor", Vector2(half * 2.0, deep), Vector3(middle, deep * 0.5, ground), Vector3(0, 0, 1), Vector3(0, 1, 0), _paint(wall, Color(0.55, 0.55, 0.55)))
	_panel("Ceiling", Vector2(half * 2.0, deep), Vector3(middle, deep * 0.5, tall), Vector3(0, 0, -1), Vector3(0, -1, 0), _paint(wall, Color(0.45, 0.45, 0.45)))
	var glow: StandardMaterial3D = _paint(null, Color(1.0, 0.96, 0.82))
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_panel("Lamp", Vector2(half, deep * 0.3), Vector3(middle, deep * 0.5, tall - 0.05), Vector3(0, 0, -1), Vector3(0, -1, 0), glow)


## Added after the lobby is solid, so the open doors never block anyone.
func hang_doors() -> void:
	var art: Texture2D = load(_ART + String(_room["art"]) + "_door.png") as Texture2D
	var tall: float = float(_room["tall"]) - float(_room["floor"])
	for side: int in 2:
		_leaves.append(_panel("Door%d" % side, Vector2(1.0, tall), Vector3.ZERO, Vector3(0, -1, 0), Vector3(0, 0, 1), _paint(art, Color.WHITE)))
		_edges.append(_panel("Edge%d" % side, Vector2(0.22, tall), Vector3.ZERO, Vector3(0, -1, 0), Vector3(0, 0, 1), _paint(null, _room["steel"])))
	slide(0.0)


## 0 is open and 1 is shut. Each door comes out of the side of the opening, so
## only the part that has come out is drawn. The rest is inside the wall.
func slide(closed: float) -> void:
	if _leaves.size() < 2:
		return
	var half: float = _room["half"]
	var middle: float = _room["middle"]
	var up: float = (float(_room["tall"]) + float(_room["floor"])) * 0.5
	var out: float = half * closed
	for side: int in 2:
		var way: float = -1.0 if side == 0 else 1.0
		var leaf: MeshInstance3D = _leaves[side]
		var edge: MeshInstance3D = _edges[side]
		leaf.visible = out > 0.01
		edge.visible = leaf.visible and closed < 0.995
		if not leaf.visible:
			continue
		(leaf.mesh as QuadMesh).size.x = out
		leaf.position = Vector3(middle + way * (half - out * 0.5), _FRONT, up)
		edge.position = Vector3(middle + way * (half - out + 0.11), _FRONT - 0.03, up)
		var paint: StandardMaterial3D = leaf.material_override as StandardMaterial3D
		paint.uv1_scale = Vector3(0.5 * closed, 1.0, 1.0)
		paint.uv1_offset = Vector3(0.5 - 0.5 * closed if side == 0 else 0.5, 0.0, 0.0)


## One place each, front to back, so a group does not stand inside each other.
func seat(spot: int) -> Vector3:
	var across: Array = _room["across"]
	var rows: Array = _room["rows"]
	var place: int = spot % 8
	var x: float = float(across[(place / 2) % 2]) * (-1.0 if place % 2 == 0 else 1.0)
	return Vector3(float(_room["middle"]) + x, float(rows[place / 4]), float(_room["floor"]) + 0.03)


func half_width() -> float:
	return _room["half"]


func camera_place() -> Vector3:
	return _room["camera"]


func clock_place() -> Vector3:
	return Vector3(float(_room["middle"]), 1.0, float(_room["clock"]))


func _panel(called: String, size: Vector2, at: Vector3, toward: Vector3, top: Vector3, paint: StandardMaterial3D) -> MeshInstance3D:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = size
	var node: MeshInstance3D = MeshInstance3D.new()
	node.name = called
	node.mesh = quad
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.transform = Transform3D(Basis(top.cross(toward), top, toward), at)
	add_child(node)
	return node


func _paint(art: Texture2D, tint: Color) -> StandardMaterial3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_texture = art
	paint.albedo_color = tint
	paint.roughness = 1.0
	paint.metallic_specular = 0.0
	paint.texture_repeat = false
	return paint
