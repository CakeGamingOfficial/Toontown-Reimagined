extends RefCounted
## What the Think Tanks, buttons and Rough Drafts do in Trial and Error, worked out 0.05
## seconds at a time. Every player's computer runs this with the same seed, the same party and
## the same messages, so everybody sees the same game. Nothing in here may look at a Toon's
## place, the frame time or any other random number.

const _GAME := preload("res://scenes/buildings/field_trials_rules.gd")
const _PLACE := preload("res://scenes/buildings/field_trials_place.gd")
const _STEP := 0.05

## A Rough Draft's state.
const WALK := 0
const CHASE := 1
const REST := 2
const FALLEN := 3
const STAND := 4

## What `tell` is called with: one of these, a number and a place.
const TELL_NEXT := 0
const TELL_START := 1
const TELL_PRESS := 2
const TELL_HOT := 3
const TELL_FADE := 4
const TELL_SPY := 5
const TELL_FALL := 6

const CHASE_TIME := 4.5
const FALL_TIME := 2.5
const LOST_TIME := 1.5
const _WALKS: Array[float] = [4.5, 5.0, 5.5, 6.0, 6.5]
const _CHASES: Array[float] = [7.4, 8.0, 8.6, 9.2, 9.8]
const _SIGHTS: Array[float] = [12.0, 13.0, 14.0, 15.0, 16.0]
const _RESTS: Array[float] = [8.0, 7.5, 7.0, 6.5, 6.0]
## How quickly feet grip on the ice, a second.
const GRIP := 1.6
const _CRASH := 5.5


class Draft:
	var state := STAND
	var x := 0.0
	var z := 0.0
	## Where it was a step ago, to draw it in between.
	var was_x := 0.0
	var was_z := 0.0
	var h := 0.0
	var speed := Vector2.ZERO
	var age := 0.0
	var clock := 0.0
	var chase := 0.0
	## Since anybody last said where the Toon he is after went.
	var unseen := 0.0
	var peer := 0
	var path := PackedVector2Array()
	var leg := 0
	var look := 0.0

	func awake() -> bool:
		return state == WALK or state == CHASE


var tell: Callable
var age := 0.0
var trial := 0
var order := PackedInt32Array()
var booths := PackedInt32Array()
## When this break began, and when this trial did (or -1).
var break_from := 0.0
var live_from := -1.0
var faded := false
var opened := false
var lit := PackedByteArray()
var lit_count := 0
## How many buttons each trial has. The server adds to it.
var needs: Array = []
var drafts: Array[Draft] = []
var _seed := 1
var _stars := 1
var _place: _PLACE
var _dice := RandomNumberGenerator.new()


func begin(rolled: int, stars: int, party: int, place: _PLACE) -> void:
	_seed = rolled
	_stars = clampi(stars, 1, 5) - 1
	_place = place
	_dice.seed = rolled * 16 + 7
	order = _GAME.order(rolled)
	booths = _GAME.booths(rolled)
	needs = [_GAME.needed(party)]
	lit.resize(_GAME.BUTTONS)
	lit.fill(0)
	for index: int in _GAME.drafts(stars, party):
		var draft := Draft.new()
		var desk := _place.cell_middle(_place.cell_of(_place.desks[index].x, _place.desks[index].y))
		draft.x = desk.x
		draft.z = desk.y
		draft.was_x = desk.x
		draft.was_z = desk.y
		draft.h = _dice.randf_range(-180.0, 180.0)
		drafts.append(draft)


## The trial that is on, or -1 in a break and once it has worn off.
func effect() -> int:
	return order[trial] if live() and not faded else -1


func live() -> bool:
	return live_from >= 0.0 and not opened


func sight() -> float:
	var now := effect()
	return _SIGHTS[_stars] * (0.6 if now == _GAME.SHRINK or now == _GAME.DARK else 1.0)


func step() -> void:
	age += _STEP
	if opened:
		return
	if live_from < 0.0:
		if age >= break_from + _GAME.BREAK - 0.0001:
			_start()
	elif not faded and age - live_from >= _GAME.EFFECT:
		faded = true
		tell.call(TELL_FADE, order[trial], Vector2.ZERO)
	for index: int in drafts.size():
		_move(index)


func _start() -> void:
	live_from = age
	faded = false
	while needs.size() <= trial:
		needs.append(needs[-1])
	lit.fill(0)
	lit_count = 0
	for button: int in _GAME.lit(_seed, needs, trial):
		lit[button] = 1
		lit_count += 1
	for draft: Draft in drafts:
		_walk(draft)
	tell.call(TELL_START, order[trial], Vector2.ZERO)


func act(op: String, peer: int, n: int, x: float, z: float) -> void:
	match op:
		"press":
			_press(n)
		"see":
			_spy(n, peer, Vector2(x, z))
		"bump":
			if n >= 0 and n < drafts.size() and drafts[n].awake():
				_rest(drafts[n], REST, _RESTS[_stars])
		"open":
			if not opened:
				opened = true
				_calm()


func _press(n: int) -> void:
	if not live() or n < 0 or n >= _GAME.BUTTONS or lit[n] == 0:
		return
	lit[n] = 0
	lit_count -= 1
	tell.call(TELL_PRESS, n, _place.buttons[n])
	if lit_count > 0:
		return
	var booth := booths[trial]
	trial += 1
	live_from = -1.0
	break_from = age
	_calm()
	tell.call(TELL_HOT, booth, Vector2.ZERO)
	if trial < _GAME.TRIALS:
		tell.call(TELL_NEXT, order[trial], Vector2.ZERO)


