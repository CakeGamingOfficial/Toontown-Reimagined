extends "res://scenes/trolley/trolley_minigame.gd"

## Ice Slide, from DistributedIceGame, DistributedIceWorld, and IceGameGlobals.
## Three matches of two launches. There are always four tires on the ice, and the
## ones without a rider are there to be bumped. Everyone launches at once, and
## every screen plays the same slide from the same numbers.

const _HELP := preload("res://scenes/gui/color_help.gd")
const _PANEL := preload("res://scenes/trolley/ice_panel.gd")
const _MATCHES := 3
const _ROUNDS := 2
const _INPUT_TIME := 15.0
const _WALL := Vector2(20.0, 15.0)
const _RADIUS := 1.5
## WallMargin is one more than a tire. Opposite corners come first.
const _STARTS: Array[Vector2] = [Vector2(-17.5, -12.5), Vector2(17.5, 12.5), Vector2(-17.5, 12.5), Vector2(17.5, -12.5)]
const _DEAD_CENTER: Array[int] = [5, 5, 5, 4, 3]
const _IN_CORNER := 1.0
const _PLACE_BONUS: Array[int] = [3, 2, 1, 0]
const _FARTHEST := 22.898
# The painted circle is 4.9 across from the middle. A tire that touches it counts.
const _ON_CIRCLE := 4.9 + _RADIUS
const _GROW_RATE := 5.0
const _COUNT_RATE := 0.15
const _SHOW_SCORES := 4.0
const _GRAB_REACH := 2.5
## How high a rider's hips sit, so short and tall toons both show above the rubber.
const _HIPS := 0.85

## The physics steps 60 times a second whatever the frame rate, so every rider
## gets the same slide. A full launch is a force of 25000 for one step on a solid
## ball of density 1.
const _STEP := 1.0 / 60.0
const _FULL_SPEED := 29.473
const _GRAVITY := 32.174
const _ICE_GRIP := 0.2
const _DAMP := 0.1
const _STOP_SPEED := 1.6404
const _STOP_STEPS := 10
const _WALL_GRIP := 0.9
const _TIRE_GRIP := 0.1
const _BOUNCE := 0.9

## treasures, penalties, round obstacles, and where they stand.
const _HOODS := {
	2000: [2, 0, false, []],
	1000: [2, 1, false, [Vector2(0, 0)]],
	5000: [2, 1, false, [Vector2(-10, 0), Vector2(10, 0)]],
	4000: [2, 1, false, [Vector2(0, -7.5), Vector2(0, 7.5)]],
	3000: [1, 2, true, [Vector2(-10, 0), Vector2(10, 0), Vector2(0, -7.5), Vector2(0, 7.5)]],
	9000: [1, 2, true, [Vector2(-10, -7.5), Vector2(-10, 7.5), Vector2(10, -7.5), Vector2(10, 7.5)]],
}
const _STAVES := preload("res://assets/minigames/ice_barrel_side.png")
const _LID := preload("res://assets/minigames/ice_barrel_lid.png")

## Force and turn travel as small whole numbers, and the slide uses the same ones.
const _FORCE_STEPS := 1000.0
const _TURN_STEPS := 4096


class Tire:
	var node: Node3D
	var arrow: Node3D
	var shaft: Node3D
	var head: Node3D
	var actor: ToonActor
	var at := Vector2.ZERO
	var speed := Vector2.ZERO
	var spin := Vector3.ZERO
	## Which way the rider faces, in degrees. Zero looks up the rink.
	var heading := 0.0
	var force := 25.0
	var slow := 0
	var awake := false
	var launched := false
	var points := 0


var _course: Array = []
var _match := 0
var _round := 0
var _phase := ""
var _age := 0.0
var _tires: Array[Tire] = []
var _items: Array[Dictionary] = []
var _obstacles: Array[Vector2] = []
var _boxes := true
var _owed := 0.0
var _steps := 0

var _turn_push := 0.0
var _force_push := 0.0
var _key_down := true
var _sent_at := -1.0
## What the riders have told each other, by turn. Everyone hears it in the same order.
## Launches are {seat: aim}, a closed turn takes no more of them, and a rest is where a slide ended.
var _launches: Dictionary = {}
var _closed: Dictionary = {}
var _rests: Dictionary = {}
var _told_turn := -1

var _cards: Array[MinigameBoard] = []
var _panel: _PANEL
var _circle: MeshInstance3D
var _circle_size := 0.01
var _circle_from := 0.01
var _circle_reach := 0.0
## The scoring movie: riders from the closest out, then each one's count.
var _order: Array[int] = []
var _goal: Array[int] = []
var _from: Array[int] = []
var _place := 0
var _part := 0.0
var _counting := false

var _turn_sound: AudioStreamPlayer
var _up_sound: AudioStreamPlayer
var _down_sound: AudioStreamPlayer
var _rise_sound: AudioStreamPlayer


func _init() -> void:
	title = "Ice Slide"
	duration = _INPUT_TIME
	_course = _HOODS.get(_RIDE.like_hood(), _HOODS[2000])
	instructions = "Get as close to the center by the end of the second round. Use arrow keys to change direction and force. Press Ctrl to launch your toon.  Hit barrels for extra points."
	if int(_course[1]) > 0:
		instructions = "Get as close to the center by the end of the second round. Use arrow keys to change direction and force. Press Ctrl to launch your toon.  Hit barrels for extra points and avoid the TNT!"
	instructions += "  Stop on the circle in all 3 matches for a Perfect bonus!"
	if party_size() > 1:
		instructions += "  If everyone stops on it together, the whole group gets a bonus!"


