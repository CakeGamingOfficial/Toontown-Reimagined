extends "res://scenes/parties/party_activity.gd"

## Cog-O-War, up to four toons on each side. Three Cogs stand between the teams.
## With nobody across from you they lean toward you on their own. The party board
## keeps where they stand and both scores. Move along your side, hold Control to wind up a pie, and let go to throw it. A longer
## wind-up throws farther. A body hit is 1 point and a head hit is 3 and shoves
## twice as far. After 90 seconds the round pays the original win, tie, or
## perfect-win jellybeans.

const _WIN := 16
const _TIE := 11
const _PERFECT := 20
const _LOSS := 5
const _LENGTH := 90.0
const _LANE_X := 20.6
const _LANE_HALF := 15.5
const _SPEED := 13.0
const _LINES: Array[float] = [-13.0, 0.0, 13.0]
const _EDGE := 12.5
const _SUITS: PackedStringArray = ["f", "tm", "pp"]
const _PIE_TIME := 0.75

## 1 stands on the +x side, the blue one. -1 is the orange side.
var _side := 1.0
var _at := 0.0
var _charge := -1.0
var _time := 0.0
var _rest := 0.0
var _cogs: Array[StreetCog] = []
var _where: Array[float] = [0.0, 0.0, 0.0]
var _flinch: Array[float] = [0.0, 0.0, 0.0]
var _pies: Array[Dictionary] = []
var _bar: ProgressBar
var _press_was := true
var _flags: Node3D


func begin() -> void:
	_side = 1.0 if int(get_meta("team", 0)) == 0 else -1.0
	show_title("Cog-O-War", "Left and right move you. Hold Control or Space, then let go to throw a pie.\nPush the Cogs to the far side! Head hits count triple. Esc leaves.")
	var timing := {"a": {"neutral": {"fps": 24.0}}, "b": {"neutral": {"fps": 24.0}}, "c": {"neutral": {"fps": 24.0}}}
	for index in 3:
		var cog := StreetCog.new()
		add_child(cog)
		cog.present(suit_row(_SUITS[index]), timing)
		cog.set_process(false)
		cog.set_physics_process(false)
		_cogs.append(cog)
	# The flags on this side stand right in front of the camera.
	var marker := get_meta("marker") as Node3D if has_meta("marker") else null
	if marker != null:
		_flags = marker.find_child("flagsL_grp" if _side > 0.0 else "flagsR_grp", true, false) as Node3D
	if _flags != null:
		_flags.visible = false
	_place_cogs(0.0)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.1, 0.1, 0.3, 0.75)
	back.set_corner_radius_all(10)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(1.0, 0.75, 0.2)
	fill.set_corner_radius_all(10)
	_bar.add_theme_stylebox_override("background", back)
	_bar.add_theme_stylebox_override("fill", fill)
	_title.get_parent().add_child(_bar)
	_lay_out()
	_at = 6.0 * (-1.0 if randf() < 0.5 else 1.0)
	_walk(0.0)
	tell("join", {"team": int(get_meta("team", 0))})


func _lay_out() -> void:
	super._lay_out()
	if _bar != null and is_inside_tree():
		_GUI.place(_bar, get_viewport().get_visible_rect().size, 0.0, 0.65, 0.9, 0.05)


func leave_early() -> void:
	_leave_arena()
	done(0, "")


func aim(camera: Camera3D) -> void:
	camera.global_position = origin + Vector3(48.0 * _side, 22.0, _at * 0.6)
	camera.look_at(origin + Vector3(2.0 * _side, 0.0, _at * 0.45), Vector3.UP)


func _process(delta: float) -> void:
	if over or body == null:
		return
	if wants_out(delta):
		leave_early()
		return
	_time += delta
	_rest = maxf(_rest - delta, 0.0)
	_walk(delta)
	_fly_pies(delta)
	_place_cogs(delta)
	if gone_quiet(delta):
		show_score("Getting ready...")
		return
	var here := state()
	match String(here["phase"]):
		"wait":
			show_score(waiting_line())
			show_clock(_LENGTH)
		"play":
			_wind_up(delta)
			var score: Array = here["score"]
			var mine := 0 if _side > 0.0 else 1
			if (here["who"] as Dictionary).values().has(1 - mine):
				show_score("Your side: %d     Other side: %d" % [int(score[mine]), int(score[1 - mine])])
			else:
				show_score("Score: %d" % int(score[mine]))
			show_clock(_LENGTH - (ToonNet.now() - float(here["start"])))
		"over":
			if bool(here.get("closed", false)):
				leave_early()
			else:
				_finish(here)


func on_heard(kind: String, data: Dictionary) -> void:
	if kind == "pie":
		_launch(float(data["power"]), float(data["z"]), 1.0 if int(data["team"]) == 0 else -1.0, false)
	elif kind == "struck":
		if int(data["peer"]) != ToonNet.peer_id():
			_flinch[int(data["cog"])] = 0.4
	else:
		super.on_heard(kind, data)


## The camera looks across the arena from your side, so right on the screen is
## toward -z for one team and +z for the other.
func _walk(delta: float) -> void:
	var move := stick()
	var along := clampf(-(move.x if absf(move.x) > 0.1 else move.y) * _side, -1.0, 1.0)
	_at = clampf(_at + along * _SPEED * delta, -_LANE_HALF, _LANE_HALF)
	stand(origin + Vector3(_LANE_X * _side, 0.2, _at), 90.0 * _side)
	if _rest <= 0.0:
		actor.clear_gesture()
	pace(6.0 if absf(along) > 0.1 else 0.0, false, delta)


