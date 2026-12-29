extends "res://scenes/trolley/trolley_minigame.gd"

## Match Minnie, from DistributedPatternGame. Four rounds of 2, 4, 6, and 8 steps.
## Each round keeps the steps before it and adds two more. Getting a round right
## is worth the round number, the fastest toon in a party gets 2, and a perfect
## game is worth 4.

const _ACTOR := preload("res://scenes/chars/classic_actor.gd")
const _MINNIE := "res://assets/chars/minnie"
const _FIRST := 2
const _MORE := 2
const _ROUNDS := 4
const _INPUT_TIME := 10.0
const _FASTEST := 2
const _PERFECT := 4
## One step takes this long in the first round, and each round is 6% quicker.
const _STEP_TIME := 0.514
const _QUICKER := 1.06
const _SLIP_TIME := 2.35
const _JUMP_TIME := 1.7

## 0 is up, 1 is screen right, 2 is down, and 3 is screen left. The dancers face
## the camera, so the step called left goes to the right of the screen.
const _SOUNDS: Array[String] = ["m_match_trumpet", "m_match_guitar", "m_match_drums", "m_match_piano"]
const _DANCE: Array[String] = ["up", "left", "down", "right"]
## Not every dance clip is in the project. Until a dancer has all four, these
## moves are used: a spinning leap, a twisting dip, and a skip to either side.
## A toon borrows part of a clip it already has. The last number says whether the
## part plays out and back, or straight through.
const _SWAY := "sway"
const _HOP := "hop"
const _MOVES: Array = [
	["victory", 0.0, 0.7, false],
	["happy-dance", 0.0, 0.3, true],
	["happy", 0.0, 0.36, true],
	["happy-dance", 0.0, 0.3, true],
]
const _SLIPS: Array[String] = ["slip-forward", "slip-backward"]

const _TEXT_COLOR := Color(0.537, 0.84, 0.33)
## Each round's result travels as one number: nothing yet, a miss, or the time.
const _NO_RESULT := 0
const _MISSED := 1
const _RESULT_BITS := 11
const _RESULT_MASK := 2047


## The arrow, the X, and the row of dots over one dancer's head.
class Marks extends Control:
	var arrow := -1
	var arrow_alpha := 1.0
	var cross := false
	var dots: Array[Color] = []
	var arrow_size := 0.7
	## Pixels in one unit of the room at this dancer's distance.
	var unit := 30.0

	func _draw() -> void:
		for index in dots.size():
			# Eight dots wide, filled from the left.
			var spot := Vector2((float(index) - 3.5) * 0.25, 0.0) * unit
			draw_circle(spot, 0.115 * unit, Color(0.1, 0.1, 0.1), true, -1.0, true)
			draw_circle(spot, 0.09 * unit, dots[index], true, -1.0, true)
		var middle := Vector2(0.0, -0.75 * unit)
		if arrow >= 0:
			var turn: float = [-PI * 0.5, 0.0, PI * 0.5, PI][arrow]
			_shape(middle, turn, arrow_size * unit, Color(1.0, 0.0, 0.0, arrow_alpha))
		if cross:
			var reach := 0.42 * unit
			for way: Vector2 in [Vector2(1.0, 1.0), Vector2(1.0, -1.0)]:
				draw_line(middle - way * reach, middle + way * reach, Color(1.0, 0.0, 0.0), 0.2 * unit, true)

	func _shape(at: Vector2, turn: float, the_size: float, color: Color) -> void:
		var points := PackedVector2Array()
		for point: Vector2 in [
			Vector2(-0.75, -0.24), Vector2(0.0, -0.24), Vector2(0.0, -0.62), Vector2(0.8, 0.0),
			Vector2(0.0, 0.62), Vector2(0.0, 0.24), Vector2(-0.75, 0.24),
		]:
			points.append(at + point.rotated(turn) * the_size)
		draw_colored_polygon(points, color)


var _round := 0
var _steps: Array[int] = []
var _typed := 0
var _phase := ""
var _age := 0.0
var _input_left := 0.0
var _said := 0
var _keys_down: Array[bool] = [false, false, false, false]
var _missed := false
var _perfect := true
var _fastest := -1

