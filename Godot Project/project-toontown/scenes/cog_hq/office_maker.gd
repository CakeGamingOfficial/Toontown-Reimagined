extends RefCounted

## Makes up a whole D.A. Office run out of the original rooms and hallways. The same
## office and number always give the same run, so the server only has to pick the
## number and everyone in the group builds the same place. A made floor is written the
## way offices.json writes the original ones. A room's own Cogs and locks come with it.
##
## office_parts.json comes from Claude outputs/facility-overhaul/tools/office_parts.py.txt.

const _VERSIONS := preload("res://scenes/cog_hq/office_versions.gd")
const _NEW := preload("res://scenes/cog_hq/new_rooms.gd")
const _BOOK := "res://assets/cog_hq/offices/offices.json"
const _PARTS := "res://assets/cog_hq/offices/office_parts.json"

## Layouts 0 to 11 are the originals. Every number from here up is a made one.
const FIRST_MADE := 20
const _LAST_MADE := 1000000000
## Off puts every new trip back on the original floors, to compare the two.
const USE_MADE_FLOORS := true

## Battles in a run before the Office Clerk.
const FIGHTS := 9
## Rooms in a run. The entrances are not counted and the elevator rooms are.
const ROOMS_MIN := 8
const ROOMS_MAX := 12
const FLOORS: Array[int] = [2, 2, 3, 3]

const _ENTRANCE := 0
const _ELEVATOR := 1
const _CLERK := 2
const _BOILER := 4
const _BATTLES: Array[int] = [_BOILER, 104, 105]
## The obstacle rooms each office has of its own, and the two laser rooms they share.
const _OWN: Array[Array] = [[5, 6, 100], [3, 7, 12], [11, 103], [9, 101, 102]]
const _LASERS: Array[int] = [8, 10]
const _OWN_MIN := 2
const _HALLS: Array[String] = ["h0", "h1"]
## Where each hallway lets a Toon out. The parts file has the other end.
const _HALL_OUT: Dictionary[String, Vector3] = {"h0": Vector3(-14.8607, 0.0, -37.5), "h1": Vector3(14.7392, 0.0, -37.5)}

## Where a row stands when an obstacle room needs one: the middle of it, the step from
## one Cog to the next, and the way it is turned. Always across the way out.
const _ROWS: Dictionary = {
	3: [Vector3(-1.8, 10.7, -74.0), Vector3(4.0, 0.0, 0.0), 180.0],
	5: [Vector3(-7.5, 8.0, -56.0), Vector3(4.0, 0.0, 0.0), 180.0],
	11: [Vector3(-6.0, 8.0, -56.0), Vector3(4.0, 0.0, 0.0), 180.0],
	12: [Vector3(-0.9, 0.0, -57.0), Vector3(4.0, 0.0, 0.0), 180.0],
	100: [Vector3(-4.0, 10.7, -74.0), Vector3(4.0, 0.0, 0.0), 180.0],
	102: [Vector3(116.0, 0.0, 1.4), Vector3(0.0, 0.0, 4.0), 90.0],
}

## Cog levels for four toons: the lowest and highest in a row, the Clerk, the three
## beside him, and whether he comes back as a Skelecog.
const _LEVELS: Array[Array] = [[9, 11, 12, 11, 0], [10, 11, 11, 11, 1], [10, 12, 12, 11, 1], [11, 12, 18, 12, 1]]
## What a stomper, a camera or a Goon takes off.
const HAZARDS: Array[int] = [8, 9, 11, 12]

const _TRIES := 2000
const _STEPS := 160
## Two pieces may touch by this much. Walls that meet are not an overlap.
const _TOUCH := 0.25
const _KEEP := 8

static var _book: Dictionary = {}
static var _parts: Dictionary = {}
static var _spaces: Dictionary = {}
static var _made: Dictionary = {}


static func pick(office: int) -> int:
	return randi_range(FIRST_MADE, _LAST_MADE) if USE_MADE_FLOORS else office * 3 + randi_range(0, 2)


