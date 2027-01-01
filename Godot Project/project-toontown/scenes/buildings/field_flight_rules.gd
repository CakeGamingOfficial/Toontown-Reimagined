extends RefCounted
## The Lawbot Field Office's flying game. The numbers and places both halves need, and the
## server's half: begin() starts a game and take() says which messages count.
##
## Places are Vector3(along, across, up). Along is 0 at the front of the start platform's
## steps, across is positive to the player's right, and up is 0 at the start platform's
## floor. spot() turns one into a place under the course's root, and nothing else may.

const _LAYOUTS := preload("res://scenes/buildings/field_flight_layouts.gd")

const _RULES := preload("res://scenes/buildings/building_rules.gd")

const LIMIT := 240.0
const EXIT_TIME := 60.0
const SECTION := 170.0
const JOKES := 7
## The end platform's floor.
const END_FLOOR := -4.0
## The end elevator's doors, past the end of the last section.
const END_DOOR := 53.9
const TAPE_TIME := 15.0

## Seconds from the act's stamp: the Legal Eagle takes off, watches, winds up, swoops,
## passes, climbs away and rests. The ones that change with the stars are by star.
const TAKE_OFF := 0.5
const PASS := 0.5
const CLIMB := 1.25
const HOME := 2.0
const WATCH: Array[float] = [2.6, 2.3, 2.0, 1.8, 1.6]
const WIND: Array[float] = [0.9, 0.85, 0.75, 0.7, 0.6]
const SWOOP: Array[float] = [0.9, 0.8, 0.75, 0.7, 0.6]
const REST: Array[float] = [8.0, 7.0, 6.0, 5.0, 4.0]
## How much faster the whirlwinds and Bottom Feeders move.
const PACE: Array[float] = [0.7, 0.85, 1.0, 1.15, 1.3]

const EAGLE_HIT := 3
const WHIRL_HIT := 2
const FEEDER_HIT := 2
const FALL_HIT := 1

## Easy, medium and hard sections, by stars. Always eight, so every rating takes as long.
const _ORDER: PackedStringArray = ["EEEMEEME", "EEMEMEMM", "EMEMHMEM", "EMMHMMHM", "MHMHMHMH"]
const _POOL: Dictionary = {"E": ["E1", "E2", "E3"], "M": ["M1", "M2", "M3"], "H": ["H1", "H2"]}

