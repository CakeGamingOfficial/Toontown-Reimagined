extends "res://scenes/cog_hq/office_elevator.gd"

## The big elevator at the back of the Protobot HQ lobby, up to the Chief
## Research Director. It works like the other boss elevators: up to eight Toons,
## thirty seconds, and only for a finished disguise with full schematics. Its
## doors open by themselves for anyone who comes near or stands inside.

const _PLACE := preload("res://scenes/cog_hq/protobot_place.gd")
const _FILE := "protobot_lobby.tscn"
const _CRD := "res://scenes/cog_hq/protobot_crd.tscn"
const _HIGH := 12.4
## Across, in and up from the middle of the doorway, in Godot's axes.
const _STEP := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), Vector3(0, 0, -46))
const _SEATS: Array[Vector3] = [
	Vector3(-2.5, 9.5, 0.1), Vector3(2.5, 9.5, 0.1), Vector3(-7.0, 9.5, 0.1), Vector3(7.0, 9.5, 0.1),
	Vector3(-2.5, 4.5, 0.1), Vector3(2.5, 4.5, 0.1), Vector3(-7.0, 4.5, 0.1), Vector3(7.0, 4.5, 0.1),
]
const _NEAR := 18.0

var _spot := _SEATS[0]
var _open := false
var _look_wait := 0.0


static func place(host: Node) -> void:
	if Engine.is_editor_hint() or host == null or host.scene_file_path.get_file() != _FILE:
		return
	if host.get_node_or_null("ProtobotLift") != null:
		return
	var node := (load("res://scenes/cog_hq/protobot_lift.gd") as GDScript).new() as Node
	node.name = "ProtobotLift"
	host.add_child(node)


func _init() -> void:
	_kind = "crd"
	_lobby_file = _FILE
	_called = "this boss battle"
	_count_from = 30.0


func _lobby_cars(host: Node) -> void:
	var car := Node3D.new()
	car.name = "CrdElevator"
	car.transform = _STEP
	host.add_child.call_deferred(car)
	for row: Array in [["outside", true], ["ready", true], ["office", 0], ["exit", false]]:
		car.set_meta(row[0], row[1])
	_cars.append(car)


func _process(delta: float) -> void:
	super(delta)
	_look_wait -= delta
	if _look_wait <= 0.0:
		_look_wait = 0.2
		_work_doors()


func _work_doors() -> void:
	if _phase == "gone" or _cars.is_empty() or not _cars[0].is_inside_tree():
		return
	var wanted := _phase in ["board", "wait", "hop"]
	if _phase == "":
		var toon := _toon()
		if toon != null:
			wanted = _near_door(toon.call("battle_point"))
		for other: ToonActor in _TRIPS.others(get_parent()):
			wanted = wanted or _near_door(other.global_position)
	if wanted == _open:
		return
	_open = wanted
	var lobby := get_parent().get_node_or_null("Geometry")
	if lobby != null and lobby.has_method("_lift"):
		lobby.call("_lift", "LiftDoor", _HIGH, wanted)


func _near_door(at: Vector3) -> bool:
	var local := _cars[0].global_transform.affine_inverse() * at
	return absf(local.x) < 14.0 and local.y > -_NEAR


func _in_door(car: Node3D, here: Vector3) -> bool:
	var local := car.global_transform.affine_inverse() * here
	return absf(local.x) < 9.0 and local.y > -5.0 and absf(local.z) < 8.0


func _begin_board(car: Node3D) -> void:
	_spot = _SEATS[0]
	super(car)


## Everyone gets a spot of their own. The rest move up when somebody hops off.
func _seat() -> Vector3:
	var riders: Array = _TRIPS.seated(_kind, 0).get("riders", [])
	var index := maxi(riders.find(ToonNet.peer_id()), 0)
	_spot = _spot.move_toward(_SEATS[mini(index, _SEATS.size() - 1)], get_process_delta_time() * 8.0)
	return _spot


func _slide(_closed: float) -> void:
	pass


func _depart() -> void:
	if _car == null:
		_release()
		return
	if _TRIPS.seated(_kind, 0).is_empty() and _age < _CLOSE_TIME + _ANSWER:
		return
	_phase = "gone"
	_PLACE.trip = "boss in"
	ToonLoading.change_to(_CRD)


## Whoever hops off has to step away before the elevator asks them again.
func _hop_off() -> void:
	super()
	_declined = true
