extends "res://scenes/cog_nation/nation_place.gd"

## Hard Sell Heights, the Sellbot corner of the Cog Nation city. city_place.gd sets it down. The
## model, the things in it that move and the plan that says where they go come from
## tools/pipeline_pass/hard_sell.py. Everything here is only for show, so nothing of it is sent
## to the other players.

const _MODEL := "hard_sell.glb"
const _BITS := "hard_sell_bits.glb"
const _SPEECH := preload("res://scenes/chat/speech_box.gd")
const _RING_SFX := "res://assets/audio/sfx/telephone_ring.ogg"
const _PICK_SFX := "res://assets/audio/sfx/telephone_pickup1.ogg"
const _HANG_SFX := "res://assets/audio/sfx/telephone_hang_up.ogg"
const _BELL_SFX := "res://assets/audio/sfx/SZ_trolley_bell.ogg"
const _NO_SFX := "res://assets/audio/sfx/MG_neg_buzzer.ogg"

## Further off than this nothing moves, and the small things that move are not drawn.
const _AWAKE := 1000.0
const _SMALL_SIGHT := 900.0
## How long the two sets of bulbs take turns for.
const _BLINK := 0.42
## The giant telephone: how often it rings, for how long and how far off that is heard.
const _CALL := 14.0
const _RINGS := 3.2
const _CALL_HEARD := 330.0
const _BOOTH_HEARD := 90.0
## How close a Toon stands to the middle of a booth, of the bell and to the card reader.
const _IN_BOOTH := 3.8
const _UNDER_BELL := 6.0
const _AT_READER := 13.0
const _SWING := 5.0
const _TALK := 5.5
const _NO_CARD := "KEY CARD, PLEASE.\nNO CARD? THEN PLEASE HOLD. FOREVER."
## What the six phones have to say, each in its turn.
const _CALLS: Array[String] = [
	"Congratulations! You have won a chance to pay us.",
	"We are calling about your pie's extended warranty.",
	"Your call is important to us. You are not.",
	"Press 1 to buy. Press 2 to buy two.",
	"Is this a good time? We do not care.",
	"This is a recording. So is the next one.",
	"Would you like to sell a friend?",
	"Hello, Toon. We were just scowling about you.",
	"Hold the line. Now hold this bill.",
	"Our prices are falling! Look out below!",
	"You have reached the Complaint Desk. Good-bye.",
	"Do not hang up. We know where you stand.",
]
## The ten numbers the giant telephone dials, over and over.
const _NUMBER: Array[int] = [3, 7, 1, 9, 5, 2, 8, 4, 10, 6]
const _DIAL_TIME := 3.4

var _bits: Node3D
var _cones: Array[Node3D] = []
var _horns: Array[Node3D] = []
var _phones: Array[Node3D] = []
var _dancers: Array[Dictionary] = []
var _signs: Array[Dictionary] = []
var _dial: Node3D
var _handset: Node3D
var _bell: Node3D
var _bell_rung := -100.0
var _was_under := false
var _bulbs_a: Node3D
var _bulbs_b: Node3D
var _reader := Vector3.INF
var _was_reading := false
var _booth_in := -1
var _said := 0
var _rang := -1
var _booth_rang := -1
var _middle := Vector3.ZERO
var _bubble: PanelContainer
var _words: Label
var _talks_at := Vector3.ZERO
var _talks_left := 0.0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var found: Variant = JSON.parse_string(FileAccess.get_file_as_string(_FOLDER + _MODEL.get_basename() + ".json"))
	var model := load(_FOLDER + _MODEL) as PackedScene
	var moving := load(_FOLDER + _BITS) as PackedScene
	if not (found is Dictionary) or model == null or moving == null:
		return
	var plan: Dictionary = found
	add_child(model.instantiate())
	_bulbs_a = _part("bulbs_a")
	_bulbs_b = _part("bulbs_b")
	_walls(plan)
	for row: Array in plan.get("slope", []):
		_slope(row)
	for row: Array in plan["label"]:
		_name_plate(row)
	get_parent().call("_plant", plan.get("many", {}))
	_bits = moving.instantiate() as Node3D
	add_child(_bits)
	_put_up_signs(plan)
	for row: Array in plan.get("pulse", []):
		_cones.append(_set_down(row))
	for row: Array in plan.get("roam", []):
		_horns.append(_set_down(row))
	for row: Array in plan.get("booth", []):
		_phones.append(_set_down(row))
	for row: Array in plan.get("tube", []):
		_blow_up(row)
	for row: Array in plan.get("dial", []):
		_dial = _set_down(row)
	for row: Array in plan.get("ring", []):
		_handset = _set_down(row)
	for row: Array in plan.get("bell", []):
		_bell = _set_down(row)
	for small: Node3D in _cones + _phones:
		_hide_small(small)
	_use_painted_light()
	remove_child(_bits)
	_bits.free()
	var home: Array = plan["home"]
	_middle = Vector3(home[0], home[1], home[2])
	if plan.has("reader"):
		var row: Array = plan["reader"]
		_reader = Vector3(row[0], row[1], row[2])
	_make_bubble()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _bubble == null:
		return
	_age += delta
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var blink := int(_age / _BLINK) % 2 == 0
	_bulbs_a.visible = blink
	_bulbs_b.visible = not blink
	_work_talk(delta, camera)
	if camera.global_position.distance_to(to_global(_middle)) > _AWAKE:
		return
	_work_moving()
	_work_signs()
	_work_calls(camera)
	var place := get_parent().get_parent()
	var toon := place.get_node_or_null("PlaygroundToon")
	if toon == null or bool(toon.call("battle_busy")):
		return
	var who := place.get_node_or_null("Player") as Node3D
	if who != null:
		_work_toon(who.global_position)