func _build() -> void:
	_hold_clock = true
	_show("res://assets/minigames/ice_rink.glb")
	_camera.fov = 40.2
	_camera.position = _panda(0.0, -22.0, 45.0)
	_camera.rotation_degrees = Vector3(-62.89, 0.0, 0.0)
	_make_outdoors()
	_boxes = not bool(_course[2])
	for spot: Vector2 in _course[3]:
		_obstacles.append(spot)
		# The stack of tires was brought in under the barrel's name.
		_spawn("res://assets/minigames/ice_crate.glb" if _boxes else "res://assets/minigames/ice_barrel.glb", spot.x, spot.y, 0.0)
	_make_toon(Vector3.ZERO)
	for index in 4:
		_tires.append(_make_tire(index))
	_tires[party_index()].actor = _toon
	_circle = _disc(1.0, Color(1.0, 0.85, 0.2, 0.45))
	add_child(_circle)
	_circle.visible = false
	_make_words()
	show_board("avatar")
	_make_cards()
	_turn_sound = _ready_sound("MG_sfx_ice_force_rotate", true)
	_up_sound = _ready_sound("MG_sfx_ice_force_increase_3sec", false)
	_down_sound = _ready_sound("MG_sfx_ice_force_decrease_3sec", false)
	_rise_sound = _ready_sound("ice_score_rise", false)
	_rack()
	_place_tires()


func begin() -> void:
	super.begin()
	for card in _cards:
		card.visible = true
	_panel.visible = true
	_start_aim()


func _process(delta: float) -> void:
	super._process(delta)
	if _over:
		return
	_seat_riders(delta)


func _play(delta: float) -> void:
	_age += delta
	match _phase:
		"aim":
			_take_aim(delta)
			_watch_others()
		"wait":
			_watch_others()
		"slide":
			_slide(delta)
		"settle":
			_settle()
		"score":
			_count_up(delta)
		"final":
			if _age >= _SHOW_SCORES:
				_end()
	_place_tires()


# --- aiming ---------------------------------------------------------------


func _start_aim() -> void:
	_phase = "aim"
	_age = 0.0
	_sent_at = -1.0
	_turn_push = 0.0
	_force_push = 0.0
	_key_down = true
	if _round == 0:
		_rack()
	for index in _tires.size():
		var tire := _tires[index]
		tire.heading = rad_to_deg(atan2(tire.at.x, -tire.at.y))
		tire.force = 25.0
		tire.launched = index >= party_size()
		tire.arrow.visible = index < party_size()
		_shape_arrow(tire)
	_panel.round_words = "Match %d/%d, Round %d/%d" % [_match + 1, _MATCHES, _round + 1, _ROUNDS]
	_show_clock(true)


## Every tire back in its corner, with new barrels and TNT.
func _rack() -> void:
	for index in _tires.size():
		var tire := _tires[index]
		tire.at = _STARTS[index]
		tire.speed = Vector2.ZERO
		tire.spin = Vector3.ZERO
		tire.heading = rad_to_deg(atan2(tire.at.x, -tire.at.y))
	for item in _items:
		(item["node"] as Node3D).queue_free()
	_items.clear()
	for kind in 2:
		for _count in int(_course[kind]):
			var spot := _open_spot()
			var node := _make_tnt() if kind == 1 else _make_barrel()
			add_child(node)
			node.position = _panda(spot.x, spot.y, 0.0)
			_items.append({"node": node, "at": spot, "bad": kind == 1, "gone": false})


func _open_spot() -> Vector2:
	var spot := Vector2.ZERO
	for _try in 200:
		spot = Vector2(float(shared_range(-15, 14)), float(shared_range(-10, 9)))
		var clear := true
		for other in _obstacles:
			clear = clear and other.distance_to(spot) >= _RADIUS + 1.0
		for item in _items:
			clear = clear and (item["at"] as Vector2).distance_to(spot) >= _RADIUS + 1.0
		if clear:
			break
	return spot


func _take_aim(delta: float) -> void:
	duration = maxf(_INPUT_TIME - _age, 0.01)
	var tire := _tires[party_index()]
	var move := _stick()
	var up := move.y > 0.2
	var down := move.y < -0.2
	if up or down:
		_force_push = clampf(_force_push + delta * 160.0, 0.0, 50.0)
		tire.force = clampf(tire.force + _force_push * delta * (1.0 if up else -1.0), 0.01, 100.0)
	else:
		_force_push = 0.0
	var turning := absf(move.x) > 0.2
	if turning:
		_turn_push = clampf(_turn_push + delta * 60.0, 0.0, 50.0)
		tire.heading -= signf(move.x) * _turn_push * delta
	else:
		_turn_push = 0.0
	_shape_arrow(tire)
	_keep_playing(_turn_sound, turning)
	_keep_playing(_up_sound, up and tire.force < 100.0)
	_keep_playing(_down_sound, down and tire.force > 0.01)
	var key := false
	if not (get_viewport().gui_get_focus_owner() is LineEdit):
		key = Keybinds.either("jump", KEY_CTRL)
	if key and not _key_down:
		_send_off()
	elif _age >= _INPUT_TIME:
		# Never pressed Ctrl, so the tire stays where it is.
		tire.force = 0.0
		tire.heading = 0.0
		_panel.warn()
		_send_off()
	elif _age - _sent_at > 0.2:
		_sent_at = _age
		_tell()
	_key_down = key


func _send_off() -> void:
	var tire := _tires[party_index()]
	tire.launched = true
	var packed := _pack_aim(tire)
	_unpack_aim(tire, packed)
	_phase = "wait"
	_quiet_aim()
	_panel.waiting = party_size() > 1
	tell(["go", _turn_number(), packed])


func _quiet_aim() -> void:
	_show_clock(false)
	for sound in [_turn_sound, _up_sound, _down_sound]:
		_keep_playing(sound, false)


## The others' arrows, and the launch once everyone's is in. A rider who takes too long is left
## where they are. The first rider still here says so, and the next one steps in if that fails.
func _watch_others() -> void:
	_read_others()
	var turn := _turn_number()
	var known: Dictionary = _launches.get(turn, {})
	for seat: int in known:
		if not _tires[seat].launched:
			_tires[seat].launched = true
			_unpack_aim(_tires[seat], int(known[seat]))
			_shape_arrow(_tires[seat])
	var everyone := true
	for peer in riders_left():
		everyone = everyone and known.has(_seat_of(peer))
	if everyone or _closed.has(turn) or _age > _INPUT_TIME * 2.0:
		_launch_all(known)
	elif _age > _INPUT_TIME + 2.0 + 2.0 * float(_my_turn_to_speak()) and _told_turn != turn:
		_told_turn = turn
		tell(["late", turn])