var _minnie: Node3D
var _minnie_at := Vector3.ZERO
var _minnie_dances := false
var _minnie_age := 0.0
var _words: Label
var _word_scale := 0.12
## One entry per rider, in seat order: the actor, its marks, and what it is doing.
var _dancers: Array[Dictionary] = []
var _minnie_marks: Marks
var _mark_layer: CanvasLayer
var _results: Array[int] = [0, 0, 0, 0]


func _init() -> void:
	title = "Match Minnie"
	instructions = "Minnie will show you a dance sequence. Try to repeat Minnie's dance just the way you see it using the arrow keys!"
	duration = 60.0


func _build() -> void:
	_hold_clock = true
	_hud.visible = false
	_show("res://assets/minigames/matching_room.glb")
	var room := get_child(get_child_count() - 1) as Node3D
	if room != null and room.name != "StageFloor":
		room.position = _panda(0.0, 18.39, -0.025)
	# base.camLens at 24.66 across a 4:3 window.
	_camera.fov = 18.62
	_camera.position = _panda(0.0, -14.59, 10.56)
	_camera.rotation_degrees = Vector3(-16.39, 0.0, 0.0)
	_mark_layer = CanvasLayer.new()
	_mark_layer.layer = 22
	add_child(_mark_layer)
	_make_toon(_panda(-3.5, 11.0, 0.0))
	_make_minnie()
	for index in party_size():
		var marks := _make_marks(0.62)
		_dancers.append({"actor": null, "marks": marks, "act": "", "age": 0.0, "span": 1.0, "seen": 0, "slip": 0, "step": -1})
	_dancers[party_index()]["actor"] = _toon
	_words = Label.new()
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark_layer.add_child(_words)
	get_viewport().size_changed.connect(_lay_words)


func begin() -> void:
	super.begin()
	_show_clock(false)
	_start_round()


func _process(delta: float) -> void:
	super._process(delta)
	if _over:
		return
	_find_riders()
	_dance(delta)
	_place_marks()


func _play(delta: float) -> void:
	_age += delta
	_read_results()
	match _phase:
		"watch":
			_watch()
		"input":
			_take_input(delta)
		"wait":
			if _everyone_answered() or _age > 3.0 + float(_round) + _input_left:
				_show_result()
		"result":
			if _said == 1 and _age >= 0.2:
				_said = 2
				_minnie_says("Good, %s!" % _my_name() if not _missed else "Oops!", 1.3)
			if _age >= _JUMP_TIME:
				_next()
		"bye":
			if _age >= (2.2 if _perfect else 2.0):
				_end()


# --- the rounds -----------------------------------------------------------


func _step_time() -> float:
	return _STEP_TIME / pow(_QUICKER, float(_round - 1))


func _start_round() -> void:
	_round += 1
	while _steps.size() < _FIRST + _MORE * (_round - 1):
		_steps.append(shared_int(4))
	_phase = "watch"
	_age = 0.0
	_said = 0
	_typed = 0
	_missed = false
	_fastest = -1
	_say("Round %d!" % _round, 0.12)
	_minnie_says("Watch these dance steps...", 0.5 + _step_time() * _steps.size() + 0.2)


## Minnie takes each step in turn. The note plays at the far end of the step, and
## her arrow fades on the way back.
func _watch() -> void:
	var span := _step_time()
	var clock := _age - 0.5
	if clock < 0.0:
		return
	var step := int(clock / span)
	if step >= _steps.size():
		_minnie_marks.arrow = -1
		if clock >= span * _steps.size() + 0.2:
			_start_input()
		return
	var u := fposmod(clock, span) / span
	_minnie_marks.arrow = _steps[step]
	_minnie_marks.arrow_alpha = 1.0 if u < 0.5 else 1.0 - (u - 0.5) * 2.0
	if u >= 0.5 and _said <= step:
		_said = step + 1
		_sfx(_SOUNDS[_steps[step]])