## A copy of one of the moving things, where its row says: [what, x, y, z, turn, size, ...].
func _set_down(row: Array) -> Node3D:
	var thing := (_bits.find_child(String(row[0]), true, false) as Node3D).duplicate() as Node3D
	thing.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(row[4]))).scaled(Vector3.ONE * float(row[5])), Vector3(row[1], row[2], row[3]))
	thing.set_meta("rest", thing.transform)
	if row.size() > 6:
		thing.set_meta("beat", float(row[6]))
	add_child(thing)
	return thing


func _hide_small(thing: Node3D) -> void:
	for part: Node in [thing] + thing.find_children("*", "MeshInstance3D", true, false):
		if part is GeometryInstance3D:
			(part as GeometryInstance3D).visibility_range_end = _SMALL_SIGHT


## The steps up to the Call Center. The row says where the top and the foot are and how wide it is.
func _slope(row: Array) -> void:
	var top := Vector3(row[0], row[1], row[2])
	var foot := Vector3(row[3], row[4], row[5])
	var along := foot - top
	var body := StaticBody3D.new()
	body.name = "Slope"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var box := BoxShape3D.new()
	box.size = Vector3(float(row[6]), 2.0, along.length())
	var shape := CollisionShape3D.new()
	shape.shape = box
	var tilt := Basis.looking_at(along.normalized(), Vector3.UP)
	shape.transform = Transform3D(tilt, (top + foot) * 0.5 - tilt.y)
	body.add_child(shape)


func _put_up_signs(plan: Dictionary) -> void:
	for row: Array in plan.get("flash", []):
		var lines: Array = row[0]
		var made: Array[Label3D] = []
		for line: Variant in lines:
			made.append(_plate_of(String(line), row, String(row[7])))
		_signs.append({"lines": made, "beat": float(row[8])})
	for row: Array in plan.get("lean", []):
		_plate_of(String(row[0]), row, String(row[7])).rotate_object_local(Vector3.RIGHT, deg_to_rad(float(row[8])))
	for row: Array in plan.get("flat", []):
		_plate_of(String(row[0]), row, String(row[7])).rotate_object_local(Vector3.RIGHT, -PI * 0.5)


## The same as everywhere in Cog Nation, but words on more than one line fill their board too.
func _name_plate(row: Array) -> void:
	super(row)
	var label := get_child(get_child_count() - 1) as Label3D
	var lines := String(row[0]).split("\n")
	if lines.size() < 2:
		return
	var wide := label.font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_CENTER, -1, label.font_size).x
	var tall := (label.font.get_height(label.font_size) + label.line_spacing) * float(lines.size())
	label.pixel_size = minf(float(row[5]) / maxf(wide, 1.0), float(row[6]) / maxf(tall, 1.0))


## The words of a row, [words, x, y, z, turn, width, height, color, ...], and the sign they make.
func _plate_of(words: String, row: Array, ink: String) -> Label3D:
	_name_plate([words, row[1], row[2], row[3], row[4], row[5], row[6], ink])
	return get_child(get_child_count() - 1) as Label3D