func _calm() -> void:
	for draft: Draft in drafts:
		draft.state = STAND
		draft.age = 0.0
		draft.speed = Vector2.ZERO
		draft.was_x = draft.x
		draft.was_z = draft.z


## Somebody says a Rough Draft can see them. Two at most go after the same Toon.
func _spy(n: int, peer: int, spot: Vector2) -> void:
	if not live() or n < 0 or n >= drafts.size() or not drafts[n].awake():
		return
	var draft := drafts[n]
	if draft.state == CHASE and draft.peer != peer:
		return
	if draft.state == WALK:
		var others := 0
		for other: Draft in drafts:
			if other.state == CHASE and other.peer == peer:
				others += 1
		if others >= 2:
			return
		draft.state = CHASE
		draft.age = 0.0
		draft.chase = CHASE_TIME
		draft.peer = peer
		tell.call(TELL_SPY, n, Vector2(draft.x, draft.z))
	draft.unseen = 0.0
	_head_for(draft, spot)


func _rest(draft: Draft, state: int, seconds: float) -> void:
	draft.state = state
	draft.age = 0.0
	draft.clock = seconds
	draft.speed = Vector2.ZERO
	draft.was_x = draft.x
	draft.was_z = draft.z


func _walk(draft: Draft) -> void:
	draft.state = WALK
	draft.age = 0.0
	var goal := _place.desks[_dice.randi_range(0, _place.desks.size() - 1)]
	if _dice.randf() < 0.5:
		goal = _place.drops[_dice.randi_range(0, _GAME.BUTTONS - 1)]
	_head_for(draft, goal)


func _head_for(draft: Draft, goal: Vector2) -> void:
	draft.leg = 0
	draft.look = 0.0
	if _place.open_line(Vector2(draft.x, draft.z), goal, _PLACE.DRAFT_R):
		draft.path = PackedVector2Array([goal])
		return
	_place.route(draft.x, draft.z, PackedInt32Array([_place.cell_of(goal.x, goal.y)]), draft.path)


func _move(index: int) -> void:
	var draft := drafts[index]
	draft.was_x = draft.x
	draft.was_z = draft.z
	draft.age += _STEP
	if draft.state == STAND:
		return
	if draft.state == REST or draft.state == FALLEN:
		draft.clock -= _STEP
		if draft.clock <= 0.0:
			_walk(draft)
		return
	if draft.state == CHASE:
		draft.chase -= _STEP
		draft.unseen += _STEP
		if draft.chase <= 0.0:
			_rest(draft, REST, _RESTS[_stars])
			return
		if draft.unseen > LOST_TIME + 0.5 or draft.leg >= draft.path.size() and draft.unseen > 0.7:
			_rest(draft, REST, LOST_TIME)
			return
	elif draft.leg >= draft.path.size() or draft.age > 20.0:
		_walk(draft)
	var spot := Vector2(draft.x, draft.z)
	_next_leg(draft, spot)
	var now := effect()
	var pace := _CHASES[_stars] if draft.state == CHASE else _WALKS[_stars]
	if now == _GAME.GRAVITY or now == _GAME.SHRINK:
		pace *= 0.75
	var want := Vector2.ZERO
	if draft.leg < draft.path.size():
		want = (draft.path[draft.leg] - spot).limit_length(1.0) * pace
	# They keep a little apart, so two never walk inside each other.
	for other: Draft in drafts:
		var gap := spot - Vector2(other.x, other.z)
		if other != draft and gap.length_squared() < 6.25 and gap.length_squared() > 0.0001:
			want += gap.normalized() * 2.0
	if now == _GAME.ICE:
		draft.speed += (want - draft.speed) * GRIP * _STEP
	else:
		draft.speed = want
	var goal := spot + draft.speed * _STEP
	var clear := _place.out_of(goal.x, goal.y, _PLACE.DRAFT_R)
	clear = Vector2(clampf(clear.x, -_PLACE.SIDE, _PLACE.SIDE), clampf(clear.y, -_PLACE.SIDE, _PLACE.SOUTH))
	if now == _GAME.ICE and clear.distance_to(goal) > 0.01:
		if draft.state == CHASE and draft.speed.length() > _CRASH:
			draft.x = clear.x
			draft.z = clear.y
			_rest(draft, FALLEN, FALL_TIME)
			tell.call(TELL_FALL, index, clear)
			return
		draft.speed = (clear - spot) / _STEP
	draft.x = clear.x
	draft.z = clear.y
	if want.length_squared() > 0.04:
		draft.h = rad_to_deg(atan2(-want.x, -want.y))


## On to the next corner. Now and then he looks whether he can cut one.
func _next_leg(draft: Draft, spot: Vector2) -> void:
	var near := 1.2 if effect() == _GAME.ICE else 0.5
	while draft.leg < draft.path.size() and spot.distance_to(draft.path[draft.leg]) < near:
		draft.leg += 1
	draft.look -= _STEP
	if draft.look > 0.0:
		return
	draft.look = 0.25
	for ahead: int in [5, 2]:
		var leg := mini(draft.leg + ahead, draft.path.size() - 1)
		if leg > draft.leg and _place.open_line(spot, draft.path[leg], _PLACE.DRAFT_R):
			draft.leg = leg
			return