func _start_input() -> void:
	_phase = "input"
	_age = 0.0
	_input_left = _INPUT_TIME
	_keys_down = _keys()
	for rider in _dancers:
		rider["seen"] = 0
		var dots: Array[Color] = []
		for _step in _steps:
			dots.append(Color.WHITE)
		(rider["marks"] as Marks).dots = dots
	_say("GO!", 0.3)
	_minnie_says("GO!", 0.8)
	_show_clock(true)


func _take_input(delta: float) -> void:
	_input_left -= delta
	duration = maxf(_input_left, 0.01)
	if _age >= 0.8 and _words.text != "":
		_say("", 0.12)
	var down := _keys()
	for way in 4:
		if down[way] and not _keys_down[way] and _typed < _steps.size() and not _missed:
			_press(way)
	_keys_down = down
	if _phase == "input" and (_missed or _typed >= _steps.size() or _input_left <= 0.0):
		_finish_input()


func _press(way: int) -> void:
	var rider := _dancers[party_index()]
	if way == _steps[_typed]:
		_right_step(rider, _typed, way)
		_sfx(_SOUNDS[way])
		_typed += 1
	else:
		_wrong_step(rider, _typed)
		_sfx("MG_Tag_A")
		_missed = true
	_tell()


## The result goes out one step later, the way the original waited out the dance.
func _finish_input() -> void:
	var took := _INPUT_TIME - maxf(_input_left, 0.0)
	if _typed < _steps.size():
		_missed = true
	_results[_round - 1] = _MISSED if _missed else 2 + clampi(int(took * 100.0), 0, _RESULT_MASK - 2)
	_phase = "wait"
	_age = -_step_time()
	_show_clock(false)
	_say("", 0.12)
	_tell()


func _show_result() -> void:
	_phase = "result"
	_age = 0.0
	_said = 1
	_fastest = _find_fastest()
	for rider in _dancers:
		var none: Array[Color] = []
		(rider["marks"] as Marks).dots = none
	if _missed:
		_perfect = false
		_sfx("MG_neg_buzzer")
	else:
		score += _round
		_sfx("MG_pos_buzzer")
	if party_size() <= 1:
		if not _missed:
			_say("Great Job!", 0.1)
		else:
			_say("" if _round == _ROUNDS else "Come on!\nYou can do it!", 0.1)
		return
	if _fastest < 0:
		_say("" if _round == _ROUNDS else "Come on!\nYou can do it!", 0.1)
		return
	_act(_dancers[_fastest], _HOP, _JUMP_TIME * 0.5, -1)
	if _fastest == party_index():
		score += _FASTEST
		_say("You were\nfaster!" if party_size() == 2 else "You were\nthe fastest!", 0.1)
	else:
		_say(party_name(_fastest) + ("\nwas faster!" if party_size() == 2 else "\nwas the fastest!"), 0.08)


func _next() -> void:
	if _round < _ROUNDS:
		_start_round()
		return
	_phase = "bye"
	_age = 0.0
	if _perfect:
		score += _PERFECT
		_sfx("MG_win")
		_minnie_says("That was perfect, %s!" % _my_name(), 2.2)
	else:
		_minnie_says("Thanks for playing!", 2.0)


# --- the party ------------------------------------------------------------


## Four round results, then the round being danced, the steps so far, and a miss.
func _tell() -> void:
	if party_size() <= 1:
		return
	var packed := 0
	for index in _ROUNDS:
		packed |= _results[index] << (_RESULT_BITS * index)
	packed |= _round << 44
	packed |= _typed << 47
	packed |= int(_missed) << 51
	ToonNet.note_minigame("tug", packed)


func _packed(index: int) -> int:
	var raw: Variant = ToonNet.minigame_state().get("tugs", {})
	if not (raw is Dictionary):
		return 0
	return int((raw as Dictionary).get(str(party_peer(index)), 0))


func _result_of(index: int) -> int:
	if index == party_index():
		return _results[_round - 1]
	return (_packed(index) >> (_RESULT_BITS * (_round - 1))) & _RESULT_MASK