## The eight sections. A lamp's place is its landing, a stack's its top, a duct's its
## underside ("x" is two across the whole shaft, "up" is one stood on end) and a fan's its
## foot, with the way it blows. A whirlwind is where it is, its middle, half its swing and
## its phase. A Bottom Feeder flies between two places. "way" is only for tests.
const TABLES: Dictionary = {
	## Filing Floor.
	"E1": {
		"lamps": [Vector3(14.0, 0.0, 0.0), Vector3(98.0, -14.0, 4.0)],
		"props": [Vector3(56.0, 8.0, 8.0)],
		"stacks": [Vector3(76.0, 18.0, 10.0)],
		"ducts": [],
		"fans": [],
		"whirls": [Vector4(120.0, 2.0, 14.0, 0.0)],
		"feeders": [],
		"nests": [Vector3(150.0, 20.0, -2.0)],
		"jokes": [Vector3(32.0, 0.0, 4.0), Vector3(40.0, 4.0, 7.0), Vector3(48.0, 8.0, 9.0), Vector3(76.0, 2.0, 8.0), Vector3(84.0, -4.0, 9.0), Vector3(134.0, -8.0, 6.0), Vector3(142.0, -10.0, 6.0)],
		"tape": Vector3(98.0, 8.0, 14.0),
		"way": [Vector3(14.0, 0.0, 6.0), Vector3(40.0, 4.0, 6.0), Vector3(56.0, 8.0, 8.0), Vector3(84.0, -4.0, 9.0), Vector3(98.0, -10.0, 8.0), Vector3(142.0, -10.0, 6.0), Vector3(170.0, -4.0, 4.0)],
	},
	## Paper Lift.
	"E2": {
		"lamps": [Vector3(14.0, 0.0, 0.0), Vector3(104.0, 14.0, -4.0)],
		"props": [Vector3(70.0, -4.0, 18.0)],
		"stacks": [Vector3(48.0, -8.0, 2.0)],
		"ducts": [],
		"fans": [[Vector3(48.0, -8.0, 2.0), Vector3(0.0, 0.0, 1.0), "stack"]],
		"whirls": [],
		"feeders": [[Vector3(82.0, -20.0, 6.0), Vector3(82.0, 20.0, 6.0), 0.0]],
		"nests": [Vector3(148.0, -20.0, 2.0)],
		"jokes": [Vector3(34.0, -4.0, 6.0), Vector3(48.0, -8.0, 12.0), Vector3(54.0, -8.0, 18.0), Vector3(62.0, -6.0, 20.0), Vector3(92.0, 8.0, 10.0), Vector3(126.0, 10.0, 4.0), Vector3(134.0, 8.0, 4.0)],
		"tape": Vector3(120.0, 14.0, 6.0),
		"way": [Vector3(14.0, 0.0, 5.0), Vector3(34.0, -4.0, 7.0), Vector3(48.0, -8.0, 10.0), Vector3(62.0, -6.0, 18.0), Vector3(80.0, 2.0, 15.0), Vector3(100.0, 14.0, 6.0), Vector3(134.0, 8.0, 4.0), Vector3(170.0, 2.0, 4.0)],
	},
	## Crosswind.
	"E3": {
		"lamps": [Vector3(14.0, 0.0, 0.0), Vector3(110.0, 0.0, 6.0)],
		"props": [Vector3(60.0, 0.0, 8.0)],
		"stacks": [Vector3(136.0, -16.0, 8.0)],
		"ducts": [[Vector3(66.0, 0.0, -14.0), "x"]],
		"fans": [[Vector3(88.0, 32.0, 8.0), Vector3(0.0, -1.0, 0.0), "wall"]],
		"whirls": [],
		"feeders": [[Vector3(40.0, 18.0, 2.0), Vector3(40.0, -18.0, 2.0), 1.0]],
		"nests": [Vector3(152.0, 18.0, -4.0)],
		"jokes": [Vector3(30.0, 0.0, 6.0), Vector3(52.0, 0.0, 6.0), Vector3(60.0, 4.0, 6.0), Vector3(72.0, 4.0, 6.0), Vector3(88.0, 0.0, 8.0), Vector3(124.0, -2.0, 10.0), Vector3(134.0, 0.0, 10.0)],
		"tape": Vector3(66.0, -18.0, 4.0),
		"way": [Vector3(14.0, 0.0, 6.0), Vector3(40.0, 0.0, 8.0), Vector3(66.0, 3.0, 6.0), Vector3(88.0, 0.0, 8.0), Vector3(110.0, 0.0, 10.0), Vector3(134.0, 0.0, 10.0), Vector3(170.0, -2.0, 4.0)],
	},
	## Twin Twisters.
	"M1": {
		"lamps": [Vector3(14.0, 0.0, 0.0), Vector3(92.0, 12.0, 2.0)],
		"props": [Vector3(56.0, -10.0, 2.0)],
		"stacks": [Vector3(110.0, -14.0, 14.0)],
		"ducts": [[Vector3(60.0, 0.0, 12.0), "x"]],
		"fans": [],
		"whirls": [Vector4(36.0, 0.0, 14.0, 0.0), Vector4(132.0, 4.0, 14.0, 2.0)],
		"feeders": [[Vector3(76.0, -16.0, 6.0), Vector3(76.0, 16.0, 6.0), 0.0]],
		"nests": [Vector3(152.0, -20.0, 0.0)],
		"jokes": [Vector3(48.0, -10.0, 1.0), Vector3(56.0, -14.0, 0.0), Vector3(64.0, -10.0, 0.0), Vector3(84.0, 8.0, 6.0), Vector3(98.0, 12.0, 7.0), Vector3(110.0, 6.0, 8.0), Vector3(120.0, 4.0, 8.0)],
		"tape": Vector3(60.0, 20.0, -6.0),
		"way": [Vector3(14.0, 0.0, 5.0), Vector3(36.0, -4.0, 2.0), Vector3(60.0, -10.0, 1.0), Vector3(80.0, 4.0, 4.0), Vector3(98.0, 12.0, 7.0), Vector3(120.0, 4.0, 7.0), Vector3(150.0, 2.0, 5.0), Vector3(170.0, 0.0, 4.0)],
	},
	## Wind Tunnel.
	"M2": {
		"lamps": [Vector3(14.0, 0.0, 0.0), Vector3(90.0, -16.0, 8.0)],
		"props": [Vector3(52.0, 12.0, 12.0)],
		"stacks": [Vector3(66.0, -4.0, 16.0), Vector3(120.0, 14.0, 8.0)],
		"ducts": [[Vector3(120.0, -14.0, -20.0), "up"]],
		"fans": [[Vector3(66.0, 32.0, 14.0), Vector3(0.0, -1.0, 0.0), "wall"], [Vector3(104.0, -32.0, 8.0), Vector3(0.0, 1.0, 0.0), "wall"]],
		"whirls": [],
		"feeders": [[Vector3(38.0, -16.0, 8.0), Vector3(38.0, 16.0, 8.0), 0.0], [Vector3(134.0, 18.0, 10.0), Vector3(134.0, -6.0, 10.0), 1.0]],
		"nests": [Vector3(150.0, 20.0, 4.0)],
		"jokes": [Vector3(44.0, 8.0, 10.0), Vector3(52.0, 12.0, 12.0), Vector3(60.0, 12.0, 13.0), Vector3(78.0, -4.0, 14.0), Vector3(90.0, -12.0, 14.0), Vector3(120.0, 0.0, 12.0), Vector3(144.0, -6.0, 8.0)],
		"tape": Vector3(90.0, 8.0, 18.0),
		"way": [Vector3(14.0, 0.0, 6.0), Vector3(38.0, 6.0, 11.0), Vector3(60.0, 13.0, 13.0), Vector3(80.0, -4.0, 13.0), Vector3(92.0, -10.0, 12.0), Vector3(120.0, 0.0, 12.0), Vector3(144.0, -6.0, 8.0), Vector3(170.0, -2.0, 4.0)],
	},
	## Under and Over.
	"M3": {
		"lamps": [Vector3(14.0, 0.0, 0.0), Vector3(98.0, 0.0, 4.0)],
		"props": [Vector3(68.0, 16.0, 4.0)],
		"stacks": [Vector3(126.0, 16.0, 2.0)],
		"ducts": [[Vector3(50.0, 0.0, -16.0), "x"], [Vector3(76.0, 0.0, 14.0), "x"]],
		"fans": [[Vector3(126.0, 16.0, 2.0), Vector3(0.0, 0.0, 1.0), "stack"]],
		"whirls": [Vector4(112.0, 0.0, 14.0, 1.0)],
		"feeders": [[Vector3(62.0, -16.0, 3.0), Vector3(62.0, 10.0, 3.0), 2.0]],
		"nests": [Vector3(150.0, -18.0, -2.0)],
		"jokes": [Vector3(32.0, 0.0, 5.0), Vector3(50.0, 4.0, 3.0), Vector3(68.0, 12.0, 3.0), Vector3(76.0, 12.0, 3.0), Vector3(116.0, 12.0, 10.0), Vector3(126.0, 16.0, 12.0), Vector3(134.0, 14.0, 14.0)],
		"tape": Vector3(50.0, -18.0, 6.0),
		"way": [Vector3(14.0, 0.0, 5.0), Vector3(50.0, 3.0, 2.0), Vector3(68.0, 12.0, 3.0), Vector3(80.0, 12.0, 3.0), Vector3(98.0, 8.0, 8.0), Vector3(126.0, 14.0, 10.0), Vector3(150.0, 6.0, 10.0), Vector3(170.0, 0.0, 5.0)],
	},
	## High Court.
	"H1": {
		"lamps": [Vector3(14.0, 0.0, 0.0), Vector3(91.0, 16.0, 2.0)],
		"props": [Vector3(52.0, -14.0, 10.0), Vector3(122.0, -4.0, 10.0)],
		"stacks": [Vector3(48.0, 8.0, 16.0), Vector3(124.0, 18.0, 12.0)],
		"ducts": [[Vector3(70.0, 0.0, -18.0), "x"], [Vector3(104.0, 0.0, 16.0), "x"]],
		"fans": [[Vector3(96.0, 32.0, 8.0), Vector3(0.0, -1.0, 0.0), "wall"]],
		"whirls": [Vector4(32.0, 0.0, 14.0, 0.0), Vector4(140.0, 0.0, 14.0, 2.0)],
		"feeders": [[Vector3(60.0, -20.0, 10.0), Vector3(60.0, 16.0, 10.0), 1.0]],
		"nests": [Vector3(90.0, -22.0, -4.0), Vector3(154.0, 20.0, 0.0)],
		"jokes": [Vector3(44.0, -12.0, 8.0), Vector3(52.0, -14.0, 10.0), Vector3(70.0, 2.0, 2.0), Vector3(78.0, 10.0, 6.0), Vector3(104.0, -2.0, 6.0), Vector3(112.0, -4.0, 8.0), Vector3(142.0, -8.0, 6.0)],
		"tape": Vector3(70.0, 20.0, 0.0),
		"way": [Vector3(14.0, 0.0, 5.0), Vector3(32.0, -4.0, 6.0), Vector3(52.0, -14.0, 8.0), Vector3(70.0, 2.0, 3.0), Vector3(91.0, 11.0, 6.0), Vector3(104.0, -1.0, 6.0), Vector3(122.0, -4.0, 8.0), Vector3(142.0, -8.0, 6.0), Vector3(170.0, -2.0, 4.0)],
	},
	## Hung Jury.
	"H2": {
		"lamps": [Vector3(14.0, 0.0, 0.0), Vector3(96.0, -8.0, -6.0)],
		"props": [Vector3(56.0, 2.0, 16.0), Vector3(124.0, 8.0, 8.0)],
		"stacks": [Vector3(38.0, -10.0, 4.0), Vector3(118.0, -16.0, 14.0)],
		"ducts": [[Vector3(72.0, 0.0, -2.0), "x"], [Vector3(144.0, 0.0, 12.0), "x"]],
		"fans": [[Vector3(38.0, -10.0, 4.0), Vector3(0.0, 0.0, 1.0), "stack"], [Vector3(124.0, -32.0, 6.0), Vector3(0.0, 1.0, 0.0), "wall"]],
		"whirls": [Vector4(108.0, 0.0, 14.0, 1.0)],
		"feeders": [[Vector3(56.0, -18.0, 12.0), Vector3(56.0, 18.0, 12.0), 0.0], [Vector3(134.0, 18.0, 4.0), Vector3(134.0, -14.0, 4.0), 2.0]],
		"nests": [Vector3(92.0, 22.0, 8.0), Vector3(156.0, -22.0, -6.0)],
		"jokes": [Vector3(38.0, -10.0, 14.0), Vector3(46.0, -8.0, 18.0), Vector3(64.0, -2.0, 14.0), Vector3(72.0, -4.0, 12.0), Vector3(96.0, -8.0, -1.0), Vector3(116.0, 2.0, 3.0), Vector3(142.0, 6.0, 3.0)],
		"tape": Vector3(80.0, -22.0, 14.0),
		"way": [Vector3(14.0, 0.0, 5.0), Vector3(38.0, -9.0, 10.0), Vector3(50.0, -6.0, 17.0), Vector3(72.0, -4.0, 13.0), Vector3(84.0, -6.0, 6.0), Vector3(96.0, -8.0, 1.0), Vector3(112.0, 2.0, 2.0), Vector3(124.0, 6.0, 3.0), Vector3(144.0, 6.0, 2.0), Vector3(170.0, 0.0, 3.0)],
	},
}


