class_name MiniGolfRules
extends RefCounted

## Chip 'n Dale's MiniGolf. The holes, tees, and cup come from the phase_6
## models. The power bar is the original __getGolfPower. The district rolls
## the ball once with golf_ball_roll and every client plays the same path.

const PLAYERS := 4
const BALL_RADIUS := 0.25
const TEE_TIME := 15.0
const AIM_TIME := 60.0
const CARD_TIME := 25.0
const COUNTDOWN := 10.0
## The club meets the ball this long into the swing. Frame ten of 24 a second.
const CONTACT := 10.0 / 24.0
## The flights over the holes are played a little quicker than they were made.
const FLIGHT_SPEED := 1.35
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
const BALL_COLORS: Array[Color] = [
	Color(0.925, 0.168, 0.168),
	Color(0.13, 0.59, 0.973),
	Color(0.973, 0.809, 0.129),
	Color(0.598, 0.402, 0.875),
]
const BALL_MODEL := "res://assets/minigolf/golf_ball.glb"

const _ROLL := preload("res://scenes/golf/golf_ball_roll.gd")

## GolfGlobals.CourseInfo. Each hole comes with how often it should turn up.
## The harder second versions are four times as common on the long course.
const _POOLS: Array = [
	{2: 1, 3: 1, 4: 1, 5: 1, 6: 1, 7: 1, 8: 1, 12: 1, 13: 1, 15: 1, 16: 1},
	{
		0: 5, 1: 5, 2: 1, 3: 1, 4: 1, 5: 1, 6: 1, 7: 1, 8: 1, 9: 1, 10: 1, 11: 5, 12: 1, 13: 1, 14: 5,
		15: 1, 16: 1, 17: 5, 20: 5, 21: 5, 22: 5, 23: 5, 24: 5, 25: 5, 26: 5, 28: 5, 30: 5, 31: 5, 33: 5, 34: 5,
	},
	{
		1: 5, 4: 1, 5: 1, 6: 1, 7: 1, 8: 1, 9: 1, 10: 1, 11: 1, 12: 1, 13: 1, 14: 5, 15: 1, 17: 5,
		18: 20, 19: 20, 20: 20, 21: 5, 22: 5, 23: 20, 24: 20, 25: 20, 26: 20, 27: 20, 28: 20, 29: 20,
		30: 5, 31: 20, 32: 20, 33: 5, 34: 20, 35: 20,
	},
]
## The original let toons take six swings, and seven on these two par 4 holes.
const _LONG_HOLES: Array[int] = [31, 35]

static var _book: Dictionary = {}
static var _movers: Dictionary = {}
static var _courses: Dictionary = {}
static var _boxes: Dictionary = {}
static var _flights: Dictionary = {}
## The export stands Z-up models up. A windmill placed on a locator uses the
## locator with this conversion taken back off, because the windmill file
## still has that conversion on its own root.
const _UPRIGHT := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
## PhysicsWorldBase.createPinWheel, measured from the locator. The five clubs
## are separate boxes, so a ball can roll through between them.
const _HUB := Vector3(0.0, 5.0, -1.0)
const _CLUB := Vector3(0.8, 1.0, 0.3)
const _CLUBS: Array = [
	[Vector3(0.0, 8.8873, -1.1378), Vector3(0.0, 0.342, 0.9397), Vector3(0.0, 0.9397, -0.342)],
	[Vector3(0.0, 6.0701, -4.7396), Vector3(0.0, 0.9994, -0.0349), Vector3(0.0, -0.0349, -0.9994)],
	[Vector3(0.0, 1.7741, -3.1734), Vector3(0.0, 0.2756, -0.9613), Vector3(0.0, -0.9613, -0.2756)],
	[Vector3(0.0, 1.9361, 1.3964), Vector3(0.0, -0.829, -0.5592), Vector3(0.0, -0.5592, 0.829)],
	[Vector3(0.0, 6.3323, 2.6544), Vector3(0.0, -0.788, 0.6157), Vector3(0.0, 0.6157, 0.788)],
]
## GolfGlobals HoleInfo blockers, after the lone numbers are turned into tuples.
## The same green is reused, and each hole id keeps a different set of locators.
const _BARRIERS := {
	9: [2],
	18: [1, 2],
	19: [2, 5],
	20: [1, 3],
	21: [1, 2, 3],
	22: [2],
	23: [3, 4],
	24: [1],
	25: [3],
	30: [1, 2, 3],
	31: [3, 4],
	32: [1],
	33: [1, 2, 3],
	34: [1, 2, 5, 6],
	35: [3, 4, 5],
}


static func course_title(course: int) -> String:
	if course < 0 or course >= COURSE_TITLES.size():
		return ""
	return COURSE_TITLES[course]


static func blockers(hole_id: int) -> Array:
	if not _BARRIERS.has(hole_id):
		return []
	var slots: Array = []
	var raw: Variant = _BARRIERS[hole_id]
	if raw is Array:
		for slot in raw:
			slots.append(int(slot))
	return slots


