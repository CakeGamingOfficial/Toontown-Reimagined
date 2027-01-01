extends Node3D

## The way up to The Wet Blanket: a ladder behind the Silly Meter that goes to a hatch in the
## ceiling of Toon Hall. It is only there for Toons whose ToonTask leads to him, and for the
## ones who have already beaten him and want another go.
##
## The mini-boss code was written for streets, so this also stands in for the two parts of a
## street that it asks for. See boss_places.gd for the attic itself.

const _PLACES := preload("res://scenes/buildings/boss_places.gd")
const _ART := "res://assets/buildings/boss/damp_"
## Behind the meter as seen from the front door. The bottom of the ladder.
const FOOT := Vector3(-13.0, 0.0, -13.0)
const _RUNG := 10.0
const _REACH := 2.1
const _CLIMB := 2.2

var _hall: Node3D
var _toon: Node
var _fight: Node
var _rider: Node
var _top := 30.0
var _look := 0.0
var _off := true
var _busy := false


## What a street has for the battle code to find. There is nobody on it.
class Stand extends Node3D:
	var district_id := -1
	var street_slug := ""
	var visuals := false
	var painter: Node

	func paint_elevator(elevator: Node, floors: int, story: int) -> void:
		painter.call("paint_elevator", elevator, floors, story)

	func _exit_tree() -> void:
		if painter != null:
			painter.queue_free()
			painter = null


static func attach(hall: Node3D) -> void:
	var node := (load("res://scenes/interiors/attic_hatch.gd") as GDScript).new() as Node3D
	node.name = "AtticHatch"
	hall.add_child(node)


static func open_for(tasks: ToonTasks) -> bool:
	if tasks == null or tasks.lane_step("silly.meter") < 0:
		return false
	return tasks.has_boss(_PLACES.BLANKET) or tasks.lane_done("silly.meter")


func _ready() -> void:
	add_to_group("boss_door")
	_hall = get_parent() as Node3D
	visible = false


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.5
		if not visible and open_for(ToonTasks.live()):
			_open()
	if visible and not _busy:
		_walk_up()


func _open() -> void:
	visible = true
	_top = _ceiling()
	_build()
	_street()
	_toon = _hall.get_node_or_null("PlaygroundToon")


## How high the dome is over the ladder.
func _ceiling() -> float:
	var from := _hall.to_global(FOOT + Vector3.UP * 3.0)
	var found := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * 90.0))
	return _hall.to_local(found["position"]).y if not found.is_empty() else 30.0


func _build() -> void:
	# It faces the front door, so the sign can be read from there.
	var turn := atan2(FOOT.x, FOOT.z) + PI
	var foot := Node3D.new()
	foot.name = "Ladder"
	add_child(foot)
	foot.position = FOOT
	foot.rotation.y = turn
	var ladder := load(_ART + "ladder.glb") as PackedScene
	var count := maxi(ceili((_top - 1.0) / _RUNG), 1)
	for index in count:
		var part := ladder.instantiate() as Node3D
		foot.add_child(part)
		part.scale.y = (_top - 1.0) / (_RUNG * count)
		part.position.y = (_top - 1.0) / count * index
	var hatch := (load(_ART + "hatch.glb") as PackedScene).instantiate() as Node3D
	foot.add_child(hatch)
	hatch.position = Vector3(0.0, _top - 1.6, 0.0)
	var sign_board := (load(_ART + "sign.glb") as PackedScene).instantiate() as Node3D
	foot.add_child(sign_board)
	sign_board.position = Vector3(5.2, 3.9, 0.4)
	var body := StaticBody3D.new()
	foot.add_child(body)
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 10.0, 0.4)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = 5.0
	body.add_child(shape)


func _street() -> void:
	if _hall.has_node("StreetSuits"):
		return
	for called: String in ["StreetSuits", "StreetBuildings"]:
		var stand := Stand.new()
		stand.name = called
		stand.district_id = ToonNet.district_id()
		stand.street_slug = _PLACES.HALL
		stand.painter = (load("res://scenes/streets/street_buildings.gd") as GDScript).new()
		_hall.add_child(stand)
	(load("res://scenes/battle/street_fight.gd") as GDScript).call("attach", _hall)
	_fight = _hall.get_node_or_null("StreetFight")
	_rider = (load("res://scenes/buildings/cog_building.gd") as GDScript).new()
	_rider.name = "CogBuilding"
	_hall.add_child(_rider)


func near_boss() -> String:
	if not visible or _toon == null:
		return ""
	var here: Vector3 = _hall.to_local(_toon.call("battle_point"))
	return _PLACES.BLANKET if Vector2(here.x - FOOT.x, here.z - FOOT.z).length() < 20.0 else ""


## The leader of the Boarding Group pressed GO.
func visit_with_group(_id: String) -> void:
	if visible and not _busy and _toon != null and _rider != null and not bool(_rider.call("inside")):
		_off = false
		_climb(true)


func _walk_up() -> void:
	if _toon == null or _rider == null or bool(_rider.call("inside")) or bool(_toon.get("_locked")) or bool(_toon.call("battle_busy")):
		return
	var here: Vector3 = _hall.to_local(_toon.call("battle_point"))
	var gap := Vector2(here.x - FOOT.x, here.z - FOOT.z).length()
	# Coming back down leaves the Toon beside the ladder. They have to step away first.
	if gap > _REACH + 1.5:
		_off = true
	elif _off and gap < _REACH and here.y < 3.0:
		_off = false
		_climb()


func _climb(sure := false) -> void:
	_busy = true
	var place: Dictionary = _PLACES.of(_PLACES.BLANKET)
	if not sure and not bool(await _toon.call("confirm_danger", String(place["title"]))) or not is_inside_tree():
		_busy = false
		return
	_toon.set("_locked", true)
	var out := Vector3(-FOOT.x, 0.0, -FOOT.z).normalized()
	var foot := _hall.to_global(FOOT + out * 0.75)
	var facing := rad_to_deg(atan2(out.x, out.z))
	var player := _toon.call("local_toon") as ToonActor
	var from: Vector3 = _toon.call("battle_point")
	foot.y = from.y
	_toon.call("visit_friend", from, facing)
	var age := 0.0
	var dark := false
	while age < _CLIMB:
		await get_tree().process_frame
		if not is_inside_tree() or not is_instance_valid(player):
			return
		age += get_process_delta_time()
		player.pose_action("climb", 1.5 + age * 1.3)
		var up := maxf(age - 0.35, 0.0) * 5.0
		_toon.call("visit_friend", from.lerp(foot, clampf(age / 0.35, 0.0, 1.0)) + Vector3.UP * up, facing)
		if age > _CLIMB - 0.6 and not dark:
			dark = true
			_toon.call("_fade_black")
	player.end_action("climb")
	var back := _hall.to_global(FOOT + out * 4.6)
	back.y = from.y
	_rider.call("visit_place", int(place["block"]), back, wrapf(facing + 180.0, -180.0, 180.0))
	var there := false
	for _try in 40:
		await get_tree().create_timer(0.1).timeout
		if not is_inside_tree():
			return
		if bool(_rider.call("inside")):
			there = true
			break
	if not there:
		_toon.call("visit_friend", back, wrapf(facing + 180.0, -180.0, 180.0))
	_toon.set("_locked", false)
	_toon.call("_lift_blackout")
	_busy = false