static func is_layout(office: int, layout: int) -> bool:
	return (layout >= FIRST_MADE and layout <= _LAST_MADE) or (layout >= office * 3 and layout < office * 3 + 3)


## Every floor of a run, first to last.
static func floors(office: int, layout: int) -> Array[Dictionary]:
	var key := "%d:%d" % [office, layout]
	if not _made.has(key):
		if _made.size() >= _KEEP:
			_made.clear()
		var run := _make(office, layout) if layout >= FIRST_MADE else _original(office, layout)
		if run.is_empty():
			push_warning("Office %s could not be made. Using an original run." % key)
			run = _original(office, office * 3 + layout % 3)
		_made[key] = run
	return _made[key]


static func book() -> Dictionary:
	if _book.is_empty():
		_book = _read(_BOOK)
		for id: int in _own_rooms():
			_book["rooms"][str(id)] = {"file": "", "spawn": 0, "cogs": [], "entities": []}
	return _book


static func _original(office: int, layout: int) -> Array[Dictionary]:
	var run: Array[Dictionary] = []
	var every: Dictionary = book().get("floors", {})
	while every.has("%d:%d:%d" % [13300 + office * 100, layout, run.size()]):
		run.append(every["%d:%d:%d" % [13300 + office * 100, layout, run.size()]])
	return run


static func _make(office: int, layout: int) -> Array[Dictionary]:
	if _parts.is_empty():
		_parts = _read(_PARTS)
		for id: int in _own_rooms():
			_take_in(id)
	var dice := RandomNumberGenerator.new()
	dice.seed = layout * 7 + office
	for attempt: int in _TRIES:
		var with_rows: Array[int] = []
		var lines := _line_up(dice, office, with_rows)
		if lines.is_empty():
			continue
		var run: Array[Dictionary] = []
		for line: Array[int] in lines:
			var placed := _join(dice, line)
			if placed.is_empty():
				break
			run.append(_furnish(dice, office, placed, with_rows))
		if run.size() == lines.size():
			_VERSIONS.choose(office, layout, run)
			return run
	return []


## The new rooms, one for each office.
static func _own_rooms() -> Array[int]:
	var found: Array[int] = []
	for office: int in FLOORS.size():
		found.append(_own_room(office))
	return found


static func _own_room(office: int) -> int:
	return _NEW.SIGNATURE[13300 + office * 100]


## Joins a new room to both hallways, the way the parts file has the old ones.
static func _take_in(id: int) -> void:
	var facts := _NEW.facts(id)
	var way_in: Transform3D = facts["WAY_IN"]
	var way_out: Transform3D = facts["WAY_OUT"]
	for hall: String in _HALLS:
		var door: Array = _parts["doors"][hall]
		_parts["joins"]["%s>%d" % [hall, id]] = _row(Transform3D(Basis.IDENTITY, _HALL_OUT[hall]) * way_in.affine_inverse())
		_parts["joins"]["%d>%s" % [id, hall]] = _row(way_out * Transform3D(Basis.IDENTITY, -Vector3(door[0], door[1], door[2])))
	_parts["rooms"][str(id)] = {"shape": str(id), "space": facts["SPACE"]}


static func _fights_in(room: int, with_rows: Array[int]) -> bool:
	return _BATTLES.has(room) or with_rows.has(room) or _NEW.rows(room) > 0


