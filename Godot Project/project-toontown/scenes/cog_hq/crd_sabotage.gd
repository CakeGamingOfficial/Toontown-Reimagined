extends Node

## The Sabotage round: ninety seconds to break the machines building the C.R.D.'s
## next Cogs. crd_district.gd holds the rules, on the server or here when playing
## offline. This shows them, pulls levers for the local Toon, and works out
## whether the boss's sweeping arm hit them.

const _TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")
const _RULES := preload("res://scenes/cog_hq/crd_district.gd")
const _KEYS := preload("res://scenes/shticker/keybinds.gd")
const _HALL := "res://assets/cog_hq/audio/"
const _BATTLE := "res://assets/audio/battle/"
const _USE_RANGE := 5.2
const _ROLL := 1.7
const _HURT := 10
const _HIT_WIDE := 2.8
## The arm is this thick above the middle of the grab. Feet over that clear it.
const _HIT_HIGH := 0.6
const _FLASH := 0.62
const _DARK := 0.16
const _REPLAY := 2.5
const _OUTRO := 5.0
const _HINT := "Watch a machine's lights, then pull its levers in the same order.\nJump over the swinging arm!"
const _INKS: Array[Color] = [Color(0.95, 0.22, 0.16), Color(1.0, 0.8, 0.1), Color(0.2, 0.45, 1.0)]
## The nearest machine within this far has its lights copied onto the screen.
const _LAMP_RANGE := 34.0
const _BROKE: PackedStringArray = [
	"Not the Draft-O-Matic! It was only on its FIRST draft!",
	"The Cog Copier! I only ever made one of those!",
	"My Re-Animator! And it can't even fix itself!",
]

var _boss: Node
var _room: Node
var _crd: Node3D
var _sim: RefCounted
var _state: Dictionary = {}
var _age := 0.0
var _left := 0.0
var _pulls: Array[int] = [0, 0, 0]
var _stages: Array[int] = [0, 0, 0]
var _lamp_age: Array[float] = [0.0, 0.0, 0.0]
var _event_seq := 0
var _roll_from := Vector3.ZERO
var _roll_to := Vector3.ZERO
var _roll_age := 9.0
var _swept := true
var _chased := false
var _hot := false
var _safe_for := 0.0
var _fling := -1.0
var _fling_from := Vector3.ZERO
var _fling_to := Vector3.ZERO
var _used := true
var _ending := -1.0
var _talk_left := 0.0
var _said := ""
var _notes: Label
var _prompt: Label
var _row: Control
var _near := -1
var _lit: Array[int] = [-1, -1, -1]
var _drawn := ""


func start(boss: Node) -> void:
	_boss = boss
	_room = boss.get_parent().get_node_or_null("Geometry")
	_crd = _room.get("boss") as Node3D
	_left = _RULES.TIME
	_crd.connect("beat", _on_beat)
	_room.call("start_sabotage")
	if not ToonNet.networked():
		_sim = _RULES.new()
		_sim.call("begin", 1)
	_make_labels()
	_boss.call("set_round_text", _HINT)
	_say("Those Cogs were only a rough draft! Ninety seconds, and my machines will finish the next batch!", "point")


## Ends it early, when the Toon goes sad or a skip is used.
func shutdown() -> void:
	# It is only freed at the end of the frame, and must not paint its clock again.
	set_process(false)
	if _crd != null and is_instance_valid(_crd) and _crd.is_connected("beat", _on_beat):
		_crd.disconnect("beat", _on_beat)
		_crd.position = Vector3(0, _crd.position.y, 0)
		_crd.call("rest")
		_crd.call("turn_to", Vector3(0, 0, 40), 0.4)
	_hush()
	if _fling >= 0.0:
		_end_fling()
	if _boss != null and is_instance_valid(_boss):
		_boss.call("paint_court_clock", -1.0)
	queue_free()


func broken() -> int:
	return int(_state.get("broken", 0))