## Layout 1 is TABLES. A missing or unknown number means layout 1.
static func layout_of(run: Dictionary) -> int:
	var wanted := int(run.get("layout", 1))
	return wanted if _LAYOUTS.ALL.has(wanted) else 1


## How a layout looks, or nothing for layout 1.
static func look(layout: int) -> Dictionary:
	return _LAYOUTS.ALL.get(layout, {})


## One section's table.
static func table(layout: int, key: String) -> Dictionary:
	if _LAYOUTS.ALL.has(layout):
		return ((_LAYOUTS.ALL[layout] as Dictionary)["tables"] as Dictionary)[key]
	return TABLES[key]


static func spot(place: Vector3) -> Vector3:
	return Vector3(-place.y, place.z, place.x + 27.0)


static func _star(stars: int) -> int:
	return clampi(stars, 1, 5) - 1


## The course. The server and every player work out the same one from the seed.
static func plan(maze_seed: int, stars: int) -> PackedStringArray:
	var roll := RandomNumberGenerator.new()
	roll.seed = maze_seed
	var found := PackedStringArray()
	var last := ""
	for letter: String in _ORDER[_star(stars)]:
		var pool: Array = (_POOL[letter] as Array).filter(func(key: String) -> bool: return key != last)
		last = String(pool[roll.randi_range(0, pool.size() - 1)])
		found.append(last)
	return found


