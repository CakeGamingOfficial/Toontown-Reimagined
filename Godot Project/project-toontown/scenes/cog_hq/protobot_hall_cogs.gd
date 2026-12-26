extends "res://scenes/cog_hq/office_cogs.gd"

## The Cogs in Blueprint Hall. They stand where the server put them until a toon
## walks up, and each group fights on a clear part of its own room.

const _FILE := "protobot_blueprint.tscn"
const _FIGHTS: Array[Vector3] = [Vector3(0, 0, -31), Vector3(0, 0, -270), Vector3(0, 0, -340)]

## How far north a toon is while each group can be seen.
const _SEEN: Array[Vector2] = [Vector2(-20, 146), Vector2(212, 306), Vector2(232, 400)]


static func place(host: Node) -> void:
	if Engine.is_editor_hint() or host == null or host.scene_file_path.get_file() != _FILE:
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
	var body := get_parent().get_node_or_null("Player") as Node3D
	if body == null:
		return
	# Nobody shows through a shut door, and neither does a name.
	var north := -body.global_position.z
	for actor: Node3D in _spawned.values():
		if not is_instance_valid(actor) or bool(actor.get_meta("in_fight", false)):
			continue
		var span := _SEEN[int(actor.get_meta("cell", 0))]
		actor.visible = north > span.x and north < span.y and (int(actor.get_meta("cell", 0)) != 2 or north > 303.0 or group_clear(1))
		actor.set_meta("office_hidden", not actor.visible)


func group_clear(cell: int) -> bool:
	return cell_clear(-1, cell)


func cell_battle(cell: int) -> Dictionary:
	return {"origin": _FIGHTS[cell], "yaw": 0.0} if cell >= 0 and cell < _FIGHTS.size() else {}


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
	var stand := Vector3(float(spot[0]), float(spot[1]), float(spot[2]))
	actor.set_meta("stand", stand)
	actor.set_meta("stand_yaw", PI)
	actor.global_position = stand
	actor.rotation.y = PI
	_show(actor, row)
	return actor
