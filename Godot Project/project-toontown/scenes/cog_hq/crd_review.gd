extends "res://scenes/cog_hq/crd_sabotage.gd"

## Peer Review, the Chief Research Director's last round. crd_review_district.gd
## holds the rules, on the server or here when playing offline. This shows them,
## lets the local Toon fill, mix and throw a flask, and works out whether the
## boss's attacks hit them. The sweeping arm is the one from Sabotage.

const _LIGHT := preload("res://scenes/chars/painted_light.gd")
const _REVIEW := preload("res://scenes/cog_hq/crd_review_district.gd")
const _PANEL := preload("res://scenes/cog_hq/crd_paint_panel.gd")
const _BAR := preload("res://scenes/cog_hq/boss_bar.gd")
const _GADGET := preload("res://assets/cogs/bosses/protobot_gadget.glb")
const _SHIELD := preload("res://scenes/cog_hq/crd_shield.gdshader")
const _SYMBOL := preload("res://scenes/cog_hq/crd_symbol.gdshader")
const _BOSS_SFX := "res://assets/cogs/bosses/audio/"
const _COLORS: Array[Color] = [
	Color(0.62, 0.65, 0.68), Color(0.95, 0.2, 0.15), Color(1.0, 0.82, 0.12), Color(1.0, 0.5, 0.08),
	Color(0.18, 0.42, 1.0), Color(0.62, 0.24, 0.88), Color(0.2, 0.78, 0.28), Color(0.42, 0.28, 0.18),
]
const _WORDS: PackedStringArray = ["NOTHING", "RED", "YELLOW", "ORANGE", "BLUE", "PURPLE", "GREEN", "SLUDGE"]
const _TAP_RANGE := 13.0
const _THROW_RANGE := 46.0
const _DUCK := 0.67
const _SHOCK := 8
const _POP := 8
const _POP_WIDE := 7.0
const _PAD_WIDE := 5.4
const _FALL_AT := 3.2
const _FINISH := 12.2
const _HOW := "Break the C.R.D.'s shield with paint!\nYour flask has to match the shield's color."
const _DOWN: PackedStringArray = [
	"My shield! That was PEER-REVIEWED!",
	"That is not how you use a flask!",
	"Everything is spinning... write that down...",
]
const _MIX_TALK := "Fine! No more simple colors! Let's see you MIX something!"

var _bar: CanvasLayer
var _shield: Node3D
var _skin: ShaderMaterial
var _marks: Node3D
var _shown := 0.0
var _flash := 0.0
var _was_up := true
var _rising := false
var _splash_seq := 0
var _pop_seq := 0
var _pads: Array = []
var _pads_hot := false
var _toy: Node3D
var _toy_from := Vector3.ZERO
var _toy_to := Vector3.ZERO
var _toy_fly := -1.0
var _toy_seen := false
var _color := 0
var _held: Node3D
var _toss := -1.0
var _toss_n := 0
var _flights: Array[Dictionary] = []
var _friends: Dictionary = {}
var _tip := ""
var _tip_left := 0.0
var _tip_bad := false
var _mixed := false
var _paint_card_ui: Control
var _cam: Camera3D
var _cam_was: Camera3D


func start(boss: Node) -> void:
	_boss = boss
	_room = boss.get_parent().get_node_or_null("Geometry")
	_crd = _room.get("boss") as Node3D
	_crd.connect("beat", _on_beat)
	if not ToonNet.networked():
		_sim = _REVIEW.new()
		_sim.call("begin", 1)
	else:
		# Throws from before this Toon walked in are old news.
		for channel: String in ToonNet.channels("crd-flask:"):
			_friends[channel.get_slice(":", 1).to_int()] = {"toss": int(ToonNet.latest(channel).get("toss", 0)), "color": 0}
	_make_labels()
	_paint_card_ui = _PANEL.new()
	_paint_card_ui.set("colors", _COLORS)
	_paint_card_ui.set("words", _WORDS)
	_paint_card_ui.set("inks", _INKS)
	_row.get_parent().add_child(_paint_card_ui)
	# It belongs behind the words.
	_row.get_parent().move_child(_paint_card_ui, 0)
	_make_shield()
	_bar = _BAR.new()
	_bar.name = "BossBar"
	add_child(_bar)
	_boss.call("set_round_text", _HOW)
	_say("If you want something tested properly, you test it YOURSELF! Shield, up!", "")


