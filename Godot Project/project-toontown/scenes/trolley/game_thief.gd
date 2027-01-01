extends "res://scenes/trolley/trolley_minigame.gd"

## Cog Thief, from DistributedCogThiefGame, its AI, and CogThief. Cogs walk in to
## carry off four gag barrels, and a pie sends one back to its corner. The jar
## climbs from 3 to 20 while any barrel is left.
##
## The first rider's game decides what every Cog does and tells the others. A pie
## or a tackle shows at once on the screen where it happened, and then that rider
## reports it.

const _LENGTH := 60.0
const _TYPES: Array[String] = ["ds", "ac", "bc", "ms"]
const _FLOORS := {2000: "floor_TT", 1000: "floor_DD", 5000: "floor_DG", 4000: "floor_MM", 3000: "floor_BR", 9000: "floor_DL",
	# These two have no floor of their own. The garden has a wooden deck for the woods, and
	# the plain grass with dirt paths suits the farm.
	19000: "floor_DG", 7000: "floor_TT"}
const _SPEEDS := {2000: 6.0, 1000: 6.4, 5000: 6.8, 4000: 7.2, 3000: 7.6, 9000: 8.0}
const _COG_COUNTS: Array[int] = [5, 7, 9, 11]
const _PERFECT: Array[int] = [8, 6, 4, 2]
const _HOMES: Array[Vector2] = [
	Vector2(35, 18), Vector2(35, 0), Vector2(35, -18), Vector2(-35, 18), Vector2(-35, 0), Vector2(-35, -18),
	Vector2(0, 27), Vector2(0, -27), Vector2(35, 9), Vector2(-35, 9), Vector2(35, -9), Vector2(-35, -9),
]
const _EXITS: Array[Vector2] = [
	Vector2(-35, 28), Vector2(-14, 28), Vector2(14, 28), Vector2(35, 28), Vector2(35, 0),
	Vector2(35, -28), Vector2(-14, -28), Vector2(14, -28), Vector2(-35, -28), Vector2(-35, 0),
]
const _TOON_HOMES: Array[Vector2] = [Vector2(0, 16), Vector2(0, -16), Vector2(-16, 0), Vector2(16, 0)]
const _TANKS: Array[Vector2] = [Vector2(4.3, 4.0), Vector2(4.3, -4.0), Vector2(-4.3, 4.0), Vector2(-4.3, -4.0)]
const _STAGE := Vector2(25.0, 18.0)

const _NONE := 0
const _BARREL := 1
const _TOON := 2
const _RUN := 3
## Six seconds, and two more for the time a toon spends lying down.
const _AFTER_HIT := 8.0
const _AFTER_THEFT := 0.5
const _TOON_SPEED := 9.0
const _GRAB_REACH := 2.25
const _TACKLE_REACH := 2.5
const _PIE_REACH := 1.75
const _PIE_GAP := 1.0
const _SEES := 6.0
## A straight launch at 50, with a little over half of gravity.
const _FLY_LIFT := 50.0
const _FLY_PULL := 17.7
const _FLY_TIME := 5.65

## Slots in the lead rider's messages: a Cog each, then a barrel each, then the end.
const _TANK_SLOT := 11
const _END_SLOT := 15


class Thief:
	var node: StreetCog
	var home := Vector2.ZERO
	var at := Vector2.ZERO
	var speed := Vector2.ZERO
	var way := Vector2.DOWN
	var goal := 0
	var goal_id := 0
	var tank := -1
	var wait := 0.0
	## Goes up with every new goal, so an old message is not taken for a new one.
	var turn := 0
	var stale := -1
	var stale_for := 0.0
	## What is left to make up between this screen and the lead rider's.
	var drift := Vector2.ZERO


var _ground: Node3D
var _thieves: Array[Thief] = []
var _tanks: Array[Node3D] = []
var _tank_at: Array[Vector2] = []
var _stolen: Array[bool] = [false, false, false, false]
var _cog_speed := 6.0

var _at := Vector2.ZERO
## Up the screen. The stage's Y grows the other way from Godot's.
var _way := Vector2(0.0, 1.0)
var _home := Vector2.ZERO
var _air := -1.0
var _air_from := Vector2.ZERO
var _air_spin := 1.0
var _air_roll := 1.0
var _stand := Basis.IDENTITY
var _thuds := 0
var _my_shadow: Node3D
var _air_shadow: Node3D

var _pies: Array[Dictionary] = []
var _since_pie := 0.0
var _key_down := true

