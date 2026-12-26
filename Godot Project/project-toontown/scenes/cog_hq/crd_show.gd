extends "res://scenes/cog_hq/vp_show.gd"

## The Chief Research Director's opening. The group rides up dressed as Protobot
## volunteers, is scanned, and is found out. vp_show.gd puts the suits on and
## takes them off. Every game moves the whole group itself, along one clock.

const _TOON := preload("res://scenes/playgrounds/playground_toon.gd")
const _HALL := "res://assets/cog_hq/audio/"
const _LIFT_HIGH := 12.4
## Where the group stands in the car and in front of the boss, in Godot's axes.
const _CAR: Array[Vector3] = [
	Vector3(-2.4, 0.1, 80.5), Vector3(2.4, 0.1, 80.5), Vector3(-7.0, 0.1, 80.5), Vector3(7.0, 0.1, 80.5),
	Vector3(-4.7, 0.1, 84.0), Vector3(4.7, 0.1, 84.0), Vector3(0.0, 0.1, 84.0), Vector3(8.6, 0.1, 84.0),
]
const _LINE: Array[Vector3] = [
	Vector3(-3.0, 0.1, 38.0), Vector3(3.0, 0.1, 38.0), Vector3(-9.0, 0.1, 39.0), Vector3(9.0, 0.1, 39.0),
	Vector3(-6.0, 0.1, 45.0), Vector3(6.0, 0.1, 45.0), Vector3(0.0, 0.1, 45.0), Vector3(12.0, 0.1, 46.0),
]
const _RIDE_LEAST := 3.0
const _WALK := Vector2(1.0, 5.2)
const _SCAN := Vector2(19.6, 24.0)
const _FOUND := 24.0
const _BARE := 29.0
const _END := 41.0
## When, what the boss says, and the move it makes. An empty move is a rest.
const _SCRIPT: Array = [
	[1.8, "No, no, no. The wings go on the OUTSIDE.", "talk"],
	[5.6, "Hm? Oh! My volunteers! Right on time.", "talk"],
	[9.6, "Welcome to the Testing Floor. I invented every Protobot in this building. A few of them on purpose.", "talk"],
	[15.2, "Hold still for a quick scan. It's perfectly safe. We've almost stopped losing people.", "talk"],
	[19.8, "Badge... genuine. Suit... genuine. Sense of humor...", ""],
	[24.4, "...HIGH?!", ""],
	[26.0, "Cogs don't have a sense of humor. You're TOONS!", "angry"],
	[32.0, "Real, live Toons! The one thing nobody ever lets me test!", "laugh"],
	[36.6, "Assistants! Begin the experiment!", "point"],
]
const _GREEN := Color(0.35, 1.0, 0.5)
const _RED := Color(1.0, 0.25, 0.2)

var _crd: Node3D
var _room: Node
var _cam: Camera3D
var _cam_was: Camera3D
var _said_line := -1
var _cues: Dictionary = {}
var _sheet: MeshInstance3D
var _rays: ImmediateMesh
var _paint: StandardMaterial3D
var _tint: ColorRect
var _marks: Dictionary = {}
var _tagged := false
var _ride_age := 0.0


func play(which: String) -> void:
	_room = _boss.get_parent().get_node_or_null("Geometry")
	_crd = _room.get("boss") as Node3D
	_movie = which
	_t = 0.0
	_finished = false
	_edge_names(false)
	if which == "ride":
		if _crd != null:
			_crd.rotation.y = PI
		_make_scanner()
		music("elevator")


## The doors stay shut a moment, even for someone riding alone.
func _process(delta: float) -> void:
	if _movie == "" or _boss == null:
		return
	if _movie == "intro" and _t == 0.0 and not _cues.has("ridden"):
		_ride_age += delta
		_stage(0.0, delta)
		if _ride_age >= _RIDE_LEAST:
			_cues["ridden"] = true
		return
	if _movie == "ride":
		if _boss.get_parent().get_node_or_null("Player") != null:
			_ride_age += delta
		_stage(0.0, delta)
		return
	_t += delta
	_speak_lines()
	_stage(_t, delta)
	_scan(_t)
	if _once("doors", 0.0):
		_sound(_HALL + "CHQ_FACT_switch_popup.ogg")
		_room.call("_lift", "LiftDoor", _LIFT_HIGH, true)
		music("promotion")
	if _once("turn", 5.4) and _crd != null:
		_crd.call("turn_to", Vector3(0, 0, 40), 1.6)
		_sound("res://assets/cogs/bosses/audio/CHQ_VP_spin.ogg")
	if _once("doors shut", 7.0):
		_room.call("_lift", "LiftDoor", _LIFT_HIGH, false)
	if _once("bare", _BARE):
		_blow_suits()
	if _once("eyes", _BARE + 2.4):
		_plain_eyes()
	if _t >= _END:
		_complete()


