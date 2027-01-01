extends RefCounted
## Trial and Error, the Protobot Field Office's game. The numbers both halves need, and the
## server's half: begin() starts a game and take() says which messages count.
## Four Think Tanks each run one trial. Pressing every lit button overheats the one whose turn
## it is, and the fourth opens the way out. Places are measured from the middle of the room.

const _RULES := preload("res://scenes/buildings/building_rules.gd")
const _DATA := "res://scenes/buildings/field_trials_layouts.json"
const LAYOUTS := 5
const LIMIT := 240.0
const TICK := 0.05
const TRIALS := 4
const BUTTONS := 12
const MOST_DRAFTS := 5
## The sign names the next trial for this long before it starts.
const BREAK := 5.0
## Nobody is stuck in a hard trial: what it does wears off, and its buttons stay lit.
const EFFECT := 50.0
const PRESS := 4.4

const GRAVITY := 0
const ICE := 1
const SHRINK := 2
const DARK := 3
const NAMES: PackedStringArray = ["LOW GRAVITY", "SLIPPERY ICE", "SHRINK", "LIGHTS OUT"]

## For 1, 2, 3 and 4 Toons. The stars don't change it, so a harder office takes no longer.
const _NEEDED: Array[int] = [3, 5, 5, 6]
const _DRAFTS: Array[int] = [1, 2, 2, 3, 3]
const _HURTS: Array[int] = [1, 3, 6, 8, 10]

static var _book: Array = []


## How many buttons each trial lights.
static func needed(toons: int) -> int:
	return _NEEDED[clampi(toons, 1, 4) - 1]


static func drafts(stars: int, toons: int) -> int:
	return mini(_DRAFTS[clampi(stars, 1, 5) - 1] + clampi(toons, 1, 4) - 1, MOST_DRAFTS)


static func hurts(stars: int) -> int:
	return _HURTS[clampi(stars, 1, 5) - 1]


## Every button that gets pressed drops one Joke.
static func most_jokes(_stars: int, toons: int) -> int:
	return TRIALS * needed(toons)


static func clean_layout(wanted: int) -> int:
	return wanted if wanted >= 1 and wanted <= LAYOUTS else 1


static func table(layout: int) -> Dictionary:
	if _book.is_empty():
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(_DATA))
		if raw is Dictionary:
			_book = (raw as Dictionary).get("layouts", [])
	var index := clean_layout(layout) - 1
	return _book[index] if index < _book.size() else {}


## Which trial comes when. The dark never comes first, and never right before or after Shrink.
static func order(rolled: int) -> PackedInt32Array:
	var dice := _dice(rolled, 1)
	while true:
		var made := _shuffled(dice, TRIALS)
		var dark := made.find(DARK)
		if dark > 0 and absi(dark - made.find(SHRINK)) > 1:
			return made
	return PackedInt32Array()


## Which booth's Think Tank runs each of them.
static func booths(rolled: int) -> PackedInt32Array:
	return _shuffled(_dice(rolled, 2), TRIALS)


## The buttons that trial `index` lights, when the trials up to it light this many. They are
## dealt like cards, so a place only comes back once all twelve have been used.
static func lit(rolled: int, needs: Array, index: int) -> PackedInt32Array:
	var dice := _dice(rolled, 3)
	var deck := PackedInt32Array()
	var hand := PackedInt32Array()
	for trial: int in index + 1:
		hand = PackedInt32Array()
		var held := PackedInt32Array()
		while hand.size() < mini(int(needs[trial]), BUTTONS):
			if deck.is_empty():
				deck = _shuffled(dice, BUTTONS)
			var card := deck[deck.size() - 1]
			deck.remove_at(deck.size() - 1)
			if hand.has(card):
				held.append(card)
			else:
				hand.append(card)
		deck.append_array(held)
	return hand


static func _dice(rolled: int, part: int) -> RandomNumberGenerator:
	var dice := RandomNumberGenerator.new()
	dice.seed = rolled * 16 + part
	return dice


static func _shuffled(dice: RandomNumberGenerator, count: int) -> PackedInt32Array:
	var made := PackedInt32Array(range(count))
	for index: int in range(count - 1, 0, -1):
		var other := dice.randi_range(0, index)
		var was := made[index]
		made[index] = made[other]
		made[other] = was
	return made


## Fills in a run's "game" as its floor starts. `needs` grows by one for each trial, and every
## player's computer reads it from here before that trial begins.
static func begin(run: Dictionary) -> void:
	var need := needed(_RULES.maze_team(run))
	run["game"] = {
		"party": _RULES.maze_team(run), "needs": [need], "trial": 0, "from": 0.0,
		"lit": Array(lit(_seed(run), [need], 0)),
	}


static func _seed(run: Dictionary) -> int:
	return maxi(int(run.get("maze_seed", 1)), 1)


## True to accept a message and pass it on to everybody. `age` is in game seconds, without
## the briefing. Anyone can send anything, so nothing here is taken on trust.
static func take(run: Dictionary, peer: int, op: String, n: int, x: float, y: float, h: float, age: float) -> bool:
	if not (run.get("game") is Dictionary) or not (is_finite(x) and is_finite(y) and is_finite(h)):
		return false
	var game: Dictionary = run["game"]
	if not _stands(run, peer) or absf(x) > 50.0 or absf(y) > 50.0 or int(game["trial"]) >= TRIALS:
		return false
	if age < float(game["from"]) + BREAK - TICK:
		return false
	match op:
		"press":
			return _press(run, game, n, x, y, age)
		"see":
			return n >= 0 and n < MOST_DRAFTS
	return false


static func _press(run: Dictionary, game: Dictionary, n: int, x: float, y: float, age: float) -> bool:
	var left: Array = game["lit"]
	if not left.has(n):
		return false
	var spots: Array = table(int(run.get("layout", 1))).get("buttons", [])
	if n >= spots.size() or Vector2(x, y).distance_to(Vector2(float(spots[n][0]), float(spots[n][1]))) > PRESS + 1.0:
		return false
	left.erase(n)
	if not left.is_empty():
		return true
	game["trial"] = int(game["trial"]) + 1
	game["from"] = age
	if int(game["trial"]) >= TRIALS:
		if float(run.get("maze_open", -1.0)) < 0.0:
			run["maze_open"] = float(run.get("maze_age", 0.0))
		return true
	# Toons who leave or go sad make it easier for the rest, and it never gets harder again.
	var needs: Array = game["needs"]
	needs.append(mini(int(needs[-1]), needed(maxi(_standing_count(run), 1))))
	game["lit"] = Array(lit(_seed(run), needs, int(game["trial"])))
	return true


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
