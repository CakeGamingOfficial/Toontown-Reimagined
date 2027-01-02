extends Node

## Sellbot VP scenes around the pie round. Lines, cage heights, the roll, and
## the doobers are DistributedSellbotBoss. The boss model stays in panda space
## under the room, which already turns that space upright.

const _WORN_HEAD := preload("res://scenes/cogs/worn_head.gd")
const _TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")
const _LOOKS := preload("res://scenes/toons/npc_looks.gd")
const _ROLL_SPEED := 7.5
const _RIDE := 8.0
# The doors take 1.75 seconds to part, then the party waits in the open car
# until the cut to the arena, six seconds after the doors start to move.
const _OPEN := 6.0
const _DOOR_OPEN_TIME := 1.75
const _CAGE_Z: Array[float] = [100.0, 81.0, 63.0, 44.0, 25.0, 18.0]
const _SUMMARY := preload("res://scenes/battle/run_summary.gd")
const _DOOBERS: Array = [
	{"code": "cc", "name": "Cold Caller", "body": "c", "height": 4.63},
	{"code": "tm", "name": "Telemarketer", "body": "b", "height": 5.24},
	{"code": "nd", "name": "Name Dropper", "body": "a", "height": 5.98},
	{"code": "gh", "name": "Glad Hander", "body": "c", "height": 6.4},
	{"code": "ms", "name": "Mover & Shaker", "body": "b", "height": 6.7},
	{"code": "tf", "name": "Two-Face", "body": "a", "height": 6.95},
	{"code": "m", "name": "The Mingler", "body": "a", "height": 7.61},
	{"code": "mh", "name": "Mr. Hollywood", "body": "a", "height": 8.95},
]

var _boss: Node
var _geom: Node3D
var _marker: Node3D
var _vp: Node3D
var _cage: Node3D
var _toon: Node3D
var _toon_name := "The caged Toon"
var _movie := ""
var _t := 0.0
var _pages: PackedStringArray = []
var _page := 0
var _finished := false
var _finish_as := ""
var _doobers: Array[Node3D] = []
var _roll: Array[Vector3] = []
var _roll_at := 0
var _roll_faced := -1
var _roll_h := 0.0
var _roll_back := false
var _roll_turning := false
var _roll_turn_from := 0.0
var _roll_turn_to := 0.0
var _roll_turn_left := 0.0
var _roll_turn_span := 0.0
var _damage_at := -1.0
var _damage_stamp := 0.0
var _damage_left := 0.0
var _damage_right := 0.0
var _door_u := 1.0
var _door_goal := 1.0
var _ramp_home: Dictionary = {}
var _door_home: Dictionary = {}
var _barrels: Node3D
var _poser: StreetCog
var _banks: Dictionary = {}
var _rates: Dictionary = {}
var _pose := ""
var _pose_time := 0.0
var _pose_loop := true
var _pose_next := ""
var _pose_rate := 1.0
var _down := false
var _vp_neck_rest := Transform3D.IDENTITY
var _vp_neck_saved := false
## How fast he tips over the edge of a ramp as the pies push him, in radians a second.
const _TIP_SPEED := 2.5
## When the intro cuts to the cage and the Toon in it is shown.
const _CAGE_CLOSE_UP := 27.0
## The neck as it stands at the start of Fb_neutral. Every clip was made around
## this one. The model was saved with its head turned half way round, and leaving
## it like that sent the head forward whenever the body leaned back.
const _NECK_BASIS := Basis(Vector3(-0.00500351, -0.0346684, 0.999386), Vector3(-0.995107, -0.0984385, -0.00839689), Vector3(0.0986692, -0.994539, -0.0340063))
var _left_tread := 0.0
var _right_tread := 0.0
var _left_mat: BaseMaterial3D
var _right_mat: BaseMaterial3D
var _music: AudioStreamPlayer
var _door_heard := 1.0
var _arrived := false
var _epilogue := false
var _cue := ""
var _cued := false
var _ramp_slide := false
var _sos_dna: Dictionary = {}
var _pie_advice := 30.0
var _throw_advice := -1.0
var _cage_chat := 15.0
var _advice_at := 100
var _got_pies := false
var _threw := false
var _dancing := false
var _rewarding := false
var _win: AudioStreamPlayer
var _suits: Array[Node3D] = []
var _said := ""
var _cage_i := 0
var _drop_next := ""
var _drop_spoke := false
var _drop_sound := false
var _pending_pages: PackedStringArray = []
var _exp_before: Dictionary = {}
var _pose_hold := -1.0
var _torso_goal := 0.0
var _torso_turn := 0.0
var _torso_base := Transform3D.IDENTITY
var _torso_wrote := Transform3D(Basis.IDENTITY, Vector3(9999.0, 0.0, 0.0))
var _suits_lost := false
var _iris: ColorRect
var _gears: Array[Dictionary] = []
var _gear_mesh: Mesh
var _gear_time := 0.0
var _gear_birth := 0.0
var _ramps_closed := false
var _music_key := ""
var _caged_line := ""
var _saved_fov := -1.0
var _mask_saved := -1
var _collide_back := -1.0
var _release_when_solid := false
var _crush := -1.0
var _crush_from := Vector3.ZERO
var _crush_to := Vector3.ZERO
var _crush_scaled := false
var _crush_popped := false
var _leaving := false
var _reward_cam := false
var _reward_side := false
var _reward_focus: Node3D
var _peer_before: Dictionary = {}
var _exp_frozen := false
var _shadow: MeshInstance3D
var _flash_paint: StandardMaterial3D
var _flash_left := 0.0
var _vp_tagged := false
var _cog_door_goal := {"DoorFront": false, "DoorRear": false}
var _cog_door_home: Dictionary = {}
const _DROP: PackedStringArray = [
	"Great job!  You're wearing him down!",
	"Keep after him!  He's on the run!",
	"You guys are doing great!",
	"Fantastic!  You've almost got him now!",
]


func bind(boss: Node) -> void:
	_boss = boss
	set_process(true)
	process_priority = 20


func play(which: String) -> void:
	_stop_movie()
	_ensure_cast()
	_movie = which
	_t = 0.0
	_finished = false
	_finish_as = which
	_roll_at = 0
	if which == "intro":
		_hold(true)
		_collide_back = -1.0
		_set_collisions(false)
		_clear_playground_disguise()
		_set_cage(0)
		_arrived = false
		_spawn_doobers()
		_door_u = 0.0
		_door_goal = 0.0
		_door_heard = 0.0
		music("elevator")
		_use_hq_fov()
		_open_iris()
		_stand(Vector3(0, -35, 0), -90.0)
		_wear_suits()
		_seat_toons()
		_remember_exp()
		_ramps_closed = false
		_hide_caged_name()
		if _boss != null and _boss.has_method("reset_vp_teams"):
			_boss.call("reset_vp_teams")
		pose("speech")
	elif which == "roll":
		_hold(true)
		pose("neutral")
		music("between")
		_drop_into("roll")
	elif which == "victory":
		_hold(true)
		_set_cage(4)
		_epilogue = false
		pose("fall")
		_stand(Vector3(0, -175, -6.5), 180.0)


func pages(which: String, lines: PackedStringArray) -> void:
	_stop_movie()
	_ensure_cast()
	if which == "prepare3":
		_pending_pages = lines
		_finished = false
		_finish_as = which
		_drop_into("prepare3")
		return
	_movie = which
	_pages = lines
	_page = 0
	_finished = false
	_finish_as = which
	_say(lines[0] if lines.size() > 0 else "")
	if which == "prepare2":
		_hide_barrels()
		music("sting")
		_collide_back = 0.5
		_set_cage(3 if _solo() else 2)
		pose("neutral")
		_stand(Vector3(0, 60, 18), -90.0)
	elif which == "prepare3":
		_set_cage(4)
		pose("neutral")
		_stand(Vector3(0, 60, 18), 180.0)


func next_page() -> void:
	if _finished or _movie == "drop":
		return
	_page += 1
	if _page >= _pages.size():
		if _movie == "thanks":
			_send_home()
			return
		_complete()
		return
	if _movie == "thanks":
		_caged_say(_pages[_page], 1.0, false)
		return
	_say(_pages[_page])


func _send_home() -> void:
	# __epilogueChatDone. He waves, then half a second later you teleport home.
	if _leaving:
		return
	_leaving = true
	_emote(0)
	if _pages.is_empty() or _pages[_pages.size() - 1] != "See ya!":
		_caged_say("See ya!", 1.0, false)
	if _boss != null and _boss.has_method("clear_pages"):
		_boss.call("clear_pages")
	await get_tree().create_timer(0.5).timeout
	if is_inside_tree() and _boss != null and _boss.has_method("leave_for_playground"):
		_boss.call("leave_for_playground")


func skip() -> void:
	if _finished:
		return
	if _movie == "intro":
		_skip_intro()
		return
	_complete()


func _skip_intro() -> void:
	# Jump to post-Attack!!. park_for_battle and cog battle expect ramps shut,
	# disguises gone, and everyone on the battle line.
	_dismiss_iris()
	_t = _RIDE + _OPEN + 40.0
	_arrived = true
	_ramps_closed = true
	_suits_lost = true
	_door_goal = 0.0
	_door_u = 0.0
	_door_heard = 0.0
	_stand(Vector3(0, -35, 0), -90.0)
	pose("neutral")
	_clear_boss_line()
	_normal_eyes()
	_caged_say("")
	_say("")
	_remove_suits()
	for index in _doobers.size():
		var cog := _doobers[index]
		if not is_instance_valid(cog):
			continue
		var side := 0 if index < 4 else 1
		var slot := index if index < 4 else index - 4
		var promo := _battle_point(side, slot, 4, true)
		cog.global_position = _world(promo)
		if cog.has_method("set_walking"):
			cog.call("set_walking", false)
	_park_battle_line()
	_complete()


func _dismiss_iris() -> void:
	if _iris == null:
		return
	var layer := _iris.get_parent()
	_iris = null
	if layer != null:
		layer.queue_free()


## The introduction, the roll, and the epilogue own the toon camera.
## playground_toon leaves the orbit alone while this is true.
func holds_camera() -> bool:
	# The roll is watched from the toon. The cage drop and the speeches keep the movie camera.
	if _movie == "roll":
		return false
	return _movie != "" or _reward_cam


func place_damage(along: float) -> void:
	if _movie != "" or _vp == null:
		return
	# __makeBossDamageMovie. Heading 180 faces the cage. resumeUntil plays
	# forward; recovering damage scrubs the same movie backward.
	var now := Time.get_ticks_msec() / 1000.0
	var first := Vector3(0, 60, 18).distance_to(Vector3(0, -110, -6.5)) / _ROLL_SPEED
	var second := Vector3(0, -110, -6.5).distance_to(Vector3(0, -175, -6.5)) / _ROLL_SPEED
	var duration := first + second
	var goal := clampf(along, 0.0, 1.0) * duration
	var eased := 0.0
	if _damage_at < 0.0:
		_damage_at = goal
		_damage_left = _left_tread
		_damage_right = _right_tread
	else:
		var delta := clampf(now - _damage_stamp, 0.0, 0.1)
		eased = maxf(delta, 0.001)
		if goal < _damage_at:
			_damage_at = goal
		else:
			_damage_at = minf(_damage_at + delta, goal)
	_damage_stamp = now
	_roll_back = false
	var spot := Vector3(0, -110, -6.5)
	if _damage_at <= first:
		spot = Vector3(0, 60, 18).lerp(Vector3(0, -110, -6.5), 0.0 if first <= 0.001 else _damage_at / first)
	else:
		var u := 0.0 if second <= 0.001 else (_damage_at - first) / second
		spot = Vector3(0, -110, -6.5).lerp(Vector3(0, -175, -6.5), clampf(u, 0.0, 1.0))
	_vp.position = spot
	# SellbotBossBattleThreeHpr. He faces the cage and the toons, and every pie
	# backs him down the ramp behind him.
	var leaned := _vp.rotation.x
	_face_h(180.0)
	_stick_floor()
	if eased > 0.0:
		_vp.rotation.x = move_toward(leaned, _vp.rotation.x, _TIP_SPEED * eased)
	# reverse=1. Both belts use the negative tread speed for the whole movie.
	_left_tread = _damage_left - 3.5 * _damage_at
	_right_tread = _damage_right - 3.5 * _damage_at
	_keep_treads()


func _process(delta: float) -> void:
	_slide_room(delta)
	_tick_cog_doors(delta)
	_grab_barrels()
	_lift_iris(delta)
	_tick_gears(delta)
	_tick_flash(delta)
	_tick_collisions(delta)
	_tell_caged_name()
	_capture_peer_exp()
	if _reward_cam:
		_aim_reward()
	if _movie == "intro" and _arrived and _speech_time() < 37.0:
		_speech_anim(_speech_time())
	_advance_pose(delta)
	_turn_torso(delta)
	_pie_lines(delta)
	if _movie == "intro":
		_hold(true)
		_t += delta
		if _t < _RIDE + _OPEN:
			_ride_elevator()
		elif not _arrived:
			_arrived = true
			_stand(Vector3(0, -35, 0), -90.0)
			music("promotion")
		_intro_beat()
		if _finished:
			return
		if _arrived:
			_march_toons(delta)
			_move_doobers()
			_aim_camera()
	elif _movie == "drop":
		_t += delta
		_lower_cage()
		# makeEndOfBattleMovie waits half a second, lowers for one, then the line holds for three.
		if _t >= 0.5 and not _drop_sound:
			_drop_sound = true
			sfx("CHQ_SOS_cage_lower.ogg")
		if _t >= 1.5 and not _drop_spoke:
			_drop_spoke = true
			if _cage_i >= 0 and _cage_i < _DROP.size():
				_caged_say(_DROP[_cage_i], 2.0, false)
		if _t >= 4.5:
			_caged_say("", 1.0, false)
			_finish_drop()
	elif _movie == "roll":
		_t += delta
		# makeEndOfBattleMovie puts the camera back on the toon before he rolls.
		if not _step_roll(delta):
			_roll_back = false
			_face_h(-90.0)
			_set_cage(3 if _solo() else 2)
			_complete()
	elif _movie == "prepare2" or _movie == "prepare3":
		# enterPrepareBattleTwo / Three. The cage shot, not the frozen battle camera.
		_aim_prepare()
	elif _movie == "uncage":
		_t += delta
		_play_uncage(delta)
	elif _movie == "victory":
		_t += delta
		if _t >= 8.0:
			_begin_epilogue()
	elif _movie == "dance":
		_t += delta
		if _t >= 5.0 and not _rewarding:
			_rewarding = true
			_show_gag_reward()
	# BossZap stays live while he rolls and while the toon can walk the arena.
	_tick_crush(delta)


func _speech_time() -> float:
	return maxf(_t - (_RIDE + _OPEN), 0.0)