func skip() -> void:
	if _finished or _movie != "intro":
		return
	if not _cues.has("doors shut") and _cues.has("doors"):
		_room.call("_lift", "LiftDoor", _LIFT_HIGH, false)
	_t = _END
	_remove_suits()
	_plain_eyes()
	if _crd != null:
		_crd.call("turn_to", Vector3(0, 0, 40), 0.4)
	_stage(_END, 0.0)
	_complete()


func _complete() -> void:
	if _finished:
		return
	_finished = true
	_movie = ""
	_edge_names(true)
	_line("")
	if _crd != null:
		_crd.call("rest")
	for node: Node in [_sheet, _tint.get_parent() if _tint != null else null, _cam]:
		if node != null and is_instance_valid(node):
			node.queue_free()
	for mark: Label3D in _marks.values():
		if is_instance_valid(mark):
			mark.queue_free()
	_marks.clear()
	if _cam_was != null and is_instance_valid(_cam_was):
		_cam_was.current = true
	_hold(false)
	_boss.call("show_finished", "intro")


func holds_camera() -> bool:
	return _movie != ""


func _once(cue: String, at: float) -> bool:
	if _t < at or _cues.has(cue):
		return false
	_cues[cue] = true
	return true


# The group


## Lowest number first, the same in every game.
func _people() -> Array[Node3D]:
	var people := _party()
	people = people.filter(func(person: Node3D) -> bool: return _actor_of(person) != null)
	people.sort_custom(func(a: Node3D, b: Node3D) -> bool: return _peer_of(a) < _peer_of(b))
	return people


func _stage(at: float, delta: float) -> void:
	_hold(true)
	var people := _people()
	for index: int in people.size():
		var person := people[index]
		if at < _BARE and _suit_for(person) == null:
			_wear_one(person, _suit_spec(person))
		var slot := mini(index, _CAR.size() - 1)
		var start := _WALK.x + float(slot / 4) * 0.5
		var along := clampf((at - start) / (_WALK.y - _WALK.x), 0.0, 1.0)
		var spot := _CAR[slot].lerp(_LINE[slot], along)
		var walking := along > 0.0 and along < 1.0
		var way := _LINE[slot] - _CAR[slot] if walking else Vector3(-_LINE[slot].x * 0.6, 0, -40) if along >= 1.0 else Vector3(0, 0, -1)
		person.global_position = spot
		if person is CharacterBody3D:
			(person as CharacterBody3D).velocity = Vector3.ZERO
		var heading := rad_to_deg(atan2(-way.x, -way.z))
		_aim_actor(person, heading)
		var suit := _suit_for(person)
		if suit != null:
			_aim_suit(suit, heading)
			var actor := _actor_of(person)
			if actor is ToonActor:
				(actor as ToonActor).refresh_disguise()
			suit.call("play_step", walking, delta)
	_aim_shot(at, people.size())


## Another player's Toon stands on Panda's axes and has its own size, and the
## suit hangs on it. This keeps the suit upright and full size either way.
func _aim_suit(suit: Node3D, heading: float) -> void:
	if not suit.has_meta("own_size"):
		suit.set_meta("own_size", suit.transform.basis.get_scale())
	suit.global_basis = Basis(Vector3.UP, deg_to_rad(heading)).scaled(suit.get_meta("own_size") as Vector3)


func _suit_spec(anchor: Node3D) -> Dictionary:
	var row: Array = []
	if _is_local(anchor):
		var progress := DisguisePage.suit_progress(4)
		row = [int(progress.get("type", 0)) if DisguisePage.suit_complete(4) else 0, int(progress.get("level", 0)) + 1]
	else:
		row = ToonNet.latest("toon:%d" % _peer_of(anchor)).get("proto_suit", [])
	return _TOON.protobot_suit(int(row[0]), int(row[1])) if row.size() == 2 else _TOON.protobot_suit(0, 1)


func _plain_eyes() -> void:
	for person: Node3D in _people():
		var actor := _actor_of(person)
		if actor != null and actor.has_method("set_expression"):
			actor.call("set_expression", "normal")