var _throws := 0
var _throw_word := 0
var _hits := 0
var _hit_word := 0
var _told := -1
var _rider_news: Array[Dictionary] = []
var _inbox: Array[int] = []
var _was_leading := false
var _lead_seen := false
var _recap := 0.0
var _recap_slot := 0
var _chase_news := 0.0

var _intro_clock := 0.0
var _time_up := -1.0
var _result_age := -1.0
var _result: Label


func _init() -> void:
	title = "Cog Thief"
	instructions = "Keep the Cogs from stealing our gag barrels! Press the Ctrl key to throw a pie. Use the arrow keys to move. Tip: you can move diagonally. Lose no barrels for a Perfect bonus!"
	duration = _LENGTH


func _build() -> void:
	_ground = _show("res://assets/minigames/cogthief.glb")
	var wanted := String(_FLOORS.get(int(_RIDE.hood), "floor_TT"))
	if _ground != null:
		# The file holds every playground's floor in the same spot.
		for floor_name: String in _FLOORS.values():
			var piece := _ground.find_child(floor_name, true, false) as Node3D
			if piece != null:
				piece.visible = floor_name == wanted
	_cog_speed = float(_SPEEDS.get(_RIDE.like_hood(), 6.0))
	for index in _TANKS.size():
		var tank := _spawn("res://assets/minigames/gag_tank.glb", _TANKS[index].x, _TANKS[index].y, 0.0, 0.25)
		if tank == null:
			tank = Node3D.new()
			add_child(tank)
		var spare := tank.find_child("gagMoneyFive" if index % 2 == 1 else "gagMoneyTen", true, false) as Node3D
		if spare != null:
			spare.visible = false
		_tanks.append(tank)
		_tank_at.append(_TANKS[index])
	_make_thieves()
	_home = _TOON_HOMES[party_index()]
	_at = _home
	_make_toon(_panda(_at.x, _at.y, 0.0))
	_toon.rotation_degrees.y = 0.0
	_my_shadow = _toon.find_child("drop_shadow", true, false) as Node3D
	_air_shadow = _soft_shadow(1.6)
	add_child(_air_shadow)
	_air_shadow.visible = false
	for _rider in party_size():
		_rider_news.append({"throws": 0, "hits": 0, "down": false})
	_camera.fov = 40.2
	_fly_in(0.0)
	_fill_screen()
	get_viewport().size_changed.connect(_fill_screen)
	_make_result()
	score = _shown(3)
	show_board("jar")
	var net := ToonNet.live()
	if net != null and party_size() > 1:
		net.state_changed.connect(_on_news)


func begin() -> void:
	_camera.position = _panda(0.0, 0.0, 55.0)
	_camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	super.begin()


func _process(delta: float) -> void:
	super._process(delta)
	if not playing and not _over:
		_fly_in(delta)
		_toon.set_locomotion(0.0, false, false, delta)
		_note_rider(delta)
		for thief in _thieves:
			thief.node._idle(delta)


func _play(delta: float) -> void:
	if _result_age >= 0.0:
		_show_result(delta)
		return
	_hear_riders()
	_hear_lead()
	if _result_age >= 0.0:
		return
	if _time_up >= 0.0:
		# The lead rider has the last word on what was saved.
		_time_up += delta
		if _leading() or _time_up > 1.5:
			_finish(_count_stolen(), _final_score())
		return
	if _leading():
		_lead(delta)
		if _result_age >= 0.0:
			return
	for index in _thieves.size():
		_walk(index, delta)
	_place_tanks()
	_move_toon(delta)
	_fly_pies(delta)
	_check_tackle()
	_tell()
	score = _shown(_beans(_LENGTH - duration))


## The minute ran out.
func _end() -> void:
	if _result_age >= 0.0 or _time_up >= 0.0:
		return
	_time_up = 0.0
	_hold_clock = true
	duration = 0.001


func _beans(lived: float) -> int:
	return int(17.0 * clampf(lived / _LENGTH, 0.0, 1.0) + 3.0 + 0.5)


## The jar already counts in the playground's bonus. The beans get it later, from the ride.
func _shown(beans: int) -> int:
	return int(lerpf(1.0, 1.5, _RIDE.difficulty()) * float(beans) + 0.5)


func _count_stolen() -> int:
	return _stolen.count(true)


func _final_score() -> int:
	var total := _beans(_LENGTH - duration)
	if _count_stolen() == 0:
		total += _PERFECT[party_size() - 1]
	return total


# --- the lead rider's Cogs ------------------------------------------------


