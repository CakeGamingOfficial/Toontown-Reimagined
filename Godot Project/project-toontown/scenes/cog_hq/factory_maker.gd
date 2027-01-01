extends RefCounted

## Makes up a Sellbot Factory out of the rooms in factory_pieces.gd. The same
## number always gives the same Factory, so the server only has to pick the number
## and everyone in the group builds the same place.
##
## The silos and the yard stay where the map has them. The rest is laid out
## backwards from there to the entrance, with a hallway between each two rooms.
##
## The parts file comes from Claude outputs/facility-overhaul/tools/factory_parts.py.txt.

const _PIECES := preload("res://scenes/cog_hq/factory_pieces.gd")
const _VERSIONS := preload("res://scenes/cog_hq/factory_versions.gd")
const _NEW := preload("res://scenes/cog_hq/new_rooms.gd")
const _PARTS := "res://assets/cog_hq/sellbot_factory_parts.json"

## Number 0 is the original map.
const ORIGINAL := 0
const _LAST_MADE := 1000000000
## Off puts every new trip back on the original map, to compare the two.
const USE_MADE_FLOORS := true

## The four Factories, easiest first. Which one a number makes is part of the number, so
## whoever has the number knows it. A Factory's door in the yard has the same place in
## the list.
const TITLES: Array[String] = ["Oil Factory", "Gear Factory", "Wire Factory", "Body Factory"]
const _KIND := 2 * _LAST_MADE
## The rooms each Factory always has, and the levels of its Cogs. The rows of the Oil
## Factory keep the levels they have on the map.
const _OWN_BATTLES: Array[Array] = [["oil", "boiler", "pipe"], ["gear"], ["duct"], ["warehouse", "racks"]]
const _OWN_OBSTACLES: Array[String] = ["pump", "climb", "live", "paint"]
const _LEVELS: Array[Array] = [[], [5, 6], [6, 7], [7, 8]]
const _FOREMAN: Array[Array] = [[9, 6], [10, 6], [10, 7], [16, 8]]
## The least Laff a hazard takes in each one.
const HARM: Array[int] = [0, 5, 6, 8]
## What the walls and floors are tinted.
const TINTS: Array[Color] = [Color.WHITE, Color(1.16, 0.93, 0.78), Color(0.74, 0.84, 1.08), Color(0.98, 1.06, 0.94)]

const FIGHTS := 9
const BATTLES := 6
const OBSTACLES := 3

const _STARTS: Array[String] = ["main_entrance", "side_entrance"]
const _SILOS: Array[String] = ["west_silo", "east_silo"]
const _BATTLE_ROOMS: Array[String] = ["lobby", "boiler", "gear", "duct", "oil", "lookout", "warehouse"]
const _OBSTACLE_ROOMS: Array[String] = ["stompers", "lava", "paint", "east_catwalk", "west_catwalk"]
## The two obstacle rooms with a Laff barrel. Both have Gag barrels too.
const _SUPPLIED: Array[String] = ["stompers", "lava"]
## The Cog rows in each room. The big rooms can hold a second one.
const _ROWS := {
	"lobby": [0], "boiler": [1], "pipe": [2, 3], "oil": [4], "gear": [5], "duct": [6],
	"warehouse": [8], "west_silo": [9], "east_silo": [10], "lookout": [11], "racks": [14],
}
const _SECOND_ROW := {"lobby": 12, "warehouse": 13}
const FOREMAN_ROW := 7

## Rows the original map does not have: the marker they stand on, and their levels.
const NEW_ROWS := {
	11: {"node": 90011, "zone": 23, "at": Vector3(2.0, 58.7, -391.0), "way": "e", "levels": [5, 4, 5]},
	12: {"node": 90012, "zone": 4, "at": Vector3(-14.0, 3.738, -131.0), "way": "e", "levels": [4, 5, 4]},
	14: {"node": 90014, "zone": 603, "at": Vector3(0.0, 0.0, -84.0), "way": "s", "levels": [7, 8, 7]},
	13: {"node": 90013, "zone": 24, "at": Vector3(61.0, 43.738, -536.5), "way": "w", "levels": [5, 6, 5]},
}

