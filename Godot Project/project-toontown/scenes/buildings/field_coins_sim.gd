extends RefCounted
## What the coins, Money Bags and Short Changes do in Inflation, worked out 0.05 seconds at
## a time. Every player's computer runs this with the same seed, the same party and the same
## messages, so everybody sees the same game. Nothing in here may look at a Toon's place, the
## frame time or any other random number.

const _RULES := preload("res://scenes/buildings/field_coins_rules.gd")
const _PLACE := preload("res://scenes/buildings/field_coins_place.gd")
const _STEP := 0.05
const _GRAIN := 1.0 / 256.0
const POOL := 20

## A coin's state.
const NONE := 0
const PRINTING := 1
const RESTING := 2
const ROLLING := 3
const HELD := 4
const STOLEN := 5

## A Money Bags' state. From FULL on he is no danger to anybody.
const WALK := 0
const WARN := 1
const HOP := 2
const LAND := 3
const GULP := 4
const FULL := 5
const BALL := 6
const PUSHED := 7
const SLOTTED := 8
const GONE := 9

## A Short Change's state.
const AWAY := 0
const SEEK := 1
const CARRY := 2
const FLAT := 3
const FLEE := 4
const LEFT := 5

## What `tell` is called with: one of these, two numbers and a place.
const TELL_PRINT := 0
const TELL_CLINK := 1
const TELL_EAT := 2
const TELL_STOMP := 3
const TELL_FULL := 4
const TELL_POP := 5
const TELL_STOLEN := 6
const TELL_BOWLED := 7
const TELL_PUFF := 8
const TELL_SLOT := 9
const TELL_LOST := 10

const PRINT_TIME := 1.0
const GULP_TIME := 0.8
const WARN_TIME := 0.5
const HOP_TIME := 0.5
const REST_TIME := 1.0
const FULL_TIME := 1.2
const SLOT_TIME := 0.6
const FLAT_TIME := 1.5
const RING_FROM := 3.0
const RING_SPEED := 14.0
const COIN_SPEED := 22.0
const COIN_REACH := 40.0
const COIN_LAST := 20.0
## A coin comes off this many walls and stops at the next.
const BOUNCES := 2
const _STOMP_GAP: Array[float] = [8.0, 7.0, 6.0, 5.2, 4.5]
const _RING: Array[float] = [9.0, 12.5, 16.0]
const _PRINT_GAP: Array[float] = [3.0, 2.5, 2.0, 2.0]
const _THIEF_SPEED: Array[float] = [4.5, 5.0, 5.5, 6.0, 6.5]
const _THIEF_REST: Array[float] = [20.0, 17.5, 15.0, 12.5, 10.0]
const _THIEF_BACK: Array[float] = [25.0, 22.0, 19.0, 16.0, 13.0]
## A Short Change who gets nowhere for this many looks round, half a second each, gives up.
const _GIVE_UP := 8


class Coin:
	var serial := 0
	var state := 0
	var x := 0.0
	var z := 0.0
	## Where it was a step ago, to draw it in between.
	var was_x := 0.0
	var was_z := 0.0
	var h := 0.0
	var age := 0.0
	var left := 0.0
	## Which of the six spots it fills, or -1.
	var spot := -1
	var peer := 0
	var bounces := 0


class Bag:
	var state := 0
	var x := 0.0
	var z := 0.0
	var was_x := 0.0
	var was_z := 0.0
	var h := 0.0
	var age := 0.0
	var clock := 0.0
	var fed := 0
	var need := 1
	var goal := 1
	var points := PackedVector2Array()
	## Seconds since his last landing, or -1 when no ring is running.
	var ring := -1.0
	var stage := 1
	var ring_x := 0.0
	var ring_z := 0.0
	var ring_stage := 1
	var gulp_next := false
	var peer := 0
	var held_at := 0.0
	var slot := -1

	func part() -> float:
		return float(fed) / float(maxi(need, 1))

	func reach() -> float:
		return _RULES.BAG_R * (1.0 + 0.55 * part())

	func hungry() -> bool:
		return state <= GULP

	func round_now() -> bool:
		return state == FULL or state == BALL


