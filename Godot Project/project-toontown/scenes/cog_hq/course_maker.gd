extends RefCounted

## Makes up a whole Golf Course run out of the original rooms and hallways. The same
## course and number always give the same run, so the server only has to pick the number
## and everyone in the group plays the same holes. A made floor is one kart stop. It is
## written the way courses.json writes the original ones, and brings its own Cogs.
##
## course_parts.json comes from Claude outputs/facility-overhaul/tools/course_parts.py.txt.

const _NEW := preload("res://scenes/cog_hq/new_rooms.gd")
const _BOOK := "res://assets/cog_hq/courses/courses.json"
const _PARTS := "res://assets/cog_hq/courses/course_parts.json"

## Layouts 0 to 8 are the originals. Every number from here up is a made one.
const FIRST_MADE := 20
const _LAST_MADE := 1000000000
## Off puts every new trip back on the original holes, to compare the two.
const USE_MADE_FLOORS := true

## Battles in a run before the Club President. Each kart room is one of them.
const FIGHTS := 6
## Kart stops in a run, and the rooms before each stop's last one. Side Six came last, so
## it is the last one in every list here, but it is easier than the Back Eight.
const FLOORS: Array[int] = [2, 4, 4, 3]
const ROOMS: Array[int] = [3, 1, 2, 2]
## How hard the mole fields and greens of each course get.
const _HARD: Array[int] = [0, 1, 2, 1]

const _ENTRANCE := 0
const _KART := 17
const _PRESIDENT := 18
const _BATTLES: Array[int] = [4, 5, 6, 7]
## The mole fields and the greens, easiest first. Each course may use its own and the
## easier ones.
const _MOLES: Array[int] = [2, 22, 32]
const _GREENS: Array[int] = [9, 29, 39]
## The door a row guards in each of them, and how the row stands in front of it.
const _MOLE_DOOR := 110100
const _GREEN_DOOR := 110301
const _ROW_STEP := 4.0
const _ROW_BACK := -16.0
## The scenery behind these two mazes would stand in a green that turned off to the left.
const _WIDE: Array[int] = [6, 7]

## For four toons: the lowest and highest Cog in a row and how many of the row come back
## as Skelecogs. Then the Club President, the three beside him, and how many of those do.
const _LEVELS: Array[Array] = [[10, 11, 1, 11, 11, 1], [10, 12, 1, 12, 11, 1], [10, 11, 2, 12, 11, 2], [11, 12, 1, 12, 12, 1]]
## What a bomb mole, a lost green or a late maze takes off.
const HAZARDS: Array[int] = [12, 14, 16, 15]

## Where a Toon comes into and out of each old hallway, and which way they walk.
const _HALL_IN: Array[Vector3] = [Vector3(-27.0875, 0.0, -49.5216), Vector3(-27.0875, 0.0, 61.8695)]
const _HALL_OUT: Array[Vector3] = [Vector3(-4.4854, 0.0, 70.0043), Vector3(-4.4854, 0.0, -57.6564)]
const _HALL_WAY: Array[Basis] = [Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), Basis.IDENTITY]

const _TRIES := 2000
const _KEEP := 8

static var _book: Dictionary = {}
static var _parts: Dictionary = {}
static var _made: Dictionary = {}


static func pick(course: int) -> int:
	return randi_range(FIRST_MADE, _LAST_MADE) if USE_MADE_FLOORS or course > 2 else course * 3 + randi_range(0, 2)


static func is_layout(course: int, layout: int) -> bool:
	return (layout >= FIRST_MADE and layout <= _LAST_MADE) or (course <= 2 and layout >= course * 3 and layout < course * 3 + 3)


## Every floor of a run, first to last.
static func floors(course: int, layout: int) -> Array[Dictionary]:
	var key := "%d:%d" % [course, layout]
	if not _made.has(key):
		if _made.size() >= _KEEP:
			_made.clear()
		var run := _make(course, layout) if layout >= FIRST_MADE else _original(course, layout)
		if run.is_empty():
			push_warning("Course %s could not be made. Using an original run." % key)
			run = _original(course, course * 3 + layout % 3)
		_made[key] = run
	return _made[key]


static func book() -> Dictionary:
	if _book.is_empty():
		_book = _read(_BOOK)
	return _book


## The new room every run of a course has.
static func own_room(course: int) -> int:
	return _NEW.SIGNATURE.get(10500 + course * 100, 0)


