extends Node3D

## The trail of the missing Rangers: the sign-in sheet by the cabin in Chip 'n Dale's Park,
## what they dropped on Pipeline Pass, and the two Cogs who gossip by the pipes there. The
## ToonTasks are in taskline/chairman.json. Everything here is only in this Toon's own game.
## The models come from tools/pipeline_pass/ranger_things.py.

const _PARTS := preload("res://scenes/quests/taskline/task_parts.gd")
const _BITS := "res://assets/cog_nation/ranger_bits.glb"
const _PARK := 6000
const _UNDER_CABIN := 20300
const _PASS := 20100
const _REACH := 3.8
const _WALKED_OFF := 9.0
## Beside the mouth of the cabin's tunnel, on the gate's own axes.
const _SHEET_AT := Vector3(9.6, 0.0, 15.0)
const _ELEVATOR := Vector3(0.0, 0.0, -31.0)
const _SHEET_SAYS := "TUNNEL SIGN-IN SHEET\nIn: Doug, Mina, Cole and Wanda\nOut: nobody\n\nWanda wrote \"I know the way!\" by her name."
const _SHEET_LINES: Array[String] = ["PLEASE SIGN IN", "Doug Tunnels", "Mina Shaft", "Cole Mines", "Wanda Off", "PLEASE SIGN OUT"]
## Each thing they dropped: its part of the model, where it is, which way it looks, how big it is, and what it tells.
const _DROPPED: Dictionary = {
	"scarf": ["Scarf", Vector3(-22.0, 0.0, -62.0), 70.0, 1.0, "You found a green scarf! Every Ranger has one. This one has mustard on it."],
	"sandwich": ["Sandwich", Vector3(-16.0, 0.0, -122.0), 50.0, 1.25, "You found a sandwich! The toothpick says \"37 of 40\"."],
	"map": ["Map", Vector3(50.0, 0.0, -180.0), 20.0, 1.3, "You found Wanda's map! North is at the bottom. She was holding it upside down."],
}
## Cogs who stand and talk, by the trail their ToonTask names: where the two of them stand, and
## what they say, one after the other.
const TALKERS: Dictionary = {
	"pipes": [Vector3(79.5, 0.0, -140.5), Vector3(85.0, 0.0, -139.5), [
		"Did you hear? No broom has gone missing all week.",
		"That's the three locks. One key each, for the three biggest Cogs down here.",
		"So who got the Dustpan Key?",
		"The Pressure Point. He keeps it in the boiler room, where it's hot.",
		"Has anybody asked him for it?",
		"Once. He blew his top. We're still looking for his hat.",
	]],
}

var _toon: Node
var _tasks: ToonTasks
var _events: Node3D
var _place := 0
var _look := 0.0
var _sheet: Node3D
var _read := false
var _things: Dictionary[String, Node3D] = {}


static func attach(events: Node3D, toon: Node, tasks: ToonTasks, place: int) -> void:
	if not place in [_PARK, _UNDER_CABIN, _PASS]:
		return
	var node := (load("res://scenes/cog_nation/ranger_trail.gd") as GDScript).new() as Node3D
	node.name = "RangerTrail"
	node.set("_toon", toon)
	node.set("_tasks", tasks)
	node.set("_events", events)
	node.set("_place", place)
	events.add_child(node)


func _process(delta: float) -> void:
	if not is_instance_valid(_toon) or not bool(_toon.get("_active")):
		return
	_look -= delta
	if _look <= 0.0:
		_look = 0.4
		_arrive()
		_put_sheet()
		_drop_things()
	if bool(_toon.get("_locked")) or bool(_toon.call("battle_busy")):
		return
	_read_sheet()
	_pick_up()


## Getting here is all that the ride down asks for.
func _arrive() -> void:
	for job: Dictionary in _tasks.open_parts(["reach"]):
		if _PARTS.counts_in(job["part"], _place):
			_events.call("_report", {"kind": "reach"})
			return


func _finds(trail: String) -> Array[Dictionary]:
	return _tasks.open_parts(["find"]).filter(func(job: Dictionary) -> bool: return String(job["part"].get("trail", "")) == trail)


func _model(part: String) -> Node3D:
	var packed := load(_BITS) as PackedScene
	if packed == null:
		return null
	var whole := packed.instantiate() as Node3D
	var found := whole.find_child(part, true, false) as Node3D
	if found == null:
		whole.free()
		return null
	found.owner = null
	found.get_parent().remove_child(found)
	whole.free()
	return found


