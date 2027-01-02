extends Node3D

## The front doors of the Cog Strongholds in the tunnels. A Toon who walks up to one is told
## what is behind it, and then goes in. Nothing in this place belongs to the Toons, so there are
## no buildings on it for the battle code to find; this stands in for the two parts of a street
## it asks for, as the hatch in Toon Hall does.
##
## The key bosses of the Broom Closet are behind doors here too, which stay locked until a ToonTask
## leads to them. See boss_places.gd.

const _DEEP := preload("res://scenes/cog_nation/deep_offices.gd")
const _PLACES := preload("res://scenes/buildings/boss_places.gd")
const _HATCH := preload("res://scenes/interiors/attic_hatch.gd")
const _RUNS := preload("res://scenes/buildings/building_runs.gd")
const _SHUTTLE := preload("res://scenes/cog_hq/facility_trips.gd")
const _REACH := 3.3
const _HALF := 4.2
const _STEP_OFF := 7.0
const _NEAR := 20.0
## The doors of the key bosses: [street, x, y, z, turn], what hangs around each, and how many keys
## a Toon has once its boss is beaten.
const KEY_DOORS: Dictionary = {
	_PLACES.PRESSURE: {"slug": "pipeline_pass", "at": [411.75, 0.0, -250.0, -90.0], "front": "res://assets/cog_nation/steam_front.glb", "keys": 1},
	_PLACES.SWEEP: {"slug": "pipeline_pass", "at": [329.0, 0.0, -193.78, 18.95], "front": "res://assets/cog_nation/sweep_front.glb", "keys": 2},
	_PLACES.LOCKOUT: {"slug": "pipeline_pass", "at": [105.0, 0.0, -127.72, 180.0], "front": "res://assets/cog_nation/lock_front.glb", "keys": 3},
}

## As [block, x, y, z, turn], from the plan of the model.
var doors: Array = []
## The street they are on.
var slug := ""

var _scene: Node3D
var _toon: Node
var _rider: Node
var _off := true
var _busy := false
## The ones this Toon has already said yes to since they came here.
var _told: Dictionary[int, bool] = {}


func _ready() -> void:
	name = "DeepDoors"
	add_to_group("boss_door")
	doors = doors.duplicate()
	for id: String in KEY_DOORS:
		if String(KEY_DOORS[id]["slug"]) == slug:
			_hang(id)
	_scene = get_tree().current_scene as Node3D
	_street.call_deferred()


func _hang(id: String) -> void:
	var at: Array = KEY_DOORS[id]["at"]
	var door: Array = [int(_PLACES.of(id)["block"]), at[0], at[1], at[2], at[3]]
	doors.append(door)
	var front := (load(String(KEY_DOORS[id]["front"])) as PackedScene).instantiate() as Node3D
	front.name = "Front_" + id
	front.transform = _frame(door)
	for item: Node in front.find_children("*", "MeshInstance3D", true, false):
		(item as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(front)


func _place_of(door: Array) -> String:
	return _PLACES.at(slug, int(door[0]))


## A key boss lets in a Toon who has his ToonTask or a Bounty on him, and one who has beaten him and
## came back to help. The other doors are open to everybody.
func _lets_in(id: String) -> bool:
	if not KEY_DOORS.has(id):
		return true
	var tasks := _toon.get("_tasks") as ToonTasks
	return tasks != null and (tasks.has_boss(id) or tasks.closet_keys() >= int(KEY_DOORS[id]["keys"]) or tasks.has_bounty(_PLACES.gallery_id(id)))


## Where the arrow of a ToonTask points for a key boss, or nowhere.
func place_for(id: String) -> Vector3:
	for door: Array in doors:
		if _place_of(door) == id:
			return _frame(door) * Vector3(0.0, 0.0, _REACH + 1.0)
	return Vector3.INF


func _street() -> void:
	_scene = get_parent().get_parent() as Node3D
	if _scene == null:
		return
	if not _scene.has_node("StreetBuildings"):
		var stand := _HATCH.Stand.new()
		stand.name = "StreetBuildings"
		stand.district_id = ToonNet.district_id()
		stand.street_slug = slug
		stand.painter = (load("res://scenes/streets/street_buildings.gd") as GDScript).new()
		_scene.add_child(stand)
	if not _scene.has_node("CogBuilding"):
		_rider = (load("res://scenes/buildings/cog_building.gd") as GDScript).new()
		_rider.name = "CogBuilding"
		_scene.add_child(_rider)
	else:
		_rider = _scene.get_node("CogBuilding")


func _process(_delta: float) -> void:
	if _toon == null and _scene != null:
		_toon = _scene.get_node_or_null("PlaygroundToon")
	if _busy or _toon == null or _rider == null or bool(_rider.call("inside")) or bool(_toon.get("_locked")) or bool(_toon.call("battle_busy")):
		return
	var here: Vector3 = _toon.call("battle_point")
	var at := _door_by(here, _STEP_OFF)
	if at.is_empty():
		_off = true
		return
	var spot := _frame(at).affine_inverse() * here
	if _off and absf(spot.x) < _HALF and spot.z < _REACH and spot.y < 4.0:
		_off = false
		_enter(at)


func _frame(door: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(door[4]))), Vector3(door[1], door[2], door[3]))