func _make_thieves() -> void:
	# The clip was made for a Cog walking at 4.
	var walk := {"walk": {"fps": 24.0 * (_cog_speed / 4.0)}}
	var timing := {"a": walk, "b": walk, "c": walk}
	var count := _COG_COUNTS[party_size() - 1]
	var delays: Array = []
	for index in count:
		delays.append(float(index))
	shared_shuffle(delays)
	for index in count:
		var thief := Thief.new()
		thief.node = StreetCog.new()
		add_child(thief.node)
		thief.node.present(_suit_row(_TYPES[shared_int(_TYPES.size())]), timing)
		thief.node.set_process(false)
		thief.home = _HOMES[index]
		thief.at = thief.home
		thief.way = -thief.home.normalized()
		# One Cog sets out each second.
		thief.wait = maxf(float(delays[index]), 0.05)
		_thieves.append(thief)
		_seat_thief(thief)


## True on the first rider's screen. If that rider leaves, each screen carries on
## with its own Cogs.
func _leading() -> bool:
	if party_size() <= 1 or party_index() == 0:
		return true
	if _was_leading:
		return true
	var here := _remotes.actor_for(party_peer(0)) != null
	_lead_seen = _lead_seen or here
	if here or (not _lead_seen and _LENGTH - duration < 8.0):
		return false
	_was_leading = true
	for thief in _thieves:
		thief.stale = -1
		if thief.goal == _NONE:
			thief.wait = randf_range(1.0, 5.0)
	return true


func _lead(delta: float) -> void:
	_chase_news += delta
	_recap += delta
	var fresh := _chase_news >= 0.4
	if fresh:
		_chase_news = 0.0
	for index in _thieves.size():
		var thief := _thieves[index]
		if thief.goal == _NONE:
			thief.wait -= delta
			if thief.wait <= 0.0:
				_choose(index)
			continue
		if thief.goal == _TOON and _rider_at(thief.goal_id) == Vector2.INF:
			_choose(index)
		if thief.tank < 0:
			_reach_for_tank(index)
		elif thief.goal == _RUN and thief.at.distance_to(_EXITS[thief.goal_id]) < 0.05:
			_carry_off(index)
			if _result_age >= 0.0:
				return
		if fresh and thief.goal == _TOON:
			_send_thief(index)
	# Everything is said again now and then, in case a word was missed.
	if _recap >= 0.2:
		_recap = 0.0
		_recap_slot = (_recap_slot + 1) % (_thieves.size() + _tanks.size())
		if _recap_slot < _thieves.size():
			_send_thief(_recap_slot)
		else:
			_send_tank(_recap_slot - _thieves.size())


func _set_goal(index: int, goal: int, goal_id: int) -> void:
	var thief := _thieves[index]
	thief.goal = goal
	thief.goal_id = goal_id
	thief.speed = Vector2.ZERO
	thief.turn = (thief.turn + 1) & 15
	_send_thief(index)


## chooseSuitGoal. The nearest barrel nobody is after, or else a toon, and
## preferably one that no other Cog is chasing.
func _choose(index: int) -> void:
	var thief := _thieves[index]
	var best := -1
	var gap := 10000.0
	for tank in _tanks.size():
		if not _on_ground(tank) or _spoken_for(tank):
			continue
		var far := thief.at.distance_to(_TANKS[tank])
		if far < gap:
			gap = far
			best = tank
	if best >= 0:
		_set_goal(index, _BARREL, best)
		return
	var everyone: Array[int] = []
	var free: Array[int] = []
	for rider in party_size():
		if _rider_at(rider) == Vector2.INF:
			continue
		everyone.append(rider)
		var chased := false
		for other in _thieves:
			chased = chased or (other != thief and other.goal == _TOON and other.goal_id == rider)
		if not chased:
			free.append(rider)
	var pick: Array[int] = free if not free.is_empty() else everyone
	_set_goal(index, _TOON, pick[randi() % pick.size()] if not pick.is_empty() else party_index())


func _on_ground(tank: int) -> bool:
	return not _stolen[tank] and _holder(tank) < 0


func _holder(tank: int) -> int:
	for index in _thieves.size():
		if _thieves[index].tank == tank:
			return index
	return -1


func _spoken_for(tank: int) -> bool:
	for thief in _thieves:
		if thief.goal == _BARREL and thief.goal_id == tank:
			return true
	return false