static func hole_title(hole_id: int) -> String:
	if hole_id < 0 or hole_id >= HOLE_TITLES.size():
		return ""
	return HOLE_TITLES[hole_id]


static func holes_for(course: int) -> int:
	return COURSES[clampi(course, 0, COURSES.size() - 1)]


## The camera's keys for a hole: time, where it is, ahead, and up. The second
## versions of the holes fly the same way.
static func flight(hole_id: int) -> Array:
	if _flights.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/minigolf/flights.json"))
		if parsed is Dictionary:
			_flights = parsed
	return _flights.get("hole%d" % (hole_id % 18 + 1), [])


static func flight_time(hole_id: int) -> float:
	var keys := flight(hole_id)
	if keys.is_empty():
		return 0.1
	return float((keys[keys.size() - 1] as Array)[0]) / FLIGHT_SPEED + 0.5


static func flight_at(hole_id: int, age: float) -> Transform3D:
	var keys := flight(hole_id)
	if keys.is_empty():
		return Transform3D.IDENTITY
	var spot := clampf(age * FLIGHT_SPEED / 0.125, 0.0, float(keys.size() - 1))
	var low := mini(int(spot), keys.size() - 1)
	var high := mini(low + 1, keys.size() - 1)
	return _flight_key(keys[low]).interpolate_with(_flight_key(keys[high]), spot - float(low))


static func _flight_key(key: Array) -> Transform3D:
	var where := Vector3(float(key[1]), float(key[2]), float(key[3]))
	var ahead := Vector3(float(key[4]), float(key[5]), float(key[6]))
	var above := Vector3(float(key[7]), float(key[8]), float(key[9]))
	return Transform3D(Basis.looking_at(ahead, above), where)


static func max_swings(hole_id: int) -> int:
	return 7 if _LONG_HOLES.has(hole_id) else 6


## Never the same hole twice in a round.
static func pick(course: int) -> Array:
	var pool: Dictionary = _POOLS[clampi(course, 0, _POOLS.size() - 1)]
	var chosen: Array = []
	while chosen.size() < holes_for(course):
		var bag: Array[int] = []
		for hole_id: int in pool:
			if chosen.has(hole_id):
				continue
			for ticket in int(pool[hole_id]):
				bag.append(hole_id)
		chosen.append(bag.pick_random())
	return chosen


static func power_from_hold(hold: float) -> int:
	var t := pow(maxf(hold, 0.0) / POWER_SPEED, POWER_EXPONENT)
	var power := int(t * 100.0) % 200
	if power > 100:
		power = 200 - power
	return power


static func hole(hole_id: int) -> Dictionary:
	_ensure_book()
	var raw: Dictionary = _book.get(str(hole_id), {})
	var tees: Array[Vector3] = []
	for row in raw.get("tees", []):
		if row is Array and (row as Array).size() >= 3:
			tees.append(_vec(row))
	if tees.is_empty():
		tees.append(Vector3(1.0, 0.0, 1.0))
	var cup := Vector3.ZERO
	var cup_row = raw.get("cup", [])
	if cup_row is Array and (cup_row as Array).size() >= 3:
		cup = _vec(cup_row)
	return {
		"par": int(raw.get("par", 3)),
		"model": String(raw.get("model", "")),
		"tees": tees,
		"cup": cup,
	}


## Works out one whole shot. course_of and boxes have to be asked for on the
## main thread first; the roll itself is only math.
static func roll(hole_id: int, origin: Vector3, aim: float, power: int, when := 0.0) -> Dictionary:
	return _ROLL.roll(course_of(hole_id), boxes(hole_id), hole(hole_id)["cup"], on_the_green(hole_id, origin), aim, float(power), when)


## A ball resting on whatever is under this point.
static func on_the_green(hole_id: int, point: Vector3) -> Vector3:
	var under := _ROLL.floor_under(course_of(hole_id), point + Vector3.UP * 0.6)
	if is_nan(under):
		return point
	return Vector3(point.x, under + BALL_RADIUS, point.z)


## Every surface the ball can touch on a hole.
static func course_of(hole_id: int) -> Dictionary:
	if _courses.has(hole_id):
		return _courses[hole_id]
	var parts: Array = []
	var packed := load(String(hole(hole_id)["model"])) as PackedScene
	if packed != null:
		var root := packed.instantiate()
		var soft := root.find_child("softSurface", true, false)
		var hard := root.find_child("hardSurface", true, false)
		if soft != null:
			_faces(soft, _chain(soft), parts, true, [])
		if hard != null:
			_faces(hard, _chain(hard), parts, false, blockers(hole_id))
		root.free()
	for record: Dictionary in movers(hole_id):
		if String(record.get("kind", "")) != "fan":
			continue
		var mill := load("res://assets/minigolf/golf_windmill_b.glb") as PackedScene
		var stand := mill.instantiate() if mill != null else null
		if stand == null:
			continue
		var base := stand.find_child("windmillBase0", true, false)
		if base != null:
			_faces(base, fan_root(record) * _chain(base), parts, false, [])
		stand.free()
	var built: Dictionary = _ROLL.build(parts)
	_courses[hole_id] = built
	return built