func _process(delta: float) -> void:
	if _boss == null or bool(_boss.get("_over")):
		return
	_age += delta
	_left = maxf(_left - delta, 0.0)
	_safe_for = maxf(_safe_for - delta, 0.0)
	var body := _boss.get_parent().get_node_or_null("Player") as CharacterBody3D
	if _sim != null:
		if body != null:
			_sim.set("spot", body.global_position)
		_sim.call("tick", delta, [ToonNet.peer_id()])
	_follow(_TRIPS.boss_channel("crd-boss") if _sim == null else _sim.call("snapshot") as Dictionary)
	_run_lamps(delta)
	_run_boss(delta)
	_talk_left -= delta
	if _talk_left <= 0.0:
		_hush()
	if body != null:
		_tick_fling(delta, body)
		_check_sweep(body)
		_check_levers(body)
	_paint()
	if _ending >= 0.0:
		_ending += delta
		if _ending >= _OUTRO:
			_ending = -1.0
			_boss.call("sabotage_finished")


# What the rules say


func _follow(state: Dictionary) -> void:
	if not bool(state.get("live", false)):
		return
	var fresh := float(state["left"])
	# The server only writes now and then, so its clock counts when it is news.
	if _sim != null or _state.is_empty() or float(_state["left"]) != fresh:
		_left = fresh
	var first := _state.is_empty()
	_state = state
	var rows: Array = state["machines"]
	if first:
		for index: int in rows.size():
			_room.call("show_progress", index, 0, int(state["of"]))
	for index: int in rows.size():
		var row: Dictionary = rows[index]
		if int(row["pulls"]) != _pulls[index]:
			_pulls[index] = int(row["pulls"])
			_show_pull(index, row)
	var event: Dictionary = state["event"]
	if int(event.get("seq", 0)) != _event_seq:
		_event_seq = int(event["seq"])
		if not bool(state["over"]):
			_start_sweep(event)
	if bool(state["over"]) and _ending < 0.0 and not has_meta("ended"):
		set_meta("ended", true)
		_end()


func _show_pull(index: int, row: Dictionary) -> void:
	var good := bool(row["good"])
	var stage := int(row["stage"])
	_room.call("pull_lever", index, int(row["lever"]), good)
	_sound(_HALL + ("CHQ_FACT_switch_pressed.ogg" if good else "CHQ_GOON_tractor_beam_alarmed.ogg"))
	# Lights stay dark while someone is pulling, and start over after a mistake.
	_lamp_age[index] = -_REPLAY if good else -1.4
	if stage == _stages[index]:
		return
	_stages[index] = stage
	_lamp_age[index] = -1.0
	var most := int(_state["of"])
	_room.call("show_progress", index, stage, most)
	if stage < most:
		_sound(_HALL + "CHQ_FACT_door_unlock.ogg")
		return
	_room.call("break_machine", index)
	_sound(_BATTLE + "TL_dynamite.ogg")
	_sound("res://assets/cogs/bosses/audio/ENC_cogfall_apart.ogg")
	if not bool(_state["over"]):
		_say(_BROKE[index], "" if _busy() else "angry")


## The order still to be pulled, over and over, with a gap before it starts again.
func _run_lamps(delta: float) -> void:
	var rows: Array = _state.get("machines", [])
	for index: int in rows.size():
		var row: Dictionary = rows[index]
		var lit := -1
		if int(row["stage"]) < int(_state["of"]) and not bool(_state["over"]):
			var was := _lamp_age[index]
			_lamp_age[index] += delta
			var order: Array = (row["order"] as Array).slice(int(row["at"]))
			var step := _FLASH + _DARK
			if _lamp_age[index] > step * float(order.size()) + 1.1:
				_lamp_age[index] = 0.0
			var now := _lamp_age[index]
			if now >= 0.0 and now < step * float(order.size()) and fposmod(now, step) < _FLASH:
				lit = int(order[int(now / step)])
			elif was < 0.0 and now < -_REPLAY + 0.35 and bool(row["good"]) and int(row["pulls"]) > 0:
				lit = int(row["lever"])
		_lit[index] = lit
		_room.call("light_lamp", index, lit)