## Any Cog that walks into a barrel takes it, whatever it came for. One that was after a barrel
## when it was stolen still follows it out to the edge, and comes back in from its corner.
func _reach_for_tank(index: int) -> void:
	var thief := _thieves[index]
	for tank in _tanks.size():
		if _holder(tank) >= 0 or thief.at.distance_to(_tank_at[tank]) > _GRAB_REACH:
			continue
		if _stolen[tank] and (thief.goal != _BARREL or thief.goal_id != tank):
			continue
		thief.tank = tank
		var best := 0
		for way in _EXITS.size():
			if thief.at.distance_to(_EXITS[way]) < thief.at.distance_to(_EXITS[best]):
				best = way
		_set_goal(index, _RUN, best)
		return


func _carry_off(index: int) -> void:
	var thief := _thieves[index]
	var tank := thief.tank
	_stolen[tank] = true
	_tank_at[tank] = _EXITS[thief.goal_id]
	thief.tank = -1
	thief.at = thief.home
	thief.wait = _AFTER_THEFT
	_send_tank(tank)
	_set_goal(index, _NONE, 0)
	if _count_stolen() == _tanks.size():
		_finish(_count_stolen(), _final_score())


# --- walking --------------------------------------------------------------


func _walk(index: int, delta: float) -> void:
	var thief := _thieves[index]
	thief.stale_for += delta
	var before := thief.at
	match thief.goal:
		_BARREL:
			_go_for_tank(thief, delta)
		_RUN:
			_step_to(thief, _EXITS[thief.goal_id], delta)
		_TOON:
			_chase(thief, delta)
	var moved := thief.at.distance_to(before) > 0.001 * delta * 60.0
	if thief.drift != Vector2.ZERO:
		var fix := thief.drift * minf(delta * 6.0, 1.0)
		thief.at += fix
		thief.drift -= fix
		if thief.drift.length() < 0.01:
			thief.drift = Vector2.ZERO
	_seat_thief(thief)
	if moved:
		thief.node._march(delta)
	else:
		thief.node._idle(delta)


## A carried barrel's place is counted from the Cog that has it, so in the original everyone else
## who wanted it gathers by the middle of the stage, watching it go.
func _go_for_tank(thief: Thief, delta: float) -> void:
	var holder := _holder(thief.goal_id)
	if holder < 0:
		_step_to(thief, _tank_at[thief.goal_id], delta)
		return
	_step_to(thief, Vector2(0.0, -1.0), delta)
	var gap := _thieves[holder].at - thief.at
	if gap.length() > 0.001:
		thief.way = gap.normalized()


func _step_to(thief: Thief, goal: Vector2, delta: float) -> void:
	var gap := goal - thief.at
	if gap.length() > 0.001:
		thief.way = gap.normalized()
	thief.at = thief.at.move_toward(goal, _cog_speed * delta)


## commonMove. Cogs after the same toon steer apart, so they come from all sides.
func _chase(thief: Thief, delta: float) -> void:
	var prey := _rider_at(thief.goal_id)
	if prey == Vector2.INF:
		return
	var gap := prey - thief.at
	if _rider_down(thief.goal_id):
		thief.speed = Vector2.ZERO
		if gap.length() > 0.1:
			thief.way = gap.normalized()
		return
	thief.at += thief.speed * delta
	var push := gap.limit_length(1.0)
	var near: Thief = null
	for other in _thieves:
		if other == thief or other.goal != _TOON or other.goal_id != thief.goal_id:
			continue
		var far := thief.at.distance_to(other.at)
		if far < _SEES and (near == null or far < thief.at.distance_to(near.at)):
			near = other
	if near != null:
		var ratio := clampf(thief.at.distance_to(near.at) / _SEES, 0.5, 0.75)
		push += (thief.at - near.at).normalized() * (1.0 - ratio)
	thief.speed = (thief.speed + push * delta * 60.0).limit_length(_cog_speed)
	if thief.speed.length() > 0.1:
		thief.way = thief.speed.normalized()


func _seat_thief(thief: Thief) -> void:
	thief.node.position = _panda(thief.at.x, thief.at.y, 0.0)
	thief.node.rotation_degrees.y = rad_to_deg(atan2(-thief.way.x, thief.way.y))


func _place_tanks() -> void:
	for tank in _tanks.size():
		var node := _tanks[tank]
		node.visible = not _stolen[tank]
		var holder := _holder(tank)
		if holder < 0:
			node.position = _panda(_tank_at[tank].x, _tank_at[tank].y, 0.0)
			node.rotation = Vector3.ZERO
			continue
		# Carried on the Cog's back.
		var suit := _thieves[holder].node
		node.position = suit.position + suit.transform.basis * Vector3(0.0, 1.5, 1.0)
		node.rotation.y = suit.rotation.y


func _rider_at(rider: int) -> Vector2:
	if rider == party_index():
		return _at
	if _remotes == null or rider >= party_size():
		return Vector2.INF
	var actor := _remotes.actor_for(party_peer(rider))
	return panda_of(actor) if actor != null else Vector2.INF


