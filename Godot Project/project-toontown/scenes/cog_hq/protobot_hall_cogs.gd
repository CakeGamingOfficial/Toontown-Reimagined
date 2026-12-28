extends "res://scenes/cog_hq/office_cogs.gd"

## The Cogs in the four Protobot buildings. They stand where the server put them until a toon
## walks up, and each group fights on a clear part of its own room.

const _MAKER := preload("res://scenes/cog_hq/protobot_maker.gd")


static func place(host: Node) -> void:
	if Engine.is_editor_hint() or host == null or not _TRIPS.PROTO_HALLS.has(host.scene_file_path.get_file()):
		return
	if host.get_node_or_null("StreetSuits") != null:
		return
	var node := (load("res://scenes/cog_hq/protobot_hall_cogs.gd") as GDScript).new() as Node
	node.name = "StreetSuits"
	host.add_child(node)


func _init() -> void:
	street_slug = "protobot_blueprint"


func _process(delta: float) -> void:
	super(delta)
	var rooms := get_parent().get_node_or_null("Geometry")
	if rooms == null:
		return
	# Nobody shows through a shut door, and neither does a name.
	for actor: Node3D in _spawned.values():
		if not is_instance_valid(actor):
			continue
		if bool(actor.get_meta("in_fight", false)):
			if actor.has_meta("tube"):
				actor.set_meta("office_hidden", false)
			continue
		var door := _door_of(int(actor.get_meta("cell", 0)))
		actor.visible = door == 0 or bool(rooms.call("gate_open", door))
		actor.set_meta("office_hidden", not actor.visible)
		if actor.has_meta("tube"):
			_wait_in_tube(actor)


## Behind the glass nobody can be touched, and there is no name to read. If the
## others are gone and a fight was lost, the ones that are left step out in front.
func _wait_in_tube(actor: Node3D) -> void:
	var alone := true
	for other: Node3D in _spawned.values():
		if is_instance_valid(other) and not other.has_meta("tube") and int(other.get_meta("cell", 0)) == int(actor.get_meta("cell", 0)):
			alone = false
	actor.set_meta("behind_glass", actor.visible and not alone)
	if alone:
		var spot: Vector3 = actor.get_meta("tube_at")
		actor.set_meta("stand", spot + Vector3(0, 0, 14))
	else:
		actor.set_meta("office_hidden", true)


func group_clear(cell: int) -> bool:
	return cell_clear(-1, cell)


func cell_battle(cell: int) -> Dictionary:
	var rows := _rows()
	if cell < 0 or cell >= rows.size():
		return {}
	var room: Dictionary = rows[cell]
	var spec: Dictionary = _MAKER.ROOMS[int(room["building"])][int(room["room"])]
	return {"origin": Vector3(0.0, 0.0, -float(spec["fight"]) - float(room["shift"])), "yaw": 0.0}


## The rooms with a row of Cogs, in walking order.
func _rows() -> Array:
	var number := _TRIPS.run_number(_file())
	return _MAKER.rows(_TRIPS.PROTO_HALLS.find(_file()), number) if number > 0 else []


## Which door of the run a row stands behind.
func _door_of(cell: int) -> int:
	var run := _MAKER.plan(_TRIPS.PROTO_HALLS.find(_file()), _TRIPS.run_number(_file()))
	for index: int in run.size():
		if int(run[index]["cell"]) == cell:
			return index
	return 0


func _file() -> String:
	return get_parent().scene_file_path.get_file()


func _spawn(row: Dictionary) -> Node3D:
	var suit: Dictionary = row.get("cog", {})
	if suit.is_empty() or _suits == null:
		return null
	var actor := _suits.new() as Node3D
	actor.name = String(suit.get("name", "Cog"))
	add_child(actor)
	actor.set_meta("do_id", int(row.get("do_id", 0)))
	actor.set_meta("cell", int(suit.get("cell", 0)))
	actor.call("present", suit, _timing)
	var spot: Array = suit.get("pos", [0.0, 0.0, 0.0])
	var stand := Vector3(float(spot[0]), 1.0 if suit.has("tube") else float(spot[1]), float(spot[2]))
	actor.set_meta("stand", stand)
	if suit.has("tube"):
		actor.set_meta("tube", int(suit["tube"]))
		actor.set_meta("tube_at", stand)
	actor.set_meta("stand_yaw", PI)
	actor.global_position = stand
	actor.rotation.y = PI
	_show(actor, row)
	return actor