func _intro_beat() -> void:
	var speech := _speech_time()
	if speech <= 0.0:
		return
	if speech >= _party().size():
		_door_goal = 0.0
	if speech >= 40.0:
		_stand(Vector3(0, -35, 0), -90.0)
		_complete()
		return
	if speech >= 39.0:
		_say("Attack!!", true)
	elif speech >= 37.0:
		if not _ramps_closed:
			_ramps_closed = true
			pose("neutral")
			_clear_boss_line()
			_normal_eyes()
		_say("")
	elif speech >= 34.0:
		_clear_boss_line()
		if not _suits_lost:
			_suits_lost = true
			_blow_suits()
	elif speech >= 31.0:
		_caged_say("")
		_say("Huh?  Toons!  In disguise!", true)
	elif speech >= _CAGE_CLOSE_UP:
		_clear_boss_line()
		# The name goes in the chat log with this line.
		_tell_caged_name()
		_caged_say("So, did you Toons come to rescue me?")
	elif speech >= 25.0:
		_clear_boss_line()
		_caged_say("")
	elif speech >= 22.2:
		_clear_boss_line()
		_caged_say("Hey! Hiya! Hey over there!")
	elif speech >= 22.0:
		_say("You are hereby promoted to full-fledged Sellbots.  Congratu--", true)
	elif speech >= 18.0:
		_say("Welcome, new Cogs!", true)
	elif speech >= 16.0:
		_say("")
	elif speech >= 12.0:
		_say("Go!  And make that sale!", true)
	elif speech >= 10.0:
		_say("")
	elif speech >= 5.6:
		_say("You are hereby promoted to full-fledged Sellbots.  Congratulations!", true)


func _move_doobers() -> void:
	# The walk interval starts nine seconds in, then skips ahead at sixteen.
	var clock := _doober_clock(_speech_time())
	var delays: Array[int] = [0, 4, 8, 12, 14, 10, 6, 2]
	for index in _doobers.size():
		var cog := _doobers[index]
		if not is_instance_valid(cog):
			continue
		var side := 0 if index < 4 else 1
		var slot := index if index < 4 else index - 4
		var home := _battle_point(side, slot, 4, true)
		var turn := Vector3(-20, -50, 0) if side == 0 else Vector3(20, -50, 0)
		var path: Array[Vector3] = [home, turn, Vector3(0, -50, 0), Vector3(0, -135, -6.5)]
		var delay := delays[index] if index < delays.size() else 0
		var walked := -1.0 if clock < 0.0 else clock - float(delay)
		var spot := home
		var aim := turn
		var moving := false
		if walked > 0.0:
			var remain := walked
			moving = true
			for step in path.size() - 1:
				var span := path[step].distance_to(path[step + 1]) / 8.64
				aim = path[step + 1]
				if remain < span:
					spot = path[step].lerp(path[step + 1], remain / maxf(span, 0.001))
					remain = -1.0
					break
				remain -= span
				spot = path[step + 1]
			if remain >= 0.0:
				# beginSupaFlyMove. The propeller climb belongs to the suit.
				if not bool(cog.get_meta("flew", false)):
					cog.global_position = _world(spot)
					cog.set_meta("flew", true)
					if cog.has_method("fly_away"):
						cog.call("fly_away")
				continue
		cog.global_position = _world(spot)
		if cog.has_method("set_walking"):
			cog.call("set_walking", moving and spot.z <= 0.1)
		_face_panda(cog, spot, aim)


func _step_roll(delta: float) -> bool:
	if _roll_at >= _roll.size() - 1:
		return false
	var here := _roll[_roll_at]
	var there := _roll[_roll_at + 1]
	# rollBossToPoint turns in place, then rolls. The first leg is already facing.
	if _roll_faced != _roll_at:
		_start_roll_turn(here, there)
		_roll_faced = _roll_at
	if _roll_turning:
		_roll_turn_left = maxf(_roll_turn_left - delta, 0.0)
		var turned := 1.0 if _roll_turn_span <= 0.001 else 1.0 - _roll_turn_left / _roll_turn_span
		_face_h(lerpf(_roll_turn_from, _roll_turn_to, turned))
		_vp.position = here
		_stick_floor()
		# toH below fromH runs treadsLeft forward. That node is right_tread.
		var left_rate := 3.5 if _roll_turn_to < _roll_turn_from else -3.5
		_right_tread += left_rate * delta
		_left_tread -= left_rate * delta
		_keep_treads()
		if _roll_turn_left <= 0.0:
			_roll_turning = false
		return true
	var step := _ROLL_SPEED * delta
	var next := _move_toward(here, there, step)
	_roll[_roll_at] = next
	_vp.position = next
	_face_h(_roll_h)
	_stick_floor()
	_left_tread += 3.5 * delta
	_right_tread += 3.5 * delta
	_keep_treads()
	if next.distance_to(there) <= 0.05:
		_roll_at += 1
	return true


func _doober_clock(speech: float) -> float:
	if speech < 9.0:
		return -1.0
	if speech < 16.0:
		return speech - 9.0
	return 14.0 + (speech - 16.0)


func _toon_track_time(speech: float) -> float:
	# The first slice plays to sixteen. The movie then jumps to track time thirty.
	if speech < 16.0:
		return speech
	return 30.0 + (speech - 16.0)


func _march_toons(delta: float) -> void:
	var speech := _speech_time()
	var track := _toon_track_time(speech)
	var assignments := _toon_assignments()
	var seats: Array[Vector3] = [
		Vector3(-2.5, 9, 0.1), Vector3(2.5, 9, 0.1),
		Vector3(-8.0, 9, 0.1), Vector3(8.0, 9, 0.1),
		Vector3(-2.5, 4, 0.1), Vector3(2.5, 4, 0.1),
		Vector3(-8.0, 4, 0.1), Vector3(8.0, 4, 0.1),
	]
	for index in assignments.size():
		var item: Dictionary = assignments[index]
		var person := item["node"] as Node3D
		if person == null or not is_instance_valid(person):
			continue
		var side := int(item["side"])
		var slot := int(item["slot"])
		var count := int(item["count"])
		var delay := float(item["delay"])
		var seat := _car_point(seats[mini(index, seats.size() - 1)])
		var promo := _battle_point(side, slot, count, true)
		var battle := _battle_point(side, slot, count, false)
		var heading := _battle_heading(side, _point_heading(slot, count))
		var local := track - delay
		var spot := seat
		var walking := false
		var backward := false
		var snap_ramp := false
		var ahead := spot
		if speech >= 37.0:
			var u := clampf((speech - 37.0) / 3.0, 0.0, 1.0)
			spot = promo.lerp(battle, u)
			walking = u < 1.0
			backward = true
			ahead = battle
		elif local > 0.0 and local <= 1.0:
			ahead = Vector3(0, 90, 20)
			spot = seat.lerp(ahead, local)
			walking = true
			snap_ramp = true
		elif local > 1.0:
			var along := (local - 1.0) / 35.0
			if along >= 1.0:
				spot = promo
				ahead = promo
			else:
				spot = _enter_point(side, along)
				ahead = _enter_point(side, minf(along + 0.04, 1.0))
				walking = true
				snap_ramp = true
		if walking and not backward and ahead.distance_squared_to(spot) > 0.05:
			heading = _segment_h(spot, ahead)
		if _movie == "intro" and _arrived and local > 0.0:
			snap_ramp = true
		_stand_person(person, spot, heading, snap_ramp)
		_pose_person(person, delta, walking, backward)


func _park_battle_line() -> void:
	for item in _toon_assignments():
		var person := item["node"] as Node3D
		if person == null or not is_instance_valid(person):
			continue
		var side := int(item["side"])
		var slot := int(item["slot"])
		var count := int(item["count"])
		var spot := _battle_point(side, slot, count, false)
		var heading := _battle_heading(side, _point_heading(slot, count))
		_stand_person(person, spot, heading)


func _park_ramp_top() -> void:
	for item in _toon_assignments():
		var person := item["node"] as Node3D
		if person == null or not is_instance_valid(person):
			continue
		var side := int(item["side"])
		var slot := int(item["slot"])
		var count := int(item["count"])
		var spot := _upper_battle_point(side, slot, count)
		var heading := _battle_heading(side, _point_heading(slot, count))
		_stand_person(person, spot, heading)


func _upper_battle_point(side: int, slot: int, count: int) -> Vector3:
	var origin := Vector3(-25, 60, 18) if side == 0 else Vector3(25, 60, 18)
	return origin + _battle_offset(side, _point_local(slot, count))


func _toon_assignments() -> Array[Dictionary]:
	var teams: Array = [[], []]
	if _boss != null and _boss.has_method("vp_teams"):
		var found: Variant = _boss.call("vp_teams")
		if found is Array and (found as Array).size() >= 2:
			teams = found
	var by_peer := {}
	for person in _party():
		by_peer[_peer_of(person)] = person
	var rows: Array[Dictionary] = []
	var delay := 0
	for side in [0, 1]:
		var team: Array = teams[side]
		for slot in team.size():
			var peer := int(team[slot])
			if not by_peer.has(peer):
				continue
			rows.append({
				"node": by_peer[peer],
				"side": side,
				"slot": slot,
				"count": team.size(),
				"delay": delay,
			})
			delay += 1
	if rows.is_empty():
		var people := _party()
		for index in people.size():
			rows.append({
				"node": people[index],
				"side": 0,
				"slot": index,
				"count": people.size(),
				"delay": index,
			})
	return rows


func _peer_of(person: Node) -> int:
	if person.has_meta("peer"):
		return int(person.get_meta("peer"))
	var actor := _actor_of(person as Node3D)
	if actor != null and actor.has_meta("peer"):
		return int(actor.get_meta("peer"))
	return ToonNet.peer_id()


func _stand_person(person: Node3D, panda: Vector3, heading: float, snap_ramp: bool = false) -> void:
	var suited := _suit_for(person) != null
	var at := _world(panda)
	if snap_ramp or _movie == "intro":
		at = _stick_toon_on_floor(at, suited, person)
	person.global_position = at
	var ahead := _world(panda + _heading_forward(heading))
	if suited:
		var actor := _actor_of(person)
		if actor is ToonActor:
			(actor as ToonActor).refresh_disguise()
	if person is CharacterBody3D:
		(person as CharacterBody3D).velocity = Vector3.ZERO
	if person is CharacterBody3D:
		(person as CharacterBody3D).global_rotation = Vector3.ZERO
	if suited:
		var suit_node := _suit_for(person)
		# placeToonInElevator: setHpr(180). Face the suit for the whole intro.
		if suit_node != null and _movie == "intro":
			_aim_suit(suit_node, heading)
		# The geom is hidden, but playground_toon still reads the actor basis.
		_aim_actor(person, heading)
	else:
		_aim_actor(person, heading)
	var aim_suit := not (suited and _movie == "intro" and _arrived)
	_snap_suit(person, ahead, aim_suit)


func _pose_person(person: Node3D, delta: float, walking: bool, backward: bool) -> void:
	var suit := _suit_for(person)
	if suit != null and is_instance_valid(suit) and suit.visible:
		# set_walking only records a flag. play_step runs the walk clip, and the
		# toon head follows joint_head through that pose.
		if suit.has_method("play_step"):
			suit.call("play_step", walking, delta)
		elif suit.has_method("set_walking"):
			suit.call("set_walking", walking)
		return
	var actor := _actor_of(person)
	if actor == null or not actor.has_method("set_locomotion"):
		return
	var speed := 0.0
	if walking:
		speed = -4.0 if backward else 4.0
	actor.call("set_locomotion", speed, false, false, delta)


func _enter_point(side: int, along: float) -> Vector3:
	var samples: Array[Vector3] = [
		Vector3(0, 88.147, 20), Vector3(-14.813, 67.855, 18), Vector3(-44.402, 56.936, 16),
		Vector3(-69.814, 42.021, 14), Vector3(-85.394, 19.556, 11), Vector3(-88.668, -8.956, 8),
		Vector3(-76.582, -31.586, 4), Vector3(-49.371, -38.409, 1.5), Vector3(-21, -37.929, 0),
	]
	if side == 1:
		for index in samples.size():
			var point: Vector3 = samples[index]
			point.x = -point.x
			samples[index] = point
	var scaled := clampf(along, 0.0, 1.0) * float(samples.size() - 1)
	var frame := mini(int(scaled), samples.size() - 2)
	return samples[frame].lerp(samples[frame + 1], scaled - float(frame))


func _battle_origin(side: int) -> Vector3:
	return Vector3(-25, -35, 0) if side == 0 else Vector3(25, -35, 0)


func _battle_offset(side: int, local: Vector3) -> Vector3:
	# Boss heading -90. Side B's battle node is turned 180 from side A.
	if side == 0:
		return Vector3(local.y, -local.x, local.z)
	return Vector3(-local.y, local.x, local.z)


func _battle_point(side: int, slot: int, count: int, promo: bool) -> Vector3:
	var local := _point_local(slot, count)
	if promo:
		local.y += 10.0
	return _battle_origin(side) + _battle_offset(side, local)


func _point_local(slot: int, count: int) -> Vector3:
	var rows: Array = [
		[Vector3(0, -6, 0)],
		[Vector3(1.5, -6.5, 0), Vector3(-1.5, -6.5, 0)],
		[Vector3(3, -6.75, 0), Vector3(0, -7, 0), Vector3(-3, -6.75, 0)],
		[Vector3(4.5, -7, 0), Vector3(1.5, -7.5, 0), Vector3(-1.5, -7.5, 0), Vector3(-4.5, -7, 0)],
	]
	var row: Array = rows[clampi(count, 1, 4) - 1]
	var point: Vector3 = row[clampi(slot, 0, row.size() - 1)]
	return point


func _point_heading(slot: int, count: int) -> float:
	var rows: Array = [
		[0.0],
		[5.0, -5.0],
		[5.0, 0.0, -5.0],
		[10.0, 5.0, -5.0, -10.0],
	]
	var row: Array = rows[clampi(count, 1, 4) - 1]
	return float(row[clampi(slot, 0, row.size() - 1)])


func _battle_heading(side: int, local_heading: float) -> float:
	return (-90.0 if side == 0 else 90.0) + local_heading


func _heading_forward(heading: float) -> Vector3:
	var radians := deg_to_rad(heading)
	return Vector3(sin(-radians), cos(-radians), 0)


func _aim_actor(anchor: Node3D, heading: float) -> void:
	if anchor.name == "Player" and _boss != null:
		var host := _boss.get_parent()
		var playground := host.get_node_or_null("PlaygroundToon") if host != null else null
		if playground != null and playground.has_method("visit_friend"):
			playground.call("visit_friend", anchor.global_position, heading)
			return
	var actor := _actor_of(anchor)
	if actor == null:
		return
	var scale := actor.transform.basis.get_scale().x
	if scale < 0.01:
		scale = 1.0
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	upright = upright.rotated(Vector3.UP, deg_to_rad(heading))
	actor.transform.basis = upright.scaled(Vector3.ONE * scale)


func _aim_suit(suit: Node3D, heading: float) -> void:
	# StreetCog is already Y-up. The toon panda basis lays a suit on its side.
	var scale := suit.transform.basis.get_scale()
	if scale.x < 0.01:
		scale = Vector3.ONE
	suit.transform.basis = Basis.IDENTITY.rotated(Vector3.UP, deg_to_rad(heading)).scaled(scale)


