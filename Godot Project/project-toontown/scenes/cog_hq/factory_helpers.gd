extends RefCounted

## The helper buttons of a made Factory. One stands past the last hazard of each
## room that has any. A Toon who got across steps on it, and that room is safe for
## the whole group for the rest of the trip. factory_doors.gd presses them like any
## other button, and factory_props.gd stops the hazards.

const FIRST := 92000
const BLUE := Color(0.16, 0.5, 1.0)

## By button number after FIRST. The spot is measured from the way out: how far back
## into the room, and how far to the side.
const ROOMS: Array[Dictionary] = [
	{"id": "stompers", "back": 14.0, "side": 0.0, "done": "%s shut off the stompers!"},
	{"id": "lava", "back": 9.0, "side": 0.0, "done": "%s put a bridge over the lava!"},
	{"id": "paint", "back": 9.0, "side": 0.0, "done": "%s put a bridge over the paint!"},
	{"id": "east_catwalk", "back": 12.0, "side": 0.0, "done": "%s shut off the Goons!"},
	{"id": "west_catwalk", "back": 12.0, "side": 0.0, "done": "%s shut off the Goons!"},
	{"id": "warehouse", "back": 40.0, "side": -4.0, "done": "%s shut off the Goons and stompers!"},
	{"id": "pump", "back": 10.0, "side": 0.0, "done": "%s shut off the steam!"},
	{"id": "climb", "back": 9.0, "side": 0.0, "done": "%s put a ramp up to the door!"},
	{"id": "live", "back": 6.0, "side": 0.0, "done": "%s shut off the power!"},
]
## The walkway that comes up in a room with a pit, by the ledges it joins, in the
## map's coordinates.
const BRIDGES := {
	"lava": {"zone": 19, "from": Vector3(-542.5, 16.73, -596.0), "to": Vector3(-618.6, 16.6, -596.0), "wide": 8.0},
	"paint": {"zone": 10, "from": Vector3(215.0, 18.73, -339.0), "to": Vector3(283.0, 18.73, -327.5), "wide": 8.0},
}
## The paint platforms stop under the walkway and hold it up.
const PLATFORM_DROP := 0.7

const _TEMPLATE := "button-30076"
const _SIZE := 3.8
const _SIGN := "Help your friends!"
const _SAFE := "All safe!"
const _DEEP := 12.0
const _RISE := 1.6


static func is_helper(ent_id: int) -> bool:
	return ent_id >= FIRST and ent_id < FIRST + ROOMS.size()


static func room_of(ent_id: int) -> String:
	return String(ROOMS[ent_id - FIRST]["id"]) if is_helper(ent_id) else ""


static func words(ent_id: int, who: String) -> String:
	return String(ROOMS[ent_id - FIRST]["done"]) % who


## A button with nothing round it, to copy. The one in the Lobby goes unused.
static func template(map: Node3D) -> Node3D:
	var found := map.find_child(_TEMPLATE, true, false) as Node3D
	if found == null:
		return null
	var twin := found.duplicate() as Node3D
	for child in twin.get_children():
		if String(child.name).begins_with("battleBlocker-"):
			child.free()
	return twin


## Stands a room's button and its sign. The room has to be where the map has it.
static func stand(zone: Node3D, room_id: String, way_out: Transform3D, copy: Node3D, pieces: GDScript) -> void:
	if copy == null:
		return
	for index in ROOMS.size():
		var spec := ROOMS[index]
		if String(spec["id"]) != room_id:
			continue
		var spot := way_out * Transform3D(Basis.IDENTITY, Vector3(float(spec["side"]), 0.0, -float(spec["back"])))
		var button := copy.duplicate() as Node3D
		button.name = "button-%d" % (FIRST + index)
		# The map's buttons have Z up.
		button.transform = spot * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3.ONE * _SIZE), Vector3.ZERO)
		pieces.call("put", zone, button)
		var board := sign_board()
		# It faces the Toons who are coming.
		board.transform = spot * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		pieces.call("put", zone, board)
		return


