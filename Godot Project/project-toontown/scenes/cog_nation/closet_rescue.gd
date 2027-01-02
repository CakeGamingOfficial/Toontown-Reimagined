extends Node3D

## The missing Rangers are found. The Broom Closet of Pipeline Pass opens slowly, and it is dark, and
## four pairs of eyes blink at the Toon outside. Then the lights come on. It ends with Doug locking the
## same door from the inside. It only ever plays once, for the Toon who opened it.

const _TOON := preload("res://scenes/resistance/resistance_toon.gd")
const _TAGS := preload("res://scenes/toons/nametags.gd")
const _HOME := "res://assets/cog_nation/closet_home.glb"
const _ONE_KEY := "res://assets/cog_nation/lock_onekey.glb"
const _SFX := "res://assets/audio/sfx/"
const _NATION := "res://assets/cog_nation/"
## Where the four of them stand for it: to the side and ahead of the door, and how far each is turned.
const _STAND: Dictionary[String, Array] = {
	"Doug Tunnels": [Vector3(-1.9, 0.0, -8.6), 6.0],
	"Wanda Off": [Vector3(2.3, 0.0, -9.0), -8.0],
	"Cole Mines": [Vector3(-5.6, 0.0, -10.6), 16.0],
	"Clerk Mina Shaft": [Vector3(5.6, 0.0, -11.4), -18.0],
}
## Each pair of eyes in the dark: its place in the doorway, how big it is, and when it opens.
const _EYES: Array[Array] = [
	[Vector2(-1.7, 4.3), 1.0, 2.9], [Vector2(2.2, 5.2), 1.1, 3.5], [Vector2(-3.9, 3.1), 0.9, 4.0], [Vector2(4.1, 3.6), 0.95, 4.5],
]
const _OPENS := 3.0
## What is said in the dark, as who, what and when.
const _DARK: Array[Array] = [
	["Doug Tunnels", "...What's the password?", 5.2],
	["Wanda Off", "We don't have a password.", 7.4],
	["Doug Tunnels", "That's RIGHT! It's a Toon! Somebody get the lights!", 9.5],
]
const _GOES_IN := 11.8
const _LIGHTS := 13.2
## With the lights on: when, where it is watched from and what at, who talks, and what they say.
const _SHOTS: Array[Array] = [
	[13.2, Vector3(0.0, 5.6, 1.0), Vector3(0.0, 3.6, -10.0), "Doug Tunnels", "Everybody cheer! QUIETLY!"],
	[16.0, Vector3(-3.4, 4.6, -3.4), Vector3(0.8, 3.2, -10.2), "Wanda Off", "yay."],
	[18.6, Vector3(3.0, 5.4, -13.0), Vector3(17.0, 4.0, -22.0), "Cole Mines", "We made beds. They're mops. Don't shake them."],
	[21.4, Vector3(2.0, 6.0, -5.6), Vector3(8.6, 2.6, -11.8), "Clerk Mina Shaft", "Sandwich? I saved you one! I saved you ELEVEN!"],
	[24.2, Vector3(-4.6, 6.2, -10.8), Vector3(-19.6, 5.6, -11.2), "Wanda Off", "And this is my map. We're in Donald's Dock!"],
	[27.2, Vector3(4.6, 5.4, -8.2), Vector3(-0.8, 3.8, 0.0), "Doug Tunnels", "Now hand me those three keys. I've been waiting for this."],
	[32.6, Vector3(3.0, 4.6, -7.4), Vector3(-0.3, 3.5, -2.4), "Doug Tunnels", "There. NOW it's locked from the INSIDE."],
]
## Who walks over to what they are talking about: for which shot, where to, and how far they turn.
const _SHOWS: Dictionary[int, Array] = {2: [Vector3(13.2, 0.0, -15.8), -76.0], 4: [Vector3(-16.2, 0.0, -15.6), 62.0]}
## When each of the three keys turns.
const _TURNS: Array[float] = [30.2, 30.9, 31.6]
const _WALKS := 27.3
const _ARRIVES := 29.4
const _TURNS_BACK := 32.3
const _LASTS := 36.2
## Where the Toon is when it is over: in front of Doug, in his own corner.
const _INSIDE := Vector3(-9.4, 0.3, -11.9)

var _place: Node3D
var _toon: Node
var _tasks: ToonTasks
var _crew: Dictionary[String, ToonActor] = {}
var _real: Array[Node3D] = []
var _eye: Camera3D
var _dark: MeshInstance3D
var _pairs: Array[Node3D] = []
var _shade: ColorRect
var _age := 0.0
var _did: Dictionary[String, bool] = {}
var _skipped := false


## place is the street, with the closet's door at at. Gives back once the Toon is inside.
static func play(place: Node3D, at: Vector3, toon: Node, tasks: ToonTasks) -> void:
	var node := (load("res://scenes/cog_nation/closet_rescue.gd") as GDScript).new() as Node3D
	node.name = "ClosetRescue"
	node.set("_place", place)
	node.set("_toon", toon)
	node.set("_tasks", tasks)
	node.position = at
	place.add_child(node)
	await node.call("_run")
	if is_instance_valid(node):
		node.queue_free()