func shutdown() -> void:
	if _bar != null:
		_bar.call("hide_bar")
	if _toss >= 0.0:
		_end_toss()
	_hold(0)
	for peer: int in _friends:
		_drop_friend(peer)
	for flight: Dictionary in _flights:
		_free(flight["node"])
	_free(_shield)
	_free(_toy)
	_end_movie()
	if _room != null and is_instance_valid(_room):
		_room.call("erase_tap", -1)
		for index: int in _REVIEW.PADS:
			_room.call("show_pad", index, false)
	super()
	if _fell() and _crd != null and is_instance_valid(_crd):
		# Gone down its own trapdoor, and staying there.
		_crd.visible = false
		_crd.process_mode = Node.PROCESS_MODE_DISABLED


func _fell() -> bool:
	return bool(_state.get("over", false))


func _process(delta: float) -> void:
	if _boss == null or bool(_boss.get("_over")):
		return
	_age += delta
	_safe_for = maxf(_safe_for - delta, 0.0)
	_tip_left = maxf(_tip_left - delta, 0.0)
	var body := _boss.get_parent().get_node_or_null("Player") as CharacterBody3D
	if _sim != null:
		if body != null:
			_sim.set("spot", body.global_position)
		_sim.call("tick", delta, [ToonNet.peer_id()])
	_follow(_TRIPS.boss_channel("crd-boss") if _sim == null else _sim.call("snapshot") as Dictionary)
	_run_boss(delta)
	_run_shield(delta)
	_run_pads()
	_run_toy(delta)
	_run_flights(delta)
	_follow_friends(delta)
	_talk_left -= delta
	if _talk_left <= 0.0:
		_hush()
	if body != null:
		_tick_fling(delta, body)
		_check_sweep(body)
		_check_pads(body)
		_tick_toss(delta, body)
		_check_hands(body)
		if _ending >= 0.0:
			_clear_trap(body)
	_paint()
	if _ending >= 0.0:
		_run_ending(delta)


# What the rules say


func _follow(state: Dictionary) -> void:
	if String(state.get("round", "")) != "review" or not bool(state.get("live", false)):
		return
	var first := _state.is_empty()
	_state = state
	if first:
		_was_up = true
		_mixed = bool(state["half"])
		_event_seq = int((state["event"] as Dictionary).get("seq", 0))
		_splash_seq = int((state["splash"] as Dictionary).get("seq", 0))
		_pop_seq = int((state["pop"] as Dictionary).get("seq", 0))
		_dress_shield()
		_rising = true
		if bool(state["up"]) and String(_crd.call("moving")) != "shield":
			_crd.call("play", "shield")
	var splash: Dictionary = state["splash"]
	if int(splash.get("seq", 0)) != _splash_seq:
		_splash_seq = int(splash["seq"])
		_show_splash(splash)
	var pop: Dictionary = state["pop"]
	if int(pop.get("seq", 0)) != _pop_seq:
		_pop_seq = int(pop["seq"])
		_show_pop(pop)
	_room.call("erase_tap", int(state["erased"]))
	if bool(state["over"]):
		if not has_meta("ended"):
			set_meta("ended", true)
			_end()
		return
	if bool(state["up"]) != _was_up:
		_was_up = bool(state["up"])
		if _was_up:
			_shield_up()
		else:
			_shield_down()
	var event: Dictionary = state["event"]
	if int(event.get("seq", 0)) != _event_seq:
		_event_seq = int(event["seq"])
		if _was_up:
			_start_attack(event)


func _show_splash(splash: Dictionary) -> void:
	var mine := int(splash["peer"]) == ToonNet.peer_id()
	match String(splash["what"]):
		"hurt":
			_crd.call("flinch")
			if mine:
				_advise("The flask did %d!" % int(splash["amount"]), 1.2)
		"crack":
			_flash = 1.0
			_sound(_BATTLE + "AA_sound_Opera_Singer_Cog_Glass.ogg")
			if mine and bool(_state["up"]):
				_advise("Cracked it! %d to go!" % (int(_state["need"]) - int(_state["cracks"])), 1.6)
		"fizz":
			if mine:
				_sound(_BOSS_SFX + "General_throw_miss.ogg")
				_advise("Wrong color! The shield is %s!" % _WORDS[int(_state["color"])], 2.4, true)