# The boss


func _busy() -> bool:
	return _roll_age < _ROLL or String(_crd.call("moving")) == "sweep"


func _winding_up() -> bool:
	return String(_crd.call("moving")) == "sweep" and float(_crd.get("_at")) < 1.3


func _start_sweep(event: Dictionary) -> void:
	_roll_from = _crd.position
	var stand: Array = event["stand"]
	var spot: Array = event["at"]
	_roll_to = Vector3(stand[0], _roll_from.y, stand[1])
	_roll_age = 0.0
	_swept = false
	_chased = int(event["target"]) == ToonNet.peer_id()
	var at := Vector3(spot[0], 0, spot[1])
	_crd.call("rest")
	_crd.call("turn_to", _crd.global_position + (at - _roll_to), 1.0)
	_sound("res://assets/cogs/bosses/audio/CHQ_VP_ramp_slide.ogg")


func _run_boss(delta: float) -> void:
	if _roll_age < _ROLL:
		_roll_age = minf(_roll_age + delta, _ROLL)
		_crd.position = _roll_from.lerp(_roll_to, smoothstep(0.0, 1.0, _roll_age / _ROLL))
	elif not _swept:
		_swept = true
		_crd.call("play", "sweep")


func _on_beat(move: String, what: String) -> void:
	if move == "sweep":
		_hot = what == "hot"


func _check_sweep(body: CharacterBody3D) -> void:
	if _safe_for > 0.0 or _fling >= 0.0 or _ending >= 0.0:
		return
	var feet := body.global_position
	var hit := false
	if _hot and String(_crd.call("moving")) == "sweep":
		var grab: Vector3 = _crd.call("grab_point")
		var near := _crd.global_position.lerp(grab, 0.45)
		var on := Geometry3D.get_closest_point_to_segment(Vector3(feet.x, 0, feet.z), Vector3(near.x, 0, near.z), Vector3(grab.x, 0, grab.z))
		hit = on.distance_to(Vector3(feet.x, 0, feet.z)) < _HIT_WIDE and feet.y < grab.y + _HIT_HIGH
	elif _roll_age < _ROLL:
		# In the way of the bench.
		var local := _crd.to_local(feet)
		hit = absf(local.x) < 9.8 and absf(local.z) < 6.4 and feet.y < 6.0
	if hit:
		_strike(body)


func _strike(body: CharacterBody3D, amount: int = _HURT, from: Vector3 = Vector3.INF) -> void:
	_safe_for = 4.5
	_sound(_BATTLE + "Toon_bodyfall_synergy.ogg")
	var toon := _toon()
	# The Toon's own laff, so the meter on the screen moves too.
	var loadout := toon.call("battle_loadout") as ToonLoadout if toon != null else null
	if loadout != null:
		loadout.take_damage(amount)
		loadout.save()
		if loadout.hp <= 0:
			_boss.call("_defeat")
			return
	_fling = 0.0
	_fling_from = body.global_position
	var back := _fling_from - (from if from.is_finite() else _crd.global_position)
	back.y = 0.0
	back = back.normalized() if back.length_squared() > 0.01 else Vector3.BACK
	_fling_to = _fling_from + back * 5.0
	var ray := PhysicsRayQueryParameters3D.create(_fling_from + Vector3(0, 1.5, 0), _fling_to + Vector3(0, 1.5, 0) + back * 1.4, 1, [body.get_rid()])
	var wall := body.get_world_3d().direct_space_state.intersect_ray(ray)
	if not wall.is_empty():
		_fling_to = _fling_from + back * maxf(_fling_from.distance_to(wall["position"] as Vector3) - 2.1, 0.0)
	if toon != null:
		toon.call("visit_friend", _fling_from, rad_to_deg(atan2(back.x, back.z)))
		toon.call("hold_for_race", true)


