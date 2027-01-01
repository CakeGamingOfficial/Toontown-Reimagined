extends "res://scenes/cog_hq/office_elevator.gd"

## The Cogs' secret elevator, between the room under the cabin and Pipeline Pass. Up to
## four Toons ride it together. The car really does go down the shaft in the room itself,
## past dirt, roots, lost things, pipes and steel, and the next place loads at the bottom.
## Everyone else sees the car go and come back.

const _NATION := preload("res://scenes/cog_hq/protobot_place.gd")
const _LINKS := preload("res://scenes/places/tunnel_links.gd")
const _CAR := "res://assets/cog_nation/shaft_car.glb"
const _GATE := "res://assets/cog_nation/shaft_gate.glb"
const _INTO := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
## Each end: where the doorway is, how far the car goes and for how long, and where it comes out.
const _ENDS: Dictionary[String, Dictionary] = {
	"dig_room.tscn": {"which": 0, "door": Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -32.0)), "far": -420.0, "time": 19.0, "way": "nation down", "scene": "res://scenes/cog_nation/pipeline_pass.tscn"},
	"pipeline_pass.tscn": {"which": 1, "door": Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)), Vector3(0.0, 0.0, 40.0)), "far": 100.0, "time": 7.0, "way": "nation up", "scene": "res://scenes/cog_nation/dig_room.tscn"},
}
const _SPOTS: Array[Vector3] = [Vector3(-2.2, 5.0, 0.1), Vector3(2.2, 5.0, 0.1), Vector3(-4.6, 8.6, 0.1), Vector3(4.6, 8.6, 0.1)]
const _GATE_SLIDE := 6.6
const _CAR_BACK := 14.0
const _HOME_SPEED := 160.0
## The parts of the ride down where the car catches, and where it drops.
const _CATCH := 0.42
const _DROP := 0.52
const _JOLT := "res://assets/cog_hq/audio/CHQ_FACT_door_open_final.ogg"

## Somebody here has just come off the ride.
static var _landed := false

var _end: Dictionary = {}
var _model: Node3D
var _leaves: Array[Node3D] = []
var _gate_wall: CollisionShape3D
var _gate_shut := 0.0
var _ride := 0.0
var _high := 0.0
var _caught := false
var _away := 0.0


static func place(host: Node) -> void:
	if Engine.is_editor_hint() or host == null or not _ENDS.has(host.scene_file_path.get_file()):
		return
	if host.get_node_or_null("CogShaft") != null:
		return
	var node := (load("res://scenes/cog_nation/cog_shaft.gd") as GDScript).new() as Node
	node.name = "CogShaft"
	# After the other Toons have been moved for the frame, see _carry_others.
	node.process_priority = 20
	host.add_child(node)


func _lobby_cars(host: Node) -> void:
	var file := host.scene_file_path.get_file()
	_end = _ENDS[file]
	_kind = "shaft"
	_lobby_file = file
	var stand := Node3D.new()
	stand.name = "ShaftStand"
	stand.transform = _end["door"]
	host.add_child.call_deferred(stand)
	_model = (load(_CAR) as PackedScene).instantiate() as Node3D
	stand.add_child(_model)
	_paint(_model)
	var gate := (load(_GATE) as PackedScene).instantiate() as Node3D
	stand.add_child(gate)
	_paint(gate)
	for title: String in ["GateL", "GateR"]:
		_leaves.append(gate.find_child(title, true, false) as Node3D)
	var body := StaticBody3D.new()
	body.name = "ShaftSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	stand.add_child(body)
	for row: Array in [[Vector3(1.0, 14.0, _CAR_BACK), Vector3(-7.6, 7.0, -7.0)], [Vector3(1.0, 14.0, _CAR_BACK), Vector3(7.6, 7.0, -7.0)], [Vector3(16.0, 14.0, 1.0), Vector3(0.0, 7.0, -14.2)]]:
		_wall(body, row[0], row[1])
	_gate_wall = _wall(body, Vector3(16.0, 14.0, 0.8), Vector3(0.0, 7.0, 0.4))
	_gate_wall.disabled = true
	var car := Node3D.new()
	car.name = "ShaftCar"
	car.transform = Transform3D(_INTO, Vector3.ZERO)
	stand.add_child(car)
	for meta: Array in [["outside", true], ["ready", true], ["office", int(_end["which"])], ["exit", false]]:
		car.set_meta(meta[0], meta[1])
	_cars.append(car)
	_hold_gate(0.0)


func _wall(body: StaticBody3D, size: Vector3, at: Vector3) -> CollisionShape3D:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position = at
	body.add_child(shape)
	return shape


func _paint(model: Node3D) -> void:
	for item: Node in model.find_children("*", "MeshInstance3D", true, false):
		var part := item as MeshInstance3D
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for index: int in part.mesh.get_surface_count():
			var paint := part.mesh.surface_get_material(index) as BaseMaterial3D
			if paint != null:
				paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				paint.vertex_color_use_as_albedo = true
				paint.vertex_color_is_srgb = true


func _process(delta: float) -> void:
	if _landed:
		_declined = true
		_land()
	if _phase == "ride":
		_step_ride(delta)
		return
	super(delta)
	if _phase == "" or _phase == "wait":
		_follow_others(delta)


## Nobody is asked whether they are sure. It is only a ride.
func _deeper(_car_node: Node3D) -> bool:
	return false


func _offer() -> void:
	if _gate_shut > 0.3 or not _cars[0].is_inside_tree():
		return
	super()