## A tall paper Cog who dances on a fan: a row of pipes, each standing on the one below.
func _blow_up(row: Array) -> void:
	var stand := Node3D.new()
	stand.name = "TubeMan"
	stand.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(row[4]))).scaled(Vector3.ONE * float(row[5])), Vector3(row[1], row[2], row[3]))
	add_child(stand)
	_piece("TubeFan", stand, Vector3.ZERO)
	var joints: Array[Node3D] = []
	var arms: Array[Node3D] = []
	var below: Node3D = stand
	for index: int in 5:
		below = _piece("TubeSeg", below, Vector3(0.0, 3.2 if index == 0 else 4.3, 0.0))
		joints.append(below)
		if index == 4:
			for side: float in [-1.0, 1.0]:
				var arm: Node3D = below
				for part: int in 3:
					arm = _piece("TubeArm", arm, Vector3(side * 2.3, 2.6, 0.0) if part == 0 else Vector3(0.0, 3.9, 0.0))
					arm.set_meta("side", side)
					arms.append(arm)
	joints.append(_piece("TubeTop", below, Vector3(0.0, 4.3, 0.0)))
	_hide_small(stand)
	_dancers.append({"joints": joints, "arms": arms, "beat": float(row[6])})


func _piece(title: String, on: Node3D, at: Vector3) -> Node3D:
	var thing := (_bits.find_child(title, true, false) as Node3D).duplicate() as Node3D
	thing.position = at
	on.add_child(thing)
	return thing


func _work_moving() -> void:
	for cone: Node3D in _cones:
		var rest: Transform3D = cone.get_meta("rest")
		var thump := pow(maxf(sin(_age * 7.4 + float(cone.get_meta("beat")) * 0.6), 0.0), 3.0)
		cone.position = rest.origin + rest.basis.z * thump * 0.13
	for index: int in _horns.size():
		_horns[index].rotation.y = _age * (0.42 if index % 2 == 0 else -0.5)
	for dancer: Dictionary in _dancers:
		_dance(dancer)
	if _dial != null:
		var turn := int(_age / _DIAL_TIME)
		var clock := fposmod(_age, _DIAL_TIME)
		var far := deg_to_rad(36.0 * float(_NUMBER[turn % _NUMBER.size()]) * 0.82)
		var wound := smoothstep(0.0, 1.3, clock) - clampf((clock - 1.5) / 1.5, 0.0, 1.0)
		_dial.transform = (_dial.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.BACK, -far * wound), Vector3.ZERO)
	if _handset != null:
		var clock := fposmod(_age, _CALL)
		var shake := 1.0 if clock < _RINGS and fposmod(clock, 1.6) < 1.1 else 0.0
		var hop := Vector3(0.0, absf(sin(_age * 17.0)) * 2.6 * shake, 0.0)
		_handset.transform = (_handset.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.BACK, sin(_age * 34.0) * 0.035 * shake), hop)
	if _bell != null:
		var since := _age - _bell_rung
		var swing := sin(since * 6.5) * 0.5 * clampf(1.0 - since / _SWING, 0.0, 1.0)
		_bell.transform = (_bell.get_meta("rest") as Transform3D) * Transform3D(Basis(Vector3.BACK, swing), Vector3.ZERO)
	for index: int in _phones.size():
		var phone := _phones[index]
		var rest: Transform3D = phone.get_meta("rest")
		if index == _booth_in:
			phone.transform = rest * Transform3D(Basis(Vector3.BACK, 0.5), Vector3(1.2, 2.2, 1.0))
		elif index == _booth_rang % maxi(_phones.size(), 1) and fposmod(_age, 7.0) < 2.4:
			phone.transform = rest * Transform3D(Basis(Vector3.BACK, sin(_age * 40.0) * 0.09), Vector3(0.0, absf(sin(_age * 20.0)) * 0.3, 0.0))
		else:
			phone.transform = rest


## Every pipe leans a little more than the one below it, and now and then the air gives out.
func _dance(dancer: Dictionary) -> void:
	var beat := _age + float(dancer["beat"])
	var joints: Array[Node3D] = dancer["joints"]
	var slump := pow(maxf(sin(beat * 0.9), 0.0), 8.0) * 0.5
	for index: int in joints.size():
		var late := beat * 4.6 - float(index) * 0.75
		joints[index].rotation = Vector3(sin(late * 0.8) * 0.16 + slump, sin(late * 0.5) * 0.12, sin(late) * 0.2)
	for arm: Node3D in dancer["arms"]:
		var side := float(arm.get_meta("side"))
		var first := joints.has(arm.get_parent())
		var wave := sin(beat * 8.0 + side * 1.3) * 0.55
		arm.rotation.z = -side * (1.0 if first else 0.0) + wave * (1.0 if first else 0.7)


