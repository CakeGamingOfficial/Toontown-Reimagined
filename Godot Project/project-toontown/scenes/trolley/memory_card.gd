extends Node3D

## One card on the Toon Memory table: a rounded card with some thickness, the Toontown
## back on one side and a gag on the other. tools/build_memory_cards.py draws everything
## but the gag.

const _MENU := preload("res://scenes/battle/battle_menu.gd")
## The ten kinds of card: the gag track each one belongs to, and its front.
const TRACKS: Array[int] = [0, 1, 6, 4, 3, 5, 2, 6, 0, 4]
const _FRONTS: Array[Texture2D] = [
	preload("res://assets/minigames/memory_cards/toonup.png"),
	preload("res://assets/minigames/memory_cards/trap.png"),
	preload("res://assets/minigames/memory_cards/drop.png"),
	preload("res://assets/minigames/memory_cards/throw.png"),
	preload("res://assets/minigames/memory_cards/sound.png"),
	preload("res://assets/minigames/memory_cards/squirt.png"),
	preload("res://assets/minigames/memory_cards/lure.png"),
	preload("res://assets/minigames/memory_cards/drop_2.png"),
	preload("res://assets/minigames/memory_cards/toonup_2.png"),
	preload("res://assets/minigames/memory_cards/throw_2.png"),
]
const _BACK := preload("res://assets/minigames/memory_cards/back.png")
const _SIZE := Vector2(3.3, 2.4)
const _CORNER := 0.36
const _GAG := 1.7
const _THICK := 0.12
const _FLIP := 0.25
## How high a card rises while it turns, so its edge clears the table.
const _HOP := 1.3
const _DOWN := 90.0
const _UP := -90.0

var _skins: Array[StandardMaterial3D] = []
var _rest := 0.0
var _turning: Tween


## Pitched 90 degrees, the back looks up from the table. Pitched -90, the gag does.
func setup(rank: int, level: int, spot: Vector3) -> void:
	position = spot
	_rest = spot.y
	rotation_degrees.x = _DOWN
	_side(_flat(1.0), _FRONTS[rank])
	var gag := _MENU.icon_for(TRACKS[rank], level)
	_gag(gag, Vector3(0.05, -0.08, _THICK * 0.5 + 0.01), Color(0.173, 0.118, 0.33, 0.35))
	_gag(gag, Vector3(0.0, 0.0, _THICK * 0.5 + 0.02), Color.WHITE)
	_side(_flat(-1.0), _BACK)
	_side(_edge(), null)


func turn(face_up: bool) -> void:
	if _turning != null and _turning.is_valid():
		_turning.kill()
	_turning = create_tween()
	var from := rotation_degrees.x
	_turning.tween_method(_swing.bind(from, _UP if face_up else _DOWN), 0.0, 1.0, _FLIP)


func _swing(done: float, from: float, to: float) -> void:
	rotation_degrees.x = lerpf(from, to, done)
	position.y = _rest + sin(done * PI) * _HOP


## A matched pair fades off the table once it has finished turning over.
func fade() -> void:
	for skin in _skins:
		skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var tween := create_tween()
	tween.tween_method(_ghost, 1.0, 0.0, 1.0)
	tween.tween_callback(hide)


func _ghost(alpha: float) -> void:
	for skin in _skins:
		skin.albedo_color.a = alpha * float(skin.get_meta("solid"))


## The gag's own picture, laid just over the front. Its shadow is the same picture in ink.
func _gag(picture: Texture2D, spot: Vector3, tint: Color) -> void:
	var square := QuadMesh.new()
	square.size = Vector2(_GAG, _GAG)
	var part := _side(square, picture)
	part.position = spot
	var skin := part.material_override as StandardMaterial3D
	skin.albedo_color = tint
	skin.set_meta("solid", tint.a)
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.cull_mode = BaseMaterial3D.CULL_BACK
	# Both lie so close to the card that the order has to be spelled out.
	skin.render_priority = 2 if tint == Color.WHITE else 1


func _side(mesh: Mesh, picture: Texture2D) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	var skin := StandardMaterial3D.new()
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	skin.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if picture != null:
		skin.albedo_texture = picture
	else:
		skin.albedo_color = Color(0.173, 0.118, 0.33)
	part.material_override = skin
	skin.set_meta("solid", 1.0)
	_skins.append(skin)
	add_child(part)
	return part


## The outline of a card, corner by corner.
static func _outline() -> PackedVector2Array:
	var line := PackedVector2Array()
	var reach := _SIZE * 0.5 - Vector2(_CORNER, _CORNER)
	for corner in 4:
		var middle := reach * Vector2(1.0 if corner in [0, 3] else -1.0, 1.0 if corner < 2 else -1.0)
		for step in 7:
			line.append(middle + Vector2.from_angle((corner + step / 6.0) * PI * 0.5) * _CORNER)
	return line


static func _flat(side: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var line := _outline()
	for index in line.size():
		for spot: Vector2 in [Vector2.ZERO, line[index], line[(index + 1) % line.size()]]:
			# The back turns over top to bottom, so its picture is the other way up.
			tool.set_uv(Vector2(0.5 + spot.x / _SIZE.x, 0.5 - side * spot.y / _SIZE.y))
			tool.add_vertex(Vector3(spot.x, spot.y, side * _THICK * 0.5))
	return tool.commit()


static func _edge() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var line := _outline()
	for index in line.size():
		var a := line[index]
		var b := line[(index + 1) % line.size()]
		for spot: Vector3 in [Vector3(a.x, a.y, 1), Vector3(b.x, b.y, 1), Vector3(a.x, a.y, -1), Vector3(a.x, a.y, -1), Vector3(b.x, b.y, 1), Vector3(b.x, b.y, -1)]:
			tool.add_vertex(Vector3(spot.x, spot.y, spot.z * _THICK * 0.5))
	return tool.commit()