func _ground(near: Vector3) -> Vector3:
	return _events.call("_ground", near)


# The sign-in sheet

## It is there for everybody who knows about the tunnel. The cabin's own model comes a moment after the park.
func _put_sheet() -> void:
	if _place != _PARK or _sheet != null or not _tasks.nation_open():
		return
	var cabin := _events.get_parent().find_child("linktunnel_cn_20300_DNARoot", true, false)
	var gate := cabin.find_child("tunnel_gate", true, false) as Node3D if cabin != null else null
	if gate == null:
		return
	_sheet = _model("Sheet")
	if _sheet == null:
		return
	add_child(_sheet)
	_sheet.global_position = _ground(gate.to_global(_SHEET_AT))
	var out := gate.global_basis.z
	_sheet.rotation.y = atan2(out.x, out.z)
	for index: int in _SHEET_LINES.size():
		var heading := index == 0 or index == _SHEET_LINES.size() - 1
		var words := Label3D.new()
		words.text = _SHEET_LINES[index]
		words.font = ToonGui.sign_font() if heading else ToonGui.font()
		words.font_size = 64
		words.outline_size = 0
		words.pixel_size = 0.0045 if heading else 0.0062
		words.modulate = Color(0.55, 0.12, 0.1) if heading else Color(0.13, 0.16, 0.42)
		words.shaded = false
		words.double_sided = false
		words.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
		words.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tilt := Basis(Vector3.RIGHT, deg_to_rad(-16.0))
		words.transform = Transform3D(tilt, Vector3(0.0, 4.6, 0.0) + tilt * Vector3(-0.15, 1.5 - index * 0.52, 0.19))
		_sheet.add_child(words)


func _read_sheet() -> void:
	if _sheet == null:
		return
	var gap := _gap(_sheet.global_position)
	if gap > _WALKED_OFF:
		_read = false
	elif gap < _REACH + 0.8 and not _read:
		_read = true
		_toon.call("show_popup", _SHEET_SAYS)
		for job: Dictionary in _finds("sheet"):
			_events.call("_report", {"kind": "find", "key": String(job["part"]["key"])})


# What they dropped

func _drop_things() -> void:
	if _place != _PASS:
		return
	var wanted: Array[String] = []
	for job: Dictionary in _finds("dropped"):
		var had: Array = (job["more"].get("seen", {}) as Dictionary).get(str(job["index"]), [])
		for which: String in _DROPPED:
			if not had.has(which):
				wanted.append(which)
	for which: String in wanted:
		if _things.has(which):
			continue
		var row: Array = _DROPPED[which]
		var thing := _model(String(row[0]))
		if thing == null:
			continue
		add_child(thing)
		thing.global_position = _ground(row[1])
		thing.rotation.y = deg_to_rad(float(row[2]))
		thing.scale = Vector3.ONE * float(row[3])
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.93, 0.6)
		glow.light_energy = 1.6
		glow.omni_range = 8.0
		glow.position.y = 2.6
		thing.add_child(glow)
		_things[which] = thing
	for which: String in _things.keys():
		if not wanted.has(which):
			_things[which].queue_free()
			_things.erase(which)


func _pick_up() -> void:
	for which: String in _things:
		var thing := _things[which]
		if _gap(thing.global_position) > _REACH:
			continue
		_things.erase(which)
		thing.queue_free()
		_events.call("_tell", String((_DROPPED[which] as Array)[4]))
		for job: Dictionary in _finds("dropped"):
			_events.call("_report", {"kind": "find", "key": String(job["part"]["key"]), "spot": which})
		return


func _gap(spot: Vector3) -> float:
	var here: Vector3 = _toon.call("battle_point")
	return Vector2(spot.x - here.x, spot.z - here.z).length() if absf(spot.y - here.y) < 6.0 else INF


## Where the arrow points for a ToonTask that is on this trail, or nowhere.
func point_for(quest_id: int) -> Vector3:
	var best := Vector3.INF
	for job: Dictionary in _tasks.open_parts(["find", "reach", "cog", "listen"]):
		if int(job["id"]) != quest_id:
			continue
		if _place == _UNDER_CABIN and int(job["part"].get("zone", 0)) == _PASS:
			return _ELEVATOR
		if String(job["part"].get("trail", "")) == "sheet" and _sheet != null:
			return _sheet.global_position
		if String(job["part"].get("trail", "")) == "dropped":
			for thing: Node3D in _things.values():
				if not best.is_finite() or _gap(thing.global_position) < _gap(best):
					best = thing.global_position
	return best
