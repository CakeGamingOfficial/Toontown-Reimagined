extends "res://scenes/cog_hq/office_elevator.gd"

## The front doors of the buildings in the Protobot HQ yard. They work like the
## District Attorney's elevators: the first toon starts a countdown, up to four
## stand in front together, and everyone there goes in on the same trip.

const _PLACE := preload("res://scenes/cog_hq/protobot_place.gd")
const _FILE := "protobot_yard.tscn"
const _HIGH := 12.6
## Each building, in the order facility_trips.gd counts them: its doors, the way in,
## and the middle of the row of toons. That is in Godot's axes: across, in and up.
const _HALLS: Array[Dictionary] = [
	{"name": "Blueprint Hall", "file": "res://scenes/cog_hq/protobot_blueprint.tscn", "door": "Site3", "way": "hall in",
		"step": Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3(122.0, 0.0, 60.0))},
	{"name": "Prototype Works", "file": "res://scenes/cog_hq/protobot_works.tscn", "door": "Site1", "way": "works in",
		"step": Transform3D(Basis(Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)), Vector3(-122.0, 0.0, -70.0))},
	{"name": "Test Chamber", "file": "res://scenes/cog_hq/protobot_chamber.tscn", "door": "Site2", "way": "chamber in",
		"step": Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3(122.0, 0.0, -70.0))},
	{"name": "Concept Lab", "file": "res://scenes/cog_hq/protobot_concept.tscn", "door": "Site4", "way": "concept in",
		"step": Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3(-95.0, 0.0, -122.0))},
]
const _SPOTS: Array[float] = [-1.5, 1.5, -4.5, 4.5]

var _across := 0.0


static func place(host: Node) -> void:
	if Engine.is_editor_hint() or host == null or host.scene_file_path.get_file() != _FILE:
		return
	if host.get_node_or_null("ProtobotRide") != null:
		return
	var node := (load("res://scenes/cog_hq/protobot_ride.gd") as GDScript).new() as Node
	node.name = "ProtobotRide"
	host.add_child(node)


func _init() -> void:
	_kind = "blueprint"
	_lobby_file = _FILE


func _lobby_cars(host: Node) -> void:
	for index: int in _HALLS.size():
		var car := Node3D.new()
		car.name = "%sDoor" % String(_HALLS[index]["name"]).replace(" ", "")
		car.transform = _HALLS[index]["step"]
		host.add_child.call_deferred(car)
		for row: Array in [["outside", true], ["ready", true], ["office", index], ["exit", false]]:
			car.set_meta(row[0], row[1])
		_cars.append(car)


func _which() -> int:
	return int(_car.get_meta("office", 0)) if _car != null else 0


func _confirm_in(car: Node3D, _place: String) -> void:
	super(car, String(_HALLS[int(car.get_meta("office", 0))]["name"]))


func _begin_board(car: Node3D) -> void:
	_across = _SPOTS[0]
	super(car)


## Everyone gets a spot of their own. The row closes up when somebody hops off.
func _seat() -> Vector3:
	var riders: Array = _TRIPS.seated(_kind, _which()).get("riders", [])
	var index := maxi(riders.find(ToonNet.peer_id()), 0)
	_across = move_toward(_across, _SPOTS[mini(index, _SPOTS.size() - 1)], get_process_delta_time() * 6.0)
	var step_in := clampf((_age - 1.0) / 1.0, 0.0, 1.0) * 7.0 if _phase == "close" else 0.0
	return Vector3(_across * (1.0 - step_in * 0.03), 4.0 + step_in, 0.1)


func _stand() -> void:
	super()
	var toon := _toon()
	if _car == null or toon == null:
		return
	# They look at the doors, and walk in once those are up.
	toon.call("visit_friend", _car.global_transform * _seat(), _heading(_car.global_transform.basis.y))
	_animate(16.0 if _phase == "close" and _age > 1.0 else 0.0)


func _slide(_closed: float) -> void:
	pass


func _begin_close() -> void:
	_phase = "close"
	_age = 0.0
	if _hop != null:
		_hop.visible = false
	_show_clock(false)
	var yard := get_parent().get_node_or_null("Geometry")
	if yard != null and yard.has_method("_lift"):
		yard.call("_lift", String(_HALLS[_which()]["door"]), _HIGH, true)


func _depart() -> void:
	if _car == null:
		_release()
		return
	if _TRIPS.seated(_kind, _which()).is_empty() and _age < _CLOSE_TIME + _ANSWER:
		return
	_phase = "gone"
	var hall := _HALLS[_which()]
	_PLACE.trip = String(hall["way"])
	_SUMMARY.start(String(hall["name"]))
	# The Toon comes out of its hole inside, as in every other facility.
	var toons := load("res://scenes/playgrounds/playground_toon.gd") as GDScript
	toons.set("portal_in", true)
	ToonLoading.change_to(String(hall["file"]))
