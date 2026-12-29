class_name MiniGolfRules
extends RefCounted

## Chip 'n Dale's MiniGolf. The numbers come from GolfGlobals, and the holes,
## tees, and cups come from the original models by way of
## tools/build_golf_courses.py. golf_ball_roll.gd works out where the ball goes.

const ROLL := preload("res://scenes/golf/golf_ball_roll.gd")
const PLAYERS := 4
const BALL_RADIUS := 0.25
const TEE_TIME := 15.0
const AIM_TIME := 60.0
const COUNTDOWN := 10.0
## A golfer who lets this many turns run out is taken off the course.
const MISSED_TURNS := 2
const POWER_SPEED := 3.0
const POWER_EXPONENT := 0.75
const COURSES: Array[int] = [3, 6, 9]
const COURSE_NAMES: PackedStringArray = ["3 Holes", "6 Holes", "9 Holes"]
const COURSE_TITLES: PackedStringArray = [
	"Walk In The Par",
	"Hole Some Fun",
	"The Hole Kit And Caboodle",
]
const HOLE_TITLES: PackedStringArray = [
	"Whole In Won", "No Putts About It", "Down The Hatch", "Seeing Green",
	"Hot Links", "Peanut Putter", "Swing-A-Long", "Afternoon Tee",
	"Hole In Fun", "Rock And Roll In", "Bogey Nights", "Tea Off Time",
	"Holey Mackerel!", "One Little Birdie", "At The Drive In", "Swing Time",
	"Hole On The Range", "Second Wind", "Whole In Won-2", "No Putts About It-2",
	"Down The Hatch-2", "Seeing Green-2", "Hot Links-2", "Peanut Putter-2",
	"Swing-A-Long-2", "Afternoon Tee-2", "Hole In Fun-2", "Rock And Roll In-2",
	"Bogey Nights-2", "Tea Off Time-2", "Holey Mackerel!-2", "One Little Birdie-2",
	"At The Drive In-2", "Swing Time-2", "Hole On The Range-2", "Second Wind-2",
]
## GolfGlobals.PlayerColors, for the balls, the score board, and the head cards.
const PLAYER_COLORS: Array[Color] = [
	Color(0.925, 0.168, 0.168),
	Color(0.13, 0.59, 0.973),
	Color(0.973, 0.809, 0.129),
	Color(0.598, 0.402, 0.875),
]
const BALL_MODEL := "res://assets/minigolf/golf_ball.glb"
## GolfShotDesc, from four under par to three over.
const SHOT_NAMES: PackedStringArray = [
	"Condor", "Albatross", "Eagle", "Birdie", "Par", "Bogey", "Double Bogey", "Triple Bogey",
]

const _FOLDER := "res://assets/minigolf/"
const _FLY_RATE := 24.0

## GolfGlobals.CourseInfo. Each hole, and how many times it goes into the hat.
const _POOLS: Array[Dictionary] = [
	{2: 1, 3: 1, 4: 1, 5: 1, 6: 1, 7: 1, 8: 1, 12: 1, 13: 1, 15: 1, 16: 1},
	{
		0: 5, 1: 5, 2: 1, 3: 1, 4: 1, 5: 1, 6: 1, 7: 1, 8: 1, 9: 1, 10: 1, 11: 5, 12: 1, 13: 1, 14: 5,
		15: 1, 16: 1, 17: 5, 20: 5, 21: 5, 22: 5, 23: 5, 24: 5, 25: 5, 26: 5, 28: 5, 30: 5, 31: 5, 33: 5, 34: 5,
	},
	{
		1: 5, 4: 1, 5: 1, 6: 1, 7: 1, 8: 1, 9: 1, 10: 1, 11: 1, 12: 1, 13: 1, 14: 5, 15: 1, 17: 5, 18: 20, 19: 20,
		20: 20, 21: 5, 22: 5, 23: 20, 24: 20, 25: 20, 26: 20, 27: 20, 28: 20, 29: 20, 30: 5, 31: 20, 32: 20, 33: 5,
		34: 20, 35: 20,
	},
]

static var _book: Dictionary = {}
static var _greens: Dictionary = {}
static var _flights: Dictionary = {}
static var _mill: Dictionary = {}
static var _holes: Dictionary = {}
static var _courses: Dictionary = {}


static func course_title(which: int) -> String:
	if which < 0 or which >= COURSE_TITLES.size():
		return ""
	return COURSE_TITLES[which]


static func hole_title(hole_id: int) -> String:
	if hole_id < 0 or hole_id >= HOLE_TITLES.size():
		return ""
	return HOLE_TITLES[hole_id]


static func holes_for(which: int) -> int:
	return COURSES[clampi(which, 0, COURSES.size() - 1)]