## The other riders' steps play here as soon as they are pressed over there.
func _read_results() -> void:
	if party_size() <= 1 or not (_phase == "input" or _phase == "wait"):
		return
	for index in _dancers.size():
		if index == party_index():
			continue
		var packed := _packed(index)
		if (packed >> 44) & 7 != _round:
			continue
		var rider := _dancers[index]
		var typed := mini((packed >> 47) & 15, _steps.size())
		while int(rider["seen"]) < typed:
			var step := int(rider["seen"])
			rider["seen"] = step + 1
			_right_step(rider, step, _steps[step])
		if (packed >> 51) & 1 == 1 and int(rider["seen"]) < _steps.size() and String(rider["act"]) not in _SLIPS:
			var missed_at := int(rider["seen"])
			rider["seen"] = _steps.size()
			_wrong_step(rider, missed_at)


func _everyone_answered() -> bool:
	if _age < 0.0:
		return false
	for index in _dancers.size():
		if _result_of(index) == _NO_RESULT and _dancers[index]["actor"] != null:
			return false
	return true


func _find_fastest() -> int:
	var best := -1
	var time := _RESULT_MASK + 1
	for index in _dancers.size():
		var result := _result_of(index)
		if result > _MISSED and result < time:
			time = result
			best = index
	return best


## The others stand in the back row on every screen, and you stand in front.
func _find_riders() -> void:
	for index in _dancers.size():
		if index == party_index():
			continue
		var peer := party_peer(index)
		var spot := _spot_of(index)
		_remotes.pin(peer, spot, _facing(spot))
		var actor := _remotes.actor_for(peer)
		_dancers[index]["actor"] = actor
		if actor != null:
			# This game poses them, so the shared channel does not.
			actor.set_meta("pose_frame", Engine.get_process_frames())


# --- dancing --------------------------------------------------------------


func _right_step(rider: Dictionary, step: int, way: int) -> void:
	_color_dot(rider, step, Color(0.0, 1.0, 0.0))
	(rider["marks"] as Marks).cross = false
	_act(rider, _clip_for(rider["actor"], way), _step_time(), way)


func _wrong_step(rider: Dictionary, step: int) -> void:
	_color_dot(rider, step, Color(1.0, 0.0, 0.0))
	(rider["marks"] as Marks).cross = true
	_act(rider, _SLIPS[randi() % 2], _SLIP_TIME, -1)


func _color_dot(rider: Dictionary, step: int, color: Color) -> void:
	var marks := rider["marks"] as Marks
	if step < marks.dots.size():
		marks.dots[step] = color


func _act(rider: Dictionary, clip: String, span: float, way: int) -> void:
	rider["act"] = clip
	rider["age"] = 0.0
	rider["span"] = span
	rider["step"] = way


func _clip_for(actor: Variant, way: int) -> String:
	if actor is ToonActor:
		for clip in _DANCE:
			if (actor as ToonActor).action_length(clip) <= 0.0:
				return _SWAY
		return _DANCE[way]
	return _SWAY


func _dance(delta: float) -> void:
	for index in _dancers.size():
		var rider := _dancers[index]
		var raw: Variant = rider["actor"]
		if not is_instance_valid(raw):
			rider["actor"] = null
			continue
		var actor := raw as ToonActor
		var marks := rider["marks"] as Marks
		var clip := String(rider["act"])
		if clip != "":
			rider["age"] = float(rider["age"]) + delta
			if float(rider["age"]) >= float(rider["span"]):
				rider["act"] = ""
				marks.arrow = -1
				marks.cross = false
				clip = ""
		var way := int(rider["step"])
		var u := float(rider["age"]) / float(rider["span"])
		if clip != "":
			marks.arrow = way
			marks.arrow_alpha = 1.0
		if clip == _SWAY or clip == _HOP:
			_borrow(actor, maxi(way, 0), u)
		elif clip == "":
			actor.release_pose()
			actor.set_locomotion(0.0, false, false, delta)
		else:
			var length := actor.action_length(clip)
			# A dance clip goes out and comes back the way it went.
			var part := 1.0 - absf(1.0 - u * 2.0) if way >= 0 else u
			actor.pose_action(clip, length * part)
		_stand(actor, _spot_of(index), -1 if clip != _SWAY and clip != _HOP else (0 if clip == _HOP else way), u)
	if _minnie != null:
		_dance_minnie(delta)