# The camera


func _aim_shot(at: float, count: int) -> void:
	if _cam == null:
		_cam_was = get_viewport().get_camera_3d()
		_cam = Camera3D.new()
		_cam.name = "CrdMovieCam"
		_cam.fov = 60.0
		_boss.get_parent().add_child(_cam)
	_cam.current = true
	var wide := 1.0 if count > 4 else 0.0
	var from := Vector3(3.0, 7.4, 73.2 - wide * 0.8)
	var look := Vector3(0, 4.0, 81.0)
	if at > 0.0 and at < 1.8:
		from = Vector3(0, 10.5, 85.7)
		look = Vector3(0, 6.0, 60.0)
	elif at >= 4.0 and at < 5.4:
		from = Vector3(5, 6.5, 27)
		look = Vector3(-1, 4.0, 50)
	elif at >= 1.8 and at < 5.4:
		from = Vector3(-17, 13, 44).lerp(Vector3(-15, 12, 47), (at - 1.8) / 3.6)
		look = Vector3(2, 9, 4).lerp(Vector3(3, 10, 4), (at - 1.8) / 3.6)
	elif at >= 5.4 and at < 15.0:
		from = Vector3(13, 9.5, 55 + wide * 5.0).lerp(Vector3(9, 9.0, 53 + wide * 5.0), (at - 5.4) / 9.6)
		look = Vector3(0, 12.0, 0)
	elif at >= 15.0 and at < _SCAN.x - 0.4:
		from = Vector3(0, 13, 31)
		look = Vector3(0, 17.5, 0)
	elif at >= _SCAN.x - 0.4 and at < 26.0:
		from = Vector3(-12, 10, 21 - wide * 3.0)
		look = Vector3(1, 4.0, 40)
	elif at >= 26.0 and at < _BARE - 0.4:
		from = Vector3(0, 11, 33).lerp(Vector3(0, 12, 27), (at - 26.0) / 2.6)
		look = Vector3(0, 17.5, 0)
	elif at >= _BARE - 0.4 and at < 31.9:
		from = Vector3(0, 6.5, 23 - wide * 5.0)
		look = Vector3(0, 2.6, 40)
	elif at >= 31.9:
		from = Vector3(-14, 8, 54 + wide * 4.0).lerp(Vector3(-10, 8, 55 + wide * 4.0), (at - 31.9) / 9.0)
		look = Vector3(0, 10, 0)
	_cam.look_at_from_position(from, look)


## The camera cuts back and forth, and every cut left somebody's name hanging at
## the edge of the screen.
func _edge_names(shown: bool) -> void:
	var tree := get_tree()
	if tree != null and tree.current_scene != null:
		tree.current_scene.set_meta("edge_quiet", not shown)


# The boss


func _speak_lines() -> void:
	var now := -1
	for index: int in _SCRIPT.size():
		if _t >= float(_SCRIPT[index][0]):
			now = index
	if now == _said_line:
		return
	_said_line = now
	var row: Array = _SCRIPT[now]
	_line(String(row[1]))
	if _crd == null:
		return
	_crd.call("speak", clampf(String(row[1]).length() * 0.055, 0.8, 4.4))
	if String(row[2]) == "":
		_crd.call("rest")
	elif String(_crd.call("moving")) != String(row[2]):
		_crd.call("play", String(row[2]))


func _line(text: String) -> void:
	if _crd == null:
		return
	var tags := _tags()
	if not _tagged and tags != null and tags.has_method("add"):
		_tagged = true
		_crd.set_meta("nametag_lift", 23.0)
		_crd.set_meta("edge_quiet", true)
		tags.call("add", _crd, "Chief Research Director\nProtobot", "cog")
	_crd.set_meta("chat_kind", "cog")
	_crd.set_meta("chat_line", text)
	_crd.set_meta("chat_until", Time.get_ticks_msec() + 12000 if text != "" else 0)
	if text != "":
		_voice(text)
		ToonSpeech.cog(text)
		ToonSpeech.note_npc(_crd, text)


# The scanner


func _make_scanner() -> void:
	_rays = ImmediateMesh.new()
	_paint = StandardMaterial3D.new()
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_paint.vertex_color_use_as_albedo = true
	_sheet = MeshInstance3D.new()
	_sheet.name = "CrdScanner"
	_sheet.mesh = _rays
	_sheet.material_override = _paint
	_sheet.visible = false
	_boss.get_parent().add_child.call_deferred(_sheet)
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_tint = ColorRect.new()
	_tint.color = Color(1, 0.1, 0.05, 0)
	_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_tint)


