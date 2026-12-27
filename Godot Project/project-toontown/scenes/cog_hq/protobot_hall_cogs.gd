extends "res://scenes/cog_hq/office_cogs.gd"

## The Cogs in the four Protobot buildings. They stand where the server put them until a toon
## walks up, and each group fights on a clear part of its own room.

## Where each group fights, and the door it stands behind.
const _FIGHTS := {
	"protobot_blueprint.tscn": [Vector3(0, 0, -31), Vector3(0, 0, -270), Vector3(0, 0, -340)],
	"protobot_works.tscn": [Vector3(0, 0, -33), Vector3(0, 0, -264), Vector3(0, 0, -482)],
	"protobot_chamber.tscn": [Vector3(0, 0, -33), Vector3(0, 0, -304), Vector3(0, 0, -588), Vector3(0, 0, -668)],
	"protobot_concept.tscn": [Vector3(0, 0, -31), Vector3(0, 0, -314)],
}
const _BEHIND := {
	"protobot_blueprint.tscn": [0, 3, 4],
	"protobot_works.tscn": [0, 3, 6],
	"protobot_chamber.tscn": [0, 3, 7, 8],
	"protobot_concept.tscn": [0, 4],
}


static func place(host: Node) -> void:
	if Engine.is_editor_hint() or host == null or not _FIGHTS.has(host.scene_file_path.get_file()):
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
		var door := int(_BEHIND[_file()][int(actor.get_meta("cell", 0))])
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
	var spots: Array = _FIGHTS[_file()]
	return {"origin": spots[cell], "yaw": 0.0} if cell >= 0 and cell < spots.size() else {}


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
