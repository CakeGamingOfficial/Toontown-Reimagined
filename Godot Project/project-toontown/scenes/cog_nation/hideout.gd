extends "res://scenes/cog_nation/nation_place.gd"

## The Hideout (zone 20000), inside the big case on the Lost and Found of the Cog Nation city. No Cog
## ever comes in, because the Cogs never admit that they lost anything. It is the city's playground:
## treats for Laff, a gag shop, a Toon HQ desk, a board to find a group, and a Resistance leader from
## one of the Cog HQs, who changes every day. The model and its plan come from
## tools/pipeline_pass/hideout_room.py.

const _HOOD := 20000
const _BELT := preload("res://scenes/cog_nation/lost_belt.gd")
const _BOARD := preload("res://scenes/cog_nation/group_board.gd")
const _NPC_LOOKS := preload("res://scenes/toons/npc_looks.gd")
const _RANGERS := preload("res://scenes/resistance/resistance_toon.gd")
const _BELT_LOUD := -24.0
## The Toons behind the desk: name, head, torso, legs, gender, fur color, top and its color, bottoms
## and their color, and what they wear with it.
const _OFFICERS: Array[Array] = [
	["HQ Officer", "rsl", "ms", "m", "m", 12, 1, 11, 0, 15, {"glasses": 205}],
	["HQ Officer", "cll", "md", "s", "f", 21, 1, 25, 19, 27, {"hat": 125}],
]
const _INKS: Dictionary[String, Color] = {
	"green": Color(0.16, 0.4, 0.22), "red": Color(0.78, 0.16, 0.12), "purple": Color(0.36, 0.22, 0.56),
	"yellow": Color(1.0, 0.87, 0.35), "cream": Color(1.0, 0.95, 0.82),
}

var _belt: Node3D
var _noted := false


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	# It is a playground, so a Toon can land on any of the spots in hood_places.gd.
	remove_meta("street_drop")
	var found: Variant = JSON.parse_string(FileAccess.get_file_as_string(_FOLDER + "hideout.json"))
	if not (found is Dictionary):
		return
	var plan: Dictionary = found
	for row: Array in plan["toon"]:
		_toon_words(row)
	_belt = _BELT.new()
	_belt.name = "Belt"
	_belt.set("loud", _BELT_LOUD)
	add_child(_belt)
	_belt.call("lay", plan["ride"])
	_use_painted_light()
	var desk: Array = plan["desk"]
	for index: int in mini(desk.size(), _OFFICERS.size()):
		_officer(index, desk[index] as Array)
	var spot: Array = plan["board"]
	var board := _BOARD.new()
	board.name = "GroupBoard"
	get_parent().add_child.call_deferred(board)
	board.position = Vector3(spot[0], spot[1], spot[2])
	board.rotation.y = deg_to_rad(float(spot[3]))


func _process(delta: float) -> void:
	super(delta)
	if Engine.is_editor_hint() or _belt == null:
		return
	_belt.call("work", _age, get_viewport().get_camera_3d())
	if not _noted:
		_note_visit()


## A Toon who has been here can teleport here. Somebody who only came along with a friend cannot yet.
func _note_visit() -> void:
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if toon == null or get_parent().get_node_or_null("Player") == null:
		return
	_noted = true
	var tasks := toon.get("_tasks") as ToonTasks
	if tasks == null or not tasks.nation_open() or tasks.has_teleport(_HOOD):
		return
	tasks.grant_teleport(_HOOD)
	tasks.note_hood(_HOOD)
	tasks.save()


## Nobody goes back out to the Cogs without Laff.
func _walk_out(way: String) -> void:
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	if toon != null and not _leaving and not bool(toon.get("_locked")) and bool(toon.call("_is_sad")):
		if not _told_sad:
			_told_sad = true
			toon.call("tell_too_sad")
			_push_back()
		return
	super(way)


var _told_sad := false


## A few steps back into the hall, so the message does not come up again.
func _push_back() -> void:
	var player := get_parent().get_node_or_null("Player") as Node3D
	var gate := get_node_or_null("Gate_hideout_out") as Node3D
	if player != null and gate != null:
		player.global_position = gate.to_global(Vector3(0.0, 0.0, 14.0)) + Vector3(0.0, 0.35, 0.0)
	_told_sad = false


## What the Toons wrote on cardboard, in the letters of the shop signs in Toontown.
func _toon_words(row: Array) -> void:
	var label := _letter(String(row[0]), Vector3.ZERO, Vector3(0.0, -1.0, 0.0), Vector2(row[5], row[6]), _INKS[String(row[7])])
	label.font = ToonGui.sign_font()
	var size := label.font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size)
	label.pixel_size = minf(float(row[5]) / maxf(size.x, 1.0), float(row[6]) / maxf(label.font.get_ascent(label.font_size), 1.0))
	label.position = Vector3(row[1], row[2], row[3])
	label.rotation.y = deg_to_rad(float(row[4]))


## PlaygroundToon finds them by their names, like the ones in every Toon HQ.
func _officer(index: int, spot: Array) -> void:
	var row: Array = _OFFICERS[index]
	var style := ToonStyle.new()
	style.first_name = "HQ"
	style.last_name = "Officer"
	style.head = String(row[1])
	style.torso = String(row[2])
	style.legs = String(row[3])
	style.gender = String(row[4])
	style.head_color = int(row[5])
	style.arm_color = int(row[5])
	style.leg_color = int(row[5])
	style.glove_color = 0
	style.top_tex = int(row[6])
	style.top_color = int(row[7])
	style.bot_tex = int(row[8])
	style.bot_color = int(row[9])
	var body := StaticBody3D.new()
	body.name = "Officer%d" % index
	get_parent().add_child.call_deferred(body)
	body.position = Vector3(spot[0], 0.02, spot[2])
	var actor := ToonActor.new()
	actor.name = String(row[0])
	actor.ready.connect(func() -> void:
		_NPC_LOOKS.show(actor, style, "hideout.%d" % index, row[10] as Dictionary)
		_RANGERS.turn_actor(actor, float(spot[3]) + 180.0), CONNECT_ONE_SHOT)
	body.add_child(actor)
	var shape := CapsuleShape3D.new()
	shape.radius = 0.6
	shape.height = 3.0
	var solid := CollisionShape3D.new()
	solid.shape = shape
	solid.position.y = shape.height * 0.5
	body.add_child(solid)
