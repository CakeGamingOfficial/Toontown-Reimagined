extends "res://scenes/gui/sharp_view.gd"

## The little lake under the clock in Treasure Dive. It shows the boat, every chest,
## and a Laff face for each toon. DistributedDivingGame draws it with the same lake model.

const _LAKE := "res://assets/minigames/diving_game.glb"
const _CHEST := "res://assets/minigames/treasure.glb"
## One map unit is a fortieth of an aspect2d unit, and a lake unit is 1/2.8 of a map unit.
const _UNIT := 1.0 / 40.0
const _DIV := 2.8
const _RAISE := 14.0
const _SPOT := Vector2(1.15, -0.125)
## The part of the map model that is drawn, in map units: middle, then width and height.
const _VIEW := Rect2(0.0, 15.0, 19.0, 34.0)

var _camera: Camera3D
var _chests: Array[Node3D] = []
var _faces: Array[LaffMeter] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate = Color(1.0, 1.0, 1.0, 0.7)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	add_child(_view)
	var lake := (load(_LAKE) as PackedScene).instantiate() as Node3D
	_view.add_child(lake)
	for part: String in ["sky", "sea_front"]:
		var node := lake.find_child(part, true, false) as Node3D
		if node != null:
			node.visible = false
	var boat := lake.find_child("boat", true, false) as Node3D
	if boat != null:
		boat.global_position.y = 28.5
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = _VIEW.size.y
	_camera.position = Vector3(_VIEW.position.x, _VIEW.position.y, 50.0)
	_view.add_child(_camera)
	var sun := DirectionalLight3D.new()
	_view.add_child(sun)


func open(chests: int, styles: Array[ToonStyle], laffs: Array[Vector2i]) -> void:
	for _chest in chests:
		var icon := (load(_CHEST) as PackedScene).instantiate() as Node3D
		icon.scale = Vector3.ONE * 0.04
		_view.add_child(icon)
		_chests.append(icon)
	for index in styles.size():
		var face := LaffMeter.new()
		get_parent().add_child(face)
		face.setup(styles[index])
		face.set_hp(laffs[index].x, laffs[index].y, true)
		face.modulate = modulate
		# It has no place on the map until the diving starts.
		face.visible = false
		_faces.append(face)


func relayout() -> void:
	var middle := _pixel(_VIEW.position)
	size = _VIEW.size * _UNIT * _half()
	position = middle - size * 0.5
	for face in _faces:
		face.place(face.position + face.size * 0.5, 3.2 * _UNIT * _half())


## Where a chest is in the lake, and how much of it shows while it hops off the boat.
func put_chest(index: int, at: Vector2, amount: float) -> void:
	_chests[index].position = Vector3(at.x / _DIV, at.y / _DIV + _RAISE, 10.0)
	_chests[index].scale = Vector3.ONE * 0.04 * maxf(amount, 0.001)


func put_face(index: int, at: Vector2, shown: bool) -> void:
	_faces[index].visible = shown
	_faces[index].position = _pixel(Vector2(at.x / _DIV, at.y / _DIV + _RAISE)) - _faces[index].size * 0.5


func _half() -> float:
	return get_viewport().get_visible_rect().size.y * 0.5


func _pixel(at: Vector2) -> Vector2:
	var view := get_viewport().get_visible_rect().size
	var spot := _SPOT + at * _UNIT
	return Vector2(view.x * 0.5 + spot.x * view.y * 0.5, view.y * 0.5 - spot.y * view.y * 0.5)