## The rooms of each floor in walking order. [] if this roll breaks a rule.
static func _line_up(dice: RandomNumberGenerator, office: int, with_rows: Array[int]) -> Array[Array]:
	var stops := FLOORS[office]
	# Each elevator room is a battle too. The Clerk is not one of the nine.
	var own_room := _own_room(office)
	var battles := _BATTLES.duplicate()
	var extra := FIGHTS - 4 - 2 - (stops - 1) - _NEW.rows(own_room)
	while extra < 0:
		battles.remove_at(dice.randi_range(1, battles.size() - 1))
		extra += 1
	var total := dice.randi_range(ROOMS_MIN, ROOMS_MAX) - stops
	var pool: Array[int] = []
	for own: Array in _OWN:
		pool.append_array(own)
	pool.append_array(_LASERS)
	pool = _shuffled(dice, pool)
	for room: int in pool:
		if with_rows.size() < extra and _ROWS.has(room):
			with_rows.append(room)
	var middle: Array[int] = []
	middle.append_array(battles)
	middle.append(own_room)
	middle.append_array(with_rows)
	for room: int in pool:
		if middle.size() < total and not middle.has(room):
			middle.append(room)
	var own_rooms := 1
	for room: int in middle:
		own_rooms += int((_OWN[office] as Array).has(room))
	if middle.size() != total or own_rooms < _OWN_MIN or total < stops * 2:
		return []
	middle = _shuffled(dice, middle)
	var lines: Array[Array] = []
	var used := 0
	var longer := dice.randi_range(0, stops - 1)
	for stop: int in stops:
		var count := total / stops + int(posmod(stop - longer, stops) < total % stops)
		var line: Array[int] = [_ENTRANCE]
		line.append_array(middle.slice(used, used + count))
		used += count
		line.append(_CLERK if stop == stops - 1 else _ELEVATOR)
		if not _flows(line, with_rows):
			return []
		lines.append(line)
	return lines


## Never the same shape twice running, and never three battle rooms or three quiet ones.
static func _flows(line: Array[int], with_rows: Array[int]) -> bool:
	var fights: Array[bool] = []
	for index: int in range(1, line.size()):
		var room := line[index]
		if _shape(room) == _shape(line[index - 1]):
			return false
		fights.append(_fights_in(room, with_rows) or room == _ELEVATOR or room == _CLERK)
		var last := fights.size() - 1
		if last >= 2 and fights[last] == fights[last - 1] and fights[last] == fights[last - 2]:
			return false
	return true


static func _shape(room: int) -> String:
	return String(_parts["rooms"][str(room)]["shape"])


static func _shuffled(dice: RandomNumberGenerator, from: Array[int]) -> Array[int]:
	var mixed: Array[int] = from.duplicate()
	for index: int in range(mixed.size() - 1, 0, -1):
		var other := dice.randi_range(0, index)
		var held := mixed[index]
		mixed[index] = mixed[other]
		mixed[other] = held
	return mixed


## Lays the rooms end to end with a hallway between each two. The hallways step to the
## left or the right, and that is what gets a line out of its own way.
static func _join(dice: RandomNumberGenerator, rooms: Array[int]) -> Array[Dictionary]:
	var placed: Array[Dictionary] = [{"id": str(rooms[0]), "at": Transform3D.IDENTITY, "space": _space(str(rooms[0]), Transform3D.IDENTITY)}]
	# One entry for each hallway so far: the ways that have not been tried.
	var left: Array[Array] = [_ways(dice)]
	var steps := 0
	while left.size() < rooms.size():
		steps += 1
		if steps > _STEPS:
			return []
		var turn := left.size() - 1
		if left[turn].is_empty():
			left.pop_back()
			if left.is_empty():
				return []
			placed.resize(placed.size() - 2)
			continue
		var hall: String = left[turn].pop_front()
		var fits := true
		var before := placed.size()
		for id: String in [hall, str(rooms[turn + 1])]:
			var at: Transform3D = (placed[-1]["at"] as Transform3D) * _frame(_parts["joins"]["%s>%s" % [placed[-1]["id"], id]])
			var space := _space(id, at)
			fits = _clear(space, placed)
			if not fits:
				break
			placed.append({"id": id, "at": at, "space": space})
		if fits:
			left.append(_ways(dice))
		else:
			placed.resize(before)
	return placed


static func _ways(dice: RandomNumberGenerator) -> Array[String]:
	var ways: Array[String] = _HALLS.duplicate()
	if dice.randi_range(0, 1) == 1:
		ways.reverse()
	return ways


## The room or hallway just before is allowed to touch. It is joined on.
static func _clear(space: Array[AABB], placed: Array[Dictionary]) -> bool:
	for index: int in placed.size() - 1:
		var other: Array[AABB] = placed[index]["space"]
		if not space[0].intersects(other[0]):
			continue
		for box: AABB in space.slice(1):
			if not box.intersects(other[0]):
				continue
			for near: int in range(1, other.size()):
				if box.intersects(other[near]):
					return false
	return true