## The hallways, and whether each can be walked the other way round.
const _JOINS: Array[Array] = [
	["hall", false], ["hall_left", false], ["hall_right", false], ["hall_left", true], ["hall_right", true],
	["stairs", false], ["stairs", true], ["long_stairs", false], ["long_stairs", true],
	["turn_stairs", false], ["turn_stairs", true],
]
## The yard is open to the sky, so only the plain hallway hides where it ends.
const _YARD_JOIN: Array[Array] = [["hall", false], ["hall", true]]

const _TRIES := 60
const _STEPS := 400
const _TOUCH := 1.0

static var _boxes: Dictionary = {}


## A number for one of the four Factories.
static func pick(kind: int = 0) -> int:
	if not USE_MADE_FLOORS and kind <= 0:
		return ORIGINAL
	return number_for(kind, randi_range(1, _LAST_MADE))


static func number_for(kind: int, small: int) -> int:
	return clampi(kind, 0, TITLES.size() - 1) * _KIND + small


static func kind_of(number: int) -> int:
	return clampi(number / _KIND, 0, TITLES.size() - 1) if number > 0 else 0


static func is_layout(number: int) -> bool:
	if number == ORIGINAL:
		return true
	return number > 0 and number < TITLES.size() * _KIND and number % _KIND >= 1 and number % _KIND <= _LAST_MADE


## Puts the levels of a harder Factory on its Cogs, and fills each row up to four.
static func toughen(specs: Array, number: int) -> Array:
	var kind := kind_of(number)
	if kind == 0:
		return specs
	var made: Array = []
	var rows_of: Dictionary[int, int] = {}
	for item: Dictionary in specs:
		var spec := item.duplicate()
		var cell := int(spec.get("cell", 0))
		if cell == FOREMAN_ROW:
			spec["level"] = _FOREMAN[kind][0 if int(spec.get("boss", 0)) == 1 else 1]
		else:
			spec["level"] = randi_range(_LEVELS[kind][0], _LEVELS[kind][1])
		rows_of[cell] = rows_of.get(cell, 0) + 1
		made.append(spec)
	for cell: int in rows_of:
		var last: Dictionary = made.filter(func(spec: Dictionary) -> bool: return int(spec.get("cell", 0)) == cell)[-1]
		if rows_of[cell] >= 4:
			continue
		var extra := last.duplicate()
		extra["path"] = 0
		extra["behavior"] = "stand"
		var line := made.filter(func(spec: Dictionary) -> bool: return int(spec.get("cell", 0)) == cell and int(spec.get("path", 0)) == 0)
		# The fourth one guards the middle of the room. The others walk around it.
		extra["pos"] = [6.0 * line.size(), 0.0, 0.0]
		if line.size() == 3:
			# A row that stands in line makes room for it.
			for index: int in 3:
				line[index]["pos"] = [(index - 1.5) * 6.0, 0.0, 0.0]
			extra["pos"] = [9.0, 0.0, 0.0]
		extra["level"] = randi_range(_LEVELS[kind][0], _LEVELS[kind][1])
		made.append(extra)
	return made