func _in_door(car: Node3D, here: Vector3) -> bool:
	var local := car.global_transform.affine_inverse() * here
	return absf(local.x) < 7.0 and local.y > 1.5 and local.y < _CAR_BACK and absf(local.z) < 6.0


## Everyone gets a place of their own, and the places close up when somebody hops off.
func _seat() -> Vector3:
	var riders: Array = _TRIPS.seated(_kind, int(_end["which"])).get("riders", [])
	return _SPOTS[clampi(riders.find(ToonNet.peer_id()), 0, _SPOTS.size() - 1)]


## The bars slide shut in place of doors.
func _slide(closed: float) -> void:
	_hold_gate(closed)


func _hold_gate(shut: float) -> void:
	_gate_shut = clampf(shut, 0.0, 1.0)
	for index: int in _leaves.size():
		if _leaves[index] != null:
			_leaves[index].position.x = (-1.0 if index == 0 else 1.0) * _GATE_SLIDE * (1.0 - _gate_shut)
	if _gate_wall != null:
		_gate_wall.disabled = _gate_shut < 0.5


func _depart() -> void:
	if _car == null:
		_release()
		return
	if _TRIPS.seated(_kind, int(_end["which"])).is_empty() and ToonNet.networked() and _age < _CLOSE_TIME + _ANSWER:
		return
	_phase = "ride"
	_ride = 0.0
	_caught = false
	_LINKS.request_scene(String(_end["scene"]))


func _step_ride(delta: float) -> void:
	var toon := _toon()
	if toon == null:
		_release()
		return
	_ride += delta
	var part := clampf(_ride / float(_end["time"]), 0.0, 1.0)
	_raise(float(_end["far"]) * _fallen(part))
	var stand := _cars[0].global_transform
	var seat := stand * _seat() + Vector3(0.0, _high, 0.0)
	# They turn round to watch the wall go by, where the camera can see them.
	toon.call("visit_friend", seat, _heading(stand.basis.y))
	_carry_others()
	_animate(0.0)
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var sway := sin(_ride * 0.5) * 7.0
		var jolt := Vector3(sin(_ride * 61.0), sin(_ride * 73.0 + 1.0), 0.0) * _shake(part)
		camera.global_position = stand * Vector3(sway, 35.0, 9.0) + Vector3(0.0, _high, 0.0) + jolt
		camera.look_at(stand * Vector3(0.0, 4.0, 4.6) + Vector3(0.0, _high, 0.0), Vector3.UP)
	if part < 1.0:
		return
	_phase = "gone"
	_NATION.trip = String(_end["way"])
	_landed = true
	ToonLoading.change_to(String(_end["scene"]))


## Word of where the others are always comes a little late, and at this speed that left them
## hanging in the air over the car. Whoever is in it stands on its floor.
func _carry_others() -> void:
	for other: ToonActor in _TRIPS.others(get_parent()):
		var local := _cars[0].global_transform.affine_inverse() * other.global_position
		if absf(local.x) < 7.4 and local.y > 0.0 and local.y < _CAR_BACK:
			other.global_position.y = (_cars[0].global_transform * _SPOTS[0]).y + _high


## How far along the ride is. On the way down the car creeps past the dirt, catches on
## something with a jolt, hangs there, and then the Cogs let go of the brake.
func _fallen(part: float) -> float:
	if int(_end["which"]) == 1:
		return lerpf(part * part, part, 0.45)
	if part < _CATCH:
		return 0.34 * part / _CATCH
	if part < _DROP:
		if not _caught:
			_caught = true
			_once(_JOLT)
		return 0.34
	var after := (part - _DROP) / (1.0 - _DROP)
	return 0.34 + 0.66 * lerpf(after * after, 1.0 - pow(1.0 - after, 2.0), after)


func _shake(part: float) -> float:
	if int(_end["which"]) == 1:
		return 0.05
	if part >= _CATCH and part < _DROP:
		return 1.1 * maxf(0.0, 1.0 - (part - _CATCH) * 14.0)
	return 0.28 if part > _DROP and part < 0.93 else 0.05


func _raise(height: float) -> void:
	_high = height
	if _model != null:
		_model.position.y = height


## Someone else's ride: the car goes where the Toons in it are, and comes back for the next.
func _follow_others(delta: float) -> void:
	if _model == null or not _cars[0].is_inside_tree():
		return
	var found := INF
	for other: ToonActor in _TRIPS.others(get_parent()):
		var local := _cars[0].global_transform.affine_inverse() * other.global_position
		if absf(local.x) < 7.4 and local.y > 0.0 and local.y < _CAR_BACK and absf(local.z) > 1.0 and absf(local.z) < absf(float(_end["far"])) + 20.0:
			found = local.z if absf(local.z) > absf(found) or found == INF else found
	if found != INF:
		_away = 1.5
		_raise(move_toward(_high, found, maxf(absf(found - _high) * 8.0, 20.0) * delta))
	elif _high != 0.0:
		_away -= delta
		if _away <= 0.0:
			_raise(move_toward(_high, 0.0, _HOME_SPEED * delta))
	if _phase == "":
		_hold_gate(move_toward(_gate_shut, 1.0 if absf(_high) > 0.5 else 0.0, delta * 2.0))


## The ride is a seat on a trip like any other. Once it is over the seat is given back, and
## whoever got out is not asked straight back in.
func _land() -> void:
	var toon := _toon()
	if toon == null or bool(toon.get("_locked")):
		return
	_landed = false
	_declined = true
	_TRIPS.unseat()
	toon.call("_show_zone_title")