## The boxes a piece fills. The first one is around all of the rest.
static func _space(id: String, at: Transform3D) -> Array[AABB]:
	if not _spaces.has(id):
		var own: Array[AABB] = [AABB()]
		for row: Array in _parts["rooms"][id]["space"]:
			var low := Vector3(row[0], row[1], row[2])
			var box := AABB(low, Vector3(row[3], row[4], row[5]) - low).grow(-_TOUCH)
			own[0] = box if own.size() == 1 else own[0].merge(box)
			own.append(box)
		_spaces[id] = own
	var found: Array[AABB] = []
	for box: AABB in _spaces[id]:
		found.append(at * box)
	return found


static func _furnish(dice: RandomNumberGenerator, office: int, placed: Array[Dictionary], with_rows: Array[int]) -> Dictionary:
	var pieces: Array[Dictionary] = []
	var locks: Array[Dictionary] = []
	var doors: Dictionary = _parts["doors"]
	for index: int in placed.size():
		var id := String(placed[index]["id"])
		var at: Transform3D = placed[index]["at"]
		var x := at.basis.x
		var y := at.basis.y
		var z := at.basis.z
		var mat: Array[float] = [x.x, x.y, x.z, y.x, y.y, y.z, z.x, z.y, z.z, at.origin.x, at.origin.y, at.origin.z]
		if _HALLS.has(id):
			pieces.append({"kind": "hall", "hall": _HALLS.find(id), "mat": mat, "door": doors[id]})
			continue
		var room := int(id)
		var cogs := _cogs(dice, office, room, index, with_rows.has(room))
		pieces.append({"kind": "room", "room": room, "mat": mat, "cogs": cogs})
		if _fights_in(room, with_rows):
			# The Boiler Room is the Mint's, down to the crates, so it gets the same changes.
			locks.append({"piece": index, "id": 2 if room == _BOILER else -1, "rows": 4 if room == _BOILER else maxi(_NEW.rows(room), 1)})
	return {"pieces": pieces, "locks": locks, "hazard": HAZARDS[office]}


static func _cogs(dice: RandomNumberGenerator, office: int, room: int, piece: int, with_row: bool) -> Array[Dictionary]:
	var cogs: Array[Dictionary] = []
	for spec: Dictionary in book()["rooms"][str(room)]["cogs"]:
		cogs.append(spec.duplicate())
	if _NEW.rows(room) > 0:
		# The second version moves these later.
		cogs.append_array((load(_NEW.path(room)) as GDScript).call("cogs", 0))
	if with_row:
		var row: Array = _ROWS[room]
		for index: int in 4:
			var spot: Vector3 = row[0] + row[1] * (index - 1.5)
			cogs.append({"parent": 0, "pos": [spot.x, spot.y, spot.z], "yaw": row[2], "skeleton": int(index == 1 or index == 2), "boss": 0, "cell": 0, "hidden": false})
	var levels: Array = _LEVELS[office]
	for cog: Dictionary in cogs:
		cog["room"] = piece / 2
		if int(cog["boss"]) == 1:
			cog["level"] = levels[2]
			cog["revives"] = levels[4]
		else:
			cog["level"] = levels[3] if room == _CLERK else dice.randi_range(levels[0], levels[1])
	return cogs


static func _row(at: Transform3D) -> Array:
	var x := at.basis.x
	var y := at.basis.y
	var z := at.basis.z
	return [x.x, x.y, x.z, y.x, y.y, y.z, z.x, z.y, z.z, at.origin.x, at.origin.y, at.origin.z]


static func _frame(row: Array) -> Transform3D:
	return Transform3D(Basis(Vector3(row[0], row[1], row[2]), Vector3(row[3], row[4], row[5]), Vector3(row[6], row[7], row[8])), Vector3(row[9], row[10], row[11]))


static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}