func _rider_down(rider: int) -> bool:
	if rider == party_index():
		return _air >= 0.0
	return rider < _rider_news.size() and bool(_rider_news[rider]["down"])


# --- hits -----------------------------------------------------------------


## A pie, or a toon the Cog ran into. Either way it goes home and drops its barrel.
func _hit_thief(index: int, tackled: bool) -> void:
	var thief := _thieves[index]
	if thief.goal == _NONE:
		return
	var spot := _panda(thief.at.x, thief.at.y, 3.0)
	if tackled:
		_kaboom(spot)
	else:
		_splat(spot)
	var tank := thief.tank
	if tank >= 0:
		_tank_at[tank] = thief.at
		thief.tank = -1
	thief.at = thief.home
	thief.way = -thief.home.normalized()
	thief.drift = Vector2.ZERO
	if _leading():
		thief.wait = _AFTER_HIT
		if tank >= 0:
			_send_tank(tank)
		_set_goal(index, _NONE, 0)
		return
	# Nothing said about this Cog before the lead rider hears of it still counts.
	thief.stale = thief.turn
	thief.stale_for = 0.0
	thief.goal = _NONE


func _report_hit(index: int, tackled: bool) -> void:
	_hits = (_hits + 1) & 15
	_hit_word = ((_hit_word << 5) | index | (int(tackled) << 4)) & 32767
	_hit_thief(index, tackled)


func _check_tackle() -> void:
	if _air >= 0.0:
		return
	for index in _thieves.size():
		var thief := _thieves[index]
		if thief.goal == _NONE or thief.at.distance_to(_at) > _TACKLE_REACH:
			continue
		_report_hit(index, true)
		_launch()
		return


# --- your toon ------------------------------------------------------------


func _move_toon(delta: float) -> void:
	_since_pie += delta
	if _air >= 0.0:
		_tumble(delta)
		return
	var wish := _stick()
	if wish.length() > 1.0:
		wish = wish.normalized()
	var moving := wish.length_squared() > 0.01
	if moving:
		_way = wish.normalized()
		_at = (_at + wish * _TOON_SPEED * delta).clamp(-_STAGE, _STAGE)
	_toon.position = _panda(_at.x, _at.y, 0.0)
	_toon.rotation_degrees.y = rad_to_deg(atan2(-_way.x, _way.y))
	var key := false
	if not (get_viewport().gui_get_focus_owner() is LineEdit):
		key = Keybinds.either("jump", KEY_CTRL)
	if key and not _key_down and _since_pie > _PIE_GAP:
		_since_pie = 0.0
		_throws = (_throws + 1) & 15
		var turn := posmod(int(round(_way.angle() / (PI / 8.0))), 16)
		_throw_word = turn | (_squash(_at.x) << 4) | (_squash(_at.y) << 15)
		_toss(_at, Vector2.from_angle(float(turn) * PI / 8.0), true)
	_key_down = key
	# The arm follows through if the toon is standing still.
	var after := 64.0 / 24.0 + _since_pie
	if not moving and _since_pie < 1.0 and after < _toon.action_length("throw"):
		_toon.pose_action("throw", after)
		return
	_toon.release_pose()
	_toon.set_locomotion(_TOON_SPEED if moving else 0.0, false, false, delta)


## showToonHitBySuit. Straight up past the camera, end over end, and down on the
## spot this rider started from.
func _launch() -> void:
	_air = 0.0
	_air_from = _at
	_air_spin = float(randi_range(1, 7)) * (1.0 if randi() % 2 == 0 else -1.0)
	_air_roll = float(randi_range(1, 2)) * (1.0 if randi() % 2 == 0 else -1.0)
	_toon.release_pose()
	_toon.set_locomotion(0.0, false, false, 0.0)
	_stand = _toon.basis
	_thuds = 0
	_sfx("MG_Tag_C")
	if _my_shadow != null:
		_my_shadow.visible = false
	_air_shadow.visible = true