## A sheet of light from the boss's eye crosses the group, there and back.
func _scan(at: float) -> void:
	var found := at >= _FOUND
	var on := at >= _SCAN.x and at < _BARE - 0.4
	_sheet.visible = on
	_tint.color.a = (0.1 + 0.08 * sin(at * TAU * 0.9)) if found and at < 32.0 else 0.0
	if not on:
		if at >= _BARE:
			for mark: Label3D in _marks.values():
				if is_instance_valid(mark):
					mark.visible = false
		return
	if _once("scan", _SCAN.x):
		_sound(_HALL + "LB_laser_beam_on_2.ogg")
	if _once("scan back", (_SCAN.x + _SCAN.y) * 0.5):
		_sound(_HALL + "LB_laser_beam_on_2.ogg")
	if _once("alarm", _FOUND):
		_sound(_HALL + "CHQ_GOON_tractor_beam_alarmed.ogg")
	if _once("alarm two", _FOUND + 1.6):
		_sound(_HALL + "CHQ_GOON_tractor_beam_alarmed.ogg")
	var along := clampf((at - _SCAN.x) / (_SCAN.y - _SCAN.x), 0.0, 1.0)
	var x := 15.0 * (1.0 - 4.0 * absf(along - 0.5)) * -1.0 if not found else 0.0
	var ink := _RED if found else _GREEN
	var eye := Vector3(0, 15.0, 5.0)
	if _crd != null:
		var part := _crd.find_child("EyeLeft", true, false) as Node3D
		if part != null:
			eye = part.global_position + Vector3(0, 0, 0.6)
	_rays.clear_surfaces()
	_rays.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	if found:
		# It stops moving and holds the whole group in red.
		_ray(eye, Vector3(-16, 0.2, 34), Vector3(16, 0.2, 34), ink, 0.10, 0.2)
		_ray(eye, Vector3(-16, 0.2, 48), Vector3(16, 0.2, 48), ink, 0.08, 0.16)
	else:
		_ray(eye, Vector3(x, 0.2, 32), Vector3(x, 0.2, 50), ink, 0.12, 0.42)
		_ray(eye, Vector3(x - 0.5, 0.2, 32), Vector3(x + 0.5, 0.2, 32), ink, 0.2, 0.8)
		_ray(Vector3(x, 0.25, 50), Vector3(x - 0.35, 0.25, 32), Vector3(x + 0.35, 0.25, 32), ink, 0.9, 0.9)
	_rays.surface_end()
	for person: Node3D in _people():
		var passed := along > 0.5 and x < person.global_position.x
		if passed or found:
			_mark(person, found)


func _ray(tip: Vector3, left: Vector3, right: Vector3, ink: Color, near: float, far: float) -> void:
	_rays.surface_set_color(Color(ink, near))
	_rays.surface_add_vertex(tip)
	_rays.surface_set_color(Color(ink, far))
	_rays.surface_add_vertex(left)
	_rays.surface_set_color(Color(ink, far))
	_rays.surface_add_vertex(right)


## What the scanner thinks of each volunteer, over their head.
func _mark(person: Node3D, found: bool) -> void:
	var peer := _peer_of(person)
	var mark := _marks.get(peer) as Label3D
	if mark == null:
		mark = Label3D.new()
		mark.font = ToonGui.suit_font()
		mark.font_size = 72
		mark.outline_size = 18
		mark.pixel_size = 0.016
		mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		mark.no_depth_test = true
		_boss.get_parent().add_child(mark)
		_marks[peer] = mark
		_sound(_HALL + "CHQ_FACT_switch_pressed.ogg")
	mark.text = "TOON!" if found else "COG: OK"
	mark.modulate = _RED if found else _GREEN
	mark.outline_modulate = Color(0.05, 0.05, 0.08)
	mark.global_position = person.global_position + Vector3(0, 10.4, 0)


func _sound(path: String) -> void:
	var stream := ToonAudio.stream(path)
	if stream == null:
		return
	var speaker := ToonAudio.effect_player()
	speaker.stream = stream
	speaker.volume_db = -5.0
	add_child(speaker)
	speaker.play()
	speaker.finished.connect(speaker.queue_free)
