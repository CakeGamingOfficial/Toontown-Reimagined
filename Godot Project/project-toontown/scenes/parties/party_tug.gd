extends "res://scenes/parties/party_activity.gd"

## Party tug-of-war, up to four toons on each side. Alternate the arrow keys so
## your rate stays on the moving target. Matching it pulls the rope. Falling in
## pays 15 or 4. A timed finish pays 12, 8, or a tie of 5. A computer toon holds
## the far end when nobody took it. The party board moves the rope.

const _BOARD := preload("res://scenes/parties/party_board.gd")
const _LENGTH := 40.0
const _DECK := 2.5
const _START := 8.5
const _ROW := 2.6
const _FALL := 6.0

var _team := 0
var _shown := 0.0
var _ttl: Array[float] = []
var _award := 0.0
var _send_wait := 0.0
var _want := ""
var _last_tap := ""
var _rival: ToonActor
var _ropes: Array[MeshInstance3D] = []
var _ending := -1.0
var _end_beans := 0
var _end_line := ""
var _lost := false
var _won := false
var _fell := false
var _rival_wet := false


func begin() -> void:
	_team = int(get_meta("team", 0))
	show_title("Party Tug-of-War", "Tap left and right, one after the other.\nKeep your speed the same as the target! Esc lets go.")
	tell("join", {"team": _team})
	if not over:
		_pose()


func leave_early() -> void:
	_step_off()
	done(0, "")


func aim(camera: Camera3D) -> void:
	camera.global_position = origin + Vector3(0.0, 12.0, 29.0)
	camera.look_at(origin + Vector3(_shown * 0.4, 4.5, 0.0), Vector3.UP)


func _process(delta: float) -> void:
	if over or body == null:
		return
	if _ending >= 0.0:
		_play_ending(delta)
		return
	if wants_out(delta):
		leave_early()
		return
	_rival_for(state())
	_pose()
	if gone_quiet(delta):
		show_score("Getting ready...")
		return
	var here := state()
	match String(here["phase"]):
		"wait":
			show_score(waiting_line())
			show_clock(_LENGTH)
		"play":
			_pull(delta, here)
		"over":
			if bool(here.get("closed", false)):
				leave_early()
			else:
				_end(here)


func _pull(delta: float, here: Dictionary) -> void:
	var time := ToonNet.now() - float(here["start"])
	var ideal := _BOARD.tug_speed(time)
	_keys(delta, ideal)
	_shown = lerpf(_shown, float(here["offset"]), 1.0 - exp(-9.0 * delta))
	_send_wait -= delta
	if _send_wait <= 0.0:
		_send_wait = 0.2
		tell("pull", {"force": _force(_ttl.size(), ideal)}, true)
	var rate := _ttl.size()
	var tip := "Perfect!" if absi(rate - int(ideal)) <= 1 else ("Faster!" if rate < int(ideal) else "Slower!")
	show_score("Your speed: %d     Target: %d     %s" % [rate, int(ideal), tip])
	show_clock(_LENGTH - time)


## A computer toon stands in for an empty side.
func _rival_for(here: Dictionary) -> void:
	var who: Dictionary = here.get("who", {})
	var alone := not here.is_empty() and not who.values().has(1 - _team)
	if alone and _rival == null:
		_rival = ToonActor.new()
		add_child(_rival)
		# Everyone watching sees the same stand-in.
		seed(int(here.get("seed", 1)))
		_rival.show_style(ToonStyle.random_named("m" if int(here.get("seed", 1)) % 2 == 0 else "f"))
		randomize()
	elif not alone and _rival != null:
		_rival.queue_free()
		_rival = null


func _spot_x(team: int, slot: int) -> float:
	return (-1.0 if team == 0 else 1.0) * (_START + _ROW * float(slot)) + _shown


## Everyone leans back on the rope. A negative offset is toward the left side.
func _pose() -> void:
	var slot := int((state().get("slot", {}) as Dictionary).get(ToonNet.peer_id(), 0))
	stand(origin + Vector3(_spot_x(_team, slot), _DECK, 0.0), -90.0 if _team == 0 else 90.0)
	_tug_clip(actor)
	pace(0.0, false, 0.0, "tug-o-war")
	if _rival != null:
		_rival.position = Vector3(_spot_x(1 - _team, 0), _DECK, 0.0)
		_rival.rotation_degrees = Vector3(-90.0, 90.0 if _team == 0 else -90.0, 0.0)
		_tug_clip(_rival)
	_draw_rope()


func _tug_clip(puller: ToonActor) -> void:
	var span := puller.action_length("tug-o-war")
	if span > 0.0:
		puller.pose_action("tug-o-war", fposmod(Time.get_ticks_msec() / 1000.0, span))