func _tumble(delta: float) -> void:
	_air += delta
	if _air < _FLY_TIME:
		var u := _air / _FLY_TIME
		_at = _air_from.lerp(_home, u)
		var high := maxf(_FLY_LIFT * _air - 0.5 * _FLY_PULL * _air * _air, 0.0)
		var turn := Basis(Vector3.RIGHT, u * TAU * _air_roll) * Basis(Vector3.UP, u * TAU * _air_spin)
		var middle := Vector3(0.0, _toon.clamped_height() * 0.5, 0.0)
		_toon.basis = turn * _stand
		_toon.position = _panda(_at.x, _at.y, high) + middle - turn * middle
		_air_shadow.position = _panda(_at.x, _at.y, 0.06)
		if _thuds == 0 and u >= 2.0 / 3.0:
			_thuds = 1
			_sfx("MG_cannon_whizz")
		return
	_at = _home
	_toon.basis = _stand
	_toon.position = _panda(_at.x, _at.y, 0.0)
	if _thuds < 2:
		_thuds = 2
		_sfx("MG_cannon_hit_dirt")
		_air_shadow.visible = false
		if _my_shadow != null:
			_my_shadow.visible = true
	var lying := _air - _FLY_TIME
	if lying < _toon.action_length("slip-backward"):
		_toon.pose_action("slip-backward", lying)
		return
	_toon.release_pose()
	_air = -1.0


# --- pies -----------------------------------------------------------------


func _toss(from: Vector2, way: Vector2, mine: bool) -> void:
	_sfx("AA_pie_throw_only")
	var node := _prop("res://assets/minigames/tart.glb")
	if node == null:
		node = _ball(0.4, Color(0.95, 0.85, 0.6))
	add_child(node)
	node.scale *= 0.9
	var side := Vector2(way.y, -way.x)
	var at := from + side * 0.52 + way * 0.97
	_pies.append({"node": node, "at": at, "high": 2.24, "rise": 9.65, "way": way, "mine": mine, "hit": []})


func _fly_pies(delta: float) -> void:
	for pie in _pies:
		var before: Vector2 = pie["at"]
		var after := before + (pie["way"] as Vector2) * 60.0 * delta
		pie["at"] = after
		pie["rise"] = float(pie["rise"]) - 32.174 * delta
		pie["high"] = float(pie["high"]) + float(pie["rise"]) * delta
		var node := pie["node"] as Node3D
		node.position = _panda(after.x, after.y, float(pie["high"]))
		if not bool(pie["mine"]):
			continue
		# One pie can catch every Cog in its way.
		for index in _thieves.size():
			var thief := _thieves[index]
			if thief.goal == _NONE or index in (pie["hit"] as Array):
				continue
			var near := Geometry2D.get_closest_point_to_segment(thief.at, before, after)
			if near.distance_to(thief.at) <= _PIE_REACH and thief.at.distance_to(thief.home) > 0.01:
				(pie["hit"] as Array).append(index)
				_report_hit(index, false)
	for index in range(_pies.size() - 1, -1, -1):
		if float(_pies[index]["high"]) < -0.5:
			(_pies[index]["node"] as Node3D).queue_free()
			_pies.remove_at(index)


# --- messages -------------------------------------------------------------


func _squash(value: float) -> int:
	return clampi(int(round((value + 50.0) * 20.0)), 0, 2047)


func _spread(value: int) -> float:
	return float(value & 2047) / 20.0 - 50.0


func _send_thief(index: int) -> void:
	if party_size() <= 1 or party_index() != 0:
		return
	var thief := _thieves[index]
	ToonNet.note_minigame("line", index | (thief.goal << 4) | (thief.goal_id << 6) | ((thief.tank + 1) << 10) | (thief.turn << 13) | (_squash(thief.at.x) << 17) | (_squash(thief.at.y) << 28))


func _send_tank(tank: int) -> void:
	if party_size() <= 1 or party_index() != 0:
		return
	ToonNet.note_minigame("line", (_TANK_SLOT + tank) | (int(_stolen[tank]) << 4) | (_squash(_tank_at[tank].x) << 5) | (_squash(_tank_at[tank].y) << 16))


## Every message is kept as it lands. Several can arrive inside one frame.
func _on_news(channel: String) -> void:
	if party_index() == 0 or channel != ToonNet.minigame_channel():
		return
	var word := int(ToonNet.minigame_state().get("line", 0))
	if word != 0 and (_inbox.is_empty() or _inbox[-1] != word):
		_inbox.append(word)


func _hear_lead() -> void:
	if _inbox.is_empty():
		return
	var words := _inbox.duplicate()
	_inbox.clear()
	if _was_leading:
		return
	for word: int in words:
		var slot := word & 15
		if slot == _END_SLOT:
			_finish((word >> 4) & 7, (word >> 7) & 63)
			return
		if slot >= _TANK_SLOT:
			var tank := slot - _TANK_SLOT
			_stolen[tank] = (word >> 4) & 1 == 1
			_tank_at[tank] = Vector2(_spread(word >> 5), _spread(word >> 16))
		elif slot < _thieves.size():
			_hear_thief(_thieves[slot], word)