class Thief:
	var state := 0
	var x := 0.0
	var z := 0.0
	var was_x := 0.0
	var was_z := 0.0
	var h := 0.0
	var age := 0.0
	var wait := 0.0
	var think := 0.0
	## The pool place of the coin he is after or has, and the coin that was in it.
	var coin := -1
	var serial := 0
	var loop := 0
	var fell := false
	## The way he is going, how far along it he is, and which way round a ball he goes.
	var path := PackedVector2Array()
	var leg := 0
	var side := 0.0
	var seen_x := 0.0
	var seen_z := 0.0
	var idle := 0

	func loose() -> bool:
		return state == SEEK or state == CARRY


var age := 0.0
var opened := false
## The room: its walls, and where everything in it is.
var place: _PLACE
var coins: Array[Coin] = []
var bags: Array[Bag] = []
var thieves: Array[Thief] = []
var tell: Callable
var _stars := 1
var _print_gap := 3.0
var _print: Array[float] = [0.0, 0.0]
var _serial := 0
var _goals := PackedInt32Array()
var _goal_of := PackedInt32Array()


func begin(seed_value: int, stars: int, toons: int, room: _PLACE) -> void:
	place = room
	var roll := RandomNumberGenerator.new()
	roll.seed = maxi(seed_value, 1)
	_stars = clampi(stars, 1, 5) - 1
	_print_gap = _PRINT_GAP[clampi(toons, 1, 4) - 1]
	for index: int in POOL:
		coins.append(Coin.new())
	for spot: int in place.spots.size():
		var coin := coins[spot]
		_serial += 1
		coin.serial = _serial
		coin.state = RESTING
		coin.spot = spot
		_put_coin(coin, place.spots[spot].x, place.spots[spot].y)
	for index: int in _RULES.BAGS:
		var bag := Bag.new()
		bag.need = _RULES.needed(toons)
		_pick_points(bag, place.homes[index], roll)
		bag.x = bag.points[0].x
		bag.z = bag.points[0].y
		bag.was_x = bag.x
		bag.was_z = bag.z
		bag.clock = _STOMP_GAP[_stars] * roll.randf_range(0.4, 1.0)
		bags.append(bag)
	for index: int in _RULES.thieves(stars, toons):
		var thief := Thief.new()
		var home := place.holes[index % 4]
		thief.x = home.x
		thief.z = home.y
		thief.was_x = home.x
		thief.was_z = home.y
		thief.wait = 6.0 + 4.0 * float(index)
		thief.loop = index % 4
		# Long enough ago that he isn't drawn going back into his corner.
		thief.age = 1.0
		thieves.append(thief)


## Five places in his own room to walk between, at least 8 apart. Nothing stands in there,
## so he can walk straight from any of them to any other.
func _pick_points(bag: Bag, home: Rect2, roll: RandomNumberGenerator) -> void:
	for index: int in 5:
		var best := Vector2.ZERO
		var best_gap := -1.0
		for attempt: int in 24:
			var at := (home.position + home.size * Vector2(roll.randf(), roll.randf())).snappedf(_GRAIN)
			var gap := 99.0
			for other: Vector2 in bag.points:
				gap = minf(gap, other.distance_to(at))
			if gap > best_gap:
				best_gap = gap
				best = at
			if gap >= 8.0:
				break
		bag.points.append(best)


## A message everybody has. It is used on the step it was stamped for.
func act(op: String, peer: int, n: int, x: float, z: float, h: float) -> void:
	match op:
		"grab":
			_grab(peer, n)
		"roll":
			var coin := _held(n)
			if coin != null:
				var from := place.clean_coin(x, z)
				_put_coin(coin, from.x, from.y)
				coin.state = ROLLING
				coin.h = h
				coin.left = COIN_REACH
				coin.bounces = 0
				coin.peer = peer
		"drop", "free":
			_drop(n, x, z, op == "drop")
		"lose":
			var coin := _held(n)
			if coin == null:
				return
			_drop(n, x, z, true)
			var who := int(h)
			if who >= 0 and who < thieves.size() and thieves[who].state == SEEK:
				_pick_up(who, coins.find(coin))
		"feed":
			_fill(int(x), z, h)
		"slot":
			var bag := _ball(n)
			if bag != null and bag.state == PUSHED:
				bag.state = SLOTTED
				bag.slot = clampi(int(x), 0, _RULES.SLOTS - 1)
				bag.age = 0.0
				bag.x = signf(place.slots[bag.slot].x) * _RULES.SLOT_X
				bag.z = place.slots[bag.slot].y
				_say(TELL_SLOT, bags.find(bag), bag.slot, bag.x, bag.z)
		"bowl":
			if n >= 0 and n < thieves.size():
				_bowl(n)
		"open":
			opened = true
			for thief: Thief in thieves:
				if thief.state == CARRY:
					_drop_stolen(thief)
				thief.state = FLEE if thief.state != AWAY else LEFT
				thief.path.clear()
				thief.think = 0.0
				thief.idle = 0