## From hand to hand, left to right.
func _draw_rope() -> void:
	var hands: Array[Vector3] = []
	for peer in state().get("who", {}):
		var puller := actor_of(int(peer))
		if puller != null and is_instance_valid(puller) and puller.is_visible_in_tree():
			hands.append(_hand(puller))
	if hands.is_empty():
		hands.append(_hand(actor))
	if _rival != null:
		hands.append(_hand(_rival))
	hands.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x < b.x)
	while _ropes.size() < hands.size() - 1:
		var rope := MeshInstance3D.new()
		var line := CylinderMesh.new()
		line.top_radius = 0.09
		line.bottom_radius = 0.09
		line.height = 1.0
		rope.mesh = line
		rope.material_override = _paint(Color(0.75, 0.6, 0.35))
		add_child(rope)
		_ropes.append(rope)
	for index in _ropes.size():
		var rope := _ropes[index]
		rope.visible = index < hands.size() - 1 and hands[index].distance_to(hands[index + 1]) > 0.05
		if not rope.visible:
			continue
		var run := hands[index + 1] - hands[index]
		rope.global_position = (hands[index] + hands[index + 1]) * 0.5
		rope.global_basis = Basis(Quaternion(Vector3.UP, run.normalized())).scaled_local(Vector3(1.0, run.length(), 1.0))


func _hand(puller: ToonActor) -> Vector3:
	var joint := puller.find_child("def_joint_right_hold", true, false) as Node3D
	return joint.global_position if joint != null else puller.global_position + Vector3(0.0, 1.8, 0.0)


func _keys(delta: float, ideal: float) -> void:
	for index in range(_ttl.size() - 1, -1, -1):
		_ttl[index] -= delta
		if _ttl[index] <= 0.0:
			_ttl.remove_at(index)
	var tap := ""
	var move := stick()
	if move.x < -0.1:
		tap = "l"
	elif move.x > 0.1:
		tap = "r"
	if tap != "" and tap != _last_tap and (tap == _want or _want == ""):
		_ttl.append(1.0)
		_want = "r" if tap == "l" else "l"
	_last_tap = tap
	if absi(_ttl.size() - int(ideal)) <= 1:
		_award = minf(_award + 3.0 * delta, 6.0)
	else:
		_award = 0.0


func _force(rate: int, ideal: float) -> float:
	var spread := 0.25 * ideal
	var close := exp(-pow(float(rate) - ideal, 2.0) / (2.0 * spread * spread))
	return (_award + 4.0 + 0.4 * ideal) * close


func _end(here: Dictionary) -> void:
	_ending = 0.0
	var mine := float(here["offset"]) * (-1.0 if _team == 0 else 1.0)
	_won = mine > 0.75
	_lost = mine < -0.75
	_fell = mine <= -_FALL + 0.01
	_rival_wet = mine >= _FALL - 0.01
	if _rival_wet:
		_end_beans = 15
		_end_line = "You pulled them in!"
	elif _fell:
		_end_beans = 4
		_end_line = "Splash! You were pulled into the water."
	elif _won:
		_end_beans = 12
		_end_line = "Your side won the tug!"
	elif _lost:
		_end_beans = 8
		_end_line = "The other side won."
	else:
		_end_beans = 5
		_end_line = "It was a tie."
	show_score(_end_line)
	if _fell or _rival_wet:
		sound("MG_cannon_splash")


func _play_ending(delta: float) -> void:
	_ending += delta
	for rope in _ropes:
		rope.visible = false
	var side := -1.0 if _team == 0 else 1.0
	var drop := minf(_ending * 3.0, 1.0)
	_finish_pose(actor, _fell, _won, delta)
	pace(0.0, false, 0.0, "slip-forward" if _fell else ("victory" if _won else "neutral"))
	if _fell:
		body.global_position = origin + Vector3(side * (2.0 - drop), lerpf(_DECK, 0.4, drop), 0.0)
	if _rival != null:
		_finish_pose(_rival, _rival_wet, _lost, delta)
		if _rival_wet:
			_rival.position = Vector3(-side * (2.0 - drop), lerpf(_DECK, 0.4, drop), 0.0)
	if _ending >= 2.6:
		_step_off()
		done(_end_beans, _end_line + "\nJellybeans earned: %d")


func _finish_pose(puller: ToonActor, wet: bool, glad: bool, delta: float) -> void:
	puller.release_pose()
	if wet:
		puller.pose_action("slip-forward", minf(_ending * 1.5, puller.action_length("slip-forward")))
	elif glad:
		puller.pose_action("victory", minf(_ending, puller.action_length("victory")))
	else:
		puller.set_locomotion(0.0, false, false, delta)


func _step_off() -> void:
	stand(origin + Vector3(-6.0 if _team == 0 else 6.0, 0.3, 31.0), 180.0)