## The sliding boards and windmill clubs, as boxes for golf_ball_roll.
static func boxes(hole_id: int) -> Array:
	if _boxes.has(hole_id):
		return _boxes[hole_id]
	var made: Array = []
	for record: Dictionary in movers(hole_id):
		if String(record.get("kind", "")) == "slide":
			var size: Array = record.get("size", [1.0, 1.0])
			made.append({
				"kind": "slide",
				"rest": slide_transform(record, 0.0),
				"half": Vector3(float(size[0]), float(size[1]), 1.0) * 0.5,
				"travel": float(record.get("travel", 0.0)),
			})
		else:
			var root := fan_root(record)
			for club: Array in _CLUBS:
				var side: Vector3 = club[1]
				var tall: Vector3 = club[2]
				made.append({
					"kind": "fan",
					"rest": root * Transform3D(Basis(side, tall, Vector3.LEFT), club[0]),
					"half": _CLUB,
					"hub": root * _HUB,
					"axis": (root.basis * Vector3.LEFT).normalized(),
				})
	_boxes[hole_id] = made
	return made


static func _faces(node: Node, here: Transform3D, parts: Array, soft: bool, kept: Array) -> void:
	var own := String(node.name).to_lower()
	if not soft and own.begins_with("locator") and own.trim_prefix("locator").is_valid_int():
		if not kept.has(own.trim_prefix("locator").to_int()):
			return
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var kind := _ROLL.HARD
		if soft:
			kind = _ROLL.GRASS
			if own.begins_with("hole"):
				kind = _ROLL.CUP
			elif own.begins_with("slick"):
				kind = _ROLL.SLICK
		parts.append({"faces": here * (node as MeshInstance3D).mesh.get_faces(), "kind": kind})
	for child in node.get_children():
		var next := here
		if child is Node3D:
			next = here * (child as Node3D).transform
		_faces(child, next, parts, soft, kept)


static func _ensure_book() -> void:
	if not _book.is_empty():
		return
	var text := FileAccess.get_file_as_string("res://assets/minigolf/holes.json")
	var parsed = JSON.parse_string(text)
	if parsed is Dictionary:
		_book = parsed


static func _vec(row: Array) -> Vector3:
	return Vector3(float(row[0]), float(row[1]), float(row[2]))


## The floor under a point beside the ball, for the toon's feet.
static func ground_at(hole_id: int, point: Vector3) -> float:
	var under := _ROLL.floor_under(course_of(hole_id), point + Vector3.UP * 2.0)
	if is_nan(under) or under < point.y - 2.0:
		return point.y
	return under


static func movers(hole_id: int) -> Array:
	_ensure_movers()
	var raw = _movers.get(str(hole_id), [])
	if raw is Array:
		return raw
	return []


static func slide_transform(record: Dictionary, when: float) -> Transform3D:
	var basis := _basis(record)
	var origin := _origin(record)
	origin += basis.y * _ROLL.slide(float(record.get("travel", 0.0)), when)
	return Transform3D(basis, origin)


static func fan_root(record: Dictionary) -> Transform3D:
	return Transform3D(_basis(record) * _UPRIGHT.inverse(), _origin(record))


## The model's wheel of clubs lies flat on its own. The original stood it on the hub.
static func fan_spin(when: float) -> Transform3D:
	var hub := Vector3(0.0, 1.0, 5.0)
	var turn := Basis(Vector3.LEFT, when)
	var stood := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.25, 5.6, 4.5))
	return Transform3D(turn, hub - turn * hub) * stood


static func _basis(record: Dictionary) -> Basis:
	var row: Array = record.get("basis", [])
	if row.size() < 9:
		return Basis.IDENTITY
	return Basis(
		Vector3(float(row[0]), float(row[1]), float(row[2])),
		Vector3(float(row[3]), float(row[4]), float(row[5])),
		Vector3(float(row[6]), float(row[7]), float(row[8]))
	)


static func _origin(record: Dictionary) -> Vector3:
	var row: Array = record.get("origin", [])
	if row.size() < 3:
		return Vector3.ZERO
	return _vec(row)


static func _ensure_movers() -> void:
	if _movers.has("_loaded"):
		return
	_movers["_loaded"] = true
	var text := FileAccess.get_file_as_string("res://assets/minigolf/movers.json")
	var parsed = JSON.parse_string(text)
	if parsed is Dictionary:
		for key in (parsed as Dictionary).keys():
			_movers[key] = (parsed as Dictionary)[key]


static func _chain(node: Node) -> Transform3D:
	var order: Array[Node3D] = []
	var current: Node = node
	while current is Node3D:
		order.append(current as Node3D)
		current = current.get_parent()
	order.reverse()
	var xform := Transform3D.IDENTITY
	for item in order:
		xform = xform * item.transform
	return xform