func _run() -> void:
	var before := get_viewport().get_camera_3d()
	_toon.call("_pin_for_panel")
	_TAGS.stage = self
	_put_crew()
	_put_dark()
	var curtain := CanvasLayer.new()
	curtain.layer = 60
	add_child(curtain)
	_shade = ColorRect.new()
	_shade.color = Color(0.0, 0.0, 0.0, 0.0)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curtain.add_child(_shade)
	_eye = Camera3D.new()
	_eye.fov = 52.0
	add_child(_eye)
	_eye.make_current()
	while is_inside_tree() and is_instance_valid(_toon) and _age < _LASTS:
		_step()
		await get_tree().process_frame
		if not is_inside_tree() or not is_instance_valid(_toon):
			return
		# A slow frame must not jump over a whole line.
		_age += minf(get_process_delta_time(), 0.1)
		if _skipped and _age < _LASTS - 0.5:
			_age = _LASTS - 0.5
			_toon.call("_say_clerk", null, "", 0.0)
	_toon.call("_say_clerk", null, "", 0.0)
	_tasks.open_closet()
	(load("res://scenes/achievements/achievements.gd") as GDScript).call("note_once", "broom")
	var player := get_tree().current_scene.get_node_or_null("Player") as Node3D
	if player != null:
		player.global_position = to_global(_INSIDE)
		_toon.call("face_point", to_global(Vector3(-16.5, 0.3, -10.6)))
	for body: Node3D in _real:
		if is_instance_valid(body):
			body.visible = true
	for actor: ToonActor in _crew.values():
		actor.visible = false
	_place.set("hide_hold", -1.0)
	if is_instance_valid(before):
		before.make_current()
	_toon.set("_locked", false)
	# The picture comes back over half a second.
	var tween := create_tween()
	tween.tween_property(_shade, "color:a", 0.0, 0.5)
	await tween.finished


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _age > 1.0:
		_skipped = true
		get_viewport().set_input_as_handled()


## The same four who stand in here from now on.
func _put_crew() -> void:
	var site: Dictionary = ((load("res://scenes/resistance/resistance.gd") as GDScript).get_script_constant_map()["_SITES"] as Dictionary)["pipeline_pass.tscn"]
	for row: Array in (site["crew"] as Array) + [site["seller"]]:
		var called := String(row[2])
		var actor := _TOON.make_actor(row.slice(2))
		actor.set_meta("at_home", true)
		add_child(actor)
		# While it is dark they are a bit higher, so that their words clear the eyes.
		actor.position = (_STAND[called][0] as Vector3) + Vector3.UP * 1.7
		_TOON.turn_actor(actor, global_rotation_degrees.y + 180.0 + float(_STAND[called][1]))
		_crew[called] = actor
		var body := get_tree().current_scene.find_child(called.replace(" ", ""), true, false) as Node3D
		if body != null:
			body.visible = false
			_real.append(body)


## A black board in the doorway, and the eyes on it.
func _put_dark() -> void:
	_dark = MeshInstance3D.new()
	var board := QuadMesh.new()
	board.size = Vector2(15.0, 15.0)
	_dark.mesh = board
	_dark.material_override = _flat(Color(0.015, 0.012, 0.03))
	_dark.position = Vector3(0.0, 7.0, -2.6)
	add_child(_dark)
	for row: Array in _EYES:
		var pair := Node3D.new()
		var where: Vector2 = row[0]
		pair.position = Vector3(where.x, where.y, -2.5)
		add_child(pair)
		for side: float in [-1.0, 1.0]:
			_dot(pair, Vector3(side * 0.36, 0.0, 0.0), Vector2(0.62, 0.84) * float(row[1]), Color.WHITE)
			_dot(pair, Vector3(side * 0.28, -0.05, 0.03), Vector2(0.25, 0.36) * float(row[1]), Color(0.03, 0.03, 0.05))
		pair.visible = false
		_pairs.append(pair)


func _dot(pair: Node3D, at: Vector3, size: Vector2, color: Color) -> void:
	var dot := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	dot.mesh = ball
	dot.scale = Vector3(size.x, size.y, 0.03)
	dot.position = at
	dot.material_override = _flat(color)
	pair.add_child(dot)