static func _original(course: int, layout: int) -> Array[Dictionary]:
	# There was no Side Six in the original game.
	if course > 2:
		return _original(2, 6 + layout % 3)
	var run: Array[Dictionary] = []
	var every: Dictionary = book().get("floors", {})
	while every.has("%d:%d:%d" % [10500 + course * 100, layout, run.size()]):
		run.append(every["%d:%d:%d" % [10500 + course * 100, layout, run.size()]])
	return run


static func _make(course: int, layout: int) -> Array[Dictionary]:
	if _parts.is_empty():
		_parts = _read(_PARTS)
		for which: int in FLOORS.size():
			if own_room(which) != 0:
				_take_in(own_room(which))
	var dice := RandomNumberGenerator.new()
	dice.seed = layout * 7 + course
	for attempt: int in _TRIES:
		var guarded: Array[int] = []
		var middle := _choose(dice, course, guarded)
		if middle.is_empty():
			continue
		var run: Array[Dictionary] = []
		for stop: int in FLOORS[course]:
			var line: Array[int] = [_ENTRANCE]
			line.append_array(middle.slice(stop * ROOMS[course], (stop + 1) * ROOMS[course]))
			line.append(_PRESIDENT if stop == FLOORS[course] - 1 else _KART)
			if not _flows(line):
				break
			run.append(_lay(dice, course, line, guarded))
		if run.size() == FLOORS[course]:
			return run
	return []


## The rooms between the entrances and the karts, in playing order, and which of the
## challenges have a row of Cogs at the door. [] if this roll breaks a rule.
static func _choose(dice: RandomNumberGenerator, course: int, guarded: Array[int]) -> Array[int]:
	var own := own_room(course)
	var total := FLOORS[course] * ROOMS[course] - int(own != 0)
	# The karts bring the rest of the battles.
	var fights := FIGHTS - (FLOORS[course] - 1) - _NEW.rows(own)
	var challenges: Array[int] = []
	if course == 0:
		challenges = [_MOLES[0], _GREENS[0]]
	else:
		challenges.append_array(_MOLES.slice(0, _HARD[course] + 1))
		challenges.append_array(_GREENS.slice(0, _HARD[course] + 1))
	challenges = _shuffled(dice, challenges)
	var battles := dice.randi_range(maxi(total - challenges.size(), 1), mini(_BATTLES.size(), fights))
	# Every course has at least one challenge, and no more rows than challenges.
	if battles >= total or fights - battles > total - battles:
		return []
	challenges = challenges.slice(0, total - battles)
	if not challenges.has(_MOLES[_HARD[course]]) and not challenges.has(_GREENS[_HARD[course]]):
		return []
	var moles := 0
	for room: int in challenges:
		moles += int(_MOLES.has(room))
	if absi(moles * 2 - challenges.size()) > 1:
		return []
	guarded.append_array(challenges.slice(0, fights - battles))
	var middle := _shuffled(dice, _BATTLES).slice(0, battles)
	middle.append_array(challenges)
	if own != 0:
		middle.append(own)
	return _shuffled(dice, middle)


## Never three battle rooms running, and never two mole fields or two greens.
static func _flows(line: Array[int]) -> bool:
	var battles := 0
	for index: int in range(1, line.size()):
		var kind := _kind(line[index])
		battles = battles + 1 if kind == "battle" else 0
		if battles > 2 or (kind != "battle" and kind == _kind(line[index - 1])):
			return false
	return true


static func _kind(room: int) -> String:
	if _NEW.is_new(room):
		return "battle" if _NEW.rows(room) > 0 else "new"
	if _MOLES.has(room):
		return "mole"
	if _GREENS.has(room):
		return "green"
	return "entrance" if room == _ENTRANCE else "battle"


static func _shuffled(dice: RandomNumberGenerator, from: Array[int]) -> Array[int]:
	var mixed: Array[int] = from.duplicate()
	for index: int in range(mixed.size() - 1, 0, -1):
		var other := dice.randi_range(0, index)
		var held := mixed[index]
		mixed[index] = mixed[other]
		mixed[other] = held
	return mixed