func _place_camera(at: Vector3, hpr: Vector3) -> void:
	var camera := _camera()
	if camera == null:
		return
	camera.current = true
	camera.global_position = _world(at)
	var forward := _heading_forward(hpr.x)
	var pitch := deg_to_rad(hpr.y)
	forward = Vector3(forward.x * cos(pitch), forward.y * cos(pitch), sin(pitch))
	var focus := _world(at + forward)
	if camera.global_position.distance_squared_to(focus) > 0.04:
		camera.look_at(focus, Vector3.UP)


func _face_panda(node: Node3D, spot: Vector3, aim: Vector3) -> void:
	if _geom == null or spot.distance_squared_to(aim) < 0.04:
		return
	var focus := _world(aim)
	if node.global_position.distance_squared_to(focus) > 0.04:
		node.look_at(focus, Vector3.UP)


func _clear_boss_line() -> void:
	if _said == "":
		return
	_said = ""
	_vp_clear_say()
	if _boss != null and _boss.has_method("set_line"):
		_boss.call("set_line", "")


func _caged_say(text: String, scale_override := -1.0, wave := true) -> void:
	var big := _speech_time() >= 22.2 and _speech_time() < 31.0
	var scale := scale_override if scale_override >= 0.0 else (2.0 if big else 1.0)
	if text == _caged_line and (_toon == null or is_equal_approx(float(_toon.get_meta("nametag_scale", 1.0)), scale)):
		return
	_caged_line = text
	if _toon == null:
		return
	_toon.set_meta("nametag_scale", scale)
	_toon.set_meta("chat_kind", "toon")
	_toon.set_meta("chat_line", text)
	_toon.set_meta("chat_until", 0 if text == "" else Time.get_ticks_msec() + 8000)
	if text != "" and wave:
		_emote(0)
		_stand_in_cage()
	if text != "":
		ToonSpeech.npc(_toon, text)


func _normal_eyes() -> void:
	for person in _party():
		var actor := _actor_of(person)
		if actor != null and actor.has_method("set_expression"):
			actor.call("set_expression", "normal")


func _hide_barrels() -> void:
	if _barrels != null and is_instance_valid(_barrels):
		_barrels.queue_free()
	_barrels = null


func _roll_path() -> Array[Vector3]:
	# SellbotBossTopRampPosA / PosB. The client rolls up the ramp on their side.
	if _boss != null and _boss.has_method("arena_side") and int(_boss.call("arena_side")) == 1:
		return [Vector3(0, -35, 0), Vector3(80, -35, 18), Vector3(80, 10, 18), Vector3(50, 60, 18), Vector3(0, 60, 18)]
	return [Vector3(0, -35, 0), Vector3(-80, -35, 18), Vector3(-80, 10, 18), Vector3(-50, 40, 18), Vector3(0, 60, 18)]


func _slide_room(delta: float) -> void:
	_ensure_cast()
	if _geom == null:
		return
	var sliding := false
	for spec in [["A", "west_ramp2"], ["B", "west_ramp"], ["C", "west_ramp1"]]:
		var ramp := _geom.find_child(String(spec[1]), true, false) as Node3D
		if ramp == null:
			continue
		if not _ramp_home.has(spec[0]):
			_ramp_home[spec[0]] = ramp.position
		var home: Vector3 = _ramp_home[spec[0]]
		# The room is exported with the ramps extended. Panda tucks the mesh
		# 18 units along the ramp's own X, back into the wall.
		var tucked := home + ramp.basis.x * 18.0
		var target := tucked if _ramp_out(String(spec[0])) else home
		var gap := target - ramp.position
		if gap.length() > 0.05:
			sliding = true
		var travel := ramp.basis.x.length() * 9.0 * delta
		if gap.length() <= travel:
			ramp.position = target
		else:
			ramp.position += gap.normalized() * travel
	if sliding and not _ramp_slide:
		_ramp_slide = true
		sfx("CHQ_VP_ramp_slide.ogg")
	elif not sliding:
		_ramp_slide = false
	if _door_goal != _door_heard:
		_door_heard = _door_goal
		sfx("CHQ_VP_door_open.ogg" if _door_goal > 0.5 else "CHQ_VP_door_close.ogg")
	var door_time := _DOOR_OPEN_TIME if _door_goal > _door_u else 4.0
	_door_u = move_toward(_door_u, _door_goal, delta / door_time)
	var entrance := _geom.find_child("elevatorEntrance", true, false) as Node3D
	if entrance == null:
		return
	for door_name in ["left-door", "right-door"]:
		var door := entrance.find_child(door_name, true, false) as Node3D
		if door == null:
			continue
		if not _door_home.has(door_name):
			_door_home[door_name] = door.position
		var open: Vector3 = _door_home[door_name]
		var closed := open + Vector3(11.5 if door_name == "left-door" else -11.5, 0.0, 0.0)
		door.position = open.lerp(closed, 1.0 - _door_u)


func _ramp_out(which: String) -> bool:
	var phase := ""
	var side := 0
	if _boss != null:
		if _boss.has_method("phase"):
			phase = String(_boss.call("phase"))
		if _boss.has_method("arena_side"):
			side = int(_boss.call("arena_side"))
	# True tucks the ramp into the wall. False leaves it extended.
	# The walk uses A and B, and both tuck in as the toons back up, just
	# before Attack!!. The roll uses the ramp on this Toon's side.
	# Ramp C is the one behind him in battle three. It slides out for the pie
	# speech and stays out, or the pies would knock him off into the air.
	if which == "C":
		return not (phase in ["prepare3", "pies", "reward"])
	if phase == "intro":
		if _ramps_closed:
			return true
		return false
	if phase == "cogs":
		return true
	if phase == "roll" or phase == "prepare2":
		if which == "A":
			return side != 0
		return side != 1
	return true


func _spawn_barrels() -> void:
	# SellbotBossGlobals.BarrelDefs. Only Operation: Storm Sellbot brings them up.
	if _geom == null or _barrels != null:
		return
	if _boss == null or not _boss.has_method("nerfed") or not bool(_boss.call("nerfed")):
		return
	if not ResourceLoader.exists("res://assets/cogs/bosses/gag_tank.glb"):
		return
	var packed := load("res://assets/cogs/bosses/gag_tank.glb") as PackedScene
	if packed == null:
		return
	_barrels = Node3D.new()
	_barrels.name = "VpBarrels"
	_geom.add_child(_barrels)
	_barrels.position = Vector3(0, -36, -8)
	if _boss.has_method("arena_side") and int(_boss.call("arena_side")) == 0:
		_barrels.rotation.z = PI
	var specs: Array = [
		{"kind": "healBarrel", "at": Vector3(15, 23, 0), "grab": 50, "track": 0, "level": 0},
		{"kind": "gagBarrel", "at": Vector3(15, -23, 0), "grab": 10, "track": 3, "level": 3},
		{"kind": "gagBarrel", "at": Vector3(21, 20, 0), "grab": 10, "track": 4, "level": 3},
		{"kind": "gagBarrel", "at": Vector3(21, -20, 0), "grab": 10, "track": 5, "level": 3},
	]
	var label := load("res://scenes/cog_hq/barrel_label.gd") as GDScript
	for spec in specs:
		var tank := packed.instantiate() as Node3D
		if tank == null:
			continue
		tank.name = "VpBarrel"
		_barrels.add_child(tank)
		tank.position = spec["at"]
		tank.scale = Vector3(0.5, 0.5, 0.5)
		tank.set_meta("kind", spec["kind"])
		tank.set_meta("grab", spec["grab"])
		tank.set_meta("track", spec["track"])
		tank.set_meta("level", spec["level"])
		tank.set_meta("taken", false)
		if label != null:
			label.call("dress", tank, spec["kind"], spec["track"], spec["level"])
	var rise := create_tween()
	rise.tween_property(_barrels, "position:z", 0.0, 0.5)


func _grab_barrels() -> void:
	if _barrels == null or _boss == null:
		return
	var host := _boss.get_parent()
	var body := host.get_node_or_null("Player") as Node3D if host != null else null
	if body == null:
		return
	for tank in _barrels.get_children():
		if not tank is Node3D or bool(tank.get_meta("taken", false)):
			continue
		var barrel := tank as Node3D
		if body.global_position.distance_to(barrel.global_position) > 2.2:
			continue
		var kind := String(barrel.get_meta("kind", ""))
		var grab := int(barrel.get_meta("grab", 0))
		if kind == "healBarrel":
			var loadout := ToonLoadout.in_play()
			loadout.set_hp(mini(loadout.hp + grab, loadout.max_hp), loadout.max_hp)
			loadout.save()
		elif kind == "gagBarrel":
			var loadout := ToonLoadout.in_play()
			var got := 0
			for _n in grab:
				if loadout.purchase(int(barrel.get_meta("track", 0)), int(barrel.get_meta("level", 0))) <= 0:
					break
				got += 1
			if got <= 0:
				continue
		else:
			continue
		barrel.set_meta("taken", true)
		barrel.visible = false


func _stand_by_cage() -> void:
	if _cage == null or _boss == null:
		return
	var host := _boss.get_parent()
	var body := host.get_node_or_null("Player") as Node3D if host != null else null
	if body == null:
		return
	var stand := _cage.global_position + Vector3(8.0, 0.0, 6.0)
	stand.y = body.global_position.y
	body.global_position = stand
	var walker := host.get_node_or_null("PlaygroundToon")
	if walker != null and walker.has_method("face_point"):
		walker.call("face_point", _cage.global_position)


func _emote(index: int) -> void:
	if _toon != null and _toon.has_method("play_emote"):
		_toon.call("play_emote", index)


func _move_toward(here: Vector3, there: Vector3, step: float) -> Vector3:
	var offset := there - here
	var length := offset.length()
	if length <= step or length < 0.001:
		return there
	return here + offset * (step / length)


func _along(path: Array[Vector3], along: float) -> Vector3:
	var lengths: Array[float] = []
	var total := 0.0
	for index in path.size() - 1:
		var span := path[index].distance_to(path[index + 1])
		lengths.append(span)
		total += span
	var remain := along * total
	for index in lengths.size():
		if remain > lengths[index] and index < lengths.size() - 1:
			remain -= lengths[index]
			continue
		var span := maxf(lengths[index], 0.001)
		return path[index].lerp(path[index + 1], clampf(remain / span, 0.0, 1.0))
	return path[path.size() - 1]


func _aim_camera() -> void:
	# makeIntroductionMovie. The opening eases. Every later cut is immediate.
	var clock := _speech_time()
	var at := Vector3(0, 25, 30)
	var hpr := Vector3(0, 0, 0)
	if clock < 8.0:
		var u := clock / 8.0
		u = u * u * (3.0 - 2.0 * u)
		at = Vector3(0, 25, 30).lerp(Vector3(-22, -100, 35), u)
		hpr = Vector3(0, 0, 0).lerp(Vector3(-10, -13, 0), u)
	elif clock < 10.0:
		at = Vector3(-22, -100, 35)
		hpr = Vector3(-10, -13, 0)
	elif clock < 16.0:
		at = Vector3(-23.1, 15.7, 17.2)
		hpr = Vector3(-160, -2.4, 0)
	elif clock < 25.0:
		at = Vector3(-25, -99, 10)
		hpr = Vector3(-14, 10, 0)
	elif clock < _CAGE_CLOSE_UP:
		at = Vector3(-12, -15, 27)
		hpr = Vector3(-151, -15, 0)
	elif clock < 31.0:
		at = Vector3(-12, 48, 94)
		hpr = Vector3(-26, 20, 0)
	elif clock < 34.0:
		at = Vector3(-20, -35, 10)
		hpr = Vector3(-88, 25, 0)
	elif clock < 37.0:
		var side := 0
		if _boss != null and _boss.has_method("arena_side"):
			side = int(_boss.call("arena_side"))
		at = _battle_origin(side) + _battle_offset(side, Vector3(0, 18, 5))
		hpr = Vector3(_battle_heading(side, -180.0), 0, 0)
	else:
		at = Vector3(-23.4, -145.6, 44.0)
		hpr = Vector3(-10, -12.5, 0)
	_place_camera(at, hpr)
	_use_intro_fov()


func _complete() -> void:
	if _finished:
		return
	_finished = true
	var which := _finish_as if _finish_as != "" else _movie
	var wait_solid := false
	if which == "intro":
		_use_hq_fov()
		# Suits must come off before we aim the toon. park left them sideways.
		_remove_suits()
		# The walk crosses the extended ramps. Put them on the open battle
		# line before the floor becomes solid again, or the orbit camera
		# comes back inside a ramp.
		_park_battle_line()
	if which == "roll":
		# rollBossToPoint leaves the V.P. up top. The toon was already walking
		# during the roll. Park them on their ramp and give the controls back.
		# Turning the floor off here dropped them, and the old timer never
		# cleared the hold, so the first battle left them stuck.
		_park_ramp_top()
		_set_collisions(true)
		_collide_back = -1.0
		_stop_crush()
	elif which != "prepare2":
		_collide_back = -1.0
		_set_collisions(true)
	elif _mask_saved >= 0:
		wait_solid = true
	if which == "intro":
		_door_goal = 0.0
		music("battle")
	_stop_movie()
	if which == "victory":
		_show_frolic()
	if wait_solid:
		_release_when_solid = true
	else:
		_release_when_solid = false
		_hold(false)
	if _boss != null and _boss.has_method("show_finished"):
		_boss.call("show_finished", which)


func _stop_movie() -> void:
	_movie = ""
	for cog in _doobers:
		if is_instance_valid(cog):
			cog.queue_free()
	_doobers.clear()


func release_show() -> void:
	# Battle three and the next fight use the toon camera. A speech must not keep the cage shot.
	_reward_cam = false
	_stop_movie()
	_hold(false)


## enterBattleThree puts the cage at index 4 and the VP up top whatever came
## before it, so a round reached by a magic word starts the same as a real one.
func ready_for_pies() -> void:
	_ensure_cast()
	_remove_suits()
	_vp_clear_say()
	close_cog_doors()
	_damage_at = -1.0
	_down = false
	_got_pies = false
	_threw = false
	_pie_advice = 30.0
	_throw_advice = -1.0
	_cage_chat = 15.0
	_advice_at = 100
	seat_cage(4)
	if _vp != null:
		_vp.visible = true
	_stand(Vector3(0, 60, 18), 180.0)
	pose("neutral")


func _ensure_cast() -> void:
	if _geom == null:
		var host := _boss.get_parent() if _boss != null else null
		_geom = host.get_node_or_null("Geometry") as Node3D if host != null else null
	if _geom != null:
		# Geometry only carries the scene shift. The glb root is the node that
		# turns panda (x, y, z) into Godot (x, z, -y). Positions belong there.
		var turned := _geom.get_node_or_null("SellbotVp") as Node3D
		if turned != null:
			_geom = turned
	if _geom == null:
		return
	if _marker == null:
		_marker = Node3D.new()
		_marker.name = "VpMarker"
		_geom.add_child(_marker)
	if _vp == null:
		var packed := load("res://assets/cogs/bosses/sellbot_vp.glb") as PackedScene
		if packed != null:
			_vp = packed.instantiate() as Node3D
			CogCloth.sharpen(_vp)
			_vp.name = "VP"
			# Heading (Z) first, then the ramp tilt (X) about his own sideways
			# axis. The default order tilted about the room's X axis, so on a
			# ramp that runs along X he leaned sideways instead of lying flat.
			_vp.rotation_order = EULER_ORDER_ZXY
			_geom.add_child(_vp)
			_banks.clear()
			_pose = ""
			_vp_neck_rest = Transform3D.IDENTITY
			_vp_neck_saved = false
			_capture_vp_head_bind()
			_reset_vp_treads()
			_cog_door_home.clear()
			_cog_door_goal = {"DoorFront": false, "DoorRear": false}
	_cage = _geom.find_child("cage", true, false) as Node3D
	if _toon == null and _cage != null:
		_summon_toon()