## The rooms in walking order with the Cog rows in each, from the entrance to the
## silo. This part needs no map, so the server can run it.
static func line_up(number: int, attempt: int = 0) -> Array[Dictionary]:
	var dice := _dice(number, attempt)
	var kind := kind_of(number)
	var singles := _shuffled(dice, _BATTLE_ROOMS)
	var own: Array[String] = []
	own.assign(_OWN_BATTLES[kind])
	var battles: Array[String] = []
	var doubled: Array[String] = []
	if dice.randf() < 0.6 or own.has("pipe"):
		# Two rows in the Pipe Room, one of the big rooms with two, and four more.
		var big := "lobby" if dice.randf() < 0.5 else "warehouse"
		singles.erase(big)
		battles.assign(["pipe", big])
		doubled.append(big)
	else:
		for big: String in ["lobby", "warehouse"]:
			singles.erase(big)
			battles.append(big)
			doubled.append(big)
	# Its own rooms first. Any of the others fill it up.
	for id: String in own:
		singles.erase(id)
		if not battles.has(id):
			battles.append(id)
	battles.append_array(singles.slice(0, BATTLES - battles.size()))
	battles = _shuffled(dice, battles)
	var quiet: Array[String] = []
	var supplied := _SUPPLIED[dice.randi_range(0, _SUPPLIED.size() - 1)]
	var others := _shuffled(dice, _OBSTACLE_ROOMS)
	others.erase(supplied)
	others.erase(_OWN_OBSTACLES[kind])
	quiet.append(supplied)
	quiet.append(_OWN_OBSTACLES[kind])
	quiet.append_array(others.slice(0, OBSTACLES - 2))
	quiet = _shuffled(dice, quiet)
	var turns := _turns(dice)
	var line: Array[Dictionary] = [{"id": _STARTS[dice.randi_range(0, 1)], "rows": []}]
	for is_battle: bool in turns:
		var id: String = battles.pop_back() if is_battle else quiet.pop_back()
		var the_rows: Array = (_ROWS.get(id, []) as Array).duplicate()
		if doubled.has(id):
			the_rows.append(_SECOND_ROW[id])
		line.append({"id": id, "rows": the_rows})
	var silo := _SILOS[dice.randi_range(0, 1)]
	line.append({"id": silo, "rows": (_ROWS[silo] as Array).duplicate()})
	return line


## True for a battle room. Never three of a kind running, and the silo is a battle.
static func _turns(dice: RandomNumberGenerator) -> Array[bool]:
	while true:
		var turns: Array[bool] = []
		for index in BATTLES + OBSTACLES:
			turns.append(index < BATTLES)
		for index in range(turns.size() - 1, 0, -1):
			var other := dice.randi_range(0, index)
			var held: bool = turns[index]
			turns[index] = turns[other]
			turns[other] = held
		var fine := true
		for index in range(2, turns.size() + 1):
			var here := true if index == turns.size() else turns[index]
			if here == turns[index - 1] and here == turns[index - 2]:
				fine = false
		if fine:
			return turns
	return []


## A whole Factory: "pieces" in walking order, each with its room, its rows and
## where it stands, and "doors" between them. {} for the original map.
static func make(number: int) -> Dictionary:
	if number <= ORIGINAL:
		return {}
	for attempt in _TRIES:
		var line := line_up(number, attempt)
		var placed := _lay(_dice(number, attempt + 1000), line)
		if placed.is_empty():
			continue
		placed.reverse()
		_VERSIONS.choose(number, placed)
		return {"number": number, "pieces": placed, "doors": _doors(placed), "silo": placed[-1]["id"]}
	# About one number in a thousand has rooms that never fit. It borrows the next one's.
	return make(number + 1)


## The Cog rows a trip starts with.
static func rows(number: int) -> Array[int]:
	var found: Array[int] = []
	for piece: Dictionary in make(number).get("pieces", []):
		for row: int in piece["rows"]:
			found.append(row)
	found.append(FOREMAN_ROW)
	return found


static func _dice(number: int, attempt: int) -> RandomNumberGenerator:
	var dice := RandomNumberGenerator.new()
	dice.seed = number * 4099 + attempt
	return dice


static func _shuffled(dice: RandomNumberGenerator, from: Array[String]) -> Array[String]:
	var mixed := from.duplicate()
	for index in range(mixed.size() - 1, 0, -1):
		var other := dice.randi_range(0, index)
		var held: String = mixed[index]
		mixed[index] = mixed[other]
		mixed[other] = held
	return mixed


static func way_in(piece: Dictionary) -> Transform3D:
	return _PIECES.doorway(_PIECES.ROOMS[piece["id"]]["out" if bool(piece["turned"]) else "in"])


static func way_out(piece: Dictionary) -> Transform3D:
	return _PIECES.doorway(_PIECES.ROOMS[piece["id"]]["in" if bool(piece["turned"]) else "out"])