## 0 for the first rider still here, 1 for the next, and so on.
func _my_turn_to_speak() -> int:
	return maxi(riders_left().find(ToonNet.peer_id()), 0)


func _seat_of(peer: int) -> int:
	for index in party_size():
		if party_peer(index) == peer:
			return index
	return -1


func _heard(peer: int, note: Array) -> void:
	var turn := int(note[1])
	var seat := _seat_of(peer)
	match String(note[0]):
		"go":
			if seat < 0 or _closed.has(turn):
				return
			if not _launches.has(turn):
				_launches[turn] = {}
			_launches[turn][seat] = int(note[2])
		"late":
			_closed[turn] = true
		"rest":
			if not _rests.has(turn):
				_rests[turn] = note


func _launch_all(known: Dictionary) -> void:
	_quiet_aim()
	_panel.waiting = false
	_phase = "slide"
	_age = 0.0
	_owed = 0.0
	_steps = 0
	for index in _tires.size():
		var tire := _tires[index]
		tire.arrow.visible = false
		tire.speed = Vector2.ZERO
		tire.spin = Vector3.ZERO
		tire.slow = 0
		tire.awake = true
		if known.has(index):
			var way := deg_to_rad(tire.heading + 90.0)
			tire.speed = Vector2(cos(way), sin(way)) * _FULL_SPEED * tire.force / 100.0


# --- sharing --------------------------------------------------------------


func _turn_number() -> int:
	return _match * _ROUNDS + _round


func _pack_aim(tire: Tire) -> int:
	var force := clampi(int(round(tire.force / 100.0 * _FORCE_STEPS)), 0, 1023)
	var turn := posmod(int(round(tire.heading / 360.0 * _TURN_STEPS)), _TURN_STEPS)
	return force | (turn << 10)


func _unpack_aim(tire: Tire, packed: int) -> void:
	tire.force = float(packed & 1023) / _FORCE_STEPS * 100.0
	tire.heading = float((packed >> 10) & (_TURN_STEPS - 1)) / float(_TURN_STEPS) * 360.0


## The aim right now, so the others can watch the arrow, and which turn it is.
func _tell() -> void:
	if party_size() <= 1:
		return
	ToonNet.note_minigame("tug", _pack_aim(_tires[party_index()]) | (_turn_number() << 22))


func _read_others() -> void:
	if party_size() <= 1:
		return
	var raw: Variant = ToonNet.minigame_state().get("tugs", {})
	if not (raw is Dictionary):
		return
	for index in party_size():
		if index == party_index() or _tires[index].launched:
			continue
		var key := str(party_peer(index))
		if not (raw as Dictionary).has(key):
			continue
		var packed := int((raw as Dictionary)[key])
		if packed >> 22 == _turn_number():
			_unpack_aim(_tires[index], packed)
			_shape_arrow(_tires[index])


# --- the slide ------------------------------------------------------------


func _slide(delta: float) -> void:
	_owed = minf(_owed + delta, 0.5)
	while _owed >= _STEP:
		_owed -= _STEP
		_step_world()
		if not _anything_moving():
			_slide_done()
			return


func _anything_moving() -> bool:
	for tire in _tires:
		if tire.awake:
			return true
	return false


func _step_world() -> void:
	_steps += 1
	for tire in _tires:
		if tire.awake:
			_rub_ice(tire)
	for index in _tires.size():
		var tire := _tires[index]
		for other in range(index + 1, _tires.size()):
			_bump(tire, _tires[other])
		if not tire.awake:
			continue
		for spot in _obstacles:
			_hit_obstacle(tire, spot)
		_hit_walls(tire)
	for index in _tires.size():
		var tire := _tires[index]
		if not tire.awake:
			continue
		tire.at += tire.speed * _STEP
		tire.heading += rad_to_deg(tire.spin.z) * _STEP
		tire.speed *= 1.0 - _DAMP * _STEP
		tire.spin *= 1.0 - _DAMP * _STEP
		tire.slow = tire.slow + 1 if tire.speed.length() < _STOP_SPEED else 0
		if tire.slow >= _STOP_STEPS:
			tire.awake = false
			tire.speed = Vector2.ZERO
			tire.spin = Vector3.ZERO
		if index < party_size():
			_grab(index)


## Under each tire is a ball. It skids until the ice has it rolling, and after
## that only the damping slows it down.
func _rub_ice(tire: Tire) -> void:
	var slip := tire.speed + Vector2(-tire.spin.y, tire.spin.x) * _RADIUS
	var size := slip.length()
	if size < 0.0001:
		return
	var push := -slip / size * minf(_ICE_GRIP * _GRAVITY * _STEP, size * 2.0 / 7.0)
	tire.speed += push
	tire.spin += Vector3(push.y, -push.x, 0.0) / (0.4 * _RADIUS)


func _bump(one: Tire, two: Tire) -> void:
	if not one.awake and not two.awake:
		return
	var apart := one.at - two.at
	var gap := apart.length()
	if gap >= _RADIUS * 2.0 or gap < 0.0001:
		return
	var normal := apart / gap
	var deep := _RADIUS * 2.0 - gap
	one.at += normal * deep * 0.5
	two.at -= normal * deep * 0.5
	for tire: Tire in [one, two]:
		if not tire.awake:
			tire.awake = true
			tire.slow = 0
	if _strike(one, two, normal, _TIRE_GRIP) > 0.6:
		_sfx("ice_tire_bump")


func _hit_obstacle(tire: Tire, spot: Vector2) -> void:
	var near := spot
	if _boxes:
		near = spot + (tire.at - spot).clamp(Vector2(-_RADIUS, -_RADIUS), Vector2(_RADIUS, _RADIUS))
	var reach := _RADIUS if _boxes else _RADIUS * 2.0
	var apart := tire.at - near
	var gap := apart.length()
	if gap >= reach:
		return
	if gap < 0.0001:
		apart = tire.at - spot if tire.at != spot else Vector2.UP
		gap = maxf(apart.length(), 0.0001)
	var normal := apart / gap
	tire.at = near + normal * reach
	if _strike(tire, null, normal, _TIRE_GRIP) > 0.6:
		_sfx("ice_crate_bump")