func _tick_fling(delta: float, body: CharacterBody3D) -> void:
	if _fling < 0.0:
		return
	_fling += delta
	var actor := _actor()
	var span := 0.7
	if actor != null:
		actor.call("pose_action", "slip-backward", _fling)
		span = maxf(float(actor.call("action_length", "slip-backward")), 0.7)
	var next := _fling_from.lerp(_fling_to, clampf(_fling / 0.5, 0.0, 1.0))
	next.y = maxf(0.1, _fling_from.y - 16.0 * _fling * _fling)
	body.global_position = next
	body.velocity = Vector3.ZERO
	if _fling >= span:
		_end_fling()


func _end_fling() -> void:
	_fling = -1.0
	var actor := _actor()
	if actor != null:
		actor.call("release_pose")
	var toon := _toon()
	if toon != null:
		toon.call("hold_for_race", false)


func _toon() -> Node:
	return _boss.get_parent().get_node_or_null("PlaygroundToon")


func _actor() -> Node:
	var toon := _toon()
	return toon.call("battle_actor") as Node if toon != null else null


# The levers


func _check_levers(body: CharacterBody3D) -> void:
	var machine := -1
	var lever := -1
	var best := _USE_RANGE
	if _fling < 0.0 and _ending < 0.0 and not _state.is_empty():
		var levers: Array = _room.call("lever_spots")
		for index: int in levers.size():
			if _stages[index] >= int(_state["of"]):
				continue
			for each: int in 3:
				var at: Vector3 = levers[index][each]
				var far := Vector2(at.x - body.global_position.x, at.z - body.global_position.z).length()
				if far < best:
					best = far
					machine = index
					lever = each
	_prompt.visible = machine >= 0
	var down := _KEYS.use_held()
	if down and not _used and machine >= 0:
		if _sim != null:
			_sim.call("pull", machine, lever)
		else:
			_TRIPS.send("lever", {"machine": machine, "lever": lever})
	_used = down


# The end, and what is on the screen


func _end() -> void:
	_ending = 0.0
	_prompt.visible = false
	_roll_from = _crd.position
	_roll_to = Vector3(0, _crd.position.y, 0)
	_roll_age = 0.0
	_swept = true
	_hot = false
	_crd.call("rest")
	_crd.call("turn_to", _crd.global_position + Vector3(0, 0, 40), 1.2)
	var count := broken()
	if count >= 3:
		_say("All three?! Do you know how long those took to INVENT?!", "angry")
	elif count > 0:
		_say("Time's up! The next batch is ready. Well... some of it.", "talk")
	else:
		_say("Time's up! Not one scratch on my machines! Not one!", "laugh")
	_room.call("stop_lamps")


func _say(text: String, move: String) -> void:
	_said = text
	_talk_left = 4.6
	var show: Node = _boss.get("_show")
	if show != null:
		show.call("_line", text)
	_crd.call("speak", clampf(text.length() * 0.055, 0.8, 4.4))
	if move != "" and not (_hot or _busy() and _ending < 0.0):
		_crd.call("play", move)


func _hush() -> void:
	if _said == "":
		return
	_said = ""
	var show: Node = _boss.get("_show") if _boss != null else null
	if show != null:
		show.call("_line", "")
	if _crd != null and String(_crd.call("moving")) == "talk":
		_crd.call("rest")


func _make_labels() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 29
	add_child(layer)
	_notes = _label(layer)
	_prompt = _label(layer)
	_prompt.text = "Press E to pull the lever"
	_prompt.visible = false
	_row = Control.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.draw.connect(_draw_row)
	layer.add_child(_row)