func _summon_toon() -> void:
	var card: Dictionary = _boss.call("hold_caged_toon") if _boss != null and _boss.has_method("hold_caged_toon") else {}
	_toon_name = String(card.get("name", "The caged Toon"))
	var style := _sos_style(int(card.get("id", 0)))
	if style == null:
		style = ToonStyle.random_body("m" if randi() % 2 == 0 else "f")
	_toon = ToonActor.new()
	_toon.name = "CagedToon"
	# The playground puts a name over every Toon it finds, and may get to this one first.
	_toon.set_meta("called", _toon_name)
	_cage.add_child(_toon)
	_toon.set("follows_ground", false)
	_LOOKS.show(_toon as ToonActor, style, str(int(card.get("id", 0))))
	_hide_caged_name()
	_stand_in_cage()
	var tags := _tags()
	if tags != null and tags.has_method("add"):
		tags.call("add", _toon, _toon_name, "npc")


## Who is in the cage is a surprise until the intro's close-up of it. Before that the Toon is
## heard and seen from far away, but the tag and the chat log do not say who it is.
func _hide_caged_name() -> void:
	if _toon != null:
		_toon.set_meta("mystery", true)


func _tell_caged_name() -> void:
	if _toon == null or not _toon.has_meta("mystery"):
		return
	var early := _boss != null and _boss.has_method("phase") and String(_boss.call("phase")) in ["", "intro"]
	if not early or (_movie == "intro" and _speech_time() >= _CAGE_CLOSE_UP):
		_toon.remove_meta("mystery")


func _stand_in_cage() -> void:
	if _toon == null:
		return
	# The cage sits under SellbotVp, which already stands panda Z-up up in Godot.
	# The toon's own upright basis is for a Y-up parent and lays him on the floor.
	# setPosHpr(0, -2, 0, 180, 0, 0): heading 180 faces the camera on the -Y side.
	var scale := _toon.transform.basis.get_scale()
	if scale.x < 0.01:
		scale = Vector3.ONE
	_toon.transform = Transform3D(Basis(Vector3(0, 0, 1), PI).scaled(scale), Vector3(0.0, -2.0, 0.0))


func _face_toon_toward(at: Vector3) -> void:
	if _toon == null or _cage == null:
		return
	# headsUp, with the cage's Z as up. look_at() uses Godot's Y and tips him over.
	var scale := _toon.transform.basis.get_scale()
	var forward := _cage.to_local(at) - _toon.position
	forward.z = 0.0
	if forward.length_squared() < 0.0001:
		return
	forward = forward.normalized()
	var up := Vector3(0.0, 0.0, 1.0)
	_toon.transform.basis = Basis(forward.cross(up), forward, up).scaled(scale)


func _spawn_doobers() -> void:
	for index in _DOOBERS.size():
		var spec: Dictionary = _DOOBERS[index]
		var cog := (load("res://scenes/cogs/street_cog.gd") as GDScript).new() as Node3D
		cog.name = "Doober%d" % index
		# Street cogs are Y-up. The room root is panda Z-up, so they stand on
		# the scene and the movie moves them in world space.
		var host := _boss.get_parent() if _boss != null else _geom
		if host != null:
			host.add_child(cog)
		else:
			_geom.add_child(cog)
		if cog.has_method("present"):
			cog.call("present", {
				"code": spec["code"],
				"name": spec["name"],
				"dept": "s",
				"body": spec["body"],
				"height": spec["height"],
				"level": index + 1,
				"hp": 1,
				"max": 1,
			}, {})
		_doobers.append(cog)


func _place_vp(at: Vector3, look: Vector3, rolling := false) -> void:
	if _vp == null:
		return
	var before := _vp.global_position
	var before_h := _roll_h
	_vp.position = at
	# The body is panda Z-up under the room. look_at() treats Y as up and
	# lays him on his face. Yaw about local Z, which the room already stands up.
	_vp.rotation.x = 0.0
	var heading := _segment_h(at, look)
	_roll_back = false
	_face_h(heading)
	if rolling:
		_stick_floor()
		var yaw := deg_to_rad(_wrap_deg(heading - before_h))
		_scroll_treads(_vp.global_position - before, yaw)


func pose(which: String) -> void:
	# BossCog.getAnim. Speech loops through the introduction. The hit plays
	# once, then he stays down until the next attack. The fall holds.
	var follow := ""
	if _down and (which == "jump" or which == "throw" or which == "spin"):
		follow = which
		which = "rise"
	elif not _down and (which == "swat_left" or which == "swat_right"):
		# ltSwing and rtSwing are made from down low, so he drops first.
		follow = which
		which = "sink"
	elif _down and which == "hit":
		which = "downhit"
		sfx("AA_sound_aoogah.ogg")
	if which != "throw" and follow != "throw":
		_torso_goal = 0.0
	var clip := "Fb_neutral"
	var loop := true
	var nxt := ""
	var rate := 1.0
	_cue = ""
	_cued = false
	match which:
		"speech":
			clip = "Ff_speech"
		"turn":
			clip = "ltTurn2Wave"
			loop = false
		"wave":
			clip = "wave"
		"look":
			clip = "Ff_lookRt"
			loop = false
		"face":
			clip = "turn2Fb"
			loop = false
		"hit":
			flash()
			clip = "Fb_firstHit"
			loop = false
			nxt = "down"
			_down = true
			sfx("CHQ_VP_reeling_backwards.ogg")
			sfx("AA_sound_aoogah.ogg")
		"downhit":
			flash()
			clip = "Fb_downHit"
			loop = false
			nxt = "down"
			_down = true
			sfx("CHQ_VP_reeling_backwards.ogg")
		"down":
			clip = "Fb_downNeutral"
			_down = true
		"rise":
			clip = "Fb_down2Up"
			loop = false
			nxt = follow
			_down = false
			sfx("CHQ_VP_raise_up.ogg")
		"sink":
			if _down:
				which = "down"
				clip = "Fb_downNeutral"
				_down = true
			else:
				clip = "Fb_down2Up"
				loop = false
				nxt = follow if follow != "" else "down"
				rate = -1.0
				_down = true
				sfx("CHQ_VP_collapse.ogg")
		"jump":
			clip = "Fb_jump"
			loop = false
			nxt = "neutral"
			_down = false
			sfx("General_throw_miss.ogg")
			_cue = "boom"
		"throw":
			clip = "Fb_UpThrow"
			loop = false
			nxt = "neutral"
			_down = false
			sfx("CHQ_VP_frisbee_gears.ogg")
		"swat_left", "swat_right":
			clip = "Fb_downLtSwing" if which == "swat_left" else "Fb_downRtSwing"
			loop = false
			nxt = "down"
			_down = true
			_cue = "swing"
		"spin":
			clip = "Bb2Ff_spin"
			loop = false
			nxt = "neutral"
			_down = false
			sfx("CHQ_VP_spin.ogg")
			_cue = "rain"
		"fall":
			clip = "Fb_fall"
			loop = false
			nxt = ""
			_down = false
			sfx("CHQ_VP_reeling_backwards.ogg")
			_cue = "death"
		_:
			clip = "Fb_neutral"
			_down = false
	if clip == _pose and _pose_rate == rate:
		_pose_loop = loop
		_pose_next = nxt
		_apply_vp_head()
		return
	_pose = clip
	_pose_time = 0.0
	_pose_loop = loop
	_pose_next = nxt
	_pose_rate = rate
	_ensure_bank(clip)
	if not _banks.has(clip):
		if clip != "Fb_neutral":
			clip = "Fb_neutral"
			_ensure_bank(clip)
			if not _banks.has(clip):
				_pose = ""
				_apply_vp_head()
				if nxt != "":
					pose(nxt)
				return
			_pose = clip
		else:
			_pose = ""
			_apply_vp_head()
			if nxt != "":
				pose(nxt)
			return
	if rate < 0.0:
		var bank: Dictionary = _banks.get(clip, {})
		var frames := int(bank.get("frames", 1))
		var fps := float(bank.get("fps", 24.0))
		if fps <= 0.0:
			fps = 24.0
		_pose_time = float(maxi(frames - 1, 1)) / fps
	_apply_vp_head()


func _advance_pose(delta: float) -> void:
	if _pose == "" or _vp == null or _poser == null:
		return
	var bank: Dictionary = _banks.get(_pose, {})
	var frames := int(bank.get("frames", 0))
	var fps := float(bank.get("fps", 24.0))
	if frames < 1 or fps <= 0.0:
		return
	if _pose_hold >= 0.0:
		_pose_time = _pose_hold
		_pose_hold = -1.0
	else:
		_pose_time += delta * _pose_rate
	_play_cue()
	if _pose_rate < 0.0:
		if not _pose_loop and _pose_next != "" and _pose_time <= 0.0:
			pose(_pose_next)
			return
		_poser._pose_elapsed(bank, maxf(_pose_time, 0.0), fps, _pose_loop)
		_keep_treads()
		_apply_vp_head()
		return
	if _movie == "victory" and _pose == "Fb_fall" and _pose_time >= float(frames) / fps:
		_begin_epilogue()
	if frames == 1:
		_poser._pose_clip(bank, 0, 0, 0.0)
		_keep_treads()
		_apply_vp_head()
		if not _pose_loop and _pose_next != "" and _pose_time >= 0.4:
			pose(_pose_next)
		return
	if not _pose_loop and _pose_next != "" and _pose_time >= float(frames) / fps:
		pose(_pose_next)
		return
	_poser._pose_elapsed(bank, _pose_time, fps, _pose_loop)
	_keep_treads()
	_apply_vp_head()


func _vp_neck() -> Node3D:
	if _vp == null:
		return null
	# The head model hangs on the torso's joint34. The head has another joint34
	# inside it, and that one is not the neck.
	var head := _vp.find_child("bossCog-head", true, false) as Node3D
	if head != null and head.get_parent() != null and head.get_parent().get_parent() is Node3D:
		return head.get_parent().get_parent() as Node3D
	return _vp.find_child("joint34", true, false) as Node3D


func _capture_vp_head_bind() -> void:
	if _vp == null:
		return
	var neck := _vp_neck()
	if neck != null:
		_vp_neck_rest = neck.transform
		_vp_neck_saved = true


## doDirectedAttack turns the pelvis to the toon in the second before the throw
## and back again after it.
func aim_torso(at: Vector3) -> void:
	if _vp == null:
		return
	var local := _vp.global_transform.affine_inverse() * at
	# His front is local +Y.
	_torso_goal = atan2(-local.x, local.y)


func _turn_torso(delta: float) -> void:
	if _vp == null:
		return
	if _pose == "Fb_neutral" and _pose_time > 0.5:
		_torso_goal = 0.0
	_torso_turn = lerp_angle(_torso_turn, _torso_goal, clampf(delta * 5.0, 0.0, 1.0))
	var pelvis := _vp.find_child("joint_pelvis", true, false) as Node3D
	if pelvis == null:
		return
	# A clip that moves this joint has just written it. One that does not has
	# left the last turn on it, so that comes off first.
	if pelvis.transform.is_equal_approx(_torso_wrote):
		pelvis.transform = _torso_base
	_torso_base = pelvis.transform
	pelvis.transform = Transform3D(_torso_base.basis * Basis(Vector3(0.0, 0.0, 1.0), _torso_turn), _torso_base.origin)
	_torso_wrote = pelvis.transform


func _apply_vp_head() -> void:
	# The clips bake the neck motion into the meshes, so this joint stays still.
	# The gear spin is the one clip that reverseHead turns the other way.
	var neck := _vp_neck()
	if neck != null and _vp_neck_saved:
		neck.transform = _vp_neck_rest if _pose == "Bb2Ff_spin" else Transform3D(_NECK_BASIS, _vp_neck_rest.origin)


func _ensure_bank(clip: String) -> void:
	if _vp == null or _banks.has(clip):
		return
	var path := "res://assets/cogs/bosses/anims/%s.walk" % clip
	if not FileAccess.file_exists(path):
		return
	if _rates.is_empty():
		_load_rates()
	if _poser == null:
		_poser = StreetCog.new()
	var bank := _poser._read_bank(path, _vp)
	var clips: Array = bank.get("clips", [])
	if int(bank.get("frames", 0)) < 1 or clips.is_empty():
		return
	bank["fps"] = float(_rates.get(clip, 24.0))
	_shade_bank(bank)
	_banks[clip] = bank