## calcHolesToUseRandomized. No hole comes up twice in a round, and the harder
## ones come up more often on the longer courses.
static func pick(which: int) -> Array:
	var pool: Dictionary = _POOLS[clampi(which, 0, _POOLS.size() - 1)].duplicate()
	var chosen: Array = []
	while chosen.size() < holes_for(which) and not pool.is_empty():
		var hat := 0
		for weight: int in pool.values():
			hat += weight
		var drawn := randi() % hat
		for hole_id: int in pool:
			drawn -= int(pool[hole_id])
			if drawn < 0:
				chosen.append(hole_id)
				pool.erase(hole_id)
				break
	return chosen


static func power_from_hold(hold: float) -> int:
	var t := pow(maxf(hold, 0.0) / POWER_SPEED, POWER_EXPONENT)
	var power := int(t * 100.0) % 200
	if power > 100:
		power = 200 - power
	return power


## What the big red words say when a hole is over.
static func shot_name(strokes: int, par: int, sunk: bool) -> String:
	var over := strokes - par
	if strokes == 1:
		return "Hole In One"
	if sunk and over >= -4 and over <= 3:
		return SHOT_NAMES[over + 4]
	return "+%d" % over if over > 0 else str(over)


## Everything about one hole. The tees are where the middle of the ball goes.
static func hole(hole_id: int) -> Dictionary:
	if _holes.has(hole_id):
		return _holes[hole_id]
	if _book.is_empty():
		_book = _read("holes.json")
	var raw: Dictionary = _book.get(str(hole_id), {})
	var tees: Array[Vector3] = []
	for row: Array in raw.get("tees", []):
		tees.append(_vec(row))
	if tees.is_empty():
		tees.append(Vector3(1.0, BALL_RADIUS, 1.0))
	var movers: Array[Dictionary] = []
	for row: Dictionary in raw.get("movers", []):
		var axes: Array = row["axes"]
		var mover := {
			"kind": String(row["kind"]),
			"origin": _vec(row["origin"]),
			"axes": Basis(_vec(axes.slice(0, 3)), _vec(axes.slice(3, 6)), _vec(axes.slice(6, 9))),
		}
		if row.has("size"):
			var size: Array = row["size"]
			mover["size"] = Vector2(float(size[0]), float(size[1]))
			mover["travel"] = float(row["travel"])
		movers.append(mover)
	var blockers: Array[int] = []
	for slot: float in raw.get("blockers", []):
		blockers.append(int(slot))
	var info := {
		"par": int(raw.get("par", 3)),
		"swings": int(raw.get("swings", 6)),
		"model": String(raw.get("model", "")),
		"tees": tees,
		"cup": _vec(raw.get("cup", [0.0, 0.0, 0.0])),
		"aim": float(raw.get("aim", 0.0)),
		"top": _vec(raw.get("top", [0.0, 50.0, 0.0])),
		"blockers": blockers,
		"movers": movers,
	}
	_holes[hole_id] = info
	return info


## The ground of one hole, ready to roll a ball on. Made once and never changed.
static func course(hole_id: int) -> ROLL:
	if _courses.has(hole_id):
		return _courses[hole_id]
	if _greens.is_empty():
		_greens = _read("greens.json")
		_mill = _read("windmill.json")
	var info := hole(hole_id)
	var built := ROLL.new()
	built.build(_greens.get(str(hole_id), {}), info["movers"], _mill, info["cup"])
	_courses[hole_id] = built
	return built


## The camera path that shows off a hole, as groups of seven: place, then turn.
static func fly_over(hole_id: int) -> Array:
	if _flights.is_empty():
		_flights = _read("flyovers.json")
	return _flights.get(String(hole(hole_id)["model"]).get_file().get_basename(), [])


## The path keeps every second frame of a 24 frame a second movie.
static func fly_time(hole_id: int) -> float:
	return maxf(float(fly_over(hole_id).size()) / 7.0 - 1.0, 0.0) * 2.0 / _FLY_RATE


static func fly_view(hole_id: int, age: float) -> Transform3D:
	var path := fly_over(hole_id)
	var count := floori(float(path.size()) / 7.0)
	if count < 2:
		return Transform3D.IDENTITY
	var along := clampf(age * _FLY_RATE / 2.0, 0.0, float(count - 1))
	var from := mini(int(along), count - 2)
	return _view(path, from).interpolate_with(_view(path, from + 1), along - float(from))


static func _view(path: Array, index: int) -> Transform3D:
	var at := index * 7
	var turn := Quaternion(float(path[at + 3]), float(path[at + 4]), float(path[at + 5]), float(path[at + 6]))
	return Transform3D(Basis(turn.normalized()), _vec(path.slice(at, at + 3)))


## Where a sliding block is right now.
static func block_place(mover: Dictionary, when: float) -> Transform3D:
	var axes: Basis = mover["axes"]
	return Transform3D(axes, (mover["origin"] as Vector3) + axes.y * ROLL.slide(when, float(mover["travel"])).x)


static func _read(file: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_FOLDER + file))
	return parsed if parsed is Dictionary else {}


static func _vec(row: Array) -> Vector3:
	return Vector3(float(row[0]), float(row[1]), float(row[2]))