## The nearest machine's three lights, with a dot for each pull in the order.
## Someone at a lever cannot see the real ones over their head.
func _draw_row() -> void:
	if _near < 0:
		return
	var row: Dictionary = (_state["machines"] as Array)[_near]
	var unit := _row.size.y / 10.0
	var middle := _row.size.x * 0.5
	for lamp: int in 3:
		var at := Vector2(middle + float(lamp - 1) * unit * 7.6, unit * 3.4)
		var lit := _lit[_near] == lamp
		_row.draw_style_box(_plate(lit, unit), Rect2(at - Vector2.ONE * unit * 3.3, Vector2.ONE * unit * 6.6))
		var ink := _INKS[lamp] if lit else _INKS[lamp].darkened(0.62)
		_draw_shape(lamp, at, unit, ink)
	var pulls: int = (row["order"] as Array).size()
	for index: int in pulls:
		var dot := Vector2(middle + (float(index) - float(pulls - 1) * 0.5) * unit * 2.2, unit * 8.6)
		_row.draw_circle(dot, unit * 0.85, Color(0, 0, 0, 0.8), true, -1.0, true)
		_row.draw_circle(dot, unit * 0.6, Color(0.45, 1.0, 0.4) if index < int(row["at"]) else Color(0.35, 0.37, 0.42), true, -1.0, true)


## Red's triangle, yellow's circle and blue's square.
func _draw_shape(kind: int, at: Vector2, unit: float, ink: Color) -> void:
	match kind:
		0:
			_row.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -2.2) * unit, at + Vector2(2.3, 1.8) * unit, at + Vector2(-2.3, 1.8) * unit]), ink)
		1:
			_row.draw_circle(at, unit * 2.1, ink, true, -1.0, true)
		2:
			_row.draw_rect(Rect2(at - Vector2.ONE * unit * 1.9, Vector2.ONE * unit * 3.8), ink)


func _plate(lit: bool, unit: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1, 1, 1, 0.95) if lit else Color(0.12, 0.13, 0.18, 0.85)
	box.set_corner_radius_all(int(unit))
	box.set_border_width_all(maxi(int(unit * 0.35), 1))
	box.border_color = Color(0.95, 0.6, 0.15) if lit else Color(0.4, 0.43, 0.5)
	return box


func _find_near() -> void:
	_near = -1
	var body := _boss.get_parent().get_node_or_null("Player") as Node3D
	if body == null or _state.is_empty() or has_meta("ended"):
		return
	var best := _LAMP_RANGE
	var levers: Array = _room.call("lever_spots")
	for index: int in levers.size():
		var at: Vector3 = levers[index][1]
		var far := Vector2(at.x - body.global_position.x, at.z - body.global_position.z).length()
		if _stages[index] < int(_state["of"]) and far < best:
			best = far
			_near = index


func _label(layer: CanvasLayer) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(label)
	return label


func _paint() -> void:
	var view := get_viewport().get_visible_rect().size
	var size := maxi(int(0.036 * view.y), 14)
	for label: Label in [_notes, _prompt]:
		if int(label.get_meta("size", 0)) != size:
			label.set_meta("size", size)
			ToonGui.style_label(label, Color.WHITE, size, Color(0.0, 0.0, 0.0, 0.85), 5)
	ToonGui.place(_notes, view, 0.0, 0.72, 2.0, 0.3)
	ToonGui.place(_prompt, view, 0.0, -0.55, 2.0, 0.15)
	_find_near()
	ToonGui.place(_row, view, 0.0, 0.44, 1.0, 0.24)
	var look := "%d %s %s %s" % [_near, str(_lit), str(_state.get("machines", [])), str(view)] if _near >= 0 else ""
	if look != _drawn:
		_drawn = look
		_row.queue_redraw()
	if _ending >= 0.0 or has_meta("ended"):
		_notes.text = "Machines broken: %d of 3" % broken()
	elif _chased and (not _swept or _hot or _winding_up()):
		_notes.text = "The C.R.D. is after you! Get ready to jump!"
	elif _age < 11.0:
		_notes.text = _HINT
	else:
		_notes.text = "Machines broken: %d of 3" % broken()
	_boss.call("paint_court_clock", _left if not has_meta("ended") else -1.0)


func _sound(path: String) -> void:
	_room.call("_sound", path)