## New players meet a feather before they meet an eagle.
static func nest_empty(section: int, stars: int) -> bool:
	return section == 0 and stars <= 2


static func eagle_count(layouts: PackedStringArray, stars: int) -> int:
	var found := 0
	for index in layouts.size():
		if not nest_empty(index, stars):
			found += ((TABLES[layouts[index]] as Dictionary)["nests"] as Array).size()
	return found


static func has_tape(section: int) -> bool:
	return section % 2 == 1


## How long an eagle is busy after somebody catches its eye. A bigger party shares the
## swoops, so it rests a little less.
static func eagle_round(stars: int, party: int) -> float:
	return rest_from(stars) + REST[_star(stars)] - 0.5 * float(clampi(party, 1, 4) - 1)


## When it starts its rest, counted from the act's stamp.
static func rest_from(stars: int) -> float:
	var at := _star(stars)
	return TAKE_OFF + WATCH[at] + WIND[at] + SWOOP[at] + PASS + CLIMB


## The same rule as the Office Maze: ten times as hard at five stars.
static func hit(base: int, stars: int) -> int:
	return base + roundi(float(base) * 9.0 * float(_star(stars)) / 4.0)


## 0 to 1. Every Joke is the whole party's.
static func score(jokes: int, sections: int, taken: float) -> float:
	var par := 18.0 * float(sections)
	var room := LIMIT + EXIT_TIME - par
	var time_part := 1.0 - clampf(taken - par, 0.0, room) / room
	return clampf(0.7 * float(jokes) / float(maxi(sections * JOKES, 1)) + 0.5 * time_part, 0.0, 1.0)