func _hit_walls(tire: Tire) -> void:
	for normal: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		var reach := absf(normal.x) * _WALL.x + absf(normal.y) * _WALL.y - _RADIUS
		var deep := -reach - tire.at.dot(normal)
		if deep <= 0.0:
			continue
		tire.at += normal * deep
		if _strike(tire, null, normal, _WALL_GRIP) > 0.6:
			_sfx("MG_maze_pickup")


## One bounce. normal points at the first tire. The answer is how hard they met.
func _strike(one: Tire, two: Tire, normal: Vector2, grip: float) -> float:
	var out := Vector3(normal.x, normal.y, 0.0)
	var rel := _rim_speed(one, -out)
	var share := 1.0
	if two != null:
		rel -= _rim_speed(two, out)
		share = 2.0
	var meet := -rel.dot(out)
	if meet <= 0.0:
		return 0.0
	var push := (1.0 + (_BOUNCE if meet > 0.1 else 0.0)) * meet / share
	var rub := rel + out * meet
	var rubbing := rub.length()
	var kick := out * push
	var drag := Vector3.ZERO
	if rubbing > 0.0001:
		drag = -rub / rubbing * minf(grip * push, rubbing / (3.5 * share))
	_shove(one, kick, drag, -out)
	if two != null:
		_shove(two, -kick, -drag, out)
	return meet


func _rim_speed(tire: Tire, side: Vector3) -> Vector3:
	return Vector3(tire.speed.x, tire.speed.y, 0.0) + tire.spin.cross(side * _RADIUS)


func _shove(tire: Tire, kick: Vector3, drag: Vector3, side: Vector3) -> void:
	tire.speed += Vector2(kick.x + drag.x, kick.y + drag.y)
	tire.spin += (side * _RADIUS).cross(drag) / (0.4 * _RADIUS * _RADIUS)


## Only tires with a rider pick things up.
func _grab(index: int) -> void:
	for item in _items:
		if bool(item["gone"]) or _tires[index].at.distance_to(item["at"]) > _GRAB_REACH:
			continue
		item["gone"] = true
		var node := item["node"] as Node3D
		node.visible = false
		if bool(item["bad"]):
			_tires[index].points -= 1
			_sfx("MG_cannon_fire_alt", 0.75)
			_kaboom(node.position + Vector3(0.0, 3.0, 0.0))
		else:
			_tires[index].points += 1
			_sfx("MG_sfx_vine_game_bananas")
	_show_points()


func _slide_done() -> void:
	_phase = "settle"
	_age = 0.0
	_told_turn = -1


## Two computers can end a slide a hair apart, and that hair can change who is closest. One rider's
## ending is used by all: where the tires are, the points, and what was picked up.
func _settle() -> void:
	var turn := _turn_number()
	if _rests.has(turn):
		var rest: Array = _rests[turn]
		for index in _tires.size():
			_tires[index].at = rest[2 + index]
			_tires[index].points = int(rest[6 + index])
		for index in _items.size():
			var gone := (int(rest[10]) >> index) & 1 == 1
			_items[index]["gone"] = gone
			(_items[index]["node"] as Node3D).visible = not gone
		_show_points()
	elif _age < _INPUT_TIME:
		if _told_turn != turn and _age >= 3.0 * float(_my_turn_to_speak()):
			_told_turn = turn
			var gone := 0
			for index in _items.size():
				gone |= int(bool(_items[index]["gone"])) << index
			var rest: Array = ["rest", turn]
			for tire in _tires:
				rest.append(tire.at)
			for tire in _tires:
				rest.append(tire.points)
			rest.append(gone)
			tell(rest)
		return
	if _round + 1 < _ROUNDS:
		_round += 1
		_start_aim()
		return
	_score_match()


# --- scoring --------------------------------------------------------------


## enterScoreMatch. Close to the middle is worth more, and the closest riders in
## a party get a bonus for their place. Everyone also starts the game with a point, which is not on
## the cards until the first match is counted.
func _score_match() -> void:
	_phase = "score"
	_age = 0.0
	var party := party_size()
	var head_start := 1 if _match == 0 else 0
	_order.clear()
	_goal.clear()
	_from.clear()
	for index in party:
		_order.append(index)
	_order.sort_custom(func(a: int, b: int) -> bool:
		var one := _tires[a].at.length()
		var two := _tires[b].at.length()
		return a < b if one == two else one < two
	)
	_count_circle(party)
	for index in party:
		var best := float(_DEAD_CENTER[party])
		var worth := _tires[index].at.length() / _FARTHEST * (_IN_CORNER - best) + best
		_from.append(_tires[index].points)
		_goal.append(_tires[index].points + head_start + int(worth + 0.5) + _PLACE_BONUS[_order.find(index) + 4 - party])
	_place = 0
	_counting = false
	_circle_size = 0.01
	_circle_from = 0.01
	_circle_reach = 0.01
	_part = 0.0
	_circle.scale = Vector3(0.01, 1.0, 0.01)
	_circle.visible = true


## A rider on the circle after every match is perfect. Everyone on it after the same match is
## a group bonus.
func _count_circle(party: int) -> void:
	var left := riders_left()
	var on: Array[int] = []
	for index in party:
		var peer := party_peer(index)
		if _tires[index].at.length() <= _ON_CIRCLE:
			on.append(peer)
			if _match == 0:
				_flawless.append(peer)
		elif _flawless.has(peer):
			_flawless.erase(peer)
	if left.all(func(peer: int) -> bool: return on.has(peer)):
		_helped = left