func coin_of(serial: int) -> Coin:
	for coin: Coin in coins:
		if coin.state != NONE and coin.serial == serial:
			return coin
	return null


func slot_free(slot: int) -> bool:
	for bag: Bag in bags:
		if bag.slot == slot:
			return false
	return true


func step() -> void:
	age += _STEP
	for coin: Coin in coins:
		coin.was_x = coin.x
		coin.was_z = coin.z
	_print_coins()
	for index: int in coins.size():
		_step_coin(coins[index])
	for index: int in bags.size():
		_step_bag(index)
	for index: int in thieves.size():
		_step_thief(index)
	for coin: Coin in coins:
		if coin.state == RESTING and coin.spot < 0:
			coin.left -= _STEP
			if coin.left <= 0.0:
				coin.state = NONE
				_say(TELL_LOST, coin.serial, 0, coin.x, coin.z)


func _print_coins() -> void:
	for machine: int in 2:
		_print[machine] = minf(_print[machine] + _STEP, _print_gap)
		if _print[machine] < _print_gap - 0.0001:
			continue
		var spot := _empty_spot(machine * 3)
		if spot < 0:
			continue
		var free := -1
		for index: int in POOL:
			if coins[index].state == NONE:
				free = index
				break
		if free < 0:
			return
		_print[machine] = 0.0
		_serial = _serial % _RULES.COIN_TOP + 1
		var coin := coins[free]
		coin.serial = _serial
		coin.state = PRINTING
		coin.spot = spot
		coin.age = 0.0
		coin.peer = 0
		_put_coin(coin, place.chutes[machine].x, place.chutes[machine].y)
		coin.h = rad_to_deg(atan2(-(place.spots[spot].x - coin.x), -(place.spots[spot].y - coin.z)))
		_say(TELL_PRINT, machine, coin.serial, coin.x, coin.z)


func _empty_spot(first: int) -> int:
	for spot: int in range(first, first + 3):
		var at := place.spots[spot]
		var taken := false
		for coin: Coin in coins:
			if coin.spot == spot and (coin.state == RESTING or coin.state == PRINTING):
				taken = true
				break
		if taken:
			continue
		for bag: Bag in bags:
			if bag.round_now() and _RULES.in_circle(at.x, at.y, Vector2(bag.x, bag.z), _RULES.BALL_R + _RULES.COIN_R) > 0.0:
				taken = true
				break
		if not taken:
			return spot
	return -1


func _put_coin(coin: Coin, x: float, z: float) -> void:
	coin.x = snappedf(x, _GRAIN)
	coin.z = snappedf(z, _GRAIN)
	coin.was_x = coin.x
	coin.was_z = coin.z


