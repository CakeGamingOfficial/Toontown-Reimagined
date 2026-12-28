extends RefCounted

## Makes up a whole Protobot run out of the rooms in the four buildings. Every run
## starts in the building's own first room and ends in its own last one. All of its
## other rooms are in between in any order, with a few borrowed from its neighbors.
## The same building and number always give the same run, so everyone in the group
## gets the number of their trip and the server puts the Cogs in the same places.

const _SCENES := "res://assets/cog_hq/protobot/%s"
const _SCRIPTS := "res://scenes/cog_hq/%s"
## Off puts every building back on its own rooms in their old order, to compare the two.
const USE_MADE_FLOORS := true

## The buildings, in the order facility_trips.gd counts them. The fifth is the Sketch
## Bridge, which came later and has a model of its own.
const HALL := 0
const WORKS := 1
const CHAMBER := 2
const CONCEPT := 3
const SKETCH := 4
const _FILES: Array[Array] = [
	["proto_hall", "protobot_hall.gd"], ["proto_works", "protobot_works.gd"], ["proto_chamber", "protobot_chamber.gd"],
	["proto_concept", "protobot_concept.gd"], ["proto_sketch", "protobot_sketch.gd"],
]

## Battles in a run before the Lab Warden, and the rooms without one.
const _FIGHTS: Array[int] = [4, 4, 4, 5]
const _OTHERS: Array[int] = [4, 4, 5, 4]
## What a trap takes off. A wrong answer in a puzzle takes half.
const HARM: Array[int] = [15, 17, 18, 14]

## Every room by building: the name over its door, what the back of that door says from
## the next room, what kind it is, and how far north its door is. A row of Cogs stands
## at `row` and fights at `fight`. Rooms marked `own` are never borrowed.
const ROOMS: Array[Array] = [
	[
		{"name": "WAY OUT", "back": "MIND THE GAPS", "kind": "start", "door": -2.0, "row": 37.0, "fight": 31.0},
		{"name": "DRAFTING ROOM", "back": "NOW PRINTING", "kind": "trap", "door": 62.0, "own": true, "help": -6.0, "done": "%s finished the floor!"},
		{"name": "PRINT ROOM", "back": "QUIET PLEASE", "kind": "trap", "door": 146.0, "help": -5.0, "done": "%s shut off the presses!"},
		{"name": "ARCHIVE", "back": "KNOCK FIRST", "kind": "battle", "door": 230.0, "row": 276.0, "fight": 270.0},
		{"name": "LAB WARDEN", "back": "", "kind": "end", "door": 304.0, "row": 349.0, "fight": 340.0},
	],
	[
		{"name": "WAY OUT", "back": "MIND THE ARMS", "kind": "start", "door": -2.0, "row": 39.0, "fight": 33.0},
		{"name": "ASSEMBLY LINE", "back": "WET PAINT", "kind": "trap", "door": 66.0, "own": true, "help": -7.0, "done": "%s shut off the arms!"},
		{"name": "PAINT SHOP", "back": "PASSED (PROBABLY)", "kind": "puzzle", "door": 160.0},
		{"name": "QUALITY CONTROL", "back": "PLEASE SIGN FOR PARTS", "kind": "battle", "door": 224.0, "row": 270.0, "fight": 264.0},
		{"name": "PARTS STORE", "back": "NO WAY BACK", "kind": "rest", "door": 298.0},
		{"name": "SCRAP CHUTE", "back": "KEEP IT MOVING", "kind": "trap", "door": 342.0, "help": -8.0, "done": "%s jammed the jaws open!"},
		{"name": "FINAL ASSEMBLY", "back": "", "kind": "end", "door": 436.0, "row": 491.0, "fight": 482.0},
	],
	[
		{"name": "WAY OUT", "back": "SIGN IN HERE", "kind": "start", "door": -2.0, "row": 39.0, "fight": 33.0},
		{"name": "OBSERVATION HALL", "back": "WE SAW THAT", "kind": "trap", "door": 66.0, "hint": "HIDE BEHIND THE TANKS", "help": -8.0, "done": "%s shut off the scanners!"},
		{"name": "RAT MAZE", "back": "NO MORE CHEESE", "kind": "puzzle", "door": 170.0, "own": true, "hint": "PRESS THREE BUTTONS. MIND THE CHEESE", "help": 7.0, "done": "%s stopped the cheese!"},
		{"name": "CONTROL GROUP", "back": "DO NOT TOUCH", "kind": "battle", "door": 264.0, "row": 310.0, "fight": 304.0},
		{"name": "MEMORY TEST", "back": "YOU FORGOT SOMETHING", "kind": "puzzle", "door": 338.0, "hint": "WATCH THE LIGHTS, THEN COPY THEM"},
		{"name": "BREAK ROOM", "back": "BREAK IS OVER", "kind": "rest", "door": 402.0},
		{"name": "FLOATING ROOM", "back": "MIND THE FLOOR", "kind": "trap", "door": 446.0, "hint": "MIND THE GAPS", "help": -6.0, "done": "%s put up a walkway!"},
		{"name": "FINAL EXAM", "back": "PENCILS DOWN", "kind": "battle", "door": 550.0, "row": 594.0, "fight": 588.0},
		{"name": "THE MASTERMIND", "back": "", "kind": "end", "door": 624.0, "row": 686.0, "fight": 668.0},
	],
	[
		{"name": "WAY OUT", "back": "BRING AN UMBRELLA", "kind": "start", "door": -2.0, "row": 37.0, "fight": 31.0},
		{"name": "THE BRAINSTORM", "back": "LIGHTS OUT", "kind": "trap", "door": 66.0, "help": -8.0, "done": "%s cleared up the storm!"},
		{"name": "BRIGHT IDEAS", "back": "DO NOT TOUCH", "kind": "puzzle", "door": 162.0},
		{"name": "REJECT PILE", "back": "THINK AGAIN", "kind": "battle", "door": 230.0, "row": 262.0, "fight": 256.0},
		{"name": "THE BIG IDEA", "back": "", "kind": "end", "door": 278.0, "row": 323.0, "fight": 314.0},
	],
	[
		{"name": "SKETCH BRIDGE", "back": "ERASE THIS", "kind": "trap", "door": -2.0, "own": true, "hint": "FOLLOW THE PENCIL", "help": -7.0, "done": "%s inked in the bridge!"},
	],
]
## Where the last room of each building ends, as if one more door stood there.
const _ENDS: Array[float] = [378.0, 520.0, 714.0, 352.0, 118.0]

