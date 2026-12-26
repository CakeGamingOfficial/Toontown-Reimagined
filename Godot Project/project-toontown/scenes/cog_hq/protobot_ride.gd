extends "res://scenes/cog_hq/office_elevator.gd"

## The front doors of Blueprint Hall in the Protobot HQ yard. They work like the
## District Attorney's elevators: the first toon starts a countdown, up to four
## stand in front together, and everyone there goes in on the same trip.

const _PLACE := preload("res://scenes/cog_hq/protobot_place.gd")
const _HALL := "res://scenes/cog_hq/protobot_blueprint.tscn"
const _FILE := "protobot_yard.tscn"
const _DOOR := "Site3"
const _HIGH := 12.6
## The middle of the row of toons, in Godot's axes, and across, in and up.
const _STEP := Transform3D(Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3(122.0, 0.0, 60.0))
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
	_called = "Blueprint Hall"


func _lobby_cars(host: Node) -> void:
	var car := Node3D.new()
	car.name = "BlueprintDoor"
	car.transform = _STEP
	host.add_child.call_deferred(car)
	for row: Array in [["outside", true], ["ready", true], ["office", 0], ["exit", false]]:
		car.set_meta(row[0], row[1])
	_cars.append(car)


func _begin_board(car: Node3D) -> void:
	_across = _SPOTS[0]
	super(car)


## Everyone gets a spot of their own. The row closes up when somebody hops off.
func _seat() -> Vector3:
	var riders: Array = _TRIPS.seated(_kind, 0).get("riders", [])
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
		yard.call("_lift", _DOOR, _HIGH, true)


func _depart() -> void:
	if _car == null:
		_release()
		return
	if _TRIPS.seated(_kind, 0).is_empty() and _age < _CLOSE_TIME + _ANSWER:
		return
	_phase = "gone"
	_PLACE.trip = "hall in"
	_SUMMARY.start("Blueprint Hall")
	ToonLoading.change_to(_HALL)