func _wind_up(delta: float) -> void:
	var down := pressing()
	if down and not _press_was and _rest <= 0.0:
		_charge = 0.0
	if down and _charge >= 0.0:
		_charge = minf(_charge + delta / 1.1, 1.0)
	elif not down and _charge >= 0.0:
		_throw(_charge)
		_charge = -1.0
	_press_was = down
	_bar.value = maxf(_charge, 0.0)


func _throw(power: float) -> void:
	_rest = 0.55
	actor.play_gesture("throw", 2.6, false)
	tell("pie", {"power": power, "z": _at})
	_launch(power, _at, _side, true)


## Everyone's pies fly here. Only your own can score, and only on your screen.
func _launch(power: float, z: float, side: float, mine: bool) -> void:
	sound("AA_pie_throw_only", 0.8 if mine else 0.4)
	var pie := prop("res://assets/minigames/tart.glb")
	if pie == null:
		pie = bean(Color(1.0, 0.9, 0.7), 0.8)
	add_child(pie)
	_pies.append({"node": pie, "from": Vector3((_LANE_X - 1.0) * side, 3.6, z), "side": side, "mine": mine, "range": lerpf(6.0, 42.0, power), "age": 0.0})


func _fly_pies(delta: float) -> void:
	for index in range(_pies.size() - 1, -1, -1):
		var pie: Dictionary = _pies[index]
		var node := pie["node"] as Node3D
		var from: Vector3 = pie["from"]
		var reach := float(pie["range"])
		var before := float(pie["age"]) / _PIE_TIME
		pie["age"] = float(pie["age"]) + delta
		var after := minf(float(pie["age"]) / _PIE_TIME, 1.0)
		var hit := false
		# Small steps, so a fast pie cannot pass through a Cog between frames.
		for step in 6:
			var t := lerpf(before, after, float(step + 1) / 6.0)
			var at := Vector3(from.x - reach * t * float(pie["side"]), from.y * (1.0 - t) + 7.0 * 4.0 * t * (1.0 - t) * clampf(reach / 34.0, 0.35, 1.0), from.z)
			node.position = at
			node.rotation.z = t * 5.0
			if _strike(at, bool(pie["mine"])):
				hit = true
				break
		if hit or after >= 1.0:
			if not hit:
				sound("MG_cannon_hit_dirt", 0.4)
			_splat(node.position)
			node.queue_free()
			_pies.remove_at(index)


func _strike(at: Vector3, mine: bool) -> bool:
	for index in 3:
		if absf(at.z - _LINES[index]) > 2.4 or absf(at.x - _where[index]) > 1.6:
			continue
		var tall := maxf(_cogs[index].height, 5.0)
		if at.y > tall + 1.2:
			continue
		var head := at.y > tall * 0.68
		_flinch[index] = 0.4
		if mine:
			tell("hit", {"cog": index, "head": head})
		sound("target_impact_only", 0.7)
		return true
	return false


func _splat(at: Vector3) -> void:
	var node := prop("res://assets/battle/props/splat.glb")
	if node == null:
		return
	add_child(node)
	node.position = at + Vector3(0.6 * _side, 0.0, 0.0)
	node.scale = Vector3.ONE * 0.6
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector3.ONE * 1.5, 0.12)
	tween.tween_interval(0.25)
	tween.tween_callback(node.queue_free)


func _place_cogs(delta: float) -> void:
	var here := state()
	var cogs: Array = here.get("cogs", [0.0, 0.0, 0.0])
	# They face whoever they are leaning toward.
	var teams: Array = (here.get("who", {}) as Dictionary).values()
	var facing := -90.0 if teams.is_empty() or teams.has(0) else 90.0
	for index in 3:
		_flinch[index] = maxf(_flinch[index] - delta, 0.0)
		if index < cogs.size():
			_where[index] = lerpf(_where[index], float(cogs[index]), 1.0 - exp(-10.0 * delta))
		var cog := _cogs[index]
		cog.position = Vector3(_where[index], 0.1, _LINES[index])
		cog.rotation_degrees = Vector3(0.0, facing, 0.0)
		cog.rotate_object_local(Vector3.RIGHT, sin(_flinch[index] / 0.4 * PI) * 0.35)
		cog.play_attack("neutral", fposmod(_time + float(index) * 0.7, 2.0))


func _finish(here: Dictionary) -> void:
	var mine := 0
	var theirs := 0
	var all := true
	for item in here["cogs"]:
		# How far this Cog is from your side.
		var far := -float(item) * _side
		if far > 1.0:
			mine += 1
		elif far < -1.0:
			theirs += 1
		if far < _EDGE - 0.1:
			all = false
	var team := 0 if _side > 0.0 else 1
	var versus := (here["who"] as Dictionary).values().has(1 - team)
	var beans := _TIE
	var line := "It's a tie!"
	if all:
		beans = _PERFECT
		line = "Perfect! You pushed every Cog across!"
	elif mine > theirs:
		beans = _WIN
		line = "Your side won!" if versus else "You won!"
	elif theirs > mine:
		beans = _LOSS if versus else 0
		line = "The other side won." if versus else "The Cogs won this time."
	_leave_arena()
	done(beans, "%s\nYour side's score: %d\n" % [line, int((here["score"] as Array)[team])] + ("Jellybeans earned: %d" if beans > 0 else ""))


func let_go() -> void:
	if _flags != null and is_instance_valid(_flags):
		_flags.visible = true
	super.let_go()


func _leave_arena() -> void:
	stand(origin + Vector3(_LANE_X * _side, 0.2, 33.0), 180.0)
