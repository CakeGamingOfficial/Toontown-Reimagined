extends Node

## Quest script tutorial_mickey. Mickey runs in with the new toon, asks if they have
## gags, and leaves Tutorial Tom to explain the Cogs. The lines and the places they
## stand are the script's. The camera sweeps in, then cuts to whoever is talking.

const _STAGE := preload("res://scenes/interiors/tutorial_stage.gd")
const _DOOR := preload("res://scenes/interiors/door_motion.gd")
const _PARTS := preload("res://scenes/toons/make_a_toon_parts.gd")
const _HOME := Vector3(0.0, 0.02, 0.0)
const _TOON_END := Vector3(-1.8, 0.02, -14.4)
const _MICKEY_END := Vector3(0.0, 0.02, -17.0)
## Where Mickey runs on the way out: round the counter, then square to the door.
const _WAY_OUT: Array[Vector3] = [
	Vector3(0.0, 0.02, -17.0), Vector3(-5.6, 0.02, -17.4), Vector3(-10.0, 0.02, -20.8),
	Vector3(-12.0, 0.02, -24.7),
]
const _ASK := "Toontown has a new citizen! Do you have some extra gags?"
const _SURE := "Sure, Mickey!"
const _COGS := "Tutorial Tom will tell you all about the Cogs."
const _GO := "Gotta go!"
const _STEPS := "res://assets/audio/sfx/AV_footstep_runloop.mp3"

var _host: Node
var _body: CharacterBody3D
var _toon: ToonActor
var _mickey: Mickey
var _camera: Camera3D
var _tom: Node3D
var _bubble: PanelContainer
var _label: Label
var _arrow: Control
var _speaker: Node3D
var _steps: AudioStreamPlayer
var _active := false
var _waiting := false
var _toon_runs := false
var _toon_at := _HOME
var _toon_turn := 0.0
var _mickey_at := _HOME
var _mickey_turn := 0.0
var _clip := "wait"
var _clip_time := 0.0
var _clip_rate := 1.0
var _clip_loops := true


func play(host: Node) -> void:
	_host = host
	_body = host.get_node_or_null("Player") as CharacterBody3D
	_camera = host.get_node_or_null("Camera") as Camera3D
	_tom = host.get_node_or_null("Tutorial Tom") as Node3D
	if _body == null or _camera == null:
		return
	for child in _body.get_children():
		if child is ToonActor:
			_toon = child as ToonActor
			break
	if _toon == null:
		return
	_mickey = Mickey.new()
	_mickey.name = "Mickey"
	host.add_child(_mickey)
	if not _mickey.loaded():
		_mickey.queue_free()
		_mickey = null
		return
	host.call("add_nametag", _mickey, "Mickey", Color(0.6, 0.4, 0.2))
	host.call("adopt_billboards", _mickey)
	# tutorial_mickey poses localToon in the shot. A quest close-up hides
	# the player; this run-in does not.
	host.call("set_cutscene", true, false)
	host.call("hold_camera", true)
	_build_bubble()
	_active = true
	_run()


func _run() -> void:
	# The shop first, with Tom at his desk, while the two of them run in past the camera.
	_STAGE.cut(_camera, Vector3(-13.6, 8.8, -2.0), Vector3(1.6, 2.4, -19.0), 62.0)
	_STAGE.glide(self, _camera, Vector3(-12.2, 5.6, -4.4), Vector3(0.4, 2.6, -13.4), 3.6, 60.0)
	_welcome()
	await _wait(0.9)
	_act("run")
	_toon_runs = true
	var run := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	run.tween_property(self, "_toon_at", _TOON_END, 2.0)
	run.tween_property(self, "_mickey_at", _MICKEY_END, 2.0)
	await run.finished
	await _turn(-70.0, -120.0)
	_toon_runs = false
	_act("left-start", 1.0, false)
	await _wait(0.75)
	# The script's own shot of the three of them, moving in slowly while Mickey asks.
	_STAGE.cut(_camera, Vector3(11.0, 3.4, -6.4), Vector3(-1.6, 2.9, -16.6), 48.0)
	_STAGE.glide(self, _camera, Vector3(8.6, 3.3, -8.6), Vector3(-0.6, 2.9, -17.2), 5.0, 48.0)
	await _wait(0.5)
	_act("left")
	await _line(_ASK, _mickey)
	_act("left-start", -1.5, false)
	# Tom answers from behind the counter.
	_STAGE.cut(_camera, Vector3(4.4, 4.1, -15.4), Vector3(0.9, 3.5, -22.5), 46.0)
	_STAGE.glide(self, _camera, Vector3(3.6, 4.0, -16.4), Vector3(0.9, 3.5, -22.5), 4.0, 44.0)
	if _tom is ToonActor:
		(_tom as ToonActor).play_gesture("wave", 1.0, true)
	await _line(_SURE, _tom if _tom != null else _mickey as Node3D)
	if _tom is ToonActor:
		(_tom as ToonActor).clear_gesture()
	# Then Mickey turns to the new toon.
	_act("right-start", 1.0, false)
	_STAGE.cut(_camera, Vector3(8.8, 4.2, -9.4), Vector3(-0.5, 3.2, -16.6), 50.0)
	_STAGE.glide(self, _camera, Vector3(7.8, 3.9, -10.0), Vector3(-0.5, 3.2, -16.6), 6.0, 50.0)
	await _wait(0.8)
	_act("right")
	await _line(_COGS, _mickey)
	await _line(_GO, _mickey)
	_toon.play_gesture("wave", 1.0, true)
	await _run_out()
	_finish()


