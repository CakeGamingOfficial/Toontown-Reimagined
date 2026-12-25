extends Node

## Tells the Toon Stream HUD what this toon is doing: the place, the Cogs in
## the battle, and the boss. The HUD keeps its own file fresh while it is open.
## Without that file nothing here is written, so other players never notice it.

const _FILE := "user://stream_status.json"
const _ASK_EVERY := 2.0
const _LOOK_EVERY := 0.2
## A line with nothing new still goes out this often, so the HUD can tell a
## quiet toon from a closed game.
const _BEAT := 4.0
const _FRESH := 12

var _wanted := false
var _ask := 0.0
var _look := 0.0
var _beat := 0.0
var _last := ""
var _scene: Node
var _search_at := 0
var _deep_at := 0
var _nodes: Dictionary = {}


func _ready() -> void:
	# A district server has nobody to show.
	if DisplayServer.get_name() == "headless":
		set_process(false)


func _process(delta: float) -> void:
	_ask -= delta
	if _ask <= 0.0:
		_ask = _ASK_EVERY
		_wanted = _hud_open()
	if not _wanted:
		_last = ""
		return
	_beat -= delta
	_look -= delta
	if _look > 0.0:
		return
	_look = _LOOK_EVERY
	var status := _status()
	var text := JSON.stringify(status)
	if text == _last and _beat > 0.0:
		return
	_last = text
	_beat = _BEAT
	status["time"] = int(Time.get_unix_time_from_system())
	_write(JSON.stringify(status))


func _exit_tree() -> void:
	if _wanted:
		_write(JSON.stringify({"open": false}))


static func _hud_open() -> bool:
	var home := OS.get_environment("APPDATA")
	if home.is_empty():
		home = OS.get_environment("HOME")
	if home.is_empty():
		return false
	var mark := home.path_join("ToonStreamHUD/open.txt")
	if not FileAccess.file_exists(mark):
		return false
	var age := int(Time.get_unix_time_from_system()) - int(FileAccess.get_modified_time(mark))
	return absi(age) <= _FRESH


func _status() -> Dictionary:
	var out := {"open": true, "toon": 0, "place": "", "hood": "", "cogs": [], "toons": 0, "state": "", "boss": {}}
	var scene := get_tree().current_scene
	if scene == null or scene.scene_file_path.is_empty():
		return out
	var place: Dictionary = get_parent().call("place_of", scene.scene_file_path)
	out["place"] = String(place.get("details", ""))
	out["hood"] = String(place.get("state", ""))
	var file := scene.scene_file_path.get_file().get_basename()
	if file == "pick_a_toon" or file == "make_a_toon":
		return out
	out["toon"] = ToonRoster.avatar_id()
	if scene != _scene or Time.get_ticks_msec() >= _search_at:
		_search(scene)
	var meter := _found("LaffMeter") as LaffMeter
	if meter != null and meter.loadout() != null:
		out["hp"] = meter.loadout().hp
		out["max_hp"] = meter.loadout().max_hp
	var building := _found("CogBuilding")
	if building != null:
		var ride: Dictionary = building.call("ride_view")
		if not ride.is_empty():
			out["hood"] = out["place"]
			out["place"] = String(ride["place"])
	for wanted: String in ["StreetFight", "StreetBattle"]:
		var node := _found(wanted)
		var fight: Dictionary = node.call("battle_view") if node != null else {}
		if not fight.is_empty():
			out.merge(fight, true)
			break
	var bar := _found("BossBar")
	if bar != null:
		out["boss"] = bar.call("reading")
	return out


## The battle and the building hang on the scene itself, and the boss's bar on
## the boss, so those are cheap to ask for. Only the meter sits deeper, and
## looking through a whole street takes a moment, so that is not done often.
func _search(scene: Node) -> void:
	if scene != _scene:
		_scene = scene
		_deep_at = 0
		_nodes.clear()
	_search_at = Time.get_ticks_msec() + 1000
	for wanted: String in ["StreetFight", "StreetBattle", "CogBuilding"]:
		if _found(wanted) == null:
			_nodes[wanted] = scene.get_node_or_null(wanted)
	var boss := scene.get_node_or_null("DeptBoss")
	if boss != null and _found("BossBar") == null:
		_nodes["BossBar"] = boss.find_child("BossBar", true, false)
	if _found("LaffMeter") == null and Time.get_ticks_msec() >= _deep_at:
		_deep_at = Time.get_ticks_msec() + 5000
		_nodes["LaffMeter"] = scene.find_child("LaffMeter", true, false)


func _found(wanted: String) -> Node:
	var node: Variant = _nodes.get(wanted)
	if node == null or not is_instance_valid(node) or not (node as Node).is_inside_tree():
		return null
	return node as Node


## The HUD may be reading, so the finished text takes the old file's place.
static func _write(text: String) -> void:
	var file := FileAccess.open(_FILE + ".new", FileAccess.WRITE)
	if file == null:
		return
	file.store_string(text)
	file.close()
	DirAccess.rename_absolute(_FILE + ".new", _FILE)