func _door_by(here: Vector3, reach: float) -> Array:
	for door: Array in doors:
		if Vector2(here.x - float(door[1]), here.z - float(door[3])).length() < reach:
			return door
	return []


func _enter(door: Array, sure := false) -> void:
	_busy = true
	var block := int(door[0])
	var id := _place_of(door)
	if not _lets_in(id):
		_toon.call("show_notice", String(_PLACES.of(id)["locked"]))
		_busy = false
		return
	var about: Dictionary = _PLACES.of(id) if KEY_DOORS.has(id) else _DEEP.of(id)
	if not sure:
		if not _told.has(block) and not KEY_DOORS.has(id):
			var lines := PackedStringArray(["%s is a Cog Stronghold!" % String(about["title"]), "Six floors of the toughest Cogs, and a boss at the top.", "You should bring friends and plenty of gags."])
			if not bool(await _toon.call("ask_choice", lines, "Go in", "Not now")) or not is_inside_tree():
				_busy = false
				return
			_told[block] = true
		if not bool(await _toon.call("confirm_danger", String(about["title"]))) or not is_inside_tree():
			_busy = false
			return
	_toon.set("_locked", true)
	_toon.call("_fade_black")
	await get_tree().create_timer(0.45).timeout
	if not is_inside_tree():
		return
	var frame := _frame(door)
	var back := frame * Vector3(0.0, 0.2, _STEP_OFF + 1.5)
	var facing := wrapf(float(door[4]) + 180.0, -180.0, 180.0)
	_rider.call("visit_place", block, back, facing)
	var there := false
	for _try: int in 40:
		await get_tree().create_timer(0.1).timeout
		if not is_inside_tree():
			return
		if bool(_rider.call("inside")):
			there = true
			break
	if not there:
		_toon.call("visit_friend", back, facing)
	_toon.set("_locked", false)
	_toon.call("_lift_blackout")
	_busy = false


## boarding_group.gd asks this to see whether a group can start here.
func near_boss() -> String:
	if _toon == null or _rider == null or bool(_rider.call("inside")):
		return ""
	var door := _door_by(_toon.call("battle_point"), _NEAR)
	return _place_of(door) if not door.is_empty() and _lets_in(_place_of(door)) else ""


## The leader pressed GO. There are several of these, so everybody goes where the leader is.
func visit_with_group(_id: String) -> void:
	if _busy or _toon == null or _rider == null or bool(_rider.call("inside")) or bool(_toon.call("battle_busy")):
		return
	var door := _where_leader_is()
	if not door.is_empty():
		_enter(door, true)


func _where_leader_is() -> Array:
	var spot: Vector3 = _toon.call("battle_point")
	var leader := int(BoardingParty.my_group().get("leader", 0))
	if leader != ToonNet.peer_id():
		for other: ToonActor in _SHUTTLE.others(_scene):
			if int(other.get_meta("peer", 0)) == leader:
				spot = other.global_position
	if spot.y > 200.0:
		# The leader is in the waiting room already, and the rooms are in a row by block.
		for door: Array in doors:
			if absf(_RUNS.room_origin(int(door[0])).x - spot.x) < 50.0:
				return door
		return []
	var best: Array = []
	for door: Array in doors:
		if best.is_empty() or Vector2(spot.x - float(door[1]), spot.z - float(door[3])).length() < Vector2(spot.x - float(best[1]), spot.z - float(best[3])).length():
			best = door
	return best