## Mickey runs to the shop's own door, opens it, and shuts it on the way out.
func _run_out() -> void:
	var origin := _host.call("_find", _host, "door_origin") as Node3D
	var door := _host.call("_shop_door", origin) as Node3D
	var route := Curve3D.new()
	route.bake_interval = 0.1
	for index in _WAY_OUT.size():
		# Handles along the way ahead round off the corners.
		var before := _WAY_OUT[maxi(index - 1, 0)]
		var after := _WAY_OUT[mini(index + 1, _WAY_OUT.size() - 1)]
		var lean := (after - before) * 0.2
		route.add_point(_WAY_OUT[index], -lean, lean)
	_act("run")
	var first := _heading_to(_WAY_OUT[0], route.sample_baked(1.0))
	# The short way round, so Mickey does not spin.
	first = _mickey_turn + wrapf(first - _mickey_turn, -180.0, 180.0)
	_STAGE.glide(self, _camera, Vector3(4.4, 5.6, -15.6), Vector3(-7.0, 2.2, -20.0), 1.2, 56.0)
	await _turn(_toon_turn, first, 0.35)
	var span := route.get_baked_length()
	var run := create_tween()
	run.tween_method(func(gone: float) -> void:
		var here := route.sample_baked(gone)
		var ahead := route.sample_baked(minf(gone + 0.5, span))
		_mickey_at = here
		if ahead.distance_to(here) > 0.05:
			_mickey_turn = _heading_to(here, ahead)
	, 0.0, span, 1.75)
	# The new toon turns to watch.
	create_tween().tween_property(self, "_toon_turn", _heading_to(_TOON_END, _WAY_OUT[3]), 0.9).set_trans(Tween.TRANS_SINE)
	# The door starts to open as Mickey comes up to it.
	await _wait(0.6)
	var opened := false
	if door != null and bool(_host.call("_style_shop_door", door)):
		_host.call("_ready_shop_door", door, Vector3.RIGHT)
		opened = _DOOR.open_in(_host, door)
	await _wait(0.35)
	_STAGE.cut(_camera, Vector3(-2.9, 5.2, -15.4), Vector3(-13.4, 2.7, -24.4), 50.0)
	_STAGE.glide(self, _camera, Vector3(-4.6, 4.6, -17.2), Vector3(-14.2, 2.7, -24.9), 2.6, 48.0)
	if run.is_running():
		await run.finished
	# Straight on through the open side of the doorway.
	var jamb := origin.to_global(Vector3(1.5, 0.0, 0.0)) if origin != null else _WAY_OUT[3]
	var beyond := Vector3(jamb.x - 1.9, 0.02, jamb.z)
	var out := create_tween().set_parallel()
	out.tween_property(self, "_mickey_at", beyond, 0.75)
	out.tween_property(self, "_mickey_turn", _heading_to(_mickey_at, beyond), 0.2)
	await out.finished
	_mickey.visible = false
	if opened:
		_DOOR.close_in(_host, door)
		await _wait(1.25)
		_host.call("_shut_shop_door", door)
	await _wait(0.35)


## The yaw that faces from one spot toward another.
func _heading_to(from: Vector3, to: Vector3) -> float:
	return rad_to_deg(atan2(from.x - to.x, from.z - to.z))


## The name of the place, over the first shot.
func _welcome() -> void:
	var sign := _PARTS.Sign.new()
	sign.name = "Welcome"
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(_host.call("hud") as CanvasLayer).add_child(sign)
	var view := _camera.get_viewport().get_visible_rect().size
	sign.size = Vector2(view.y * 0.92, view.y * 0.17)
	sign.position = Vector2((view.x - sign.size.x) * 0.5, view.y * 0.07)
	sign.say("Welcome to Toontown!")
	_STAGE.pop(sign)
	var leave := sign.create_tween()
	leave.tween_interval(2.6)
	leave.tween_property(sign, "modulate:a", 0.0, 0.4)
	leave.tween_callback(sign.queue_free)