func _step_coin(coin: Coin) -> void:
	if coin.state == PRINTING:
		coin.age += _STEP
		var goal := place.spots[coin.spot]
		var chute := place.chutes[floori(coin.spot / 3.0)]
		var part := minf(coin.age / PRINT_TIME, 1.0)
		coin.x = snappedf(lerpf(chute.x, goal.x, part), _GRAIN)
		coin.z = snappedf(lerpf(chute.y, goal.y, part), _GRAIN)
		if part >= 1.0:
			coin.state = RESTING
		return
	if coin.state != ROLLING:
		return
	var turn := deg_to_rad(coin.h)
	var far := COIN_SPEED * _STEP
	var x := coin.x - sin(turn) * far
	var z := coin.z - cos(turn) * far
	var wall := place.coin_wall(coin.x, coin.z, x, z)
	if wall.z > 0.0 or _ball_stops(coin, x, z):
		_say(TELL_CLINK, coin.serial, coin.peer, coin.x, coin.z)
		coin.bounces += 1
		if wall.z != 1.0 or coin.bounces > BOUNCES:
			_stop_coin(coin)
		else:
			# Off a wall it goes on at the same slant, and hasn't moved this step.
			coin.h = snappedf(_PLACE.bounced(coin.h, wall), _GRAIN)
		return
	coin.x = snappedf(x, _GRAIN)
	coin.z = snappedf(z, _GRAIN)
	coin.left -= far
	for index: int in thieves.size():
		var thief := thieves[index]
		if thief.loose() and _RULES.in_circle(coin.x, coin.z, Vector2(thief.x, thief.z), _RULES.COIN_R + _RULES.THIEF_R) > 0.0:
			_bowl(index)
	for index: int in bags.size():
		var bag := bags[index]
		if bag.hungry() and _RULES.in_circle(coin.x, coin.z, Vector2(bag.x, bag.z), _RULES.COIN_R + bag.reach()) > 0.0:
			_eat(index, coin)
			return
	if coin.left <= 0.0:
		_stop_coin(coin)


func _stop_coin(coin: Coin) -> void:
	coin.state = RESTING
	coin.spot = -1
	coin.left = COIN_LAST


func _ball_stops(coin: Coin, x: float, z: float) -> bool:
	for bag: Bag in bags:
		if bag.round_now() and _deeper(coin, x, z, Vector2(bag.x, bag.z), _RULES.BALL_R + _RULES.COIN_R):
			return true
	return false


func _deeper(coin: Coin, x: float, z: float, at: Vector2, reach: float) -> bool:
	var deep := _RULES.in_circle(x, z, at, reach)
	return deep > 0.0 and deep > _RULES.in_circle(coin.x, coin.z, at, reach)


## He counts every coin, but only the server's word makes him full. So if two computers
## ever disagreed, he could still be filled.
func _eat(index: int, coin: Coin) -> void:
	var bag := bags[index]
	coin.state = NONE
	bag.fed = mini(bag.fed + 1, bag.need - 1)
	bag.stage = _stage(bag)
	if bag.state == HOP:
		bag.gulp_next = true
	elif bag.state != GULP:
		bag.state = GULP
		bag.age = 0.0
		bag.clock = maxf(bag.clock, 1.0) if bag.clock > 0.0 else _STOMP_GAP[_stars]
	_say(TELL_EAT, index, coin.serial, bag.x, bag.z)


func _stage(bag: Bag) -> int:
	if bag.fed * 3 < bag.need:
		return 1
	return 2 if bag.fed * 3 < bag.need * 2 else 3


func _fill(index: int, x: float, z: float) -> void:
	if index < 0 or index >= bags.size() or not bags[index].hungry():
		return
	var bag := bags[index]
	bag.state = FULL
	bag.age = 0.0
	bag.fed = bag.need
	bag.stage = 3
	bag.ring = -1.0
	var at := place.in_home(index, x, z)
	bag.x = snappedf(at.x, _GRAIN)
	bag.z = snappedf(at.y, _GRAIN)
	_say(TELL_FULL, index, 0, bag.x, bag.z)


func _step_bag(index: int) -> void:
	var bag := bags[index]
	bag.was_x = bag.x
	bag.was_z = bag.z
	bag.age += _STEP
	if bag.ring >= 0.0:
		bag.ring += _STEP
		if RING_FROM + bag.ring * RING_SPEED > ring_size(bag.ring_stage):
			bag.ring = -1.0
	match bag.state:
		WALK:
			bag.clock -= _STEP
			if bag.clock <= 0.0001:
				bag.state = WARN
				bag.age = 0.0
				return
			_walk_bag(bag)
		WARN:
			if bag.age >= WARN_TIME - 0.0001:
				bag.state = HOP
				bag.age = 0.0
		HOP:
			if bag.age >= HOP_TIME - 0.0001:
				bag.ring = 0.0
				bag.ring_x = bag.x
				bag.ring_z = bag.z
				bag.ring_stage = bag.stage
				bag.state = GULP if bag.gulp_next else LAND
				bag.gulp_next = false
				bag.age = 0.0
				bag.clock = _STOMP_GAP[_stars]
				_say(TELL_STOMP, index, bag.stage, bag.x, bag.z)
		LAND:
			if bag.age >= REST_TIME - 0.0001:
				bag.state = WALK
		GULP:
			if bag.age >= GULP_TIME - 0.0001:
				bag.state = WALK
		FULL:
			if bag.age >= FULL_TIME - 0.0001:
				bag.state = BALL
				_say(TELL_POP, index, 0, bag.x, bag.z)
				# He rolls clear of the walls, so somebody can get behind him.
				var at := place.clean_ball(bag.x, bag.z)
				bag.x = snappedf(at.x, _GRAIN)
				bag.z = snappedf(at.y, _GRAIN)
				bag.was_x = bag.x
				bag.was_z = bag.z
		SLOTTED:
			var goal := signf(place.slots[bag.slot].x) * 55.0
			bag.x = snappedf(move_toward(bag.x, goal, 11.6 / SLOT_TIME * _STEP), _GRAIN)
			if bag.age >= SLOT_TIME - 0.0001:
				bag.state = GONE