func _load_rates() -> void:
	var path := "res://assets/cogs/bosses/anims/clips.json"
	if not FileAccess.file_exists(path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		for key in parsed:
			var row: Variant = parsed[key]
			if row is Dictionary:
				_rates[str(key)] = float(row.get("fps", 24.0))


## BossCogTurnSpeed is 20 degrees a second. fitDestAngle2Src keeps the short way.
func _start_roll_turn(at: Vector3, look: Vector3) -> void:
	var target := _segment_h(at, look)
	var delta_h := _wrap_deg(target - _roll_h)
	_roll_turn_from = _roll_h
	_roll_turn_to = _roll_h + delta_h
	_roll_turn_span = absf(delta_h) / 20.0
	_roll_turn_left = _roll_turn_span
	_roll_turning = _roll_turn_span > 0.05
	if not _roll_turning:
		_face_h(_roll_turn_to)
		_vp.position = at
		_stick_floor()


func _segment_h(at: Vector3, look: Vector3) -> float:
	var dx := look.x - at.x
	var dy := look.y - at.y
	if dx * dx + dy * dy < 0.0001:
		return _roll_h
	return rad_to_deg(atan2(-dx, dy))


func _wrap_deg(angle: float) -> float:
	return fposmod(angle + 180.0, 360.0) - 180.0


## The exported body is already at heading 180. The roll movie adds geom H 180 on top, so the node heading is the extra spin. Everywhere else the geom is 0 and the extra spin is heading - 180.
func _face_h(heading: float) -> void:
	if _vp == null:
		return
	_roll_h = heading
	var extra := heading if _roll_back else heading - 180.0
	_vp.rotation = Vector3(_vp.rotation.x, 0.0, deg_to_rad(extra))


func _stand(at: Vector3, heading: float) -> void:
	if _vp == null:
		return
	_roll_back = false
	_vp.position = at
	_face_h(heading)
	_stick_floor()


func _scroll_treads(moved: Vector3, yaw: float) -> void:
	if _vp == null:
		return
	# rollBossToPoint. Both treads share the roll rate. A turn runs them apart.
	var along := moved.dot(-_vp.global_transform.basis.z)
	var roll := along * (3.5 / 7.5)
	# A snapped look is not the original timed turn. Keep one frame from spinning the tread.
	var turn := rad_to_deg(clampf(yaw, deg_to_rad(-15.0), deg_to_rad(15.0))) * (3.5 / 20.0)
	_left_tread += roll + turn
	_right_tread += roll - turn
	_keep_treads()


func _keep_treads() -> void:
	_tread_material("left_tread", true)
	_tread_material("right_tread", false)
	if _left_mat != null:
		_left_mat.uv1_offset.x = _left_tread
	if _right_mat != null:
		_right_mat.uv1_offset.x = _right_tread


func _vp_tread_part(the_name: String) -> bool:
	return the_name == "left_tread" or the_name == "right_tread" or the_name == "left_side" or the_name == "right_side"


func _reset_vp_treads() -> void:
	if _vp == null:
		return
	var axle := _vp.find_child("joint_axle", true, false)
	if axle != null:
		_solid_track(axle)
	_left_mat = null
	_right_mat = null


func _solid_track(node: Node) -> void:
	# The belt and the gears are thin shells. Culling the far side, or swapping
	# in a simplified level of detail across the room, leaves a hole you can
	# see the floor through.
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		mesh.lod_bias = 0.0
		if mesh.mesh != null:
			for index in mesh.mesh.get_surface_count():
				var source := mesh.mesh.surface_get_material(index) as BaseMaterial3D
				if source == null:
					continue
				var opaque := source.duplicate() as BaseMaterial3D
				opaque.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
				opaque.cull_mode = BaseMaterial3D.CULL_DISABLED
				mesh.set_surface_override_material(index, opaque)
	for child in node.get_children():
		_solid_track(child)


func _tread_material(node_name: String, left: bool) -> void:
	var mesh := _vp.find_child(node_name, true, false) as MeshInstance3D
	if mesh == null:
		return
	var kept := _left_mat if left else _right_mat
	if kept == null:
		var source := mesh.get_surface_override_material(0) as BaseMaterial3D
		if source == null and mesh.mesh != null:
			source = mesh.mesh.surface_get_material(0) as BaseMaterial3D
		if source == null:
			return
		kept = source.duplicate() as BaseMaterial3D
		kept.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		kept.cull_mode = BaseMaterial3D.CULL_DISABLED
		if left:
			_left_mat = kept
		else:
			_right_mat = kept
	mesh.set_surface_override_material(0, kept)


func widen() -> void:
	# BossBattleCameraFov. The pie round is wider than the Cog HQ view.
	_set_fov(72.0)


func _use_hq_fov() -> void:
	# CogHQCameraFov. The elevator, the speech, and the cog battles use this.
	_set_fov(60.0)


## The shots were framed for a 4:3 screen. A wide screen shows the same height of it and more at
## the sides, or the cage that hangs high over the room is cut off at the top. This is set on
## every frame, because the movie starts before the Toon's camera is there.
func _use_intro_fov() -> void:
	var camera := _camera()
	if camera == null:
		return
	var screen := camera.get_viewport().get_visible_rect().size
	var tall := tan(deg_to_rad(30.0)) * 0.75
	var wide := maxf(tall * screen.x / maxf(screen.y, 1.0), tan(deg_to_rad(30.0)))
	_set_fov(rad_to_deg(atan(wide)) * 2.0 if camera.keep_aspect == Camera3D.KEEP_WIDTH else rad_to_deg(atan(tall)) * 2.0)


func _set_fov(fov: float) -> void:
	var camera := _camera()
	if camera == null:
		return
	if _saved_fov < 0.0:
		_saved_fov = camera.fov
	camera.fov = fov


func _restore_fov() -> void:
	var camera := _camera()
	if camera == null or not is_instance_valid(camera) or _saved_fov < 0.0:
		return
	camera.fov = _saved_fov
	_saved_fov = -1.0


func _set_collisions(enabled: bool) -> void:
	# collisionsOff. He can roll through the group, and the floor still holds them.
	var body := _player_body()
	if body == null:
		return
	if enabled:
		if _mask_saved >= 0:
			body.collision_mask = _mask_saved
			_mask_saved = -1
		return
	if _mask_saved < 0:
		_mask_saved = body.collision_mask
	body.collision_mask = 0


func _tick_collisions(delta: float) -> void:
	if _collide_back < 0.0:
		return
	_collide_back = maxf(_collide_back - delta, 0.0)
	if _collide_back <= 0.0:
		_collide_back = -1.0
		_set_collisions(true)
		if _release_when_solid:
			_release_when_solid = false
			# A crush already owns the hold. Releasing here would cut the slip.
			if _crush < 0.0:
				_hold(false)


func _tick_crush(delta: float) -> void:
	if _crush >= 0.0:
		_advance_crush(delta)
		return
	if not _crush_open():
		return
	var body := _player_body()
	if body == null or not _fence_hits(body.global_position):
		return
	_begin_crush(body)


func _crush_open() -> bool:
	# zapLocalToon only lands in walk, finalBattle, or crane. The roll is the
	# walk. The pie round is finalBattle. Speeches and cog battles are not.
	if _vp == null or not _vp.visible:
		return false
	if _boss != null and _boss.has_method("vp_ending") and bool(_boss.call("vp_ending")):
		return false
	if _movie == "roll":
		return true
	if _movie != "":
		return false
	var place := _playground()
	if place == null:
		return true
	if place.has_method("is_held") and bool(place.call("is_held")):
		return false
	if place.has_method("battle_busy") and bool(place.call("battle_busy")):
		return false
	return true


func _playground() -> Node:
	if _boss == null:
		return null
	var host := _boss.get_parent()
	if host == null:
		return null
	return host.get_node_or_null("PlaygroundToon")


func _fence_hits(feet: Vector3) -> bool:
	# announceGenerate parents the BossZap tubes and body polygons to the axle.
	var into := _vp.global_transform.affine_inverse()
	var samples := PackedFloat32Array([0.0, 1.7, 3.4])
	for height in samples:
		if _in_fence(into * (feet + Vector3(0.0, height, 0.0))):
			return true
	return false


func _in_fence(local: Vector3) -> bool:
	# Body box x -4.4..4.4, y -7.1..7.1, z 0..5.5. Treads are tubes at x = ±6.5.
	if absf(local.x) <= 4.4 and absf(local.y) <= 7.1 and local.z >= -1.0 and local.z <= 5.5:
		return true
	return _in_tread(local, 6.5) or _in_tread(local, -6.5)


func _in_tread(local: Vector3, x: float) -> bool:
	var along := clampf(local.y, -7.5, 7.5)
	var closest := Vector3(x, along, 2.0)
	return local.distance_squared_to(closest) <= 6.25


func _begin_crush(body: CharacterBody3D) -> void:
	# doZapToon slides five units clear. enterSquish is the pancake: wide and
	# paper-thin, then the jump and the decompress pop.
	var away := body.global_position - _vp.global_position
	away.y = 0.0
	if away.length_squared() < 0.16:
		away = -_vp.global_transform.basis.y
		away.y = 0.0
	if away.length_squared() < 0.0001:
		away = Vector3(0.0, 0.0, 1.0)
	away = away.normalized()
	_face_actor(-away)
	_crush = 0.0
	_crush_popped = false
	_crush_scaled = true
	_crush_from = body.global_position
	_crush_to = body.global_position + away * 5.0
	body.velocity = Vector3.ZERO
	_hold(true)
	var actor := _local_actor()
	if actor != null and actor.has_method("release_pose"):
		actor.call("release_pose")
	if _boss != null and _boss.has_method("note_vp_crush"):
		_boss.call("note_vp_crush", _swat_side(body.global_position))


## DistributedBossCogAI.zapToon. A toon who touches him from in front, but well
## off to one side, gets a swat with that arm.
func _swat_side(at: Vector3) -> String:
	var local := _vp.global_transform.affine_inverse() * at
	# The original's own space has his front along -Y.
	var ahead := local.y
	var across := -local.x
	if ahead <= 0.0 or absf(across / maxf(ahead, 0.001)) <= 0.5:
		return ""
	return "right" if across < 0.0 else "left"


func _advance_crush(delta: float) -> void:
	_crush += delta
	var actor := _local_actor()
	_apply_squish(_squish_scale(_crush))
	# The pop starts 1.1s in. The jump clip is already 0.2s along, and the
	# scale waits another 0.4s before it springs back.
	if _crush >= 1.1 and actor != null and actor.has_method("pose_action"):
		actor.call("pose_action", "jump", _crush - 1.1 + 0.2)
	if _crush >= 1.1 and not _crush_popped:
		_crush_popped = true
		_play_decompress()
	var body := _player_body()
	if body != null:
		var next := _crush_from.lerp(_crush_to, clampf(_crush / 0.5, 0.0, 1.0))
		var floor_hit: Variant = _floor_at(next, body.get_rid())
		if floor_hit is Vector3:
			next.y = (floor_hit as Vector3).y
		body.global_position = next
		body.velocity = Vector3.ZERO
	_shake_crush()
	# CogHQExterior holds Squish for two seconds, then walk.
	if _crush < 2.0:
		return
	_stop_crush()
	# The roll turns the floor off for the first half second. Releasing the
	# hold while that mask is clear drops the toon through the ramp.
	if _mask_saved >= 0:
		_release_when_solid = true
		return
	_hold(false)


func _stop_crush() -> void:
	_crush = -1.0
	_crush_popped = false
	if not _crush_scaled:
		return
	_crush_scaled = false
	_apply_squish(Vector3.ONE)
	var actor := _local_actor()
	if actor != null and actor.has_method("release_pose"):
		actor.call("release_pose")


func _squish_scale(t: float) -> Vector3:
	# enterSquish. (2, 2, 0.025) is the crushed geom, then 1.4, 0.8, and back.
	var flat := Vector3(2.0, 2.0, 0.025)
	var one := Vector3.ONE
	if t < 0.1:
		return one.lerp(flat, _ease(t / 0.1))
	if t < 1.5:
		return flat
	if t < 1.6:
		return flat.lerp(Vector3(1.4, 1.4, 1.4), _ease((t - 1.5) / 0.1))
	if t < 1.65:
		return Vector3(1.4, 1.4, 1.4).lerp(Vector3(0.8, 0.8, 0.8), _ease((t - 1.6) / 0.05))
	if t < 1.6833:
		return Vector3(0.8, 0.8, 0.8).lerp(one, _ease((t - 1.65) / (0.1 / 3.0)))
	return one


func _ease(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


func _apply_squish(amount: Vector3) -> void:
	# The lod root is still panda Z-up, so Z is the height the parent turns upright.
	var actor := _local_actor()
	if actor == null:
		return
	for lod_name in ["1000", "500", "250"]:
		var geom := actor.get_node_or_null(lod_name) as Node3D
		if geom != null:
			geom.scale = amount


func _play_decompress() -> void:
	var stream := ToonAudio.stream("res://assets/audio/sfx/toon_decompress.ogg")
	if stream == null:
		return
	var player := ToonAudio.effect_player()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _shake_crush() -> void:
	# doZapToon bumps the camera to 1, then -2, then 1.
	if _crush >= 0.45:
		return
	var camera := _camera()
	if camera == null:
		return
	var bump := 1.0
	if _crush >= 0.15 and _crush < 0.30:
		bump = -2.0
	camera.global_position.y += bump


func _face_actor(forward: Vector3) -> void:
	var flat := Vector3(forward.x, 0.0, forward.z)
	if flat.length_squared() < 0.0001:
		return
	flat = flat.normalized()
	var actor := _local_actor()
	if actor is not Node3D:
		return
	var body := actor as Node3D
	var heading := rad_to_deg(atan2(-flat.x, -flat.z))
	var body_scale := body.transform.basis.get_scale().x
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	upright = upright.rotated(Vector3.UP, deg_to_rad(heading))
	body.transform.basis = upright.scaled(Vector3.ONE * body_scale)


func _local_actor() -> Node:
	var place := _playground()
	if place != null and place.has_method("battle_actor"):
		var actor: Variant = place.call("battle_actor")
		if actor is Node:
			return actor as Node
	return null


func _capture_peer_exp() -> void:
	# The first gag points we see are the ones from before the cog fights.
	if _exp_frozen:
		return
	for person in _party():
		if _local_person(person):
			continue
		var peer := _peer_of(person)
		if _peer_before.has(peer):
			continue
		var the_exp: Variant = ToonNet.latest("toon:%d" % peer).get("exp", [])
		if the_exp is Array and (the_exp as Array).size() > 0:
			_peer_before[peer] = (the_exp as Array).duplicate()


func _reward_for(person: Node3D) -> Dictionary:
	var before: Dictionary = {}
	var earned: Dictionary = {}
	var after: Array = []
	var prior: Array = []
	if _local_person(person):
		var loadout := ToonLoadout.for_selected()
		for track in ToonLoadout.TRACK_COUNT:
			prior.append(int(_exp_before.get(track, 0)))
			after.append(loadout.experience_of(track) if loadout != null else prior[track])
	else:
		var peer := _peer_of(person)
		if not _peer_before.has(peer):
			return {"any": false, "before": before, "earned": earned}
		prior = _peer_before[peer]
		var the_exp: Variant = ToonNet.latest("toon:%d" % peer).get("exp", [])
		if the_exp is Array:
			after = the_exp
	var any := false
	for track in ToonLoadout.TRACK_COUNT:
		var was := int(prior[track]) if track < prior.size() else 0
		var now := int(after[track]) if track < after.size() else was
		before[track] = was
		var gain := maxi(now - was, 0)
		earned[track] = gain
		if gain > 0:
			any = true
	return {"any": any, "before": before, "earned": earned}


func _local_person(person: Node) -> bool:
	return person == _player_body() or _peer_of(person) == ToonNet.peer_id()


func _person_name(person: Node3D) -> String:
	var actor := _actor_of(person)
	if actor != null and actor.name != "":
		return ToonActor.name_of(actor)
	return String(ToonNet.latest("toon:%d" % _peer_of(person)).get("name", "Toon"))


func _player_body() -> CharacterBody3D:
	if _boss == null:
		return null
	var host := _boss.get_parent()
	if host == null:
		return null
	return host.get_node_or_null("Player") as CharacterBody3D


func _aim_reward() -> void:
	# chooseRewardShot with the group shot turned off. The camera sits on the Toon whose tracks are filling.
	var body := _reward_focus if _reward_focus != null and is_instance_valid(_reward_focus) else _player_body()
	var camera := _camera()
	if body == null or camera == null:
		return
	# _actor_of does not know a Toon that wears its Cog suit.
	var actor := _actor_of(body)
	for child in body.get_children():
		if actor == null and child is ToonActor:
			actor = child
	if _boss != null and _boss.has_method("win_shot"):
		camera.global_transform = _boss.call("win_shot", actor if actor != null else body, 0.76 if _reward_side else 0.0)


func flash() -> void:
	# flashRed. A tenth of a second of red, then it fades back.
	if _vp == null:
		return
	if _flash_paint == null:
		_flash_paint = StandardMaterial3D.new()
		_flash_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_paint.albedo_color = Color(1, 0, 0, 0.65)
	_flash_left = 0.4
	for node in _vp.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_overlay = _flash_paint


func _tick_flash(delta: float) -> void:
	if _flash_left <= 0.0 or _flash_paint == null:
		return
	_flash_left = maxf(_flash_left - delta, 0.0)
	var color := _flash_paint.albedo_color
	color.a = 0.65 if _flash_left > 0.3 else _flash_left / 0.3 * 0.65
	_flash_paint.albedo_color = color
	if _flash_left > 0.0 or _vp == null:
		return
	for node in _vp.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_overlay = null


func _show_shadow() -> void:
	# The shadow sits on the floor under the cage once it has dropped that far.
	if _shadow != null:
		_shadow.visible = true
		return
	var host := _boss.get_parent() if _boss != null else self
	_shadow = MeshInstance3D.new()
	_shadow.name = "CageShadow"
	var plane := PlaneMesh.new()
	plane.size = Vector2(7, 7)
	_shadow.mesh = plane
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_color = Color(1, 1, 1, 0.6)
	var tex := load("res://assets/neighborhoods/toontown_central/props/drop_shadow.png") as Texture2D
	if tex != null:
		paint.albedo_texture = tex
	_shadow.material_override = paint
	host.add_child(_shadow)
	_shadow.global_position = _world(Vector3(0, 77.9, 18)) + Vector3(0, 0.08, 0)


func _hide_shadow() -> void:
	if _shadow != null:
		_shadow.visible = false


func _play_uncage(delta: float) -> void:
	# The cage lowers, the door swings, he walks out, cheers, and jumps.
	var drop := clampf(_t / 0.5, 0.0, 1.0)
	drop = 1.0 - pow(1.0 - drop, 2.0)
	if _cage != null:
		_cage.position.z = lerpf(25.0, 18.0, drop)
	var door := _geom.find_child("cage_door", true, false) as Node3D if _geom != null else null
	if door != null:
		var swing := clampf(_t / 0.5, 0.0, 1.0)
		swing = 1.0 - pow(1.0 - swing, 2.0)
		door.rotation_degrees = Vector3(90.0 * swing, 0, 0)
		if _t >= 0.5 and not bool(door.get_meta("opened", false)):
			door.set_meta("opened", true)
			sfx("CHQ_SOS_cage_door.ogg")
	if _toon == null:
		if _t >= 2.6:
			_finish_uncage()
		return
	if _t < 0.7:
		_stand_in_cage()
		_toon.position = Vector3(0.0, -1.2, 0.0)
	elif _t < 1.5:
		var walk := (_t - 0.7) / 0.8
		_toon.position = Vector3(0.0, lerpf(-1.2, -4.5, walk), 0.0)
		if _toon.has_method("set_locomotion"):
			_toon.call("set_locomotion", 4.0, false, false, delta)
	elif _t < 2.6:
		_cheer()
		if _toon.has_method("set_locomotion"):
			_toon.call("set_locomotion", 0.0, false, false, delta)
	else:
		_finish_uncage()


func _cheer() -> void:
	if _caged_line == "Yippee!":
		return
	_caged_line = "Yippee!"
	_toon.set_meta("chat_line", "Yippee!")
	_toon.set_meta("chat_until", Time.get_ticks_msec() + 2500)
	ToonSpeech.npc(_toon, "Yippee!")
	if _toon.has_method("play_gesture"):
		_toon.call("play_gesture", "jump", 1.0, false)


func _finish_uncage() -> void:
	if _toon != null and _toon.has_method("clear_gesture"):
		_toon.call("clear_gesture")
	var host := _boss.get_parent() if _boss != null else null
	var body := host.get_node_or_null("Player") as Node3D if host != null else null
	if _toon != null and body != null and _toon.global_position.distance_squared_to(body.global_position) > 0.25:
		_face_toon_toward(body.global_position)
	_movie = "thanks"
	_pages = _thanks()
	_page = 0
	_caged_say(_pages[0] if _pages.size() > 0 else "", 1.0, false)
	if _boss != null and _boss.has_method("show_pages"):
		_boss.call("show_pages")


func _exit_tree() -> void:
	_set_collisions(true)
	_restore_fov()


func _set_cage(index: int) -> void:
	if _cage == null:
		return
	var clamped := clampi(index, 0, _CAGE_Z.size() - 1)
	_cage.position.z = _CAGE_Z[clamped]
	if clamped >= 4:
		_show_shadow()
	else:
		_hide_shadow()


func _open_cage() -> void:
	_movie = "uncage"
	_t = 0.0
	_set_cage(4)
	if _toon != null:
		_stand_in_cage()
	var door := _geom.find_child("cage_door", true, false) as Node3D if _geom != null else null
	if door != null:
		door.rotation_degrees = Vector3.ZERO
	sfx("CHQ_SOS_cage_lower.ogg")


func _thanks() -> PackedStringArray:
	var lines: PackedStringArray = [
		"It's great to be free!",
		"Thanks for all your help!",
		"I am in your debt.",
		"Here's my card. If you ever need a hand in battle, give a shout!",
		"Just click on your SOS button.",
	]
	if _boss != null and _boss.has_method("promotion_note"):
		var extra := String(_boss.call("promotion_note"))
		if extra != "":
			lines.append(extra)
	return lines


func _say(text: String, voice := false) -> void:
	if text == _said:
		return
	_said = text
	if text == "":
		_vp_clear_say()
		if _boss != null and _boss.has_method("set_line"):
			_boss.call("set_line", "")
		return
	if _bubble_on_vp():
		_ensure_vp_tag()
		_vp_say(text)
		if _boss != null and _boss.has_method("set_line"):
			_boss.call("set_line", "")
	elif _boss != null and _boss.has_method("set_line"):
		_boss.call("set_line", text)
	if voice:
		_voice(text)


func _bubble_on_vp() -> bool:
	return _vp != null and _movie == "intro"


func _ensure_vp_tag() -> void:
	if _vp == null or _vp_tagged:
		return
	var tags := _tags()
	if tags == null or not tags.has_method("add"):
		return
	tags.call("add", _vp, "Senior V. P.\nSellbot", "cog")
	_vp_tagged = true


func _vp_say(text: String) -> void:
	if _vp == null:
		return
	_vp.set_meta("chat_line", text)
	_vp.set_meta("chat_kind", "cog")
	_vp.set_meta("chat_until", Time.get_ticks_msec() + 12000)


func _vp_clear_say() -> void:
	if _vp == null:
		return
	_vp.set_meta("chat_line", "")
	_vp.set_meta("chat_until", 0)


func open_cog_doors(rear: bool) -> void:
	_ensure_cast()
	if _vp == null:
		return
	# DistributedBattleFinal: side A uses door A, side B uses door B.
	_request_cog_door("DoorFront", not rear)
	_request_cog_door("DoorRear", rear)


func close_cog_doors() -> void:
	_ensure_cast()
	if _vp == null:
		return
	_request_cog_door("DoorFront", false)
	_request_cog_door("DoorRear", false)


func _request_cog_door(the_name: String, open: bool) -> void:
	if bool(_cog_door_goal.get(the_name, false)) == open:
		return
	_cog_door_goal[the_name] = open
	sfx("CHQ_VP_door_open.ogg" if open else "CHQ_VP_door_close.ogg")


func _tick_cog_doors(delta: float) -> void:
	if _vp == null:
		return
	# Battle three moves these hinges for the strafe. Pulling them shut here
	# put the panel back in the opening, so a pie through it could not stun him.
	if _boss != null and _boss.has_method("phase") and String(_boss.call("phase")) == "pies":
		return
	# door.request('open') in the original takes about 0.7 seconds.
	var speed := 3.0
	for door_name in ["DoorFront", "DoorRear"]:
		var hinge := _vp.find_child(door_name, true, false) as Node3D
		if hinge == null:
			continue
		if not _cog_door_home.has(door_name):
			_cog_door_home[door_name] = hinge.quaternion
		var closed: Quaternion = _cog_door_home[door_name]
		var open := bool(_cog_door_goal.get(door_name, false))
		var target := Quaternion.IDENTITY if open else closed
		hinge.quaternion = hinge.quaternion.slerp(target, clampf(delta * speed, 0.0, 1.0))
		if not open and hinge.quaternion.angle_to(closed) < 0.01:
			hinge.quaternion = closed
		elif open and hinge.quaternion.angle_to(Quaternion.IDENTITY) < 0.01:
			hinge.quaternion = Quaternion.IDENTITY


func _speech_anim(speech: float) -> void:
	# Ff_speech, turn to wave, wave, turn back, then speech again.
	if speech < 10.0:
		_cue_pose("speech", speech + 2.0, true)
	elif speech < 12.0:
		_cue_pose("turn", speech - 10.0, false)
	elif speech < 16.0:
		_cue_pose("wave", speech - 12.0, true)
	elif speech < 18.0:
		_cue_pose("turn", 2.0 - (speech - 16.0), false)
	elif speech < 25.0:
		_cue_pose("speech", speech - 18.0, true)
	elif speech < 31.0:
		_cue_pose("look", speech - 25.0, false)
	else:
		_cue_pose("face", speech - 31.0, false)


func _cue_pose(which: String, at: float, loop: bool) -> void:
	pose(which)
	_pose_loop = loop
	_pose_hold = maxf(at, 0.0)


func _open_iris() -> void:
	# enterWaitForToons fades the screen. It lifts as the elevator movie starts.
	var layer := CanvasLayer.new()
	layer.layer = 80
	layer.name = "VpIris"
	add_child(layer)
	_iris = ColorRect.new()
	_iris.color = Color(0, 0, 0, 1)
	_iris.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_iris.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_iris)


func _lift_iris(delta: float) -> void:
	if _iris == null:
		return
	var color := _iris.color
	color.a = maxf(color.a - delta / 0.8, 0.0)
	_iris.color = color
	if color.a <= 0.0:
		var layer := _iris.get_parent()
		_iris = null
		if layer != null:
			layer.queue_free()


func _blow_suits() -> void:
	# loseCogSuits. Dust, then the suit comes off into the slip backward.
	for suit in _suits:
		if not is_instance_valid(suit):
			continue
		var anchor := suit.get_meta("toon_anchor") as Node3D
		_puff(anchor.global_position if anchor != null else suit.global_position)
	await get_tree().create_timer(0.3).timeout
	if not is_inside_tree():
		return
	var actors: Array[Node] = []
	for suit in _suits:
		if is_instance_valid(suit):
			var actor := suit.get_meta("toon_actor") as Node
			if actor != null:
				actors.append(actor)
	_remove_suits()
	for actor in actors:
		if not is_instance_valid(actor):
			continue
		if actor.has_method("set_expression"):
			actor.call("set_expression", "sad")
		if actor.has_method("play_emote"):
			actor.call("play_emote", 14)


func _puff(at: Vector3) -> void:
	var bits := CPUParticles3D.new()
	bits.name = "SuitDust"
	bits.position = at
	bits.amount = 28
	bits.lifetime = 0.7
	bits.one_shot = true
	bits.explosiveness = 0.85
	bits.emitting = true
	bits.direction = Vector3(0, 1, 0)
	bits.spread = 60.0
	bits.initial_velocity_min = 1.0
	bits.initial_velocity_max = 3.0
	bits.gravity = Vector3(0, -2.0, 0)
	bits.scale_amount_min = 0.35
	bits.scale_amount_max = 0.8
	var mesh := SphereMesh.new()
	mesh.radius = 0.18
	mesh.height = 0.36
	bits.mesh = mesh
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.85, 0.85, 0.82, 0.7)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bits.material_override = paint
	var host := _boss.get_parent() if _boss != null else self
	host.add_child(bits)
	var timer := get_tree().create_timer(1.0)
	timer.timeout.connect(bits.queue_free)