func _borrow(actor: ToonActor, way: int, u: float) -> void:
	var move: Array = _MOVES[way]
	var part := 1.0 - absf(1.0 - u * 2.0) if bool(move[3]) else u
	actor.pose_action(String(move[0]), lerpf(float(move[1]), float(move[2]), part))


func _spot_of(index: int) -> Vector3:
	if index == party_index():
		return _panda(-3.5, 11.0, 0.0)
	var place := index if index < party_index() else index - 1
	return _panda(3.0 + 1.8 * (float(place) - float(party_size() - 2) * 0.5), 11.0, 0.0)


## Puts a dancer on their spot, facing the camera, part way through a move.
func _stand(dancer: Node3D, spot: Vector3, way: int, u: float) -> void:
	u = clampf(u, 0.0, 1.0)
	var swell := sin(u * PI)
	var shift := Vector3.ZERO
	var lean := 0.0
	var turn := 0.0
	var tall := 1.0
	var wide := 1.0
	var toon := dancer is ToonActor
	if way == 0:
		# Crouch, leap with one full turn, and land soft.
		var air := clampf((u - 0.2) / 0.65, 0.0, 1.0)
		turn = _smooth(air) * 360.0
		# A toon's borrowed clip already leaves the ground.
		if not toon:
			shift.y = sin(air * PI) * 1.3
			tall = 1.0 + sin(air * PI) * 0.08 if air > 0.0 and air < 1.0 else 1.0 - 0.16 * sin((u / 0.2 if u < 0.2 else (u - 0.85) / 0.15) * PI)
	elif way == 2:
		turn = sin(u * TAU) * 24.0
		if not toon:
			tall = 1.0 - swell * 0.3
			wide = 1.0 + swell * 0.12
	elif way == 1 or way == 3:
		# Two light skips: out to the side, then home.
		var side := 1.0 if way == 1 else -1.0
		shift.x = side * swell * 0.95
		shift.y = absf(sin(u * TAU)) * 0.28
		lean = -side * swell * 13.0
		turn = side * swell * 32.0
	var heading := Basis(Vector3.UP, deg_to_rad(_facing(spot) + turn))
	# A toon's model stands along Z. Minnie's already stands up.
	var size := 1.0
	if toon:
		heading = heading * Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
		if not dancer.has_meta("dance_size"):
			dancer.set_meta("dance_size", dancer.transform.basis.get_scale().x)
		size = float(dancer.get_meta("dance_size"))
	dancer.position = spot + shift
	dancer.basis = Basis(Vector3.BACK, deg_to_rad(lean)) * Basis.from_scale(Vector3(wide, tall, wide)) * heading.scaled(Vector3.ONE * size)


func _smooth(u: float) -> float:
	return u * u * (3.0 - 2.0 * u)


func _make_minnie() -> void:
	_minnie = _ACTOR.new() as Node3D
	_minnie.name = "Minnie"
	_minnie.set("model_path", _MINNIE + ".glb")
	_minnie.set("clip_prefix", _MINNIE)
	add_child(_minnie)
	_minnie_dances = true
	var banks: Dictionary = _minnie.get("_banks")
	for clip in _DANCE:
		if FileAccess.file_exists("%s.%s" % [_MINNIE, clip]):
			banks[clip] = _minnie.call("_read_bank", "%s.%s" % [_MINNIE, clip])
		else:
			_minnie_dances = false
	_minnie_at = _panda(-1.6, 20.0, 0.0)
	_stand(_minnie, _minnie_at, -1, 0.0)
	_minnie_marks = _make_marks(0.95)
	_tags.add(_minnie, "Minnie", "npc")