## He walks from place to place, and turns to the next one when a ball is in his way.
func _walk_bag(bag: Bag) -> void:
	var speed := (5.0 - 1.5 * bag.part()) * _STEP
	for attempt: int in bag.points.size():
		var goal := bag.points[bag.goal]
		var dx := goal.x - bag.x
		var dz := goal.y - bag.z
		var far := sqrt(dx * dx + dz * dz)
		if far <= speed:
			bag.goal = (bag.goal + 1) % bag.points.size()
			continue
		var x := bag.x + dx / far * speed
		var z := bag.z + dz / far * speed
		if _ball_in_way(bag, x, z):
			bag.goal = (bag.goal + 1) % bag.points.size()
			continue
		bag.x = snappedf(x, _GRAIN)
		bag.z = snappedf(z, _GRAIN)
		bag.h = rad_to_deg(atan2(-dx, -dz))
		return


func _ball_in_way(bag: Bag, x: float, z: float) -> bool:
	for other: Bag in bags:
		if other == bag or not other.round_now():
			continue
		var at := Vector2(other.x, other.z)
		var deep := _RULES.in_circle(x, z, at, bag.reach() + _RULES.BALL_R)
		if deep > 0.0 and deep > _RULES.in_circle(bag.x, bag.z, at, bag.reach() + _RULES.BALL_R):
			return true
	return false


static func ring_size(stage: int) -> float:
	return _RING[clampi(stage, 1, 3) - 1]


func _step_thief(index: int) -> void:
	var thief := thieves[index]
	thief.was_x = thief.x
	thief.was_z = thief.z
	thief.age += _STEP
	match thief.state:
		AWAY:
			thief.wait -= _STEP
			if thief.wait <= 0.0001:
				thief.state = SEEK
				thief.age = 0.0
				thief.think = 0.0
				thief.coin = -1
				thief.idle = 0
				thief.path.clear()
		SEEK:
			_seek(index)
		CARRY:
			var coin := coins[thief.coin]
			if coin.state != STOLEN or coin.serial != thief.serial:
				# A Toon had already reached for it.
				thief.coin = -1
				thief.state = SEEK
				thief.think = 0.0
				return
			if thief.path.is_empty():
				_plan_home(thief)
			if _follow(index, _THIEF_SPEED[_stars] * 0.85):
				coin.state = NONE
				thief.coin = -1
				thief.state = AWAY
				thief.age = 0.0
				thief.wait = _THIEF_REST[_stars]
				return
			if thief.state == CARRY:
				_put_coin(coin, thief.x, thief.z)
		FLAT:
			if thief.age >= FLAT_TIME - 0.0001:
				_puff(index, _THIEF_BACK[_stars])
		FLEE:
			if thief.path.is_empty():
				_plan_home(thief)
			if _follow(index, 11.0):
				thief.state = LEFT
				thief.age = 0.0


## He is gone in a puff, so there is no walking off to draw. He comes back out of the hole
## that is nearest to where he was.
func _puff(index: int, wait: float) -> void:
	var thief := thieves[index]
	thief.state = LEFT if opened else AWAY
	thief.age = 1.0
	thief.wait = wait
	_say(TELL_PUFF, index, 0, thief.x, thief.z)
	var best := INF
	var home := place.holes[0]
	for hole: Vector2 in place.holes:
		var gap := (hole.x - thief.x) * (hole.x - thief.x) + (hole.y - thief.z) * (hole.y - thief.z)
		if gap < best:
			best = gap
			home = hole
	thief.x = home.x
	thief.z = home.y
	thief.was_x = home.x
	thief.was_z = home.y