func _shield_down() -> void:
	_shown = 0.0
	_hot = false
	_swept = true
	_pads = []
	_pads_hot = false
	_crd.call("play", "dizzy")
	_sound(_BATTLE + "AA_sound_Opera_Singer_Cog_Glass.ogg")
	_sound(_BOSS_SFX + "CHQ_VP_reeling_backwards.ogg")
	_burst(_crd.global_position + Vector3(0, 9, 0), _COLORS[int(_state["color"])], 150, 26.0)
	_say(_DOWN[randi() % _DOWN.size()], "")


func _shield_up() -> void:
	_dress_shield()
	_rising = true
	_crd.call("play", "shield")
	if bool(_state["half"]) and not _mixed:
		_mixed = true
		_say(_MIX_TALK, "")
	else:
		_say("Shield revision %d! NOW it's perfect!" % (_event_seq + 2), "")


func _start_attack(event: Dictionary) -> void:
	_chased = int(event["target"]) == ToonNet.peer_id()
	var spot: Array = event["at"]
	var at := Vector3(spot[0], 0, spot[1])
	match String(event["kind"]):
		"sweep":
			_start_sweep(event)
		"gadget":
			_turn(at)
			_crd.call("play", "gadget")
			var land: Array = event["land"]
			_toy_to = Vector3(land[0], 0.1, land[1])
			_say("Say hello to prototype six-hundred and one!", "")
		"shock":
			_turn(at)
			_pads = event["pads"]
			_pads_hot = false
			_crd.call("play", "shock")
		"erase":
			_turn((_room.call("tap_spots") as Array)[int(event["tap"])])
			_crd.call("play", "erase")
			_say("Back to the drawing board!", "")


func _turn(at: Vector3) -> void:
	_crd.call("rest")
	_crd.call("turn_to", at, 0.6)


func _on_beat(move: String, what: String) -> void:
	super(move, what)
	match move + " " + what:
		"shield up":
			_rising = true
			_shown = maxf(_shown, 0.01)
		"shock slam":
			_pads_hot = not _pads.is_empty()
			if _pads_hot:
				_sound(_HALL + "LB_laser_beam_on_2.ogg")
				for index: int in _pads:
					_burst(_REVIEW.pad_spot(index) + Vector3(0, 0.6, 0), Color(1.0, 0.95, 0.4), 40, 13.0)
		"shock safe":
			_pads = []
			_pads_hot = false
		"gadget throw":
			if _was_up and not has_meta("ended"):
				_toy_from = _crd.call("hand_point")
				_toy_fly = 0.0
				_make_toy()


# The shield


func _make_shield() -> void:
	_shield = Node3D.new()
	_shield.name = "Shield"
	_shield.position = Vector3(0, 7.5, 0)
	_crd.add_child(_shield)
	_skin = ShaderMaterial.new()
	_skin.shader = _SHIELD
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 48
	ball.rings = 24
	ball.material = _skin
	var bubble := MeshInstance3D.new()
	bubble.mesh = ball
	bubble.scale = Vector3(_REVIEW.SHIELD, 15.0, _REVIEW.SHIELD)
	bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shield.add_child(bubble)
	_marks = Node3D.new()
	_shield.add_child(_marks)
	_shield.visible = false


## The marks go round it, so there is one to see from anywhere.
func _dress_shield() -> void:
	var color := int(_state["color"])
	_skin.set_shader_parameter("ink", _COLORS[color])
	for old: Node in _marks.get_children():
		old.queue_free()
	var bits := _bits(color)
	for side: int in 6:
		var stand := Node3D.new()
		stand.rotation.y = TAU * float(side) / 6.0
		_marks.add_child(stand)
		for index: int in bits.size():
			var mark := _symbol(bits[index], 4.6)
			mark.position = Vector3((float(index) - float(bits.size() - 1) * 0.5) * 5.0, -1.0, _REVIEW.SHIELD + 0.5)
			stand.add_child(mark)


func _bits(color: int) -> Array[int]:
	var found: Array[int] = []
	for index: int in 3:
		if color & (1 << index):
			found.append(index)
	return found