## The circle grows out to each rider in turn and stops while their points count up.
func _count_up(delta: float) -> void:
	if _place >= _order.size():
		_keep_playing(_rise_sound, false)
		_circle.visible = false
		_match_over()
		return
	var index := _order[_place]
	var tire := _tires[index]
	_keep_playing(_rise_sound, not _counting)
	if not _counting:
		# Each stretch is timed from all the distances before it added up, so in a party the
		# circle mostly jumps to the later riders.
		var far := tire.at.length()
		var time := maxf((far - _circle_reach) / _GROW_RATE, 0.01)
		_part = minf(_part + delta / time, 1.0)
		_circle_size = lerpf(_circle_from, far + _RADIUS, _part)
		_circle.scale = Vector3(_circle_size, 1.0, _circle_size)
		if _part >= 1.0:
			_circle_from = _circle_size
			_circle_reach += far
			_counting = true
			_part = 0.0
		return
	var span := maxf(float(_goal[index] - _from[index]) * _COUNT_RATE, 0.05)
	_part = minf(_part + delta / span, 1.0)
	var shown := _from[index] + int(float(_goal[index] - _from[index]) * _part)
	if shown > tire.points:
		_sfx("tick_counter")
	tire.points = shown
	_glow(tire, absf(sin(_part * PI * 3.0)))
	_show_points()
	if _part >= 1.0:
		tire.points = _goal[index]
		_glow(tire, 0.0)
		_show_points()
		_place += 1
		_counting = false
		_part = 0.0


func _match_over() -> void:
	_match += 1
	_round = 0
	if _match < _MATCHES:
		_start_aim()
		return
	_phase = "final"
	_age = 0.0
	_panel.visible = false
	for tire in _tires:
		if tire.points < 0:
			tire.points = 1
	_show_points()
	if _tags != null and _tags.layer != null:
		_tags.layer.visible = false
	var spots: Array = [
		[Vector2(0.0, -0.05)],
		[Vector2(-0.5, -0.05), Vector2(0.5, -0.05)],
		[Vector2(0.0, 0.6), Vector2(-0.5, -0.05), Vector2(0.5, -0.05)],
		[Vector2(-0.5, 0.6), Vector2(0.5, 0.6), Vector2(-0.5, -0.05), Vector2(0.5, -0.05)],
	][_cards.size() - 1]
	for index in _cards.size():
		_cards[index].present(spots[index], 0.5)


func _show_points() -> void:
	score = _tires[party_index()].points
	for index in _cards.size():
		_cards[index].sync(_tires[index].points)


# --- tires and riders -----------------------------------------------------


func _make_tire(index: int) -> Tire:
	var tire := Tire.new()
	tire.node = Node3D.new()
	add_child(tire.node)
	var model := _prop("res://assets/minigames/ice_tire.glb")
	if model != null:
		tire.node.add_child(model)
		if index >= party_size():
			var cover := model.find_child("tireblockermesh", true, false) as Node3D
			if cover != null:
				cover.visible = false
	tire.arrow = Node3D.new()
	tire.node.add_child(tire.arrow)
	tire.arrow.position = Vector3(0.0, 0.5, -_RADIUS)
	# Yours is red and the others are blue. A white edge keeps both clear of the ice.
	var color := Color(0.93, 0.16, 0.12) if index == party_index() else Color(0.2, 0.4, 0.95)
	tire.shaft = Node3D.new()
	tire.head = Node3D.new()
	for layer: Array in [[0.0, 0.2, Color.WHITE], [0.03, 0.0, color], [0.06, -0.26, color.lightened(0.35)]]:
		var grow := float(layer[1])
		var shaft := _flat([Vector2(-0.5 - grow, 0.0), Vector2(0.5 + grow, 0.0), Vector2(0.5 + grow, 15.0), Vector2(-0.5 - grow, 15.0)], layer[2])
		shaft.position.y = float(layer[0])
		tire.shaft.add_child(shaft)
		var head := _flat([
			Vector2(-1.3 - grow * 2.0, -grow), Vector2(1.3 + grow * 2.0, -grow), Vector2(0.0, 2.6 + grow * 2.4),
		], layer[2])
		head.position.y = float(layer[0]) + 0.01
		tire.head.add_child(head)
	tire.arrow.add_child(tire.shaft)
	tire.arrow.add_child(tire.head)
	tire.arrow.visible = false
	if index == party_index():
		_HELP.crown_mark(tire.node, "YOU", 1.6, Vector3(0.0, 2.4, 0.0))
	return tire


func _shape_arrow(tire: Tire) -> void:
	var long := tire.force / 100.0
	var wide := (long - 1.0) / 2.0 + 1.0
	tire.shaft.scale = Vector3(wide, 1.0, maxf(long, 0.001))
	tire.head.position = Vector3(0.0, 0.0, -long * 15.0)
	tire.head.scale = Vector3(wide, 1.0, wide)


func _place_tires() -> void:
	for tire in _tires:
		tire.node.position = _panda(tire.at.x, tire.at.y, 0.01)
		tire.node.rotation_degrees.y = tire.heading


## Everyone sits in their own tire. The others are placed here, not by where their
## own screen last said they were, so nobody drifts out of a tire.
func _seat_riders(delta: float) -> void:
	for index in party_size():
		var tire := _tires[index]
		var way := deg_to_rad(tire.heading)
		var low := -1.5
		if tire.actor != null:
			low = float(tire.actor.get_meta("ice_seat", -1.5))
		var seat := _panda(tire.at.x - sin(way) * 0.6, tire.at.y + cos(way) * 0.6, low)
		if index != party_index():
			var peer := party_peer(index)
			_remotes.pin(peer, seat, tire.heading)
			tire.actor = _remotes.actor_for(peer)
			if tire.actor == null:
				continue
			tire.actor.set_meta("pose_frame", Engine.get_process_frames())
		tire.actor.position = seat
		tire.actor.rotation_degrees.y = tire.heading
		tire.actor.pose_synced_loop("sit")
		if not tire.actor.has_meta("ice_shadow"):
			tire.actor.set_meta("ice_shadow", true)
			var shadow := tire.actor.find_child("drop_shadow", true, false) as Node3D
			if shadow != null:
				shadow.visible = false
			var hips := tire.actor.find_child("joint_hips", true, false) as Node3D
			if hips != null:
				tire.actor.set_meta("ice_seat", _HIPS - (hips.global_position.y - tire.actor.global_position.y))
	if not playing:
		_note_rider(delta)


## The tire flashes red while its points are counted.
func _glow(tire: Tire, amount: float) -> void:
	for child in tire.node.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if tire.arrow.is_ancestor_of(mesh) or mesh.name == "drop_shadow":
			continue
		if amount <= 0.01:
			mesh.material_overlay = null
			continue
		var red := mesh.material_overlay as StandardMaterial3D
		if red == null:
			red = StandardMaterial3D.new()
			red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			red.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mesh.material_overlay = red
		red.albedo_color = Color(1.0, 0.0, 0.0, amount * 0.6)


