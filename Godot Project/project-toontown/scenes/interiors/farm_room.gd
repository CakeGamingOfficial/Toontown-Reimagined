extends RefCounted

## The Barnyard Boulevard shops each have a room that matches the building.
## The room is one baked, unlit mesh. The door, the way in and the
## shopkeeper's spot still come from the ordinary shop room it is laid over.

const _FOLDER := "res://assets/interiors/farm_shops/"
const _TABLE := _FOLDER + "farm_shops.json"
const _KEEP: Array[String] = ["door_origin", "npc_origin", "sign_origin", "trophy_origin"]
const _HALF := 11.0
const _FRONT := 4.0
const _BACK := -28.0
const _HIGH := 12.0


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
	_make_solid(room, row.get("solids", []))
	_hang_name(room, row.get("sign", {}), title)


static func _model(zone: int) -> String:
	return "%sfarm_shop_%d.glb" % [_FOLDER, zone]


static func _row(zone: int) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_TABLE))
	if parsed is Dictionary:
		return (parsed as Dictionary).get(str(zone), {})
	return {}


static func _make_solid(room: Node3D, solids: Array) -> void:
	var body := StaticBody3D.new()
	body.name = "FarmSolid"
	room.add_child(body)
	var middle := (_FRONT + _BACK) * 0.5
	var deep := _FRONT - _BACK
	_box(body, Vector3(0.0, -0.5, middle), Vector3(_HALF * 2.0 + 2.0, 1.0, deep + 2.0))
	_box(body, Vector3(0.0, _HIGH + 0.5, middle), Vector3(_HALF * 2.0 + 2.0, 1.0, deep + 2.0))
	for side: float in [-1.0, 1.0]:
		_box(body, Vector3(side * (_HALF + 0.5), _HIGH * 0.5, middle), Vector3(1.0, _HIGH, deep))
	_box(body, Vector3(0.0, _HIGH * 0.5, _FRONT + 0.5), Vector3(_HALF * 2.0, _HIGH, 1.0))
	_box(body, Vector3(0.0, _HIGH * 0.5, _BACK - 0.5), Vector3(_HALF * 2.0, _HIGH, 1.0))
	for solid: Array in solids:
		_box(body, Vector3(solid[0], solid[1], solid[2]), Vector3(solid[3], solid[4], solid[5]), solid[6])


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
	label.position = Vector3(0.0, board["y"], -27.18)
	room.add_child(label)