func _flat(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = color
	paint.disable_fog = true
	return paint


func _once(what: String, when: float) -> bool:
	if _age < when or _did.has(what):
		return false
	_did[what] = true
	return true


func _sound(path: String, pitch := 1.0) -> void:
	if _skipped:
		return
	var sound := ToonAudio.effect_player()
	sound.stream = load(path) as AudioStream
	sound.pitch_scale = pitch
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()


func _say(who: String, words: String) -> void:
	if not _skipped:
		_toon.call("_say_clerk", _crew[who], words, 60.0)


func _step() -> void:
	var delta := get_process_delta_time()
	_work_door()
	_work_eyes()
	if _age < _LIGHTS:
		_watch_outside()
	else:
		_watch_inside()
	for called: String in _crew:
		var walks := called == "Doug Tunnels" and _age > _WALKS and _age < _ARRIVES
		_crew[called].set_locomotion(8.0 if walks else 0.0, false, false, delta)
	_walk_doug()
	# It goes dark twice: on the way in, and at the very end.
	var dark := smoothstep(_GOES_IN + 0.7, _GOES_IN + 1.2, _age) if _age < _LIGHTS else smoothstep(_LASTS - 0.5, _LASTS - 0.05, _age)
	_shade.color.a = dark


func _work_door() -> void:
	if _once("click", 0.5):
		_sound(_NATION + "lock_click.ogg")
	if _once("creak", 0.9):
		_sound(_NATION + "lock_creak.ogg", 0.8)
	var open := smoothstep(0.9, 0.9 + _OPENS, _age)
	if _age > _LIGHTS:
		# Not before the first look around, which is from the doorway.
		open = 1.0 - smoothstep(_LIGHTS + 2.9, _LIGHTS + 3.5, _age)
	_place.set("hide_hold", open)
	_dark.visible = _age < _LIGHTS


func _work_eyes() -> void:
	for index: int in _pairs.size():
		var since := _age - float(_EYES[index][2])
		var pair := _pairs[index]
		pair.visible = since > 0.0 and _age < _LIGHTS
		if not pair.visible:
			continue
		if _once("eyes%d" % index, 0.0):
			_sound(_SFX + "GUI_balloon_popup.ogg", 1.5 - index * 0.12)
		# They open, and then each blinks in its own time.
		var beat := fposmod(since + index * 0.7, 2.1 + index * 0.35)
		var shut := 1.0 - smoothstep(0.0, 0.07, absf(beat - 1.2) - 0.03)
		pair.scale.y = maxf(minf(smoothstep(0.0, 0.16, since), 1.0 - shut), 0.05)


func _watch_outside() -> void:
	for index: int in _DARK.size():
		if _once("dark%d" % index, float(_DARK[index][2])):
			_say(String(_DARK[index][0]), String(_DARK[index][1]))
	if _once("hush", _GOES_IN):
		_toon.call("_say_clerk", null, "", 0.0)
	var closer := smoothstep(0.6, 6.0, _age)
	var into := smoothstep(_GOES_IN, _LIGHTS, _age)
	var from := Vector3(5.2, 6.8, 21.0).lerp(Vector3(2.0, 5.2, 11.0), closer).lerp(Vector3(0.0, 4.6, 0.6), into)
	_eye.look_at_from_position(to_global(from), to_global(Vector3(0.0, 5.6, 0.0).lerp(Vector3(0.0, 4.4, -3.0), closer)))


func _watch_inside() -> void:
	if _once("lights", _LIGHTS):
		set_meta("inside", true)
		_sound(_SFX + "GUI_knock_1.ogg", 1.4)
		_sound(_SFX + "MG_pairing_all_matched.ogg")
		for actor: ToonActor in _crew.values():
			actor.position.y = 0.0
			actor.play_gesture("victory", 1.0, false)
	for index: int in _SHOTS.size():
		var shot: Array = _SHOTS[index]
		if not _once("shot%d" % index, float(shot[0])):
			continue
		_eye.look_at_from_position(to_global(shot[1]), to_global(shot[2]))
		if _SHOWS.has(index):
			# Whoever is talking stands next to it.
			var host := _crew[String(shot[3])]
			host.position = _SHOWS[index][0]
			_TOON.turn_actor(host, global_rotation_degrees.y + 180.0 + float(_SHOWS[index][1]))
		_say(String(shot[3]), String(shot[4]))
		if index == 1:
			for actor: ToonActor in _crew.values():
				actor.play_gesture("applause", 1.0, false)
		elif index == 2:
			for actor: ToonActor in _crew.values():
				actor.clear_gesture()
	# The camera never stands quite still.
	_eye.translate_object_local(Vector3(0.12, 0.0, 0.0) * get_process_delta_time())


## He walks over to the door, and turns all three keys.
func _walk_doug() -> void:
	if _age < _WALKS:
		return
	var doug := _crew["Doug Tunnels"]
	var from: Vector3 = _STAND["Doug Tunnels"][0]
	doug.position = from.lerp(Vector3(-0.8, 0.0, -2.8), clampf((_age - _WALKS) / (_ARRIVES - _WALKS), 0.0, 1.0))
	var back := smoothstep(_TURNS_BACK, _TURNS_BACK + 0.35, _age)
	_TOON.turn_actor(doug, global_rotation_degrees.y + 180.0 + lerpf(0.0, 156.0, back))
	for index: int in _TURNS.size():
		if _once("turn%d" % index, _TURNS[index]):
			_sound(_NATION + "lock_click.ogg", 0.9 + index * 0.12)
			if index == 0:
				doug.play_gesture("rpoint", 1.0, false)
	if _once("jingle", 28.4):
		_sound(_NATION + "lock_jingle.ogg")
	if _once("done", _TURNS_BACK):
		doug.clear_gesture()
