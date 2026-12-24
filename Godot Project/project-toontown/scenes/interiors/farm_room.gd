extends RefCounted

## The farm street shops each have a room that matches the building.
## The room is one baked, unlit mesh. The door, the way in and the
## shopkeeper's spot still come from the ordinary shop room it is laid over.

const _FOLDER := "res://assets/interiors/farm_shops/"
const _TABLE := _FOLDER + "farm_shops.json"
const _KEEP: Array[String] = ["door_origin", "npc_origin", "sign_origin", "trophy_origin"]
const _HALF := 11.0
const _FRONT := 4.0
const _BACK := -28.0
const _HIGH := 12.0
## No wall stands farther out than this from the plain room.
const _SPREAD := 6.0
## The plain room, for a shop with no shape of its own.
const _PLAIN := [[-_HALF, _FRONT], [-_HALF, _BACK], [_HALF, _BACK], [_HALF, _FRONT]]


static func has_room(zone: int) -> bool:
	return ResourceLoader.exists(_model(zone))


## Take everything but the door and the markers out of the ordinary room.
## Call it before the room goes in the tree, so the furniture never turns solid.
static func strip(room: Node) -> void:
	var marker := room.find_child("door_origin", true, false)
	if marker == null or marker.get_parent() == null:
		return
	for child in marker.get_parent().get_children():
		var kept := false
		for prefix in _KEEP:
			if String(child.name).begins_with(prefix):
				kept = true
		if not kept:
			marker.get_parent().remove_child(child)
			child.free()


static func build(host: Node3D, zone: int, title: String) -> void:
	var packed := load(_model(zone)) as PackedScene
	if packed == null:
		push_error("Farm shop room missing for zone %d" % zone)
		return
	var room := packed.instantiate() as Node3D
	room.name = "FarmRoom"
	host.add_child(room)
	var row := _row(zone)
	_make_solid(room, row)
	_hang_name(room, row.get("sign", {}), title)


static func _model(zone: int) -> String:
	return "%sfarm_shop_%d.glb" % [_FOLDER, zone]


static func _row(zone: int) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_TABLE))
	if parsed is Dictionary:
		return (parsed as Dictionary).get(str(zone), {})
	return {}


static func _make_solid(room: Node3D, row: Dictionary) -> void:
	var body := StaticBody3D.new()
	body.name = "FarmSolid"
	room.add_child(body)
	var high := float(row.get("high", _HIGH))
	var middle := (_FRONT + _BACK) * 0.5
	var wide := (_HALF + _SPREAD) * 2.0
	var deep := _FRONT - _BACK + _SPREAD * 2.0
	_box(body, Vector3(0.0, -0.5, middle), Vector3(wide, 1.0, deep))
	_box(body, Vector3(0.0, high + 0.5, middle), Vector3(wide, 1.0, deep))
	_wall_in(body, row.get("walls", _PLAIN), high)
	for solid: Array in row.get("solids", []):
		_box(body, Vector3(solid[0], solid[1], solid[2]), Vector3(solid[3], solid[4], solid[5]), solid[6])


## Every room is a slightly different shape. The corners run around it as x and
## z, and a wall goes between each two, just outside the line.
static func _wall_in(body: StaticBody3D, corners: Array, high: float) -> void:
	var middle := Vector2(0.0, (_FRONT + _BACK) * 0.5)
	for index in corners.size():
		var from := Vector2(corners[index][0], corners[index][1])
		var next: Array = corners[(index + 1) % corners.size()]
		var along := Vector2(next[0], next[1]) - from
		if along.length() < 0.01:
			continue
		var center := from + along * 0.5
		var out := along.orthogonal().normalized()
		if out.dot(center - middle) < 0.0:
			out = -out
		center += out * 0.5
		_box(body, Vector3(center.x, high * 0.5, center.y), Vector3(along.length() + 0.4, high, 1.0), -rad_to_deg(along.angle()))


static func _box(body: StaticBody3D, where: Vector3, size: Vector3, turn := 0.0) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = where
	collision.rotation_degrees.y = turn
	body.add_child(collision)


static func _hang_name(room: Node3D, board: Dictionary, title: String) -> void:
	if board.is_empty() or title.is_empty():
		return
	var label := Label3D.new()
	label.name = "ShopName"
	label.text = title
	label.font = ToonGui.sign_font()
	label.font_size = 96
	var ink: Array = board["ink"]
	label.modulate = Color(ink[0], ink[1], ink[2])
	label.outline_size = 0
	label.shaded = false
	label.double_sided = false
	# Fit the name to the board: as large as the width and the height allow.
	var drawn := label.font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size)
	label.pixel_size = minf(float(board["w"]) / maxf(drawn.x, 1.0), float(board["h"]) / maxf(drawn.y, 1.0))
	label.position = Vector3(0.0, board["y"], float(board.get("z", -27.18)))
	room.add_child(label)