func _process(delta: float) -> void:
	if not _active:
		return
	_clip_time += delta
	# Signs face the camera first. Mickey's pose has to be the last write
	# this frame, or a billboard yaw lands on the ears after the clip.
	_host.call("face_billboards")
	_toon.visible = true
	_host.call("place_player", _toon_at, _toon_turn)
	if _toon_runs:
		_toon.play_run(delta)
	else:
		_toon.set_locomotion(0.0, false, false, delta)
	if _toon_runs or (_clip == "run" and _mickey.visible):
		_start_steps()
	else:
		_stop_steps()
	_mickey.position = _mickey_at
	_mickey.rotation.y = deg_to_rad(_mickey_turn)
	_mickey.pose(_clip, _clip_time, _clip_rate, _clip_loops)
	_place_bubble()


func _unhandled_input(event: InputEvent) -> void:
	if not _waiting:
		return
	var click := event as InputEventMouseButton
	if (click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT) or event.is_action_pressed("ui_accept"):
		_waiting = false
		get_viewport().set_input_as_handled()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _act(clip: String, rate := 1.0, loops := true) -> void:
	_clip = clip
	_clip_time = 0.0
	_clip_rate = rate
	_clip_loops = loops


func _turn(toon: float, mickey: float, seconds := 0.5) -> void:
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "_toon_turn", toon, seconds)
	tween.tween_property(self, "_mickey_turn", mickey, seconds)
	await tween.finished


func _start_steps() -> void:
	if _steps != null and _steps.playing:
		return
	if _steps == null:
		var stream := load(_STEPS) as AudioStreamMP3
		if stream == null:
			return
		stream = stream.duplicate() as AudioStreamMP3
		stream.loop = true
		_steps = ToonAudio.effect_player()
		_steps.name = "RunSteps"
		_steps.stream = stream
		add_child(_steps)
	_steps.play()


func _stop_steps() -> void:
	if _steps != null and _steps.playing:
		_steps.stop()


func _build_bubble() -> void:
	_bubble = PanelContainer.new()
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.visible = false
	_bubble.z_index = 16
	var box := StyleBoxFlat.new()
	box.content_margin_left = 16
	box.content_margin_right = 28
	box.content_margin_top = 10
	box.content_margin_bottom = 14
	_bubble.add_theme_stylebox_override("panel", box)
	_label = Label.new()
	ToonGui.style_label(_label, Color(0.05, 0.05, 0.05), 24, Color(0, 0, 0, 0), 0)
	_bubble.add_child(_label)
	(_host.call("hud") as CanvasLayer).add_child(_bubble)
	_arrow = ToonGui.attach_next_arrow(_bubble)


func _line(text: String, speaker: Node3D) -> void:
	_speaker = speaker
	_STAGE.hush(speaker, true)
	ToonGui.show_speech(_label, text, 24)
	_bubble.visible = true
	_place_bubble()
	_STAGE.pop(_bubble)
	ToonSpeech.npc(speaker, text)
	_waiting = true
	while _waiting:
		await get_tree().process_frame
	_bubble.visible = false
	_STAGE.hush(speaker, false)


func _place_bubble() -> void:
	if _bubble == null or not _bubble.visible or _speaker == null or _camera == null:
		return
	var point := _speaker.global_position + Vector3(0.0, 4.7, 0.0)
	if _camera.is_position_behind(point):
		return
	_bubble.reset_size()
	var screen := _camera.unproject_position(point)
	var view := _camera.get_viewport().get_visible_rect().size
	var spot := screen - _bubble.size * Vector2(0.36, 1.0) + Vector2(0.0, -14.0)
	_bubble.position = spot.clamp(Vector2(16.0, 16.0), (view - _bubble.size - Vector2(16.0, 30.0)).max(Vector2(16.0, 16.0)))


func _finish() -> void:
	_active = false
	_stop_steps()
	if is_instance_valid(_arrow):
		_arrow.queue_free()
	_bubble.queue_free()
	_bubble = null
	_mickey.queue_free()
	_mickey = null
	_toon.clear_gesture()
	_toon.set_locomotion(0.0, false, false, 0.0)
	_STAGE.halt(_camera)
	_camera.fov = 52.0
	# FREE_LOCALTOON puts the toon on the rug, here a step left of the armchair
	# so it does not stand in front of the camera.
	_host.call("place_player", Vector3(-1.4, 0.02, -10.6), -8.0)
	_host.call("hold_camera", false)
	_host.call("set_cutscene", false)
	_host.call("settle_camera")
	queue_free()
