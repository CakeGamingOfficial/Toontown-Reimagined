extends RefCounted
## Inflation, the Cashbot Field Office's game. The numbers and places both halves need, and
## the server's half: begin() starts a game and take() says which messages count.
## A thing in a message is a coin's serial (1 to 899) or 1000 plus a Money Bags' number for
## the ball he turned into. Every place is measured from the middle of the vault.

const _RULES := preload("res://scenes/buildings/building_rules.gd")
const LIMIT := 240.0
const TICK := 0.05
const COIN_TOP := 899
const BALL := 1000
const BAGS := 4
const MOST_THIEVES := 6

const COIN_R := 2.0
const BALL_R := 4.3
const TOON_R := 1.0
const THIEF_R := 1.6
const BAG_R := 2.6

## How many coin slots there are. Where they are is up to the room (field_coins_place.gd).
const SLOTS := 4
const COIN_EDGE := 46.5
## How near a slot's middle line a ball has to be to go in, and how far out it then is.
const LANE := 4.0
const LANE_END := 47.0
const SLOT_X := 43.4
const SLOT_LINE := 3.0
## A Toon who stands about with a ball for this long can have it taken over.
const HOLD_TIME := 12.0

## For 1, 2, 3 and 4 Toons. The stars don't change it, so a harder office takes no longer.
const _NEEDED: Array[int] = [3, 8, 10, 12]
const _THIEVES: Array[int] = [1, 2, 2, 3, 3]


## How many coins fill each Money Bags.
static func needed(toons: int) -> int:
	return _NEEDED[clampi(toons, 1, 4) - 1]


static func thieves(stars: int, toons: int) -> int:
	return mini(_THIEVES[clampi(stars, 1, 5) - 1] + clampi(toons, 1, 4) - 1, MOST_THIEVES)


## Every Joke there is: two from each Money Bags and two from each Short Change.
static func most_jokes(stars: int, toons: int) -> int:
	return 2 * (BAGS + thieves(stars, toons))


static func in_circle(x: float, z: float, at: Vector2, reach: float) -> float:
	var dx := x - at.x
	var dz := z - at.y
	return reach - sqrt(dx * dx + dz * dz)


## Fills in a run's "game" as its floor starts. The party is counted once, here.
static func begin(run: Dictionary) -> void:
	var toons := _RULES.maze_team(run)
	run["game"] = {
		"party": toons, "need": needed(toons),
		"fed": [0, 0, 0, 0], "full": [], "slots": {}, "holds": {}, "since": {}, "rolled": {}, "eaten": {},
	}


## True to accept a message and pass it on to everybody. `age` is in game seconds, without
## the briefing. Anyone can send anything, so nothing here is taken on trust.
static func take(run: Dictionary, peer: int, op: String, n: int, x: float, y: float, h: float, age: float) -> bool:
	if not (run.get("game") is Dictionary) or not (is_finite(x) and is_finite(y) and is_finite(h)):
		return false
	var game: Dictionary = run["game"]
	var holds: Dictionary = game["holds"]
	if op == "free":
		if not holds.has(n) or _stands(run, int(holds[n])):
			return false
		_let_go(game, n)
		return true
	if not _in_party(run, peer):
		return false
	if op == "feed":
		return _feed(run, game, n, x, y, h)
	if not _stands(run, peer):
		return false
	match op:
		"grab":
			return _grab(run, game, peer, n, age)
		"roll":
			if not _is_coin(n) or not _held_by(game, n, peer) or not _inside(x, y):
				return false
			_let_go(game, n)
			(game["rolled"] as Dictionary)[n] = true
			return true
		"drop":
			if not _held_by(game, n, peer) or not _inside(x, y):
				return false
			_let_go(game, n)
			return true
		"lose":
			if not _is_coin(n) or not _held_by(game, n, peer) or not _inside(x, y) or h < 0.0 or h >= float(MOST_THIEVES):
				return false
			_let_go(game, n)
			return true
		"slot":
			return _slot(run, game, peer, n, x)
		"bowl":
			return n >= 0 and n < MOST_THIEVES and _inside(x, y) and _holds_ball(game, peer)
	return false