func _symbol(kind: int, wide: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * wide
	var ink := ShaderMaterial.new()
	ink.shader = _SYMBOL
	ink.render_priority = 1
	ink.set_shader_parameter("kind", kind)
	ink.set_shader_parameter("ink", _INKS[kind])
	quad.material = ink
	var mark := MeshInstance3D.new()
	mark.mesh = quad
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mark


func _run_shield(delta: float) -> void:
	if _state.is_empty():
		return
	_flash = move_toward(_flash, 0.0, delta * 2.6)
	var up := bool(_state["up"]) and not bool(_state["over"])
	# The arms spread first. If the move was cut short, it comes up anyway.
	if up and (_shown > 0.0 or String(_crd.call("moving")) != "shield"):
		_shown = move_toward(_shown, 1.0, delta * 2.5)
	elif not up:
		_shown = 0.0
	_shield.visible = _shown > 0.0
	_shield.scale = Vector3.ONE * lerpf(0.55, 1.0, smoothstep(0.0, 1.0, _shown))
	_marks.rotation.y += delta * 0.25
	_skin.set_shader_parameter("shown", _shown)
	_skin.set_shader_parameter("flash", _flash)
	_skin.set_shader_parameter("cracked", float(_state["cracks"]) / float(maxi(int(_state["need"]), 1)))


# The boss's attacks


func _run_pads() -> void:
	for index: int in _REVIEW.PADS:
		var lit := _pads.has(index) and (_pads_hot or fposmod(_age, 0.24) < 0.14)
		_room.call("show_pad", index, lit)


func _check_sweep(body: CharacterBody3D) -> void:
	if _was_up:
		super(body)


func _check_pads(body: CharacterBody3D) -> void:
	if not _pads_hot or _safe_for > 0.0 or _fling >= 0.0 or _ending >= 0.0:
		return
	var feet := body.global_position
	for index: int in _pads:
		var at: Vector3 = _REVIEW.pad_spot(index)
		if absf(feet.x - at.x) < _PAD_WIDE and absf(feet.z - at.z) < _PAD_WIDE and feet.y < 0.9:
			_strike(body, _SHOCK, at)
			return


func _make_toy() -> void:
	_free(_toy)
	_toy = _GADGET.instantiate() as Node3D
	_LIGHT.use(_toy)
	_toy.scale = Vector3.ONE * 2.6
	_room.add_child(_toy)
	_toy.global_position = _toy_from
	_toy_seen = false


func _run_toy(delta: float) -> void:
	if _toy == null or not is_instance_valid(_toy):
		return
	var key := _toy.find_child("Key", true, false) as Node3D
	if key != null:
		key.rotation.z = _age * 9.0
	var was := _toy.global_position
	if _toy_fly >= 0.0:
		_toy_fly += delta
		var along := clampf(_toy_fly / 0.5, 0.0, 1.0)
		_toy.global_position = _toy_from.lerp(_toy_to, along) + Vector3(0, sin(along * PI) * 3.0, 0)
		if along >= 1.0:
			_toy_fly = -1.0
			_sound(_HALL + "CHQ_GOON_rattle_shake.ogg")
		return
	var row: Dictionary = _state.get("toy", {})
	if row.is_empty():
		# It may have landed here a moment before the server says so.
		if _toy_seen or not _was_up:
			_free(_toy)
			_toy = null
		return
	_toy_seen = true
	var goal := Vector3(row["x"], 0.1, row["z"])
	_toy.global_position = was.lerp(goal, 1.0 - exp(-12.0 * delta))
	var way := _toy.global_position - was
	way.y = 0.0
	if way.length() > 0.01:
		_toy.rotation.y = lerp_angle(_toy.rotation.y, atan2(way.x, way.z), minf(delta * 10.0, 1.0))
	_toy.rotation.z = sin(_age * 16.0) * 0.12


func _show_pop(pop: Dictionary) -> void:
	var at := Vector3(pop["x"], 1.5, pop["z"])
	_free(_toy)
	_toy = null
	_burst(at, Color(1.0, 0.75, 0.25), 90, 17.0)
	_sound(_BATTLE + "TL_dynamite.ogg")
	if bool(pop["shield"]):
		_flash = 1.0
		_sound(_BATTLE + "AA_sound_Opera_Singer_Cog_Glass.ogg")
		_advise("The Failed Prototype cracked the shield!", 2.4)
	var body := _boss.get_parent().get_node_or_null("Player") as CharacterBody3D
	if body == null or _safe_for > 0.0 or _fling >= 0.0 or _ending >= 0.0:
		return
	at.y = body.global_position.y
	if body.global_position.distance_to(at) < _POP_WIDE:
		_strike(body, _POP, at)


func _strike(body: CharacterBody3D, amount: int = _HURT, from: Vector3 = Vector3.INF) -> void:
	# Knocked over mid-throw, the flask is lost.
	if _toss >= 0.0:
		_end_toss()
		_fill(0)
	super(body, amount, from)


# The flasks


func _check_hands(body: CharacterBody3D) -> void:
	_show_prompt(false)
	var down := _KEYS.use_held()
	var pressed := down and not _used
	_used = down
	if _state.is_empty() or _fling >= 0.0 or _toss >= 0.0 or _ending >= 0.0 or has_meta("ended"):
		return
	var here := Vector2(body.global_position.x, body.global_position.z)
	var spots: Array = _room.call("tap_spots")
	# A flask that is ready to use comes before a tap, for when the boss rolls up to one.
	var the_ready := _color != 0 and (not _was_up or _color == int(_state["color"])) and _to_boss(body) <= _THROW_RANGE
	for index: int in 0 if the_ready else spots.size():
		var tap: Vector3 = spots[index]
		if here.distance_to(Vector2(tap.x, tap.z)) > _TAP_RANGE:
			continue
		if index == 3:
			if _color != 0:
				_ask("Press E to empty your flask")
				if pressed:
					_fill(0)
					_sound(_BATTLE + "AA_squirt_glasswater_miss.ogg")
			return
		if index == int(_state["erased"]):
			_ask("This tap is erased!")
			return
		if _color & (1 << index):
			_ask("%s flask ready. Take it to the C.R.D.!" % _WORDS[_color].capitalize())
			return
		var made := _color | (1 << index)
		_ask("Press E to fill a flask with %s" % _WORDS[made] if _color == 0 else "Press E to add %s and make %s" % [_WORDS[1 << index], _WORDS[made]])
		if pressed:
			_fill(made)
			_sound(_BATTLE + "AA_squirt_glasswater.ogg")
			_burst(body.global_position + Vector3(0, 3.5, 0), _COLORS[made], 16, 4.0)
		return
	if _color == 0:
		return
	if _to_boss(body) > _THROW_RANGE:
		_ask("Get closer to throw!")
		return
	_ask("Press E to throw!")
	if pressed:
		_start_toss(body)


func _ask(text: String) -> void:
	_prompt.text = Keybinds.words(text)
	_show_prompt(true)


func _to_boss(body: Node3D) -> float:
	return Vector2(body.global_position.x - _crd.global_position.x, body.global_position.z - _crd.global_position.z).length()


func _fill(color: int) -> void:
	_color = color
	_hold(color)
	_tell_others()


func _tell_others() -> void:
	if _sim == null:
		_TRIPS.send("flask", {"color": _color, "toss": _toss_n})


func _hold(color: int) -> void:
	_free(_held)
	_held = _give(_actor(), color) if color != 0 else null


## Puts a flask in a Toon's right hand.
func _give(actor: Node, color: int) -> Node3D:
	if actor == null:
		return null
	var flask := _flask(color)
	var hand := actor.find_child("def_joint_right_hold", true, false) as Node3D
	if hand != null:
		hand.add_child(flask)
		# Neck up in the fist, whatever the size of the Toon.
		flask.rotation = Vector3(PI * 0.5, 0, 0)
		flask.scale = Vector3.ONE * 0.62
	else:
		actor.add_child(flask)
	return flask


func _flask(color: int) -> Node3D:
	var flask := Node3D.new()
	flask.name = "Flask"
	for row: Array in [[0.24, 0.62, 0.95, 0.0, _COLORS[color], 1.0], [0.19, 0.19, 0.6, 0.72, Color(0.8, 0.92, 1.0), 0.75], [0.27, 0.27, 0.12, 1.05, Color(0.95, 0.98, 1.0), 1.0]]:
		var shape := CylinderMesh.new()
		shape.top_radius = row[0]
		shape.bottom_radius = row[1]
		shape.height = row[2]
		shape.radial_segments = 20
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var ink: Color = row[4]
		ink.a = float(row[5])
		paint.albedo_color = ink
		if ink.a < 1.0:
			paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shape.material = paint
		var part := MeshInstance3D.new()
		part.mesh = shape
		part.position.y = row[3]
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flask.add_child(part)
	return flask


func _start_toss(body: CharacterBody3D) -> void:
	_toss = 0.0
	_toss_n += 1
	_tell_others()
	var way := _crd.global_position - body.global_position
	var toon := _toon()
	if toon != null:
		toon.call("visit_friend", body.global_position, rad_to_deg(atan2(-way.x, -way.z)))
		toon.call("hold_for_race", true)
	_sound(_BATTLE + "AA_pie_throw_only.ogg")


func _tick_toss(delta: float, body: CharacterBody3D) -> void:
	if _toss < 0.0:
		return
	_toss += delta
	var actor := _actor()
	if actor != null:
		actor.call("pose_action", "throw", 2.0 + _toss)
	if _color != 0 and _toss >= _DUCK:
		var from := _held.global_position if _held != null and is_instance_valid(_held) else body.global_position + Vector3(0, 4, 0)
		_launch(from, _color, true)
		_fill(0)
	if _toss >= _DUCK + 0.12:
		_end_toss()


func _end_toss() -> void:
	_toss = -1.0
	var actor := _actor()
	if actor != null:
		actor.call("release_pose")
	var toon := _toon()
	if toon != null:
		toon.call("hold_for_race", false)


func _launch(from: Vector3, color: int, mine: bool) -> void:
	var flask := _flask(color)
	_room.add_child(flask)
	flask.scale = Vector3.ONE * 1.4
	flask.global_position = from
	var far := from.distance_to(_crd.global_position)
	_flights.append({"node": flask, "from": from, "color": color, "mine": mine, "age": 0.0, "span": 0.35 + far / 62.0})


func _run_flights(delta: float) -> void:
	for flight: Dictionary in _flights.duplicate():
		flight["age"] = float(flight["age"]) + delta
		var node := flight["node"] as Node3D
		var from: Vector3 = flight["from"]
		var along := minf(float(flight["age"]) / float(flight["span"]), 1.0)
		var goal := _crd.global_position + Vector3(0, 9.0, 0)
		var short := from - goal
		short.y = 0.0
		# It bursts on the shield, or on the coat behind it.
		goal += short.normalized() * (_REVIEW.SHIELD - 1.0 if _shown > 0.0 else 4.5)
		node.global_position = from.lerp(goal, along) + Vector3(0, sin(along * PI) * 5.0, 0)
		node.rotation += Vector3(9.0, 0, 5.0) * delta
		if along < 1.0:
			continue
		_burst(goal, _COLORS[int(flight["color"])], 60, 12.0)
		_sound("res://assets/audio/sfx/TT_splash2.ogg")
		_free(node)
		_flights.erase(flight)
		if bool(flight["mine"]) and not has_meta("ended"):
			if _sim != null:
				_sim.call("splash", ToonNet.peer_id(), int(flight["color"]))
			else:
				_TRIPS.send("splash", {"color": flight["color"]})


## The other Toons' flasks, in their hands and in the air.
func _follow_friends(delta: float) -> void:
	if _sim != null:
		return
	var toon := _toon()
	var remotes: Variant = toon.get("_remotes") if toon != null else null
	if not is_instance_valid(remotes):
		return
	var here := _TRIPS.boss_peers()
	for channel: String in ToonNet.channels("crd-flask:"):
		var peer := channel.get_slice(":", 1).to_int()
		if peer == ToonNet.peer_id() or not here.has(peer):
			continue
		var row := ToonNet.latest(channel)
		var known: Dictionary = _friends.get_or_add(peer, {"toss": 0, "color": 0})
		var actor := (remotes as RemoteToons).actor_for(peer)
		if actor == null:
			continue
		var color := int(row.get("color", 0))
		if int(row.get("toss", 0)) != int(known["toss"]):
			known["toss"] = int(row["toss"])
			known["wait"] = _DUCK
			known["thrown"] = maxi(color, int(known["color"]))
		if color != int(known["color"]) or (color != 0 and not is_instance_valid(known.get("node"))):
			known["color"] = color
			_free(known.get("node"))
			known["node"] = _give(actor, color) if color != 0 else null
		if known.has("wait"):
			known["wait"] = float(known["wait"]) - delta
			if float(known["wait"]) <= 0.0:
				known.erase("wait")
				_launch(actor.global_position + Vector3(0, 4.5, 0), int(known["thrown"]), false)
	for peer: int in _friends.keys():
		if not here.has(peer):
			_drop_friend(peer)
			_friends.erase(peer)


func _drop_friend(peer: int) -> void:
	_free((_friends[peer] as Dictionary).get("node"))


func _free(node: Variant) -> void:
	if is_instance_valid(node):
		(node as Node).queue_free()


func _burst(at: Vector3, ink: Color, amount: int, speed: float) -> void:
	var puffs := _crd.call("_puffs", ink, amount, 0.8, Vector3(0, 1, 0), speed) as CPUParticles3D
	puffs.explosiveness = 0.92
	puffs.gravity = Vector3(0, -22, 0)
	puffs.spread = 90.0
	_room.add_child(puffs)
	puffs.global_position = at
	puffs.emitting = true
	puffs.finished.connect(puffs.queue_free)


# The end, and what is on the screen


func _end() -> void:
	_ending = 0.0
	_show_prompt(false)
	_bar.call("finish")
	_hot = false
	_swept = true
	_pads = []
	_pads_hot = false
	_free(_toy)
	_toy = null
	_fill(0)
	_crd.call("play", "dizzy")
	_sound(_BOSS_SFX + "CHQ_VP_big_death.ogg")
	_say("My hypothesis... was... WRONG?!", "")
	_start_movie()


# The last scene: the C.R.D. goes down its own trapdoor


## Everyone watches this from the same places, and nobody walks off during it.
func _start_movie() -> void:
	if _cam != null:
		return
	_cam_was = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.name = "CrdFallCam"
	_cam.fov = 58.0
	_boss.get_parent().add_child(_cam)
	_hold_toon(true)
	var show: Node = _boss.get("_show")
	if show != null:
		show.call("_edge_names", false)
	_aim_movie()


func _end_movie() -> void:
	if _cam == null:
		return
	if is_instance_valid(_cam_was):
		_cam_was.current = true
	_free(_cam)
	_cam = null
	_hold_toon(false)
	var show: Node = _boss.get("_show")
	if show != null:
		show.call("_edge_names", true)


func _hold_toon(held: bool) -> void:
	var toon := _boss.get_parent().get_node_or_null("PlaygroundToon")
	if toon != null:
		toon.call("hold_for_race", held)


## The times follow the "fall" move in protobot_crd_boss.gd, which starts at _FALL_AT.
func _aim_movie() -> void:
	if _cam == null:
		return
	_cam.current = true
	var at := _ending - _FALL_AT
	var from := Vector3.ZERO
	var look := Vector3.ZERO
	if at < 0.0:
		# Dizzy, it rolls back to the middle of the floor.
		var along := smoothstep(0.0, 1.0, _ending / _FALL_AT)
		from = Vector3(-21, 8, 36).lerp(Vector3(-16, 9, 33), along)
		look = Vector3(_crd.position.x, 13.0, _crd.position.z)
	elif at < 1.65:
		# The floor opens, and the bench goes without it.
		var along := smoothstep(0.0, 1.0, at / 1.65)
		from = Vector3(17, 15, 27).lerp(Vector3(15, 14, 25), along)
		look = Vector3(0, 6.5, 0)
	elif at < 2.8:
		# It looks up at everyone. Oh no.
		var along := (at - 1.65) / 1.15
		from = Vector3(0, 16.5, 27).lerp(Vector3(0, 17.0, 22), along)
		look = Vector3(0, 16.5, 0)
	elif at < 7.1:
		# Down it goes, from over the edge of the pit.
		var along := smoothstep(0.0, 1.0, clampf((at - 2.8) / 1.2, 0.0, 1.0))
		from = Vector3(0, 27, 20).lerp(Vector3(0, 18, 14), along)
		look = Vector3(0, 9, 0).lerp(Vector3(0, -7, -1), along)
		if at > 3.46 and at < 4.1:
			var shake := (4.1 - at) * 0.9
			look += Vector3(sin(at * 71.0), cos(at * 63.0), 0.0) * shake
	else:
		# The trapdoor shuts, and that is the end of that.
		from = Vector3(-14, 9, 30)
		look = Vector3(0, 2.0, 0)
	_cam.look_at_from_position(from, look)


## It rolls back to the middle of the room, which is a mistake.
func _run_ending(delta: float) -> void:
	var was := _ending
	_ending += delta
	if was < 1.0 and _ending >= 1.0:
		_roll_from = _crd.position
		_roll_to = Vector3(0, _crd.position.y, 0)
		_roll_age = 0.0
		_crd.call("turn_to", Vector3(0, 0, 60), 1.4)
	if was < _FALL_AT and _ending >= _FALL_AT:
		_crd.position = Vector3(0, _crd.position.y, 0)
		_hush()
		_crd.call("play", "fall")
	_aim_movie()
	if _ending >= _FINISH:
		_ending = -1.0
		_end_movie()
		_boss.call("review_finished")


## Nobody is left standing on the trapdoor.
func _clear_trap(body: CharacterBody3D) -> void:
	var at := body.global_position
	if _ending < _FALL_AT - 1.2 or absf(at.x) > 15.0 or absf(at.z) > 11.5:
		return
	var out := 1.0 if at.z >= 0.0 else -1.0
	body.global_position = Vector3(at.x, maxf(at.y, 0.1), move_toward(at.z, 12.0 * out, get_process_delta_time() * 24.0))


func _advise(text: String, seconds: float, bad: bool = false) -> void:
	_tip = text
	_tip_bad = bad
	_tip_left = seconds


func _paint() -> void:
	var view := get_viewport().get_visible_rect().size
	var tall := minf(view.y * 0.18 * _UI_SIZE.size_up(), view.x * 0.34 * _PANEL.GRID.y / _PANEL.GRID.x)
	_paint_card_ui.size = _PANEL.GRID * tall / _PANEL.GRID.y
	_paint_card_ui.position = Vector2((view.x - _paint_card_ui.size.x) * 0.5, view.y * 0.262)
	var live := not _state.is_empty() and not has_meta("ended")
	_paint_card_ui.visible = live
	_paint_banner(_notice(), 0.1, 0.25)
	if not live:
		return
	_bar.call("show_health", "C.R.D.", float(_state["hp"]), float(_state["max"]))
	_paint_card_ui.call("show_state", _was_up, int(_state["color"]), int(_state["cracks"]), int(_state["need"]), _color)


## What to do right now. Danger comes first, and then the next step with the flask.
func _notice() -> String:
	_alarm = false
	if _state.is_empty() or has_meta("ended"):
		return ""
	var toy: Dictionary = _state["toy"]
	if _was_up:
		_alarm = true
		if not _pads.is_empty():
			return "Get off the flashing tiles!"
		if _chased and (not _swept or _hot or _winding_up()):
			return "The C.R.D. is after you!\nPress %s to jump over the swinging arm!" % _KEYS.label("jump")
		if not toy.is_empty() and int(toy["target"]) == ToonNet.peer_id():
			return "The Failed Prototype is after you!\nLead it into the shield!"
	_alarm = _tip_left > 0.0 and _tip_bad
	if _tip_left > 0.0:
		return _tip
	if not _was_up:
		return "The shield is down!\n" + ("Fill a flask with ANY color, quick!" if _color == 0 else "Throw your flask at the C.R.D. now!")
	if _age < 6.0:
		return _HOW
	return _next_step(int(_state["color"]))


func _next_step(color: int) -> String:
	var shield := _WORDS[color]
	if _color == color:
		return "Your %s flask matches the shield!\nGet close to the C.R.D. and throw it." % shield
	if (_color | color) != color:
		return "Your flask is %s, but the shield is %s.\nEmpty it at the drain, then try again." % [_WORDS[_color], shield]
	var missing: PackedStringArray = []
	var erased := int(_state["erased"])
	for index: int in 3:
		var paint := 1 << index
		if color & paint and not _color & paint:
			if index == erased:
				return "The %s tap was erased!\nStay safe until it comes back." % _WORDS[paint]
			missing.append(_WORDS[paint])
	if _color != 0:
		return "Good! Now add %s at its paint tap\nto make %s." % [missing[0], shield]
	if missing.size() > 1:
		return "The shield is %s.\nMix %s in one flask." % [shield, " and ".join(missing)]
	return "The shield is %s.\nFill a flask at the %s paint tap." % [shield, shield]


## Sabotage lights are not used here. The paint card shows everything instead.
func _draw_row() -> void:
	pass
