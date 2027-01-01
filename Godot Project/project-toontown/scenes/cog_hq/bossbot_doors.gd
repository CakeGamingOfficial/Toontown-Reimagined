extends Node

## DistributedCogHQDoor, for the two HQs with one boss door. door_0 on the country club opens the
## Bossbot lobby, door_0 in the train yard opens the Cashbot lobby, and the lobby doors come back
## out. Walking forward into door_origin_0 starts the trip. The landing is four feet in front of
## that origin, whose Y points through the door, away from where Toons stand.

const _WAYS: Dictionary[String, String] = {
	"bossbot_country_club.tscn": "res://scenes/cog_hq/bossbot_lobby.tscn",
	"bossbot_lobby.tscn": "res://scenes/cog_hq/bossbot_country_club.tscn",
	"cashbot_trainyard.tscn": "res://scenes/cog_hq/cashbot_lobby.tscn",
	"cashbot_lobby.tscn": "res://scenes/cog_hq/cashbot_trainyard.tscn",
}
const _LOCKED: Dictionary[String, String] = {
	"bossbot_country_club.tscn": "You'll get caught going in there as a Toon! You need to complete your Bossbot Disguise first!\n\nYou can win suit parts on the Cog Golf Courses.",
	"cashbot_trainyard.tscn": "You'll get caught going in there as a Toon! You need to complete your Cashbot Disguise first!\n\nYou can win suit parts in the Mints.",
}
const _WORN_SUIT := preload("res://scenes/cogs/worn_suit.gd")
const _KEYS := preload("res://scenes/shticker/keybinds.gd")
const _REACH := 2.4
const _THROUGH := 4.0

## The scene a Toon is on their way to, or empty. PlaygroundToon reads it.
static var trip := ""

var _origin: Node3D
var _ready_walk := true


static func place(host: Node) -> void:
	if Engine.is_editor_hint() or host == null:
		return
	var file := host.scene_file_path.get_file()
	if not _WAYS.has(file):
		return
	if host.get_node_or_null("BossbotDoors") != null:
		return
	var script := load("res://scenes/cog_hq/bossbot_doors.gd") as GDScript
	var node := script.new() as Node
	node.name = "BossbotDoors"
	host.add_child(node)


static func arrival(host: Node) -> Dictionary:
	var taken := trip
	trip = ""
	if taken == "" or host == null or host.scene_file_path != taken:
		return {}
	var origin := _origin_of(host)
	if origin == null:
		return {}
	var through := -origin.global_basis.y
	through.y = 0.0
	if through.length_squared() < 0.0001:
		through = Vector3(0.0, 0.0, -1.0)
	through = through.normalized()
	var point := origin.global_position + through * _THROUGH
	point.y = origin.global_position.y
	return {
		"point": point,
		"heading": rad_to_deg(atan2(-through.x, -through.z)),
	}


func _ready() -> void:
	_origin = _origin_of(get_parent())


func _physics_process(_delta: float) -> void:
	if _origin == null:
		return
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if toon == null or bool(toon.call("battle_busy")):
		return
	# PlaygroundToon parents Player to the neighborhood, next to itself.
	var body := get_parent().get_node_or_null("Player") as Node3D
	if body == null:
		return
	var here := body.global_position
	var there := _origin.global_position
	var close := Vector2(here.x, here.z).distance_to(Vector2(there.x, there.z)) <= _REACH
	close = close and absf(here.y - there.y) < 3.0
	if not close:
		_ready_walk = true
		return
	if not _ready_walk or not _KEYS.ahead():
		return
	if BoardingParty.has_active_group():
		BoardingParty.warn_leave()
		_ready_walk = false
		return
	_ready_walk = false
	var file := get_parent().scene_file_path.get_file()
	if _WORN_SUIT.kept_out(_WAYS[file]) != "":
		toon.call("show_popup", _LOCKED[file])
		return
	trip = _WAYS[file]
	toon.set("_locked", true)
	ToonLoading.change_to(trip)


static func _origin_of(host: Node) -> Node3D:
	return _find(host, "door_origin_0")


static func _find(node: Node, wanted: String) -> Node3D:
	if node == null:
		return null
	if node is Node3D and String(node.name) == wanted:
		return node as Node3D
	for child in node.get_children():
		var found := _find(child, wanted)
		if found != null:
			return found
	return null