## An arch to walk under, with the words high enough to read from across the room and
## an arrow that points at the button. The button goes in the middle of it.
static func sign_board() -> Node3D:
	var board := Node3D.new()
	board.name = "HelperSign"
	for side: float in [-1.0, 1.0]:
		_box(board, Vector3(0.45, 9.6, 0.45), Vector3(side * 4.2, 4.8, 0.0), Color(0.42, 0.44, 0.5))
		_box(board, Vector3(1.1, 0.35, 1.1), Vector3(side * 4.2, 0.17, 0.0), Color(0.93, 0.73, 0.1))
	_box(board, Vector3(9.6, 2.5, 0.3), Vector3(0.0, 9.0, 0.0), Color(1.0, 0.82, 0.2))
	_box(board, Vector3(9.1, 2.0, 0.2), Vector3(0.0, 9.0, 0.12), BLUE)
	var label := Label3D.new()
	label.name = "HelperWords"
	label.text = _SIGN
	label.font = ToonGui.font()
	label.font_size = 96
	label.pixel_size = 8.2 / label.font.get_string_size(_SIGN, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
	label.outline_size = 18
	label.outline_modulate = Color(0.04, 0.14, 0.4)
	label.shaded = false
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	label.position = Vector3(0.0, 9.0, 0.26)
	board.add_child(label)
	board.add_child(_arrow())
	return board


static func _arrow() -> Node3D:
	var arrow := Node3D.new()
	arrow.name = "HelperArrow"
	arrow.position.y = 4.6
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.85, 0.15)
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var tip := CylinderMesh.new()
	tip.top_radius = 1.0
	tip.bottom_radius = 0.0
	tip.height = 1.3
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.42
	shaft.bottom_radius = 0.42
	shaft.height = 1.2
	for part: Array in [[tip, 0.0], [shaft, 1.25]]:
		var mesh := MeshInstance3D.new()
		mesh.mesh = part[0]
		mesh.material_override = gold
		mesh.position.y = part[1]
		arrow.add_child(mesh)
	arrow.tree_entered.connect(_bob.bind(arrow), CONNECT_ONE_SHOT)
	return arrow


static func _bob(arrow: Node3D) -> void:
	var tween := arrow.create_tween().set_loops()
	tween.tween_property(arrow, "position:y", 3.5, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(arrow, "position:y", 4.6, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


static func mark_safe(zone: Node) -> void:
	var label := zone.find_child("HelperWords", true, false) as Label3D
	if label != null:
		label.text = _SAFE
	var arrow := zone.find_child("HelperArrow", true, false) as Node3D
	if arrow != null:
		arrow.visible = false


## The spots along the walkway where this many platforms stand, in the map's coordinates.
static func pillars(room_id: String, count: int) -> Array[Vector3]:
	var found: Array[Vector3] = []
	var line: Dictionary = BRIDGES[room_id]
	for index in count:
		var at := (line["from"] as Vector3).lerp(line["to"], (index + 0.5) / count)
		found.append(at + Vector3.DOWN * PLATFORM_DROP)
	return found


## Raises a room's walkway. `room` places the map's coordinates in the world.
static func raise_bridge(zone: Node3D, room_id: String, room: Transform3D, quiet: bool) -> Node3D:
	var line: Dictionary = BRIDGES[room_id]
	var from: Vector3 = line["from"]
	var to: Vector3 = line["to"]
	var wide := float(line["wide"])
	var bridge := Node3D.new()
	bridge.name = "HelperBridge"
	var long := from.distance_to(to)
	_box(bridge, Vector3(wide, 0.5, long), Vector3(0.0, -0.25, 0.0), Color(0.5, 0.52, 0.57))
	var ribs := int(long / 4.0)
	for index in ribs:
		_box(bridge, Vector3(wide - 1.2, 0.04, 0.35), Vector3(0.0, 0.01, (index + 0.5) * long / ribs - long * 0.5), Color(0.36, 0.38, 0.43))
	for side: float in [-1.0, 1.0]:
		_box(bridge, Vector3(0.4, 0.9, long), Vector3(side * (wide * 0.5 - 0.1), -0.35, 0.0), Color(0.93, 0.73, 0.1))
	var shape := BoxShape3D.new()
	shape.size = Vector3(wide, 0.5, long)
	var solid := CollisionShape3D.new()
	solid.shape = shape
	solid.position.y = -0.25
	solid.disabled = true
	var body := StaticBody3D.new()
	body.name = "BridgeSolid"
	body.collision_mask = 0
	body.add_child(solid)
	bridge.add_child(body)
	zone.add_child(bridge)
	var there := room * Transform3D(Basis.looking_at(to - from, Vector3.UP), (from + to) * 0.5)
	bridge.global_transform = there.orthonormalized()
	if quiet:
		solid.disabled = false
		return bridge
	var up := bridge.position
	bridge.global_position += Vector3.DOWN * _DEEP
	# A Toon under it is not lifted. It turns solid once it is in place.
	var tween := bridge.create_tween()
	tween.tween_property(bridge, "position", up, _RISE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(solid.set_deferred.bind("disabled", false))
	return bridge


static func _box(onto: Node3D, size: Vector3, at: Vector3, tint: Color) -> void:
	var box := BoxMesh.new()
	box.size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_color = tint
	var mesh := MeshInstance3D.new()
	mesh.mesh = box
	mesh.material_override = paint
	mesh.position = at
	onto.add_child(mesh)