static func feeder_at(from: Vector3, to: Vector3, phase: float, pace: float, t: float) -> Vector3:
	var span := maxf(from.distance_to(to), 0.1)
	return from.lerp(to, 0.5 - 0.5 * cos(16.0 * pace / span * t + phase))


static func whirl_across(row: Vector4, pace: float, t: float) -> float:
	return row.y + row.z * sin(TAU * pace * t / 10.0 + row.w)


## The server's half. run["game"] is plain data.
static func begin(run: Dictionary) -> void:
	var stars := clampi(int(run.get("office_stars", 1)), 1, 5)
	var layouts := plan(maxi(int(run.get("maze_seed", 1)), 1), stars)
	run["game"] = {
		"stars": stars,
		"party": _RULES.maze_team(run),
		"sections": layouts.size(),
		"eagles": eagle_count(layouts, stars),
		# By eagle: the game second it is free again. By peer: the sections taken.
		"busy": {},
		"tapes": {},
	}


static func standing(run: Dictionary, peer: int) -> bool:
	for item: Variant in run.get("toons", []):
		if item is Dictionary and int((item as Dictionary).get("id", 0)) == peer:
			return int((item as Dictionary).get("hp", 0)) > 0
	return false


## True to accept the message and add it to the acts. age is game seconds, without the intro.
static func take(run: Dictionary, peer: int, op: String, n: int, _x: float, _y: float, _h: float, age: float) -> bool:
	var game: Dictionary = run.get("game", {})
	if game.is_empty() or not standing(run, peer):
		return false
	var shut := float(run.get("maze_open", -1.0)) < 0.0
	match op:
		"look":
			var busy: Dictionary = game["busy"]
			if not shut or n < 0 or n >= int(game["eagles"]) or age < float(busy.get(str(n), -1.0)):
				return false
			busy[str(n)] = age + eagle_round(int(game["stars"]), int(game["party"]))
			return true
		"tape":
			var tapes: Dictionary = game["tapes"]
			var taken: Array = tapes.get(str(peer), [])
			if n < 0 or n >= int(game["sections"]) or not has_tape(n) or taken.has(n):
				return false
			taken.append(n)
			tapes[str(peer)] = taken
			return true
		"land":
			# Nobody flies more than 40 a second, so nobody lands sooner than this.
			if not shut or age < float(int(game["sections"])) * SECTION / 40.0:
				return false
			run["maze_open"] = float(run.get("maze_age", 0.0))
			return true
	return false


## Joke ids run from 0 up to this.
static func joke_count(run: Dictionary) -> int:
	return int((run.get("game", {}) as Dictionary).get("sections", 0)) * JOKES