func _tick_gears(delta: float) -> void:
	if _gear_time > 0.0 and _gear_mesh != null and _vp != null:
		_gear_birth += delta
		while _gear_birth >= 0.005 and _gears.size() < 200:
			_gear_birth -= 0.005
			_birth_gear()
		_gear_time = maxf(_gear_time - delta, 0.0)
	if _gears.is_empty():
		return
	var kept: Array[Dictionary] = []
	var sink := Vector3(0, -79, 0)
	for item in _gears:
		var gear := item
		var body := gear["body"] as Node3D
		if body == null or not is_instance_valid(body):
			continue
		var age := float(gear["age"]) + delta
		if age >= 1.0:
			body.queue_free()
			continue
		var pos: Vector3 = gear["pos"]
		var vel: Vector3 = gear["vel"]
		var toward := sink - pos
		var dist := toward.length()
		if dist < 50.0 and dist > 0.05:
			vel += toward / dist * (15.9701 / (dist * dist)) * delta
		vel += Vector3(0, 0, 10.0) * delta
		pos += vel * delta
		gear["age"] = age
		gear["pos"] = pos
		gear["vel"] = vel
		body.position = pos
		body.scale = Vector3.ONE * lerpf(0.15, 0.3, age)
		kept.append(gear)
	_gears = kept


func _birth_gear() -> void:
	var root := _vp.get_node_or_null("GearShower") as Node3D
	if root == null:
		root = Node3D.new()
		root.name = "GearShower"
		root.position = Vector3(0, 4.6, 0)
		_vp.add_child(root)
	var body := MeshInstance3D.new()
	body.mesh = _gear_mesh
	root.add_child(body)
	var dir := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))
	if dir.length() < 0.001:
		dir = Vector3(0, 1, 0)
	dir = dir.normalized()
	body.position = dir
	body.scale = Vector3.ONE * 0.15
	_gears.append({"body": body, "pos": dir, "vel": dir * 5.0, "age": 0.0})


func _voice(text: String) -> void:
	# Avatar.playDialogueForString. "!" is an exclamation, "?" a question.
	# Length picks grunt, murmur, or the long statement. Exclamation uses the statement clip.
	var file := "Boss_COG_VO_statement.ogg"
	var lower := text.to_lower()
	if lower.contains("!"):
		file = "Boss_COG_VO_statement.ogg"
	elif lower.contains("?"):
		file = "Boss_COG_VO_question.ogg"
	elif text.length() <= 6:
		file = "Boss_COG_VO_grunt.ogg"
	elif text.length() <= 12:
		file = "Boss_COG_VO_murmur.ogg"
	sfx(file)


func _drop_into(next: String) -> void:
	# makeEndOfBattleMovie. One missing side starts a step lower.
	_drop_next = next
	_cage_i = (1 if _solo() else 0) if next == "roll" else (3 if _solo() else 2)
	_movie = "drop"
	_t = 0.0
	_said = ""
	_drop_spoke = false
	_drop_sound = false
	if _vp != null:
		_vp.visible = false
	_set_cage(_cage_i)
	_aim_cage()


func _lower_cage() -> void:
	if _cage == null or _cage_i < 0 or _cage_i + 1 >= _CAGE_Z.size():
		return
	var u := clampf((_t - 0.5) / 1.0, 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u)
	_cage.position.z = lerpf(_CAGE_Z[_cage_i], _CAGE_Z[_cage_i + 1], u)
	_aim_cage()


func _finish_drop() -> void:
	_cage_i += 1
	_set_cage(_cage_i)
	if _vp != null:
		_vp.visible = true
	if _drop_next == "roll":
		_begin_roll()
	else:
		_begin_prepare3()