# --- things on the ice ----------------------------------------------------


## A round-bellied wooden barrel, turned from one outline.
func _make_barrel() -> Node3D:
	var barrel := Node3D.new()
	var tall := 2.5
	var bands := 10
	var sides := 24
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var order := PackedInt32Array()
	for band in bands + 1:
		var up := float(band) / float(bands)
		var belly := sin(up * PI)
		var wide := 0.78 + 0.3 * belly
		for side in sides + 1:
			var around := TAU * float(side) / float(sides)
			var out := Vector3(cos(around), 0.0, sin(around))
			points.append(out * wide + Vector3(0.0, up * tall, 0.0))
			normals.append((out - Vector3(0.0, cos(up * PI) * 0.35, 0.0)).normalized())
			uvs.append(Vector2(float(side) / float(sides), 1.0 - up))
	for band in bands:
		for side in sides:
			var at := band * (sides + 1) + side
			order.append_array([at, at + 1, at + sides + 1, at + 1, at + sides + 2, at + sides + 1])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var staves := MeshInstance3D.new()
	staves.mesh = mesh
	var wood := _paint(Color.WHITE, false)
	wood.albedo_texture = _STAVES
	staves.material_override = wood
	barrel.add_child(staves)
	var lid := MeshInstance3D.new()
	var card := QuadMesh.new()
	card.size = Vector2(1.56, 1.56)
	lid.mesh = card
	# The picture is square, so the shader drops its corners.
	var trim := Shader.new()
	trim.code = "shader_type spatial;\nuniform sampler2D wood : source_color, filter_linear_mipmap;\nvoid fragment() {\n\tif (distance(UV, vec2(0.5)) > 0.5) discard;\n\tALBEDO = texture(wood, UV).rgb;\n\tROUGHNESS = 1.0;\n}"
	var skin := ShaderMaterial.new()
	skin.shader = trim
	skin.set_shader_parameter("wood", _LID)
	lid.material_override = skin
	lid.rotation.x = -PI * 0.5
	lid.position.y = tall - 0.07
	barrel.add_child(lid)
	barrel.add_child(_soft_shadow(1.7))
	barrel.rotation.y = randf() * TAU
	return barrel


func _soft_shadow(size: float) -> MeshInstance3D:
	var shadow := MeshInstance3D.new()
	var card := QuadMesh.new()
	card.size = Vector2(size, size) * 2.0
	shadow.mesh = card
	var dark := _paint(Color(0.0, 0.1, 0.25, 0.55), true)
	dark.albedo_texture = load("res://assets/neighborhoods/toontown_central/props/drop_shadow.png") as Texture2D
	shadow.material_override = dark
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.rotation.x = -PI * 0.5
	shadow.position.y = 0.05
	return shadow


func _make_tnt() -> Node3D:
	var holder := Node3D.new()
	var model := _prop("res://assets/minigames/ice_tnt.glb")
	if model == null:
		return holder
	holder.add_child(model)
	# A few sparks at the end of the fuse.
	var tip := model.find_child("fusetip", true, false) as Node3D
	if tip != null:
		var sparks := CPUParticles3D.new()
		var dot := SphereMesh.new()
		dot.radius = 0.12
		dot.height = 0.24
		dot.radial_segments = 6
		dot.rings = 3
		sparks.mesh = dot
		sparks.material_override = _paint(Color(1.0, 0.8, 0.25), true)
		sparks.amount = 14
		sparks.lifetime = 0.4
		sparks.direction = Vector3.UP
		sparks.spread = 70.0
		sparks.initial_velocity_min = 2.0
		sparks.initial_velocity_max = 5.0
		sparks.gravity = Vector3(0.0, -9.0, 0.0)
		tip.add_child(sparks)
	return holder