## Her own dance clips play if they are in the project. Without them she does the
## same four moves as the toons.
func _dance_minnie(delta: float) -> void:
	_minnie_age += delta
	var step := -1
	var u := 0.0
	if _phase == "watch" and _age >= 0.5:
		var clock := _age - 0.5
		step = int(clock / _step_time())
		u = fposmod(clock, _step_time()) / _step_time()
	if step < 0 or step >= _steps.size():
		_minnie.call("pose", "wait", _minnie_age, 1.0, true)
		_stand(_minnie, _minnie_at, -1, 0.0)
		return
	var way := _steps[step]
	if _minnie_dances:
		var bank: Dictionary = (_minnie.get("_banks") as Dictionary)[_DANCE[way]]
		var length := float(int(bank["frames"]) - 1) / 24.0
		_minnie.call("pose", _DANCE[way], length * (1.0 - absf(1.0 - u * 2.0)), 1.0, false)
		_stand(_minnie, _minnie_at, -1, 0.0)
	else:
		if way == 1 or way == 3:
			# Her feet step while she skips to the side.
			_minnie.call("pose", "walk", u * 0.9, 1.0, true)
		else:
			_minnie.call("pose", "wait", _minnie_age, 1.0, true)
		_stand(_minnie, _minnie_at, way, u)


## Which way a dancer turns to look at the camera, in Godot degrees for -Z forward.
func _facing(at: Vector3) -> float:
	var way := _camera.position - at
	return rad_to_deg(atan2(-way.x, -way.z))


# --- words, marks, and keys -----------------------------------------------


func _my_name() -> String:
	var style := ToonRoster.selected_style()
	var called := style.display_name() if style != null else ""
	return called if called != "" else "Toon"


func _minnie_says(line: String, seconds: float) -> void:
	if _minnie == null:
		return
	_minnie.set_meta("chat_line", line)
	_minnie.set_meta("chat_kind", "")
	_minnie.set_meta("chat_until", Time.get_ticks_msec() + int(seconds * 1000.0))


func _say(text: String, text_scale: float) -> void:
	_words.text = text
	_word_scale = text_scale
	_lay_words()


func _lay_words() -> void:
	if _words == null:
		return
	ToonGui.style_sign(_words, _TEXT_COLOR, _font_px(_word_scale), Color(0, 0, 0, 0), 0)
	var lines := float(_words.text.count("\n") + 1)
	# The original writes the first line at -0.84 and lets the rest run down.
	var height := _word_scale * 1.3 * lines
	var box := _aspect_rect(0.014, maxf(-0.8, -0.98 + height * 0.5), 2.6, height)
	_words.position = box.position
	_words.size = box.size


func _show_clock(on: bool) -> void:
	duration = _INPUT_TIME
	_clock_face.visible = on
	_clock_num.visible = on
	if on:
		_layout_clock(true)


func _make_marks(arrow_size: float) -> Marks:
	var marks := Marks.new()
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marks.arrow_size = arrow_size
	_mark_layer.add_child(marks)
	return marks


func _place_marks() -> void:
	for index in _dancers.size():
		var actor := _dancers[index]["actor"] as Node3D
		var marks := _dancers[index]["marks"] as Marks
		marks.visible = actor != null
		if actor != null:
			var tall := (actor as ToonActor).clamped_height()
			_seat_marks(marks, _spot_of(index) + Vector3(0.0, tall + 0.95, 0.0))
	if _minnie_marks != null:
		# Beside her ears, clear of the speech balloon.
		_seat_marks(_minnie_marks, _minnie_at + Vector3(2.5, 2.4, 0.0))


func _seat_marks(marks: Marks, at: Vector3) -> void:
	marks.position = _camera.unproject_position(at)
	marks.unit = marks.position.distance_to(_camera.unproject_position(at + Vector3.UP))
	marks.queue_redraw()


func _keys() -> Array[bool]:
	var down: Array[bool] = [false, false, false, false]
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return down
	down[0] = Keybinds.held("forward") or Input.is_physical_key_pressed(KEY_UP)
	down[1] = Keybinds.held("right") or Input.is_physical_key_pressed(KEY_RIGHT)
	down[2] = Keybinds.held("back") or Input.is_physical_key_pressed(KEY_DOWN)
	down[3] = Keybinds.held("left") or Input.is_physical_key_pressed(KEY_LEFT)
	return down