func _begin_roll() -> void:
	_movie = "roll"
	_t = 0.0
	_finish_as = "roll"
	_roll = _roll_path()
	_roll_at = 0
	_roll_turning = false
	# The first rollBossToPoint is passed fromHpr None, so that leg is already aimed.
	# geom.setH(180) stays on for the whole roll, then returns to 0.
	_roll_back = true
	_roll_faced = 0
	if _vp != null and _roll.size() >= 2:
		_vp.position = _roll[0]
		_face_h(_segment_h(_roll[0], _roll[1]))
		_stick_floor()
	_spawn_barrels()
	# enterRollToBattleTwo: collisionsOff, releaseToons, then collisionsOn
	# after half a second. The toon runs the ramp while he rolls.
	_set_collisions(false)
	_collide_back = 0.5
	_release_when_solid = true


func _begin_prepare3() -> void:
	_movie = "prepare3"
	_pages = _pending_pages
	_page = 0
	_t = 0.0
	_finish_as = "prepare3"
	_set_cage(4)
	pose("neutral")
	_stand(Vector3(0, 60, 18), 180.0)
	_say(_pages[0] if _pages.size() > 0 else "")
	if _boss != null and _boss.has_method("show_pages"):
		_boss.call("show_pages")


func _aim_cage() -> void:
	# setPosHpr(cage, 0, -50, 0, 0, 0, 0). The cage node is scaled, so the
	# offset has to be in its own space or the lens ends up in the bars.
	var camera := _camera()
	if camera == null or _cage == null:
		return
	camera.current = true
	camera.fov = 60.0
	camera.global_position = _cage.to_global(Vector3(0, -50, 0))
	var focus := _cage.to_global(Vector3(0, 0, 2))
	if camera.global_position.distance_squared_to(focus) > 0.04:
		camera.look_at(focus, Vector3.UP)


func _aim_prepare() -> void:
	# setPosHpr(cage, 0, -17, 3.3, 0, 0, 0). Heading 0 looks back at the cage.
	var camera := _camera()
	if camera == null or _cage == null:
		return
	camera.current = true
	camera.fov = 60.0
	camera.global_position = _cage.to_global(Vector3(0, -17, 3.3))
	var focus := _cage.to_global(Vector3(0, 0, 2))
	if camera.global_position.distance_squared_to(focus) > 0.04:
		camera.look_at(focus, Vector3.UP)


func seat_cage(index: int) -> void:
	_cage_i = index
	_ensure_cast()
	_set_cage(index)


func park_for_battle(the_round: int) -> void:
	_ensure_cast()
	if _vp == null:
		return
	close_cog_doors()
	if the_round >= 2:
		_stand(Vector3(0, 60, 18), -90.0)
	else:
		_stand(Vector3(0, -35, 0), -90.0)


func _solo() -> bool:
	return _party().size() < 2


func _remember_exp() -> void:
	var loadout := ToonLoadout.for_selected()
	if loadout == null:
		return
	_exp_before.clear()
	for track in ToonLoadout.TRACK_COUNT:
		_exp_before[track] = loadout.experience_of(track)


func _show_gag_reward() -> void:
	# doToonVictory. Each Toon who earned points gets the camera, then the next one.
	if _win != null:
		_win.stop()
	_exp_frozen = true
	var loadout := ToonLoadout.for_selected()
	if loadout == null or _boss == null or not _boss.has_method("play_gag_reward"):
		_open_thanks()
		return
	for person in _party():
		var pack := _reward_for(person)
		if not bool(pack.get("any", false)) and not _local_person(person):
			continue
		var earned: Dictionary = pack["earned"]
		_reward_focus = person
		_reward_side = randf() < 0.5
		_reward_cam = true
		var actor := _actor_of(person)
		if actor != null and actor.has_method("play_emote"):
			actor.call("play_emote", 6)
		if _local_person(person):
			await _boss.play_gag_reward(loadout, _exp_before, earned)
		else:
			await _boss.play_gag_reward(loadout, pack["before"], earned, _person_name(person), false)
		if not is_inside_tree():
			return
	_reward_cam = false
	_reward_focus = null
	await _SUMMARY.present()
	_open_thanks()


func _shade_bank(bank: Dictionary) -> void:
	# Street suits blend on the pose shader. The VP mesh arrives as a plain material.
	if _poser == null:
		return
	for item in bank.get("clips", []):
		if not (item is Dictionary):
			continue
		var record: Dictionary = item
		var instance := record.get("instance") as MeshInstance3D
		if instance == null:
			continue
		if _vp_tread_part(instance.name):
			continue
		var overrides: Array = record.get("overrides", [])
		for index in overrides.size():
			var source: Variant = overrides[index]
			if source is BaseMaterial3D:
				# His light bulb and coil are see-through. The pose shader would box them
				# in. The pupils stay on it, cut to shape, or they sink into the eyes.
				var see_through: bool = (source as BaseMaterial3D).transparency in [BaseMaterial3D.TRANSPARENCY_ALPHA, BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS]
				var pupil: bool = instance.get_parent() != null and String(instance.get_parent().name).begins_with("eye_")
				if see_through and not pupil:
					continue
				var shaded: Material = _poser._shade_material(source)
				if see_through:
					(shaded as ShaderMaterial).set_shader_parameter("cutout", 0.5)
				overrides[index] = shaded
				instance.set_surface_override_material(index, shaded)
		record["overrides"] = overrides


func _clear_playground_disguise() -> void:
	if _boss == null:
		return
	var host := _boss.get_parent()
	if host == null:
		return
	var toon := host.get_node_or_null("PlaygroundToon")
	if toon != null and toon.has_method("clear_disguise"):
		toon.call("clear_disguise")


func _hold(holding: bool) -> void:
	if _boss == null:
		return
	var host := _boss.get_parent()
	for node_name in ["PlaygroundToon", "Player"]:
		var toon := host.get_node_or_null(node_name) if host != null else null
		if toon == null or not toon.has_method("hold_for_race"):
			continue
		toon.call("hold_for_race", holding)
		# The battle dance leaves the walk locked on the last victory frame.
		if not holding and toon.has_method("battle_actor"):
			var actor: Variant = toon.call("battle_actor")
			if actor != null and (actor as Object).has_method("release_held_pose"):
				actor.call("release_held_pose")


func _world(panda: Vector3) -> Vector3:
	if _marker == null:
		return panda
	_marker.position = panda
	return _marker.global_position


func _camera() -> Camera3D:
	if _boss == null:
		return null
	var host := _boss.get_parent()
	if host == null:
		return null
	var toon := host.get_node_or_null("ToonCamera") as Camera3D
	if toon != null:
		return toon
	return host.find_child("Camera", true, false) as Camera3D


func _begin_epilogue() -> void:
	if _dancing or _epilogue:
		return
	_dancing = true
	if _vp != null:
		_vp.visible = false
	_ring_toons()
	_victory_dance()
	# doToonVictory opens on the first toon. Nothing else aims this shot.
	_reward_focus = null
	_reward_side = false
	_reward_cam = true
	_t = 0.0
	_movie = "dance"
	_finish_as = "victory"


func _open_thanks() -> void:
	if _epilogue:
		return
	_epilogue = true
	if _win != null:
		_win.stop()
	_open_cage()
	music("epilogue")
	_use_hq_fov()
	_finish_as = "victory"
	var camera := _camera()
	if camera != null:
		# enterEpilogue. Panda (-24, 52, 27.5), looking at the cage.
		camera.global_position = _world(Vector3(-24.0, 52.0, 27.5))
		var focus := _world(Vector3(0.0, 78.0, 22.0))
		if camera.global_position.distance_squared_to(focus) > 0.04:
			camera.look_at(focus, Vector3.UP)


func _victory_dance() -> void:
	# MovieToonVictory. The gag points already came from the cog fights.
	var path := "res://assets/audio/sfx/ENC_Win.mp3"
	if ToonAudio.present(path):
		var stream := load(path) as AudioStream
		if stream != null:
			if _win == null:
				_win = AudioStreamPlayer.new()
				_win.name = "VpWin"
				add_child(_win)
			_win.stream = stream
			_win.play()
	for person in _party():
		if person.has_method("play_emote"):
			person.call("play_emote", 6)


func _show_frolic() -> void:
	# After the goodbye he is back at the battle spot and the Toons can walk.
	if _vp == null:
		return
	_vp.visible = true
	pose("neutral")
	_hide_shadow()
	_use_hq_fov()
	_stand(Vector3(0, -35, 0), -90.0)


func _ride_elevator() -> void:
	# enterElevator leaves him at the first battle spot. The ride films the car.
	_stand(Vector3(0, -35, 0), -90.0)
	if _suits.is_empty():
		_wear_suits()
	_seat_toons()
	if _t >= _RIDE and _door_goal < 0.5:
		_door_goal = 1.0
	var height := 8.0 if _t >= _RIDE else _ride_bob(_t)
	var camera := _camera()
	var car := _elevator_car()
	if camera == null or car == null:
		return
	# DistributedBossCog.enterElevator: local (0, 30, z), heading 180.
	# The entrance is scaled, so this has to be the car's own space.
	camera.current = true
	camera.global_position = car.to_global(Vector3(0, 30, height))
	var focus := car.to_global(Vector3(0, 0, height))
	if camera.global_position.distance_squared_to(focus) > 0.04:
		camera.look_at(focus, Vector3.UP)


func _ride_bob(time: float) -> float:
	# getRideElevatorInterval, played twice. The camera dips, then rises.
	var u := fposmod(time, 4.0)
	if u < 0.5:
		return 8.0
	if u < 1.0:
		return lerpf(8.0, 7.8, (u - 0.5) / 0.5)
	if u < 1.5:
		return lerpf(7.8, 8.0, (u - 1.0) / 0.5)
	if u < 2.5:
		return 8.0
	if u < 3.0:
		return lerpf(8.0, 8.2, (u - 2.5) / 0.5)
	return lerpf(8.2, 8.0, (u - 3.0) / 1.0)


func _seat_toons() -> void:
	var seats: Array[Vector3] = [
		Vector3(-2.5, 9, 0.1), Vector3(2.5, 9, 0.1),
		Vector3(-8.0, 9, 0.1), Vector3(8.0, 9, 0.1),
		Vector3(-2.5, 4, 0.1), Vector3(2.5, 4, 0.1),
		Vector3(-8.0, 4, 0.1), Vector3(8.0, 4, 0.1),
	]
	_place_party(seats)


func _step_out() -> void:
	var spots: Array[Vector3] = [
		Vector3(-4.6, -5.2, 0.1), Vector3(4.6, -5.2, 0.1),
		Vector3(-1.6, -6.2, 0.1), Vector3(1.6, -6.2, 0.1),
	]
	_place_party(spots)


func _place_party(spots: Array[Vector3]) -> void:
	var people := _party()
	var heading := _segment_h(Vector3.ZERO, _car_step())
	for index in people.size():
		var person := people[index]
		var spot: Vector3 = spots[mini(index, spots.size() - 1)]
		var panda := _car_point(spot)
		_stand_person(person, panda, heading, _movie == "intro")
		# A worn suit only moves when it is told to, so it stood frozen for the whole ride.
		if _suit_for(person) != null:
			_pose_person(person, get_process_delta_time(), false, false)


func _stick_toon_on_floor(at: Vector3, suited: bool, person: Node3D = null) -> Vector3:
	# stickToonsToFloor. The mopath Z is close; the ramp collision is the truth.
	var world: World3D = null
	if _vp != null:
		world = _vp.get_world_3d()
	elif _geom != null:
		world = _geom.get_world_3d()
	if world == null:
		return at
	var query := PhysicsRayQueryParameters3D.create(at + Vector3(0, 32, 0), at + Vector3(0, -48, 0))
	query.collision_mask = 1
	if person is CollisionObject3D:
		query.exclude = [(person as CollisionObject3D).get_rid()]
	var hit := world.direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return at
	var foot := hit["position"] as Vector3
	var normal := (hit["normal"] as Vector3).normalized()
	var lift := 1.45 if suited else 0.28
	return foot + normal * lift


func _snap_suit(anchor: Node3D, ahead: Vector3, aim: bool = true) -> void:
	var suit := _suit_for(anchor)
	if suit == null:
		return
	var rides_body := suit.get_parent() == anchor
	if not rides_body:
		suit.global_position = anchor.global_position
	if not aim:
		return
	if rides_body:
		return
	if suit.global_position.distance_squared_to(ahead) > 0.04:
		suit.look_at(ahead, Vector3.UP)


func _suit_for(anchor: Node3D) -> Node3D:
	for suit in _suits:
		if is_instance_valid(suit) and suit.get_meta("toon_anchor") == anchor:
			return suit
	return null


func _wear_suits() -> void:
	# putToonInCogSuit. A finished Sellbot suit is the one they are climbing.
	# Anything short of that is a rental Cold Caller. The level is still theirs.
	for person in _party():
		_wear_one(person, _suit_spec(person))


func _suit_spec(anchor: Node3D) -> Dictionary:
	var cog_type := 0
	var level := 1
	if _is_local(anchor):
		var progress := DisguisePage.suit_progress(3)
		level = int(progress.get("level", 0)) + 1
		if DisguisePage.suit_complete(3):
			cog_type = int(progress.get("type", 0))
	else:
		var actor := _actor_of(anchor)
		var peer := int(actor.get_meta("peer")) if actor != null and actor.has_meta("peer") else 0
		var state := ToonNet.latest("toon:%d" % peer)
		if state.has("suit_level"):
			level = int(state.get("suit_level", 0)) + 1
			if bool(state.get("suit_ready", false)):
				cog_type = int(state.get("suit_type", 0))
	var spec: Dictionary = (_DOOBERS[clampi(cog_type, 0, _DOOBERS.size() - 1)] as Dictionary).duplicate()
	spec["level"] = maxi(level, 1)
	return spec


## Every player picks their own. Another player's choice comes with their Toon.
func _wants_cog_head(anchor: Node3D) -> bool:
	if _is_local(anchor):
		return DisguisePage.cog_head()
	var actor := _actor_of(anchor)
	if actor == null or not actor.has_meta("peer"):
		return false
	return bool(ToonNet.latest("toon:%d" % int(actor.get_meta("peer"))).get("cog_head", false))


func _is_local(anchor: Node3D) -> bool:
	if anchor.name == "Player":
		return true
	return anchor.get_parent() != null and anchor.get_parent().name == "Player"