static func _grab(run: Dictionary, game: Dictionary, peer: int, n: int, age: float) -> bool:
	var holds: Dictionary = game["holds"]
	# The vault is open, so there is nothing left to carry.
	if float(run.get("maze_open", -1.0)) >= 0.0 or holds.values().has(peer):
		return false
	var held := holds.has(n) and _stands(run, int(holds[n]))
	if _is_coin(n):
		if held or (game["eaten"] as Dictionary).has(n):
			return false
	elif _is_ball(n):
		if not (game["full"] as Array).has(n - BALL) or (game["slots"] as Dictionary).values().has(n - BALL):
			return false
		if held and age - float((game["since"] as Dictionary).get(n, age)) < HOLD_TIME:
			return false
	else:
		return false
	holds[n] = peer
	(game["since"] as Dictionary)[n] = age
	return true


## Everybody who sees a coin swallowed says so, and the first one counts. Only the coin that
## fills him goes out to all.
static func _feed(run: Dictionary, game: Dictionary, n: int, bag_at: float, x: float, z: float) -> bool:
	var bag := int(bag_at)
	var eaten: Dictionary = game["eaten"]
	if not _is_coin(n) or bag_at < 0.0 or bag >= BAGS or not _inside(x, z):
		return false
	if eaten.has(n) or not (game["rolled"] as Dictionary).has(n) or (game["full"] as Array).has(bag):
		return false
	eaten[n] = bag
	_let_go(game, n)
	var fed: Array = game["fed"]
	fed[bag] = int(fed[bag]) + 1
	# Toons who leave or go sad make it easier for the rest, and it never gets harder again.
	game["need"] = mini(int(game["need"]), needed(maxi(_standing_count(run), 1)))
	if int(fed[bag]) < int(game["need"]):
		return false
	(game["full"] as Array).append(bag)
	return true


static func _slot(run: Dictionary, game: Dictionary, peer: int, n: int, slot_at: float) -> bool:
	var slot := int(slot_at)
	var slots: Dictionary = game["slots"]
	if not _is_ball(n) or not _held_by(game, n, peer) or slot_at < 0.0 or slot >= SLOTS or slots.has(slot):
		return false
	slots[slot] = n - BALL
	_let_go(game, n)
	if slots.size() == SLOTS and float(run.get("maze_open", -1.0)) < 0.0:
		run["maze_open"] = float(run.get("maze_age", 0.0))
	return true


static func _let_go(game: Dictionary, n: int) -> void:
	(game["holds"] as Dictionary).erase(n)
	(game["since"] as Dictionary).erase(n)


static func _held_by(game: Dictionary, n: int, peer: int) -> bool:
	return int((game["holds"] as Dictionary).get(n, 0)) == peer and (game["holds"] as Dictionary).has(n)


static func _holds_ball(game: Dictionary, peer: int) -> bool:
	for bag: int in BAGS:
		if _held_by(game, BALL + bag, peer):
			return true
	return false


static func _is_coin(n: int) -> bool:
	return n >= 1 and n <= COIN_TOP


static func _is_ball(n: int) -> bool:
	return n >= BALL and n < BALL + BAGS


static func _inside(x: float, z: float) -> bool:
	return absf(x) <= 50.0 and absf(z) <= 50.0


static func _in_party(run: Dictionary, peer: int) -> bool:
	for item: Variant in run.get("toons", []):
		if item is Dictionary and int((item as Dictionary).get("id", 0)) == peer:
			return true
	return false


static func _stands(run: Dictionary, peer: int) -> bool:
	for item: Variant in run.get("toons", []):
		if item is Dictionary and int((item as Dictionary).get("id", 0)) == peer:
			return int((item as Dictionary).get("hp", 0)) > 0
	return false


static func _standing_count(run: Dictionary) -> int:
	var found := 0
	for item: Variant in run.get("toons", []):
		if item is Dictionary and int((item as Dictionary).get("hp", 0)) > 0:
			found += 1
	return found