const _TRIES := 400
const _KEEP := 8

static var _made: Dictionary[String, Array] = {}


static func scene(building: int) -> PackedScene:
	return load(_SCENES % String(_FILES[building][0]) + ".glb") as PackedScene


static func plan_file(building: int) -> String:
	return _SCENES % String(_FILES[building][0]) + ".json"


static func script(building: int) -> GDScript:
	return load(_SCRIPTS % String(_FILES[building][1])) as GDScript


## How far north a room starts and ends in its own building, door to door.
static func span(building: int, room: int) -> Vector2:
	var rooms := ROOMS[building]
	var to: float = float(rooms[room + 1]["door"]) if room + 1 < rooms.size() else _ENDS[building]
	return Vector2(float(rooms[room]["door"]), to)


## The rooms of a run in walking order. `door` is where a room's door stands in the run,
## `shift` how far it moved from its own building, and `cell` its row of Cogs or -1.
static func plan(which: int, number: int) -> Array:
	var key := "%d:%d" % [which, number]
	if not _made.has(key):
		if _made.size() >= _KEEP:
			_made.clear()
		_made[key] = _lay(_choose(which, number))
	return _made[key]


static func _choose(which: int, number: int) -> Array[Vector2i]:
	var line: Array[Vector2i] = []
	for room: int in ROOMS[which].size():
		line.append(Vector2i(which, room))
	if not USE_MADE_FLOORS or number <= 0:
		return line
	var dice := RandomNumberGenerator.new()
	dice.seed = number * 11 + which
	for attempt: int in _TRIES:
		var middle := _middle(dice, which)
		var run: Array[Vector2i] = [line[0]]
		run.append_array(middle)
		run.append(line[-1])
		if _flows(run):
			return run
	push_warning("Protobot run %d:%d could not be made." % [which, number])
	return line


static func _middle(dice: RandomNumberGenerator, which: int) -> Array[Vector2i]:
	var fights: Array[Vector2i] = []
	var others: Array[Vector2i] = []
	var spare_fights: Array[Vector2i] = []
	var spare_others: Array[Vector2i] = []
	for building: int in ROOMS.size():
		var home := building == which or (building == SKETCH and which == CONCEPT)
		for room: int in ROOMS[building].size():
			var spec: Dictionary = ROOMS[building][room]
			var kind := String(spec["kind"])
			if kind == "start" or kind == "end" or (not home and spec.has("own")):
				continue
			if kind == "battle":
				(fights if home else spare_fights).append(Vector2i(building, room))
			else:
				(others if home else spare_others).append(Vector2i(building, room))
	# The first room has a battle of its own.
	fights.append_array(_shuffled(dice, spare_fights).slice(0, _FIGHTS[which] - 1 - fights.size()))
	others.append_array(_shuffled(dice, spare_others).slice(0, _OTHERS[which] - others.size()))
	fights.append_array(others)
	return _shuffled(dice, fights)


## Never three battles running, never three rooms without one, and never two storerooms
## or two puzzles next to each other.
static func _flows(run: Array[Vector2i]) -> bool:
	var fights := 0
	var others := 0
	var last := ""
	for spot: Vector2i in run:
		var kind := kind_of(spot)
		var fight := kind in ["start", "battle", "end"]
		fights = fights + 1 if fight else 0
		others = 0 if fight else others + 1
		if fights > 2 or others > 2 or (kind == last and kind in ["puzzle", "rest"]):
			return false
		last = kind
	return true


static func kind_of(spot: Vector2i) -> String:
	return String(ROOMS[spot.x][spot.y]["kind"])


static func _shuffled(dice: RandomNumberGenerator, from: Array[Vector2i]) -> Array[Vector2i]:
	var mixed: Array[Vector2i] = from.duplicate()
	for index: int in range(mixed.size() - 1, 0, -1):
		var other := dice.randi_range(0, index)
		var held := mixed[index]
		mixed[index] = mixed[other]
		mixed[other] = held
	return mixed


static func _lay(run: Array[Vector2i]) -> Array:
	var laid: Array = []
	var door := -2.0
	var cell := 0
	for spot: Vector2i in run:
		var room := span(spot.x, spot.y)
		var spec: Dictionary = ROOMS[spot.x][spot.y]
		laid.append({
			"building": spot.x, "room": spot.y, "kind": spec["kind"], "door": door,
			"shift": door - room.x, "cell": cell if spec.has("row") else -1,
		})
		cell += int(spec.has("row"))
		door += room.y - room.x
	return laid


## The rooms of a run with Cogs in them, by the number of their row.
static func rows(which: int, number: int) -> Array:
	return plan(which, number).filter(func(row: Dictionary) -> bool: return int(row["cell"]) >= 0)