## A cartoon burst that swells for half a second, throws sparks, and leaves smoke.
func _kaboom(at: Vector3) -> void:
	var burst := Node3D.new()
	add_child(burst)
	burst.position = at
	burst.basis = _camera.global_transform.basis
	var layers: Array = [
		[1.12, 0.62, 13, Color(0.45, 0.08, 0.02)], [1.0, 0.54, 13, Color(0.95, 0.22, 0.05)],
		[0.76, 0.42, 11, Color(1.0, 0.58, 0.08)], [0.52, 0.28, 9, Color(1.0, 0.9, 0.25)], [0.27, 0.16, 8, Color(1.0, 1.0, 0.92)],
	]
	var pieces: Array[Node3D] = []
	for layer: Array in layers:
		var star: Array[Vector2] = []
		var spikes := int(layer[2])
		for point in spikes * 2:
			var reach := float(layer[0]) * randf_range(0.82, 1.12) if point % 2 == 0 else float(layer[1])
			star.append(Vector2.from_angle(TAU * float(point) / float(spikes * 2)) * reach)
		var piece := _flat(star, layer[3])
		piece.rotation.x = PI * 0.5
		piece.position.z = 0.03 * float(pieces.size() + 1)
		burst.add_child(piece)
		pieces.append(piece)
	burst.scale = Vector3.ONE * 0.4
	var tween := create_tween()
	tween.tween_property(burst, "scale", Vector3.ONE * 5.2, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(burst, "scale", Vector3.ONE * 0.01, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(burst.queue_free)
	_puff(at, 16, Color(0.36, 0.36, 0.4), 0.9, 1.3, 5.0, Vector3(0.0, 2.5, 0.0))
	_puff(at, 26, Color(1.0, 0.72, 0.15), 0.22, 0.7, 15.0, Vector3(0.0, -22.0, 0.0))


func _puff(at: Vector3, amount: int, color: Color, size: float, seconds: float, speed: float, pull: Vector3) -> void:
	var cloud := CPUParticles3D.new()
	var ball := SphereMesh.new()
	ball.radius = size
	ball.height = size * 2.0
	ball.radial_segments = 10
	ball.rings = 5
	ball.material = _paint(color, false)
	cloud.mesh = ball
	cloud.amount = amount
	cloud.lifetime = seconds
	cloud.one_shot = true
	cloud.explosiveness = 1.0
	cloud.direction = Vector3.UP
	cloud.spread = 180.0
	cloud.initial_velocity_min = speed * 0.4
	cloud.initial_velocity_max = speed
	cloud.damping_min = speed * 0.5
	cloud.damping_max = speed * 0.9
	cloud.gravity = pull
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 0.5))
	shrink.add_point(Vector2(0.25, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	cloud.scale_amount_curve = shrink
	# Placed first. A one-shot cloud lets go of everything the moment it is added.
	cloud.position = at
	add_child(cloud)
	get_tree().create_timer(seconds + 0.5).timeout.connect(cloud.queue_free)


# --- the snow around the rink ---------------------------------------------


## The same scene every time, so it is laid out from its own fixed numbers.
func _make_outdoors() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 1225
	var snow := _paint(Color(0.6, 0.71, 0.84), false)
	var bright := _paint(Color(0.7, 0.79, 0.89), false)
	var ground := MeshInstance3D.new()
	var field := PlaneMesh.new()
	field.size = Vector2(260.0, 200.0)
	ground.mesh = field
	ground.material_override = snow
	ground.position.y = -0.12
	add_child(ground)
	_make_fence()
	# Drifts heaped along the outside of the boards.
	for side: Array in [[Vector2(-21.0, 17.6), Vector2(21.0, 17.6)], [Vector2(-22.8, -15.0), Vector2(-22.8, 16.0)], [Vector2(22.8, -15.0), Vector2(22.8, 16.0)], [Vector2(-21.0, -17.4), Vector2(21.0, -17.4)]]:
		var from: Vector2 = side[0]
		var to: Vector2 = side[1]
		var count := int(from.distance_to(to) / 3.2)
		for step in count + 1:
			var spot := from.lerp(to, float(step) / float(count)) + Vector2(dice.randf_range(-0.5, 0.5), dice.randf_range(-0.4, 0.4))
			var low := 0.55 if from.y < -17.0 else 1.0
			var size := Vector3(dice.randf_range(2.0, 3.2), dice.randf_range(0.8, 1.6) * low, dice.randf_range(1.2, 1.7))
			# Drifts lie along the boards, never across them onto the ice.
			if is_equal_approx(from.x, to.x):
				size = Vector3(size.z, size.y, size.x)
			_mound(spot, size, bright if step % 2 == 0 else snow)
	for _hill in 26:
		var spot := Vector2(dice.randf_range(-64.0, 64.0), dice.randf_range(-24.0, 46.0))
		if absf(spot.x) < 30.0 and spot.y < 24.0:
			continue
		_mound(spot, Vector3(dice.randf_range(5.0, 11.0), dice.randf_range(1.0, 2.6), dice.randf_range(4.0, 8.0)), snow)
	var trees: Array[Vector2] = [
		Vector2(-29, 13), Vector2(-33, 4), Vector2(-28, -7), Vector2(-37, -13), Vector2(-40, 11), Vector2(-31, 21),
		Vector2(29, 12), Vector2(34, 3), Vector2(28.5, -8), Vector2(38, -12), Vector2(41, 10), Vector2(32, 21),
		Vector2(-20, 25), Vector2(-9, 28), Vector2(4, 26), Vector2(15, 28), Vector2(23, 25), Vector2(-46, 2), Vector2(47, 1),
	]
	for spot in trees:
		_pine(spot, dice.randf_range(0.8, 1.2), dice.randf() * TAU)
	_snowman(Vector2(-26.5, 3.0), 0.55)
	_snowfall()


func _mound(at: Vector2, size: Vector3, coat: Material) -> void:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 18
	ball.rings = 9
	var drift := MeshInstance3D.new()
	drift.mesh = ball
	drift.material_override = coat
	drift.position = _panda(at.x, at.y, -0.2)
	drift.scale = size
	add_child(drift)


## Low boards on the edge the tires bounce off, with a post every so often.
func _make_fence() -> void:
	var wood := _paint(Color(0.55, 0.36, 0.22), false)
	var cap := _paint(Color(0.74, 0.82, 0.92), false)
	for wall: Array in [
		[Vector2(0.0, _WALL.y + 0.25), Vector2(_WALL.x * 2.0 + 1.0, 0.5)], [Vector2(0.0, -_WALL.y - 0.25), Vector2(_WALL.x * 2.0 + 1.0, 0.5)],
		[Vector2(_WALL.x + 0.25, 0.0), Vector2(0.5, _WALL.y * 2.0)], [Vector2(-_WALL.x - 0.25, 0.0), Vector2(0.5, _WALL.y * 2.0)],
	]:
		var at: Vector2 = wall[0]
		var size: Vector2 = wall[1]
		_block(at, 0.4, Vector3(size.x, 0.8, size.y), wood)
		_block(at, 0.86, Vector3(size.x + 0.12, 0.16, size.y + 0.12), cap)
	for index in 5:
		var x := -_WALL.x - 0.25 + (_WALL.x * 2.0 + 0.5) * float(index) / 4.0
		for y: float in [-_WALL.y - 0.25, _WALL.y + 0.25]:
			_block(Vector2(x, y), 0.65, Vector3(0.8, 1.3, 0.8), wood)
			_block(Vector2(x, y), 1.4, Vector3(1.0, 0.22, 1.0), cap)
	for x: float in [-_WALL.x - 0.25, _WALL.x + 0.25]:
		_block(Vector2(x, 0.0), 0.65, Vector3(0.8, 1.3, 0.8), wood)
		_block(Vector2(x, 0.0), 1.4, Vector3(1.0, 0.22, 1.0), cap)


func _block(at: Vector2, high: float, size: Vector3, coat: Material) -> void:
	var box := BoxMesh.new()
	box.size = size
	var part := MeshInstance3D.new()
	part.mesh = box
	part.material_override = coat
	part.position = _panda(at.x, at.y, high)
	add_child(part)


func _cone(parent: Node3D, low: float, high: float, bottom: float, top: float, coat: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.height = high - low
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.radial_segments = 12
	mesh.rings = 1
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = coat
	part.position.y = (low + high) * 0.5
	parent.add_child(part)


func _pine(at: Vector2, size: float, turn: float) -> void:
	var tree := Node3D.new()
	add_child(tree)
	tree.position = _panda(at.x, at.y, 0.0)
	tree.scale = Vector3.ONE * size
	tree.rotation.y = turn
	_cone(tree, 0.0, 1.6, 0.5, 0.42, _paint(Color(0.42, 0.27, 0.17), false))
	var green := _paint(Color(0.13, 0.42, 0.33), false)
	var snow := _paint(Color(0.76, 0.85, 0.94), false)
	for tier in 3:
		var low := 1.2 + 2.0 * float(tier)
		var wide := 2.9 - 0.75 * float(tier)
		_cone(tree, low, low + 3.0, wide, 0.25, green)
		_cone(tree, low + 1.45, low + 3.08, wide * 0.7, 0.14, snow)
	tree.add_child(_soft_shadow(3.4))


func _snowman(at: Vector2, turn: float) -> void:
	var man := Node3D.new()
	add_child(man)
	man.position = _panda(at.x, at.y, 0.0)
	man.rotation.y = turn
	var snow := Color(0.78, 0.85, 0.94)
	for part: Array in [[1.1, 1.35], [2.85, 1.0], [4.2, 0.72]]:
		var ball := _ball(float(part[1]), snow)
		ball.position.y = float(part[0])
		man.add_child(ball)
	var coal := Color(0.1, 0.1, 0.12)
	for spot: Vector3 in [Vector3(-0.25, 4.4, 0.64), Vector3(0.25, 4.4, 0.64), Vector3(0.0, 3.25, 0.93), Vector3(0.0, 2.75, 1.0)]:
		var lump := _ball(0.1, coal)
		lump.position = spot
		man.add_child(lump)
	var nose := Node3D.new()
	nose.position = Vector3(0.0, 4.2, 0.65)
	nose.rotation.x = PI * 0.5
	man.add_child(nose)
	_cone(nose, 0.0, 0.75, 0.14, 0.02, _paint(Color(1.0, 0.5, 0.12), false))
	var scarf := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.5
	ring.outer_radius = 0.82
	scarf.mesh = ring
	scarf.material_override = _paint(Color(0.85, 0.16, 0.2), false)
	scarf.position.y = 3.62
	man.add_child(scarf)
	var hat := Node3D.new()
	hat.position.y = 4.75
	man.add_child(hat)
	var felt := _paint(Color(0.16, 0.16, 0.24), false)
	_cone(hat, 0.0, 0.12, 0.85, 0.85, felt)
	_cone(hat, 0.1, 0.95, 0.5, 0.56, felt)
	man.add_child(_soft_shadow(2.2))


func _snowfall() -> void:
	var flakes := CPUParticles3D.new()
	var dot := SphereMesh.new()
	dot.radius = 0.09
	dot.height = 0.18
	dot.radial_segments = 5
	dot.rings = 3
	dot.material = _paint(Color(1.0, 1.0, 1.0, 0.85), true)
	flakes.mesh = dot
	flakes.amount = 160
	flakes.lifetime = 9.0
	flakes.preprocess = 9.0
	flakes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flakes.emission_box_extents = Vector3(46.0, 1.0, 30.0)
	flakes.direction = Vector3(0.25, -1.0, 0.0)
	flakes.spread = 14.0
	flakes.gravity = Vector3.ZERO
	flakes.initial_velocity_min = 2.6
	flakes.initial_velocity_max = 4.2
	add_child(flakes)
	flakes.position = Vector3(0.0, 28.0, -4.0)


## A flat shape lying on the ice. Points are across, then forward.
func _flat(points: Array, color: Color) -> MeshInstance3D:
	var corners := PackedVector3Array()
	var middle := Vector2.ZERO
	for point: Vector2 in points:
		middle += point / float(points.size())
	for index in points.size():
		var here: Vector2 = points[index]
		var next: Vector2 = points[(index + 1) % points.size()]
		for corner: Vector2 in [middle, here, next]:
			corners.append(Vector3(corner.x, 0.0, -corner.y))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _paint(color, true)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _disc(radius: float, color: Color) -> MeshInstance3D:
	var rim: Array[Vector2] = []
	for point in 64:
		rim.append(Vector2.from_angle(TAU * float(point) / 64.0) * radius)
	var disc := _flat(rim, color)
	disc.position.y = _RADIUS * 0.5
	return disc


func _paint(color: Color, flat: bool) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	if flat:
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1.0:
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return paint


# --- words, cards, and sounds ---------------------------------------------


func _make_words() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 21
	add_child(layer)
	_panel = _PANEL.new()
	_panel.visible = false
	layer.add_child(_panel)


func _show_clock(on: bool) -> void:
	duration = _INPUT_TIME
	_clock_face.visible = on
	if on:
		_layout_clock(true)


## Everyone's score card, right to left from the clock.
func _make_cards() -> void:
	var count := party_size()
	for index in count:
		var card := _board
		if index != party_index():
			card = MinigameBoard.new()
			var rider: Dictionary = _RIDE.riders[index] if index < _RIDE.riders.size() else {}
			var look: Variant = rider.get("style", {})
			if look is Dictionary and not (look as Dictionary).is_empty():
				card.who = ToonStyle.from_dict(look)
			card.who_name = party_name(index)
			var state := ToonNet.latest("toon:%d" % party_peer(index))
			card.who_laff = Vector2i(int(state.get("hp", 15)), int(state.get("max_hp", 15)))
			_board.get_parent().add_child(card)
			card.visible = false
			card.open("avatar")
		card.move_to(Vector2(0.75 - 0.4 * float(count - 1 - index), 0.875))
		_cards.append(card)


func _ready_sound(file_name: String, loop: bool) -> AudioStreamPlayer:
	var player := ToonAudio.effect_player()
	var stream := _load_sfx(file_name)
	if stream != null:
		stream = stream.duplicate() as AudioStream
		stream.set("loop", loop)
	player.stream = stream
	add_child(player)
	return player


func _keep_playing(player: AudioStreamPlayer, on: bool) -> void:
	if on and not player.playing and not bool(player.get_meta("spent", false)):
		player.play()
		player.set_meta("spent", true)
	elif not on:
		player.stop()
		player.set_meta("spent", false)