func _hear_thief(thief: Thief, word: int) -> void:
	var turn := (word >> 13) & 15
	if thief.stale == turn and thief.stale_for < 1.5:
		return
	thief.stale = -1
	var goal := (word >> 4) & 3
	var there := Vector2(_spread(word >> 17), _spread(word >> 28))
	var fresh := turn != thief.turn or goal != thief.goal
	thief.turn = turn
	thief.goal = goal
	thief.goal_id = (word >> 6) & 15
	var tank := ((word >> 10) & 7) - 1
	if thief.tank >= 0 and tank != thief.tank:
		_tank_at[thief.tank] = thief.at
	thief.tank = tank
	if fresh:
		thief.speed = Vector2.ZERO
	if goal == _NONE or thief.at.distance_to(there) > 5.0:
		thief.at = there
		thief.drift = Vector2.ZERO
	else:
		thief.drift = there - thief.at


## What this rider has thrown and hit. The last three hits ride along together.
func _tell() -> void:
	if party_size() <= 1:
		return
	var word := _throws | (_throw_word << 4) | (_hits << 30) | (_hit_word << 34) | (int(_air >= 0.0) << 49)
	if word == _told:
		return
	_told = word
	ToonNet.note_minigame("tug", word)


func _hear_riders() -> void:
	if party_size() <= 1:
		return
	var raw: Variant = ToonNet.minigame_state().get("tugs", {})
	if not (raw is Dictionary):
		return
	for rider in party_size():
		var key := str(party_peer(rider))
		if rider == party_index() or not (raw as Dictionary).has(key):
			continue
		var word := int((raw as Dictionary)[key])
		var known := _rider_news[rider]
		known["down"] = (word >> 49) & 1 == 1
		if word & 15 != int(known["throws"]):
			known["throws"] = word & 15
			_toss(Vector2(_spread(word >> 8), _spread(word >> 19)), Vector2.from_angle(float((word >> 4) & 15) * PI / 8.0), false)
		var count := (word >> 30) & 15
		var missed := mini((count - int(known["hits"])) & 15, 3)
		known["hits"] = count
		for back in range(missed - 1, -1, -1):
			var hit := (word >> (34 + back * 5)) & 31
			if hit & 15 < _thieves.size():
				_hit_thief(hit & 15, hit >> 4 == 1)


# --- the end --------------------------------------------------------------


func _finish(stolen: int, total: int) -> void:
	if _result_age >= 0.0:
		return
	if party_size() > 1 and party_index() == 0:
		ToonNet.note_minigame("line", _END_SLOT | (stolen << 4) | (total << 7))
	_result_age = 0.0
	_hold_clock = true
	duration = maxf(duration, 0.001)
	_clock_face.visible = false
	score = _shown(total)
	payout = float(total)
	perfect_run = stolen == 0
	for thief in _thieves:
		thief.tank = -1
		thief.node.visible = false
	for pie in _pies:
		(pie["node"] as Node3D).queue_free()
	_pies.clear()
	var saved := _tanks.size() - stolen
	if saved == _tanks.size():
		_result.text = "PERFECT!"
		_sfx("ring_perfect")
	elif saved > 1:
		_result.text = "%d Barrels\nSaved!" % saved
	elif saved == 1:
		_result.text = "1 Barrel\nSaved!"
	else:
		_result.text = "No Barrels\nSaved"
	_result.visible = true


func _show_result(delta: float) -> void:
	_result_age += delta
	if _air >= 0.0:
		_tumble(delta)
	else:
		_toon.release_pose()
		_toon.set_locomotion(0.0, false, false, delta)
	var size := 0.3 * minf(_result_age / 0.5, 1.0)
	var clear := minf(_result_age / 0.5, 1.0)
	if _result_age > 2.5:
		var u := minf((_result_age - 2.5) / 0.5, 1.0)
		size = lerpf(0.3, 1.0, u)
		clear = 1.0 - u * u
	_result.modulate.a = clear
	_result.scale = Vector2.ONE * maxf(size / 0.3, 0.001)
	if _result_age >= 3.5:
		super._end()


func _make_result() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 35
	add_child(layer)
	_result = Label.new()
	_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_result.visible = false
	layer.add_child(_result)
	_lay_result()
	get_viewport().size_changed.connect(_lay_result)


func _lay_result() -> void:
	_bold(_result, Color(1.0, 0.1, 0.1), 0.3)
	_result.position = Vector2.ZERO
	_result.size = get_viewport().get_visible_rect().size
	_result.pivot_offset = _result.size * 0.5