## The way to the nearest hole.
func _plan_home(thief: Thief) -> void:
	_goals.clear()
	for hole: Vector2 in place.holes:
		_goals.append(place.cell_of(hole.x, hole.y))
	var found := place.route(thief.x, thief.z, _goals, thief.path)
	thief.path.append(place.holes[maxi(found, 0)])
	thief.leg = 0
	thief.side = 0.0


## Along his way, cutting corners he can see past. True once he is at the end of it.
func _follow(index: int, speed: float) -> bool:
	var thief := thieves[index]
	thief.think -= _STEP
	if thief.think <= 0.0001:
		thief.think = 0.5
		var from := Vector2(thief.x, thief.z)
		for ahead: int in range(mini(thief.leg + 4, thief.path.size() - 1), thief.leg, -1):
			if place.open_line(from, thief.path[ahead], _RULES.THIEF_R + 0.05):
				thief.leg = ahead
				break
		if absf(thief.x - thief.seen_x) + absf(thief.z - thief.seen_z) < 0.6:
			thief.idle += 1
			thief.side = 0.0
		else:
			thief.idle = 0
		thief.seen_x = thief.x
		thief.seen_z = thief.z
		if thief.idle >= _GIVE_UP:
			# A ball fills the doorway. He drops what he has and tries again from another hole.
			if thief.state == CARRY:
				_drop_stolen(thief)
			_puff(index, 4.0)
			return false
	if thief.leg < thief.path.size() and _go(thief, thief.path[thief.leg].x, thief.path[thief.leg].y, speed):
		thief.leg += 1
	return thief.leg >= thief.path.size()


func _seek(index: int) -> void:
	var thief := thieves[index]
	if thief.coin >= 0:
		var coin := coins[thief.coin]
		if coin.state != RESTING or coin.serial != thief.serial:
			thief.coin = -1
			thief.path.clear()
			thief.think = 0.0
	if thief.coin < 0 and (thief.path.is_empty() or thief.think <= 0.0001):
		_look_for_coin(index)
	var after := thief.coin
	var there := _follow(index, _THIEF_SPEED[_stars] * (1.0 if after >= 0 else 0.6))
	if thief.state != SEEK:
		return
	if after >= 0:
		var coin := coins[after]
		if there or _RULES.in_circle(thief.x, thief.z, Vector2(coin.x, coin.z), 1.2) > 0.0:
			_pick_up(index, after)
			_say(TELL_STOLEN, index, 0, thief.x, thief.z)
	elif there:
		thief.loop = (thief.loop + 1) % place.loop.size()
		thief.path.clear()


## The coin with the shortest way to it that nobody else is after. With none about, he goes
## round the machines.
func _look_for_coin(index: int) -> void:
	var thief := thieves[index]
	_goals.clear()
	_goal_of.clear()
	for which: int in coins.size():
		var coin := coins[which]
		if coin.state != RESTING:
			continue
		var wanted := false
		for other: int in thieves.size():
			if other != index and thieves[other].state == SEEK and thieves[other].coin == which:
				wanted = true
				break
		if not wanted:
			_goals.append(place.cell_of(coin.x, coin.z))
			_goal_of.append(which)
	thief.leg = 0
	thief.side = 0.0
	var found := place.route(thief.x, thief.z, _goals, thief.path)
	if found >= 0:
		thief.coin = _goal_of[found]
		thief.serial = coins[thief.coin].serial
		thief.path.append(Vector2(coins[thief.coin].x, coins[thief.coin].z))
		return
	if thief.path.is_empty():
		var goal := place.loop[thief.loop]
		_goals.clear()
		_goals.append(place.cell_of(goal.x, goal.y))
		place.route(thief.x, thief.z, _goals, thief.path)
		thief.path.append(goal)


