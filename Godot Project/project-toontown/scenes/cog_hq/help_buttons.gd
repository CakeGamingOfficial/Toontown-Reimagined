extends Node3D

## The helper buttons of a made Mint. One stands just past the way out of each room
## that has hazards. A Toon who got across steps on it, and that room is safe for the
## whole group for the rest of the trip. The Factory keeps its own in factory_helpers.gd.

const _TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")
const _HELPERS := preload("res://scenes/cog_hq/factory_helpers.gd")
## Any room with a floor button. The button is copied out of it.
const _DONOR := preload("res://assets/cog_hq/offices/room_8.glb")
const _PRESS := preload("res://assets/cog_hq/audio/CHQ_FACT_switch_pressed.ogg")

const _GREEN := Color(0.15, 0.9, 0.2)
const _SIZE := 3.8
const _REACH := 0.75
const _SINK := 0.2
## Where the button stands past the middle of the door, and how big it all is. It is on
## the way, so nobody walks by it. The crates in these rooms would hide it, so there it
## goes on top of them, past the last stomper or gear.
const _SPOT := Vector3(0.0, 0.0, 2.1)
const _SPOTS: Dictionary[String, Vector3] = {
	"7": Vector3(0.0, 9.85, -11.6),
	"8": Vector3(0.0, 9.85, -5.6),
	"11": Vector3(1.5, 4.43, -6.0),
}
## A press is sent again this often until the server has it.
const _AGAIN := 1.0


class HelpButton:
	var key := ""
	var done := ""
	var root: Node3D
	var cap: MeshInstance3D
	var paint: StandardMaterial3D
	var down := false
	var safe := false
	var wait := 0.0


## Gets shut_room(key, quiet) when a room is made safe.
var hazards: Node

var _all: Array[HelpButton] = []
var _known := false


## Stands a button on the landing past a room's way out. `done` is what the group
## reads, with a place for the name.
func add(key: String, done: String, room: Node3D, hall: Node3D) -> void:
	var button := HelpButton.new()
	button.key = key
	button.done = done
	button.root = Node3D.new()
	button.root.name = "HelpButton"
	hall.add_child(button.root)
	button.root.global_transform = way_out(room, hall) * Transform3D(Basis.IDENTITY, _SPOTS.get(key, _SPOT))
	var model := _model()
	if model != null:
		button.root.add_child(model)
		button.cap = model.find_child("button", true, false) as MeshInstance3D
	if button.cap != null:
		button.paint = StandardMaterial3D.new()
		button.paint.albedo_color = _HELPERS.BLUE
		button.paint.emission_enabled = true
		button.paint.emission = _HELPERS.BLUE * 0.5
		button.cap.material_override = button.paint
	var board := _HELPERS.sign_board()
	button.root.add_child(board)
	# It faces the Toons who are coming.
	board.transform = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	_all.append(button)


## The middle of the doorway, with Z going out of the room.
static func way_out(room: Node3D, hall: Node3D) -> Transform3D:
	var frame := hall.get_node("DoorFrame") as Node3D
	var out := frame.global_transform.basis.z
	out = Vector3(out.x, 0.0, out.z).normalized()
	var inside: AABB = room.get_meta("box", AABB())
	if out.dot(inside.get_center() - frame.global_position) > 0.0:
		out = -out
	return Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out), frame.global_position)


func _physics_process(delta: float) -> void:
	_read()
	var toon := get_tree().current_scene.get_node_or_null("Player") as Node3D if get_tree().current_scene != null else null
	if toon == null:
		return
	for button: HelpButton in _all:
		if button.safe or not button.root.is_visible_in_tree():
			continue
		button.wait -= delta
		var local := button.root.to_local(toon.global_position)
		if Vector2(local.x, local.z).length() > _REACH * _SIZE or absf(local.y) > 2.0 or button.wait > 0.0:
			continue
		button.wait = _AGAIN
		_push(button, false)
		_TRIPS.mark(_TRIPS.HELPED + button.key, true)


## The server keeps which rooms are safe, so everyone sees the same.
func _read() -> void:
	var snap := ToonNet.latest("facility:%s" % _TRIPS.slug())
	if not snap.has("marks"):
		return
	# What was pressed before this Toon came in is already done.
	var quiet := not _known
	_known = true
	var marks: Dictionary = snap["marks"]
	for button: HelpButton in _all:
		if button.safe or not marks.has(_TRIPS.HELPED + button.key):
			continue
		button.safe = true
		_push(button, quiet)
		_HELPERS.mark_safe(button.root)
		if hazards != null:
			hazards.call("shut_room", button.key, quiet)
		if not quiet:
			_tell(button, int(marks[_TRIPS.HELPED + button.key]))


func _push(button: HelpButton, quiet: bool) -> void:
	if button.down or button.cap == null:
		return
	button.down = true
	var low := button.cap.position + Vector3(0.0, 0.0, -_SINK)
	if quiet:
		button.cap.position = low
		button.paint.albedo_color = _GREEN
		button.paint.emission = _GREEN * 0.5
		return
	var tween := create_tween().set_parallel(true)
	tween.tween_property(button.cap, "position", low, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(button.paint, "albedo_color", _GREEN, 0.3).set_delay(0.3)
	tween.tween_property(button.paint, "emission", _GREEN * 0.5, 0.3).set_delay(0.3)
	var voice := AudioStreamPlayer3D.new()
	voice.stream = _PRESS
	voice.max_distance = 60.0
	voice.unit_size = 8.0
	button.root.add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()


## Everyone in the group reads who made the room safe.
func _tell(button: HelpButton, peer: int) -> void:
	var toon := get_tree().current_scene.get_node_or_null("PlaygroundToon")
	if toon == null:
		return
	var who := "A friend"
	if peer == ToonNet.peer_id():
		who = String(toon.call("battle_name"))
	else:
		var remotes: Variant = toon.get("_remotes")
		if is_instance_valid(remotes):
			who = (remotes as RemoteToons).name_for(peer, who)
	toon.call("show_notice", button.done % who)


func _model() -> Node3D:
	var donor := _DONOR.instantiate() as Node3D
	var found := donor.find_child("buttonAll", true, false) as Node3D
	if found == null:
		donor.free()
		return null
	found.get_parent().remove_child(found)
	found.owner = null
	for part: Node in found.find_children("*", "", true, false):
		part.owner = null
	donor.free()
	# The model has Z up.
	var turned := Node3D.new()
	turned.basis = Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3.ONE * _SIZE)
	turned.add_child(found)
	found.transform = Transform3D.IDENTITY
	for part: Node in found.find_children("*", "Node", true, false):
		part.owner = turned
	found.owner = turned
	return turned