# --- pictures -------------------------------------------------------------


## The floor was painted for a 4:3 window. Stretch it to reach both sides of a
## wider one. Seen from 55 up, half the view is this wide.
func _fill_screen() -> void:
	var view := get_viewport().get_visible_rect().size
	var needed := 55.0 * tan(deg_to_rad(40.2) * 0.5) * view.x / maxf(view.y, 1.0)
	if _ground != null:
		_ground.scale.x = maxf(needed / 30.3, 1.0)


## getIntroTrack. The camera starts by the barrels and drifts up overhead.
func _fly_in(delta: float) -> void:
	_intro_clock += minf(delta, 0.1)
	var u := clampf((_intro_clock - 2.0) / 13.0, 0.0, 1.0)
	u *= u
	_camera.position = _panda(0.0, lerpf(-13.66, 0.0, u), lerpf(13.59, 55.0, u))
	_camera.rotation_degrees = Vector3(lerpf(-51.6, -90.0, u), 0.0, 0.0)


func _splat(at: Vector3) -> void:
	var sound := load("res://assets/audio/battle/AA_wholepie_only.ogg") as AudioStream
	if sound != null:
		var player := ToonAudio.effect_player()
		player.stream = sound
		add_child(player)
		player.finished.connect(player.queue_free)
		player.play()
	var holder := Node3D.new()
	add_child(holder)
	holder.position = at
	holder.basis = _camera.global_transform.basis
	var model := _prop("res://assets/battle/props/splat.glb")
	if model != null:
		holder.add_child(model)
		# The card lies flat in its file. Stand it up to face the camera.
		model.rotation.x = -PI * 0.5
		_tint(model, Color(0.98, 0.945, 0.094))
	holder.scale = Vector3.ONE * 0.1
	var tween := create_tween()
	tween.tween_property(holder, "scale", Vector3.ONE * 1.75, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(holder.queue_free)


## A cartoon burst, the same as Ice Slide's.
func _kaboom(at: Vector3) -> void:
	_sfx("MG_cannon_fire_alt", 0.5)
	var burst := Node3D.new()
	add_child(burst)
	burst.position = at
	burst.basis = _camera.global_transform.basis
	var lift := 0.0
	for ring: Array in [
		[1.12, 0.62, 13, Color(0.45, 0.08, 0.02)], [1.0, 0.54, 13, Color(0.95, 0.22, 0.05)],
		[0.76, 0.42, 11, Color(1.0, 0.58, 0.08)], [0.52, 0.28, 9, Color(1.0, 0.9, 0.25)], [0.27, 0.16, 8, Color(1.0, 1.0, 0.92)],
	]:
		var spikes := int(ring[2])
		var points := PackedVector3Array()
		var rim: Array[Vector2] = []
		for point in spikes * 2:
			var reach := float(ring[0]) * randf_range(0.82, 1.12) if point % 2 == 0 else float(ring[1])
			rim.append(Vector2.from_angle(TAU * float(point) / float(spikes * 2)) * reach)
		for point in rim.size():
			var here := rim[point]
			var next := rim[(point + 1) % rim.size()]
			points.append_array([Vector3.ZERO, Vector3(here.x, here.y, 0.0), Vector3(next.x, next.y, 0.0)])
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		paint.albedo_color = ring[3]
		var piece := MeshInstance3D.new()
		piece.mesh = mesh
		piece.material_override = paint
		lift += 0.03
		piece.position.z = lift
		burst.add_child(piece)
	burst.scale = Vector3.ONE * 0.4
	var tween := create_tween()
	tween.tween_property(burst, "scale", Vector3.ONE * 4.0, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(burst, "scale", Vector3.ONE * 0.01, 0.14)
	tween.tween_callback(burst.queue_free)


func _soft_shadow(size: float) -> MeshInstance3D:
	var shadow := MeshInstance3D.new()
	var card := QuadMesh.new()
	card.size = Vector2(size, size) * 2.0
	shadow.mesh = card
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.albedo_color = Color(0.0, 0.0, 0.0, 0.5)
	dark.albedo_texture = load("res://assets/neighborhoods/toontown_central/props/drop_shadow.png") as Texture2D
	shadow.material_override = dark
	shadow.rotation.x = -PI * 0.5
	return shadow


func _suit_row(code: String) -> Dictionary:
	for item in CogCatalog.cog_rows():
		if item is Dictionary and String((item as Dictionary).get("code", "")) == code:
			return (item as Dictionary).duplicate()
	return {"code": code, "name": code, "dept": "c", "body": "c", "height": 4.0}