## Lays the rooms end to end with a hallway between each two. Every room runs the same
## way, so a line never crosses itself.
static func _lay(dice: RandomNumberGenerator, course: int, line: Array[int], guarded: Array[int]) -> Dictionary:
	var pieces: Array[Dictionary] = [{"kind": "room", "room": line[0], "mat": _numbers(Transform3D.IDENTITY), "cogs": []}]
	var at := Transform3D.IDENTITY
	for index: int in range(1, line.size()):
		var hall := dice.randi_range(0, 1)
		if _WIDE.has(line[index - 1]) and (_GREENS.has(line[index]) or _NEW.is_new(line[index])):
			hall = 1
		at = at * _frame("%d>h%d" % [line[index - 1], hall])
		pieces.append({"kind": "hall", "hall": hall, "mat": _numbers(at)})
		at = at * _frame("h%d>%d" % [hall, line[index]])
		var room := line[index]
		var version := dice.randi_range(0, 1) if _NEW.is_new(room) else 0
		var cogs := _cogs(dice, course, room, pieces.size(), guarded.has(room), version)
		pieces.append({"kind": "room", "room": room, "mat": _numbers(at), "cogs": cogs, "guarded": guarded.has(room)})
		if _NEW.is_new(room):
			pieces[-1]["version"] = version
	return {"pieces": pieces, "hazard": HAZARDS[course]}


static func _cogs(dice: RandomNumberGenerator, course: int, room: int, piece: int, with_row: bool, version: int) -> Array[Dictionary]:
	var cogs: Array[Dictionary] = []
	if _NEW.is_new(room):
		if _NEW.rows(room) == 0:
			return cogs
		cogs = (load(_NEW.path(room)) as GDScript).call("cogs", version, dice.randi_range(0, 2))
	else:
		for spec: Dictionary in book()["rooms"][str(room)]["cogs"]:
			cogs.append(spec.duplicate())
	if with_row:
		var door := _MOLE_DOOR if _MOLES.has(room) else _GREEN_DOOR
		for index: int in 4:
			cogs.append({"parent": door, "pos": [(index - 1.5) * _ROW_STEP, _ROW_BACK, 0.0], "h": 180.0, "skeleton": 0, "boss": 0, "cell": 0})
	var levels: Array = _LEVELS[course]
	var final := room == _PRESIDENT
	var again: int = levels[5] if final else levels[2]
	var order: Array[int] = []
	for index: int in cogs.size():
		if int(cogs[index]["boss"]) == 0:
			order.append(index)
	order = _shuffled(dice, order)
	# The first in the order stay the longest when the group is small. The President
	# keeps a v2.0 beside him, and any other row leads with one ordinary Cog.
	var turns: Array[int] = []
	turns.append_array(range(order.size()))
	if not final and not turns.is_empty():
		turns[0] = 1
		turns[1] = 0
	for place: int in order.size():
		var cog := cogs[order[place]]
		cog["revives"] = int(place < again)
		cog["rank"] = turns[place]
		cog["level"] = levels[4] if final else dice.randi_range(levels[0], levels[1])
	for cog: Dictionary in cogs:
		cog["room"] = piece / 2
		if int(cog["boss"]) == 1:
			cog["level"] = levels[3]
			cog["revives"] = 1
	return cogs


## Joins a new room to both hallways, the way course_parts.json joins the old ones.
static func _take_in(id: int) -> void:
	var facts := _NEW.facts(id)
	var way_in: Transform3D = facts["WAY_IN"]
	var way_out: Transform3D = facts["WAY_OUT"]
	for hall: int in 2:
		var into := Transform3D(_HALL_WAY[hall], _HALL_IN[hall])
		_parts["%d>h%d" % [id, hall]] = _numbers(way_out * into.affine_inverse())
		_parts["h%d>%d" % [hall, id]] = _numbers(Transform3D(_HALL_WAY[hall], _HALL_OUT[hall]) * way_in.affine_inverse())


static func _numbers(at: Transform3D) -> Array[float]:
	var x := at.basis.x
	var y := at.basis.y
	var z := at.basis.z
	return [x.x, x.y, x.z, y.x, y.y, y.z, z.x, z.y, z.z, at.origin.x, at.origin.y, at.origin.z]


static func _frame(join: String) -> Transform3D:
	var row: Array = _parts[join]
	return Transform3D(Basis(Vector3(row[0], row[1], row[2]), Vector3(row[3], row[4], row[5]), Vector3(row[6], row[7], row[8])), Vector3(row[9], row[10], row[11]))


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}