func _pick_up(index: int, which: int) -> void:
	var thief := thieves[index]
	var coin := coins[which]
	coin.state = STOLEN
	coin.spot = -1
	thief.coin = which
	thief.serial = coin.serial
	thief.state = CARRY
	thief.path.clear()
	thief.think = 0.0
	thief.idle = 0


## One step toward a place, sliding along whatever is in the way. True once he is there.
func _go(thief: Thief, goal_x: float, goal_z: float, speed: float) -> bool:
	var dx := goal_x - thief.x
	var dz := goal_z - thief.z
	var far := sqrt(dx * dx + dz * dz)
	var pace := speed * _STEP
	if far <= pace:
		return true
	dx /= far
	dz /= far
	var x := thief.x + dx * pace
	var z := thief.z + dz * pace
	for bag: Bag in bags:
		if not bag.round_now():
			continue
		var reach := _RULES.BALL_R + _RULES.THIEF_R
		if _RULES.in_circle(x, z, Vector2(bag.x, bag.z), reach) <= 0.0:
			continue
		# Round the edge, on the side he is already nearer to.
		var out_x := thief.x - bag.x
		var out_z := thief.z - bag.z
		var out := maxf(sqrt(out_x * out_x + out_z * out_z), 0.01)
		out_x /= out
		out_z /= out
		if thief.side == 0.0:
			thief.side = 1.0 if out_x * dz - out_z * dx >= 0.0 else -1.0
		x = bag.x + out_x * maxf(reach, out) - out_z * thief.side * pace
		z = bag.z + out_z * maxf(reach, out) + out_x * thief.side * pace
	var clear := place.out_of(x, z, _RULES.THIEF_R)
	x = clear.x
	z = clear.y
	thief.h = rad_to_deg(atan2(thief.x - x, thief.z - z))
	thief.x = snappedf(clampf(x, -46.0, 46.0), _GRAIN)
	thief.z = snappedf(clampf(z, -46.0, 46.0), _GRAIN)
	return false


func _bowl(index: int) -> void:
	var thief := thieves[index]
	if not thief.loose():
		return
	if thief.state == CARRY:
		_drop_stolen(thief)
	thief.coin = -1
	thief.state = FLAT
	thief.age = 0.0
	_say(TELL_BOWLED, index, 0 if thief.fell else 1, thief.x, thief.z)
	thief.fell = true


func _drop_stolen(thief: Thief) -> void:
	var coin := coins[thief.coin]
	if coin.state == STOLEN and coin.serial == thief.serial:
		var at := place.clean_coin(thief.x, thief.z)
		_put_coin(coin, at.x, at.y)
		_stop_coin(coin)
	thief.coin = -1


## A Toon who reaches for a coin gets it if it is still there at all.
func _grab(peer: int, n: int) -> void:
	var bag := _ball(n)
	if bag != null:
		if bag.state == FULL:
			# The server let someone have him early, so he pops this moment.
			_say(TELL_POP, bags.find(bag), 0, bag.x, bag.z)
		if bag.state >= FULL and bag.state <= PUSHED:
			bag.state = PUSHED
			bag.peer = peer
			bag.held_at = age
		return
	var coin := coin_of(n)
	if coin != null:
		coin.state = HELD
		coin.spot = -1
		coin.peer = peer


func _held(n: int) -> Coin:
	var coin := coin_of(n)
	return coin if coin != null and coin.state == HELD else null


func _ball(n: int) -> Bag:
	var index := n - _RULES.BALL
	return bags[index] if index >= 0 and index < bags.size() else null


## Without a place, it goes back to where it last was.
func _drop(n: int, x: float, z: float, placed: bool) -> void:
	var bag := _ball(n)
	if bag != null:
		if bag.state != PUSHED:
			return
		bag.state = BALL
		bag.peer = 0
		if placed:
			var at := place.clean_ball(x, z)
			bag.x = snappedf(at.x, _GRAIN)
			bag.z = snappedf(at.y, _GRAIN)
			bag.was_x = bag.x
			bag.was_z = bag.z
		return
	var coin := _held(n)
	if coin == null:
		return
	var at := place.clean_coin(x if placed else coin.x, z if placed else coin.z)
	_put_coin(coin, at.x, at.y)
	_stop_coin(coin)


func _say(what: int, a: int, b: int, x: float, z: float) -> void:
	if tell.is_valid():
		tell.call(what, a, b, x, z)