func _work_signs() -> void:
	for board: Dictionary in _signs:
		var lines: Array[Label3D] = board["lines"]
		var beat := float(board["beat"])
		var turn := int(_age / beat)
		# The words go out for a blink before the next ones come on.
		var lit := fposmod(_age, beat) > 0.12
		for index: int in lines.size():
			lines[index].visible = lit and index == turn % lines.size()


func _work_calls(camera: Camera3D) -> void:
	var turn := int(_age / _CALL)
	if turn != _rang and _handset != null:
		_rang = turn
		_ring(_handset.global_position, camera, _CALL_HEARD)
	turn = int(_age / 7.0)
	if turn != _booth_rang and not _phones.is_empty():
		_booth_rang = turn
		if turn % _phones.size() != _booth_in:
			_ring(_phones[turn % _phones.size()].global_position, camera, _BOOTH_HEARD)


func _ring(from: Vector3, camera: Camera3D, heard: float) -> void:
	var far := camera.global_position.distance_to(from)
	if far < heard:
		_play(_RING_SFX, -10.0 - 16.0 * far / heard)


func _play(path: String, loud: float) -> void:
	var stream := ToonAudio.stream(path)
	if stream == null:
		return
	var speaker := ToonAudio.effect_player()
	speaker.stream = stream
	speaker.volume_db = loud
	add_child(speaker)
	speaker.play()
	speaker.finished.connect(speaker.queue_free)


## What a Toon does here: rings the bell, picks up a phone or asks the card reader to open up.
func _work_toon(at: Vector3) -> void:
	if _bell != null:
		var under := _flat_far(at, _bell.global_position) < _UNDER_BELL
		if under and not _was_under:
			_bell_rung = _age
			_play(_BELL_SFX, -5.0)
		_was_under = under
	var inside := -1
	for index: int in _phones.size():
		var rest := global_transform * (_phones[index].get_meta("rest") as Transform3D)
		if _flat_far(at, rest * Vector3(0.0, 0.0, 2.5)) < _IN_BOOTH:
			inside = index
	if inside != _booth_in:
		if inside >= 0:
			_play(_PICK_SFX, -5.0)
			_talk(_CALLS[_said % _CALLS.size()], (global_transform * (_phones[inside].get_meta("rest") as Transform3D)).origin + Vector3(0.0, 4.0, 0.0))
			_said += 1
		else:
			_play(_HANG_SFX, -7.0)
			_talks_left = minf(_talks_left, 0.4)
		_booth_in = inside
	if _reader.is_finite():
		var reading := _flat_far(at, to_global(_reader)) < _AT_READER
		if reading and not _was_reading:
			_play(_NO_SFX, -9.0)
			_talk(_NO_CARD, to_global(_reader) + Vector3(0.0, 2.0, 0.0))
		_was_reading = reading


func _flat_far(from: Vector3, to: Vector3) -> float:
	return Vector2(from.x - to.x, from.z - to.z).length()


func _talk(words: String, at: Vector3) -> void:
	ToonGui.show_speech(_words, words, 20)
	_talks_at = at
	_talks_left = _TALK


func _work_talk(delta: float, camera: Camera3D) -> void:
	_talks_left = maxf(_talks_left - delta, 0.0)
	_bubble.visible = _talks_left > 0.0 and not camera.is_position_behind(_talks_at)
	if _bubble.visible:
		_bubble.reset_size()
		var view := get_viewport().get_visible_rect()
		var spot := camera.unproject_position(_talks_at)
		ToonGui.seat_bubble(_bubble, spot, view)
		ToonGui.clear_of_chat(_bubble, spot, view)


## The voice on the line speaks in a Cog's box, which it gets for its lettering.
func _make_bubble() -> void:
	var layer := CanvasLayer.new()
	layer.name = "PhoneTalk"
	add_child(layer)
	_bubble = PanelContainer.new()
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.visible = false
	_words = Label.new()
	ToonGui.style_label(_words, Color(0.05, 0.05, 0.08), 20, Color(0, 0, 0, 0), 0)
	_words.add_theme_font_override("font", ToonGui.suit_font())
	_bubble.add_child(_words)
	layer.add_child(_bubble)