## From the silo back to the entrance. The list comes out last room first.
static func _lay(dice: RandomNumberGenerator, line: Array[Dictionary]) -> Array[Dictionary]:
	var last := line[-1]
	var placed: Array[Dictionary] = [_piece(String(last["id"]), last["rows"], false, Transform3D.IDENTITY)]
	var left: Array[Array] = [_ways(dice, line, 0)]
	var steps := 0
	while left.size() < line.size():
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
		var join: Array = left[turn].pop_back()
		var room := line[line.size() - 2 - turn]
		var before := placed.size()
		var fits := true
		for step: Array in [[String(join[0]), [], bool(join[1])], [String(room["id"]), room["rows"], false]]:
			var next := _piece(step[0], step[1], step[2], Transform3D.IDENTITY)
			var after := placed[-1]
			var at: Transform3D = (after["at"] as Transform3D) * way_in(after) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * way_out(next).affine_inverse()
			at.basis = at.basis.orthonormalized()
			next = _piece(step[0], step[1], step[2], at)
			fits = _clear(next, placed)
			if not fits:
				break
			placed.append(next)
		if fits:
			left.append(_ways(dice, line, turn + 1))
		else:
			placed.resize(before)
	for piece in placed:
		piece.erase("space")
	return placed


## The hallways to try in front of the room this many from the end.
static func _ways(dice: RandomNumberGenerator, line: Array[Dictionary], from_end: int) -> Array:
	var after := line.size() - 1 - from_end
	var open := after > 0 and (_open_air(line[after]) or _open_air(line[after - 1]))
	var ways: Array = (_YARD_JOIN if open else _JOINS).duplicate()
	for index in range(ways.size() - 1, 0, -1):
		var other := dice.randi_range(0, index)
		var held: Array = ways[index]
		ways[index] = ways[other]
		ways[other] = held
	return ways


static func _open_air(room: Dictionary) -> bool:
	return bool((_PIECES.ROOMS[room["id"]] as Dictionary).get("yard", false))


static func _piece(id: String, rows_in: Array, turned: bool, at: Transform3D) -> Dictionary:
	return {"id": id, "rows": rows_in, "turned": turned, "at": at, "space": _space(id, at)}


static func _doors(placed: Array[Dictionary]) -> Array[Dictionary]:
	var doors: Array[Dictionary] = []
	for index in placed.size() - 1:
		var piece := placed[index]
		doors.append({"at": (piece["at"] as Transform3D) * way_out(piece), "rows": piece["rows"], "start": index == 0})
	return doors


## The room just after is allowed to touch. It is joined on.
static func _clear(piece: Dictionary, placed: Array[Dictionary]) -> bool:
	var space: Array[AABB] = piece["space"]
	for index in placed.size() - 1:
		var other: Array[AABB] = placed[index]["space"]
		if not space[0].intersects(other[0]):
			continue
		for box: AABB in space.slice(1):
			if not box.intersects(other[0]):
				continue
			for near in range(1, other.size()):
				if box.intersects(other[near]):
					return false
	return true


## The boxes a room fills. The first one is around all of the rest.
static func _space(id: String, at: Transform3D) -> Array[AABB]:
	if _boxes.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_PARTS))
		if parsed is Dictionary:
			for key: String in parsed:
				var own: Array[AABB] = [AABB()]
				for row: Array in parsed[key]:
					var low := Vector3(row[0], row[1], row[2])
					var box := AABB(low, Vector3(row[3], row[4], row[5]) - low).grow(-_TOUCH)
					own[0] = box if own.size() == 1 else own[0].merge(box)
					own.append(box)
				_boxes[key] = own
		for key: String in _PIECES.ROOMS:
			if (_PIECES.ROOMS[key] as Dictionary).has("new"):
				_boxes[key] = _new_space(int(_PIECES.ROOMS[key]["new"]))
	var found: Array[AABB] = []
	for box: AABB in _boxes[id]:
		found.append(at * box)
	return found


## The same for a room that says its own size.
static func _new_space(id: int) -> Array[AABB]:
	var own: Array[AABB] = [AABB()]
	for row: Array in _NEW.facts(id)["SPACE"]:
		var low := Vector3(row[0], row[1], row[2])
		var box := AABB(low, Vector3(row[3], row[4], row[5]) - low).grow(-_TOUCH)
		own[0] = box if own.size() == 1 else own[0].merge(box)
		own.append(box)
	return own


## The box around a placed room, for telling who is standing in it.
static func box_of(piece: Dictionary) -> AABB:
	return _space(String(piece["id"]), piece["at"])[0]