func _wear_one(anchor: Node3D, spec: Dictionary) -> void:
	if _suit_for(anchor) != null:
		return
	var actor := _actor_of(anchor)
	if actor == null:
		return
	var suit := StreetCog.new()
	suit.name = "CogSuit"
	anchor.add_child(suit)
	suit.position = Vector3.ZERO
	suit.rotation = Vector3.ZERO
	suit.present({
		"code": spec["code"],
		"name": spec["name"],
		"dept": String(spec.get("dept", "s")),
		"body": spec["body"],
		"height": spec["height"],
		"level": int(spec["level"]),
		"hp": 1,
		"max": 1,
	}, {})
	var joint := suit.find_child("joint_head", true, false) as Node3D
	var head := actor.find_child("head_look", true, false) as Node3D
	var neck := head.get_parent() as Node3D if head != null else null
	if joint == null or head == null or neck == null:
		suit.queue_free()
		return
	_WORN_HEAD.clear(suit, joint)
	head.reparent(joint)
	# The suit root already turns panda Z-up into Godot Y-up, the same way the
	# cog head sits on this joint. Another upright basis points the face down.
	var scale := actor.transform.basis.get_scale().x
	if scale < 0.01:
		scale = 1.0
	head.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * scale), Vector3(0.0, 0.0, 0.2))
	for child in actor.get_children():
		if child.name == "1000" or child.name == "500" or child.name == "250" or child.name == "0":
			child.visible = false
	# putOnSuit hides the geom. The walk pose must not turn that body back on.
	if actor is ToonActor:
		(actor as ToonActor).wear_disguise()
	suit.set_meta("disguise", true)
	suit.set_meta("toon_anchor", anchor)
	suit.set_meta("toon_actor", actor)
	suit.set_meta("toon_head", head)
	suit.set_meta("toon_neck", neck)
	_WORN_HEAD.wear(suit, _wants_cog_head(anchor))
	_suits.append(suit)
	var board := _tags()
	if board != null and board.has_method("dress_suit"):
		var toon_name := ToonActor.name_of(actor)
		var card := "%s\n%s\nLevel %d" % [toon_name, String(spec["name"]), int(spec["level"])]
		board.call("dress_suit", actor, card, float(spec["height"]) + 1.3, joint)


func _remove_suits() -> void:
	for suit in _suits:
		if not is_instance_valid(suit):
			continue
		_WORN_HEAD.wear(suit, false)
		var head := suit.get_meta("toon_head") as Node3D
		var neck := suit.get_meta("toon_neck") as Node3D
		var actor := suit.get_meta("toon_actor") as Node3D
		if head != null and is_instance_valid(head) and neck != null and is_instance_valid(neck):
			head.reparent(neck)
			head.transform = Transform3D.IDENTITY
		if actor != null and is_instance_valid(actor):
			if actor is ToonActor:
				(actor as ToonActor).drop_disguise()
			else:
				for child in actor.get_children():
					if child.name == "1000" or child.name == "500" or child.name == "250" or child.name == "0":
						child.visible = true
			var board := _tags()
			if board != null and board.has_method("undress_suit"):
				board.call("undress_suit", actor)
		suit.queue_free()
	_suits.clear()


func _actor_of(anchor: Node3D) -> Node3D:
	if anchor.find_child("head_look", true, false) != null and anchor.get_node_or_null("1000") != null:
		return anchor
	for child in anchor.get_children():
		if child is Node3D and (child as Node3D).find_child("head_look", true, false) != null:
			return child
	return null


func _tags() -> Node:
	if _boss == null:
		return null
	var host := _boss.get_parent()
	if host == null:
		return null
	return host.find_child("Nametags", true, false)


func _party() -> Array[Node3D]:
	var people: Array[Node3D] = []
	if _boss == null:
		return people
	var host := _boss.get_parent()
	if host == null:
		return people
	for node_name in ["Player", "PlaygroundToon"]:
		var body := host.get_node_or_null(node_name) as Node3D
		if body != null and not people.has(body):
			people.append(body)
	for node in _TRIPS.others(host):
		if node == _toon or people.has(node):
			continue
		if not node.has_meta("peer"):
			continue
		if node is Node3D:
			people.append(node)
	return people


func _stick_floor() -> void:
	# stickBossToFloor. Rays ten units ahead, under him, and ten units behind.
	if _vp == null:
		return
	# The floor rays sit on the boss node, ten units along panda +Y.
	var forward := _vp.global_transform.basis.y
	forward.y = 0.0
	if forward.length() < 0.001:
		forward = Vector3(0, 0, -1)
	forward = forward.normalized()
	var front_hit: Variant = _floor_at(_vp.global_position + forward * 10.0)
	var middle_hit: Variant = _floor_at(_vp.global_position)
	var back_hit: Variant = _floor_at(_vp.global_position - forward * 10.0)
	if middle_hit == null:
		return
	var middle := middle_hit as Vector3
	var center := middle
	var tilt := 0.0
	if front_hit != null and back_hit != null:
		var front := front_hit as Vector3
		var back := back_hit as Vector3
		var average := (front + back) * 0.5
		if average.y > middle.y:
			center = average
		# He stays level until his middle is over the edge, and then tips all the way
		# onto the slope. Of his two halves, the steeper one decides how far.
		if front.y > middle.y + 0.01 or back.y > middle.y + 0.01:
			if absf(back.y - center.y) < absf(front.y - center.y):
				tilt = atan2(front.y - center.y, 10.0)
			else:
				tilt = atan2(center.y - back.y, 10.0)
	_set_world_y(center.y)
	# A turn about X lifts his front, which is his own +Y.
	_vp.rotation = Vector3(tilt, 0.0, _vp.rotation.z)


func _floor_at(at: Vector3, ignore: RID = RID()) -> Variant:
	var world: World3D = null
	if _vp != null:
		world = _vp.get_world_3d()
	elif _geom != null:
		world = _geom.get_world_3d()
	if world == null:
		return null
	var query := PhysicsRayQueryParameters3D.create(at + Vector3(0, 8, 0), at + Vector3(0, -20, 0))
	query.collision_mask = 1
	if ignore.is_valid():
		query.exclude = [ignore]
	var hit := world.direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	return hit["position"] as Vector3


func _set_world_y(height: float) -> void:
	if _vp == null:
		return
	var before := _vp.global_position.y
	_vp.position.z += 1.0
	var rise := _vp.global_position.y - before
	_vp.position.z -= 1.0
	if absf(rise) < 0.001:
		return
	_vp.position.z += (height - _vp.global_position.y) / rise


func touched_cage() -> void:
	_got_pies = true
	_throw_advice = 30.0
	var line := _cage_line(randi_range(10, 12))
	_boss_say(line, 6.0)
	_cage_chat = 15.0


func threw_pie() -> void:
	_threw = true


func out_of_pies() -> void:
	_boss_say("You need to get more pies!", 6.0)
	_pie_advice = 20.0


func _pie_lines(delta: float) -> void:
	if _boss == null or not _boss.has_method("phase") or String(_boss.call("phase")) != "pies":
		return
	if not _got_pies:
		_pie_advice -= delta
		if _pie_advice <= 0.0:
			_pie_advice = 30.0
			_boss_say("Jump up to touch the cage to get pies.", 6.0)
	elif not _threw and _throw_advice >= 0.0:
		_throw_advice -= delta
		if _throw_advice <= 0.0:
			_throw_advice = -1.0
			_boss_say(Keybinds.words("Press the Delete key to throw pies!"), 6.0)
	_cage_chat -= delta
	if _cage_chat > 0.0:
		return
	_cage_chat = 15.0
	var index := randi_range(20, 21)
	if _got_pies:
		if _advice_at <= 106:
			index = _advice_at
			_advice_at += 1
		elif randf() < 0.2:
			index = randi_range(100, 106)
		else:
			return
	_boss_say(_cage_line(index), 6.0)


func _cage_line(index: int) -> String:
	var lines := {
		10: "Nice jump, %(toon)s.  Here are some pies!",
		11: "Hi, %(toon)s!  Have some pies!",
		12: "Hey there, %(toon)s!  You've got some pies now!",
		20: "Hey, %(toon)s!  Jump up to my cage and get some pies to throw!",
		21: "Hi, %(toon)s!  Use the Ctrl key to jump up and touch my cage!",
		100: "Press the Delete key to throw a pie.",
		101: "The blue power meter shows how high your pie will go.",
		102: "First try to lob a pie inside his undercarriage to gum up his works.",
		103: "Wait for the door to open, and throw a pie straight inside.",
		104: "When he's dizzy, hit him in the face or chest to knock him back!",
		105: "You'll know you've got a good hit when you see the splat in color.",
		106: "If you hit a Toon with a pie, it gives that Toon a Laff point!",
	}
	var text := String(lines.get(index, ""))
	return Keybinds.words(text).replace("%(toon)s", _toon_name_here())


func _toon_name_here() -> String:
	var people := _party()
	if people.is_empty() or _boss == null:
		return "Toon"
	var host := _boss.get_parent()
	var body := host.get_node_or_null("PlaygroundToon") if host != null else null
	if body != null and body.has_method("battle_name"):
		return String(body.call("battle_name"))
	return "Toon"


func _boss_say(text: String, seconds: float) -> void:
	if text == "" or _toon == null:
		return
	_toon.set_meta("nametag_scale", 1.0)
	_toon.set_meta("chat_line", text)
	_toon.set_meta("chat_kind", "toon")
	_toon.set_meta("chat_until", Time.get_ticks_msec() + int(seconds * 1000.0))
	ToonSpeech.npc(_toon, text)


func _ring_toons() -> void:
	# DistributedSellbotBoss.__arrangeToonsAroundCage. Radius 15, facing the cage.
	if _cage == null or _boss == null:
		return
	var host := _boss.get_parent()
	if host == null:
		return
	var people: Array[Node3D] = []
	for node_name in ["Player", "PlaygroundToon"]:
		var body := host.get_node_or_null(node_name) as Node3D
		if body != null and not people.has(body):
			people.append(body)
	for node in _TRIPS.others(host):
		if node == _toon or people.has(node):
			continue
		if not node.has_meta("peer"):
			continue
		if node is Node3D:
			people.append(node)
	var count := people.size()
	if count == 0:
		return
	var center := float(count - 1) / 2.0
	var around := _cage.global_position
	for index in count:
		var person := people[index]
		var angle := deg_to_rad(270.0 - 15.0 * (float(index) - center))
		# Panda's Y runs along -Z here. Without that they stood behind the cage, in the wall.
		var stand := around + Vector3(cos(angle) * 15.0, 0.0, -sin(angle) * 15.0)
		stand.y = _world(Vector3(0.0, 0.0, 18.0)).y
		person.global_position = stand
		if person.name == &"Player":
			var walker := host.get_node_or_null("PlaygroundToon")
			if walker != null and walker.has_method("face_point"):
				walker.call("face_point", around)
				continue
		if person.global_position.distance_squared_to(around) > 0.25:
			person.look_at(Vector3(around.x, person.global_position.y, around.z), Vector3.UP)


func _elevator_car() -> Node3D:
	if _geom == null:
		return null
	var entrance := _geom.find_child("elevatorEntrance", true, false) as Node3D
	if entrance == null:
		return null
	var door := entrance.find_child("left-door", true, false) as Node3D
	if door != null and door.get_parent() is Node3D:
		return door.get_parent() as Node3D
	return entrance


func _car_point(local_point: Vector3) -> Vector3:
	# BigElevatorPoints and ElevatorOutPoints are in the car's local space.
	var car := _elevator_car()
	if car == null or _geom == null:
		return _elevator_spot() + local_point
	return _geom.to_local(car.to_global(local_point))


func _car_step() -> Vector3:
	# Heading 180 looks back along the car's local -Y, one unit.
	var car := _elevator_car()
	if car == null or _geom == null:
		return Vector3(0, -1, 0)
	var here := _geom.to_local(car.global_position)
	var there := _geom.to_local(car.to_global(Vector3(0, -1, 0)))
	var step := there - here
	if step.length_squared() < 0.0001:
		return Vector3(0, -1, 0)
	return step.normalized()


func _elevator_spot() -> Vector3:
	if _geom == null:
		return Vector3(0, -35, 0)
	var entrance := _geom.find_child("elevatorEntrance", true, false) as Node3D
	if entrance == null:
		return Vector3(0, -35, 0)
	return _geom.to_local(entrance.global_position)


func _sos_style(npc_id: int) -> ToonStyle:
	if npc_id == 0:
		return null
	if _sos_dna.is_empty():
		var path := "res://scenes/shticker/sos_dna.json"
		if FileAccess.file_exists(path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if parsed is Dictionary:
				_sos_dna = parsed
	var dna: Variant = _sos_dna.get(str(npc_id), [])
	if typeof(dna) != TYPE_ARRAY or (dna as Array).size() < 14:
		return null
	var row: Array = dna
	var style := ToonStyle.new()
	style.head = String(row[0])
	style.torso = String(row[1])
	style.legs = String(row[2])
	style.gender = String(row[3])
	style.arm_color = int(row[4])
	style.glove_color = int(row[5])
	style.leg_color = int(row[6])
	style.head_color = int(row[7])
	style.top_tex = int(row[8])
	style.top_color = int(row[9])
	style.bot_tex = int(row[12])
	style.bot_color = int(row[13])
	return style


func music(which: String) -> void:
	# The room also starts encntr_suit_winning_indoor. That is this score's
	# promotion and pie theme, so leaving it up plays the fight twice.
	_hold_place_music()
	var file := ""
	match which:
		"elevator":
			file = "tt_elevator.ogg"
		"battle", "battle1":
			file = "encntr_general_bg.ogg"
		"promotion", "sting":
			file = "encntr_suit_winning_indoor.ogg"
		"between":
			file = "encntr_toon_winning.ogg"
		"battle2", "battle3":
			file = "encntr_suit_winning_indoor.ogg"
		"epilogue":
			file = "encntr_hall_of_fame.ogg"
	if file == "":
		return
	var path := "res://assets/cogs/bosses/audio/" + file
	if not ToonAudio.present(path):
		return
	var stream := load(path) as AudioStream
	if stream == null:
		return
	if _music == null:
		_music = AudioStreamPlayer.new()
		_music.name = "VpMusic"
		add_child(_music)
	if _music_key == which and _music.playing:
		return
	var copy := stream.duplicate() as AudioStream
	if copy != null:
		stream = copy
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = which != "sting"
	_music_key = which
	_music.stream = stream
	_music.volume_db = 0.0 if which == "sting" else -4.0
	_music.play()


func _hold_place_music() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var place := scene.get_node_or_null("NeighborhoodMusic") as AudioStreamPlayer
	if place == null:
		return
	place.set_meta("boss_held", true)
	place.stop()


func sfx(file: String) -> void:
	var path := "res://assets/cogs/bosses/audio/" + file
	if not ToonAudio.present(path):
		return
	var stream := load(path) as AudioStream
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _play_cue() -> void:
	if _cued or _cue == "":
		return
	var at := 0.9
	if _cue == "boom":
		at = 1.1
	elif _cue == "death":
		at = 1.2
	if _pose_time < at:
		return
	_cued = true
	if _cue == "rain":
		sfx("CHQ_VP_raining_gears.ogg")
		_gear_shower()
	elif _cue == "boom":
		sfx("ENC_cogfall_apart.ogg")
	elif _cue == "death":
		sfx("CHQ_VP_big_death.ogg")
	elif _cue == "swing":
		sfx("CHQ_VP_swipe.ogg")


func _gear_shower() -> void:
	# bossCogFrontAttack.ptf. Gears radiate from a sphere, drift back, and sink downward.
	if _vp == null:
		return
	_gear_time = 1.5
	_gear_birth = 0.0
	if _gear_mesh == null:
		var packed := load("res://assets/cogs/bosses/gear.glb") as PackedScene
		if packed == null:
			return
		var gear := packed.instantiate()
		var found := _first_mesh(gear)
		if found != null:
			_gear_mesh = found
		gear.free()


func _first_mesh(node: Node) -> Mesh:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		return (node as MeshInstance3D).mesh
	for child in node.get_children():
		var found := _first_mesh(child)
		if found != null:
			return found
	return null
