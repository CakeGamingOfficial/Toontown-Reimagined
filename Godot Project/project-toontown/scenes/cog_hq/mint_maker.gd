extends RefCounted

## Makes up a Cashbot Mint floor out of the original rooms and hallways. The same
## mint and number always give the same floor, so the server only has to pick the
## number and everyone in the group builds the same place. A made floor is written
## the way mint_data.json writes the original ones, so nothing else has to care.
##
## mint_parts.json comes from Claude outputs/facility-overhaul/tools/mint_parts.py.txt.

const _REDESIGN := preload("res://scenes/cog_hq/mint_redesign.gd")
const _VERSIONS := preload("res://scenes/cog_hq/mint_versions.gd")
const _NEW := preload("res://scenes/cog_hq/new_rooms.gd")
const _PARTS := "res://assets/cog_hq/mint_parts.json"

## Floors 0 to 19 are the originals. Every number from here up is a made one.
const FIRST_MADE := 20
const _LAST_MADE := 1000000000
## Off puts every new trip back on the original floors, to compare the two.
const USE_MADE_FLOORS := true

const FIGHTS := 9
## Rooms on a floor. The entrance is not counted and the last fight is.
const ROOMS_MIN := 8
const ROOMS_MAX := 12

const _ENTRANCE := "0"
const _FOUR_FIGHTS: PackedStringArray = ["2", "15"]
const _THREE_FIGHTS := "12"
const _ONE_FIGHT: PackedStringArray = ["4", "6", "9"]
const _OBSTACLES: PackedStringArray = ["1", "3", "5", "7", "8", "10", "11", "13", "14", "16"]
## The obstacle rooms that have a gag barrel.
const _GAG_ROOMS: PackedStringArray = ["1", "11"]
const _HALLS: PackedStringArray = ["l", "r"]

const _TRIES := 120
## How many pieces may be tried before a line of rooms is given up on.
const _STEPS := 160
## Two pieces may touch by this much. Walls that meet are not an overlap.
const _TOUCH := 0.25

static var _book: Dictionary = {}
static var _spaces: Dictionary = {}


static func parts() -> Dictionary:
	if _book.is_empty() and FileAccess.file_exists(_PARTS):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_PARTS))
		if parsed is Dictionary:
			_book = parsed
			for mint: String in _book["ends"]:
				if _NEW.SIGNATURE.has(int(mint)):
					_take_in(_NEW.SIGNATURE[int(mint)])
	return _book


## Joins a new room to both hallways. Any old room shows where a hallway's two ends are.
static func _take_in(id: int) -> void:
	var facts := _NEW.facts(id)
	var way_in: Transform3D = facts["WAY_IN"]
	var way_out: Transform3D = facts["WAY_OUT"]
	var joins: Dictionary = _book["joins"]
	for hall: String in _HALLS:
		var from: Dictionary = joins["%s>%s" % [hall, _THREE_FIGHTS]]
		var into := (_frame(from) * _frame(from["frame"]) * way_in.affine_inverse())
		joins["%s>%d" % [hall, id]] = _row(into).merged({"frame": _row(way_in)})
		var onto: Dictionary = joins["%s>%s" % [_ENTRANCE, hall]]
		var out := way_out * _frame(onto["frame"]).affine_inverse()
		joins["%d>%s" % [id, hall]] = _row(out).merged({"frame": onto["frame"]})
	(_book["rooms"] as Dictionary)[str(id)] = {"props": [], "goons": [], "cogs": [], "blockers": [], "space": facts["SPACE"], "shape": str(id), "fights": 0, "boss": 0, "laff": 0, "gags": 0}


## The number for a new trip.
static func pick() -> int:
	return randi_range(FIRST_MADE, _LAST_MADE) if USE_MADE_FLOORS else randi_range(0, FIRST_MADE - 1)


static func is_floor(floor_num: int) -> bool:
	return floor_num >= 0 and floor_num <= _LAST_MADE


## A whole floor, or {} if no line of rooms would fit.
static func make(mint: int, floor_num: int) -> Dictionary:
	var ends: Array = (parts().get("ends", {}) as Dictionary).get(str(mint), [])
	if ends.is_empty():
		return {}
	var dice := RandomNumberGenerator.new()
	dice.seed = floor_num * 7 + mint
	for attempt: int in _TRIES:
		var rooms := _line_up(dice, ends, _NEW.SIGNATURE.get(mint, 0))
		if rooms.is_empty():
			continue
		var pieces := _join(dice, rooms)
		if not pieces.is_empty():
			var made := _furnish(pieces, true, _VERSIONS.of_battles(mint, floor_num))
			_REDESIGN.set_levels(mint, floor_num, made["cogs"])
			_VERSIONS.choose(mint, floor_num, made)
			return made
	return {}


## The rooms in walking order, from the entrance to the supervisor. [] if this
## roll breaks a rule. `own` is the new room only this Mint has.
static func _line_up(dice: RandomNumberGenerator, ends: Array, own: int) -> PackedStringArray:
	var singles := _shuffled(dice, _ONE_FIGHT)
	var battles := _shuffled(dice, PackedStringArray([_FOUR_FIGHTS[dice.randi_range(0, 1)], _THREE_FIGHTS, singles[0], singles[1]]))
	var count := dice.randi_range(ROOMS_MIN, ROOMS_MAX) - battles.size() - 1
	var quiet := _shuffled(dice, _OBSTACLES).slice(0, count)
	if not battles.has("2") and not quiet.has("1") and not quiet.has("11"):
		quiet[dice.randi_range(0, count - 1)] = _GAG_ROOMS[dice.randi_range(0, 1)]
	if own > 0:
		_put_in(dice, quiet, own)
	var last := str(int(ends[dice.randi_range(0, ends.size() - 1)]))
	# True is a battle room. The last fight is one too.
	var turns: Array[bool] = []
	for index: int in battles.size() + count:
		turns.append(index < battles.size())
	for index: int in range(turns.size() - 1, 0, -1):
		var other := dice.randi_range(0, index)
		var held := turns[index]
		turns[index] = turns[other]
		turns[other] = held
	turns.append(true)
	for index: int in range(2, turns.size()):
		if turns[index] == turns[index - 1] and turns[index] == turns[index - 2]:
			return PackedStringArray()
	var line := PackedStringArray([_ENTRANCE])
	var fought := 0
	var walked := 0
	for index: int in turns.size() - 1:
		if turns[index]:
			line.append(battles[fought])
			fought += 1
		else:
			line.append(quiet[walked])
			walked += 1
	line.append(last)
	var book: Dictionary = parts()["rooms"]
	var laff := 0
	for index: int in line.size():
		if index < line.size() - 1:
			laff += int(book[line[index]]["laff"])
		# Many rooms come with Cogs or without. Not one right after the other.
		if index > 0 and String(book[line[index]]["shape"]) == String(book[line[index - 1]]["shape"]):
			return PackedStringArray()
	return line if laff > 0 else PackedStringArray()


## Trades one obstacle room for the Mint's own. The last one with gags stays.
static func _put_in(dice: RandomNumberGenerator, quiet: PackedStringArray, own: int) -> void:
	var open: Array[int] = []
	for index: int in quiet.size():
		if not _GAG_ROOMS.has(quiet[index]):
			open.append(index)
	if open.is_empty():
		open.append(0)
	quiet[open[dice.randi_range(0, open.size() - 1)]] = str(own)


static func _shuffled(dice: RandomNumberGenerator, from: PackedStringArray) -> PackedStringArray:
	var mixed := from.duplicate()
	for index: int in range(mixed.size() - 1, 0, -1):
		var other := dice.randi_range(0, index)
		var held := mixed[index]
		mixed[index] = mixed[other]
		mixed[other] = held
	return mixed


## Lays the rooms end to end with a hallway between each two. The hallways step
## to the left or the right, and that is what gets a line out of its own way. []
## if every way round runs into itself.
static func _join(dice: RandomNumberGenerator, rooms: PackedStringArray) -> Array[Dictionary]:
	var joins: Dictionary = parts()["joins"]
	var placed: Array[Dictionary] = [{"id": rooms[0], "at": Transform3D.IDENTITY, "frame": {}, "space": _space(rooms[0], Transform3D.IDENTITY)}]
	# One entry for each hallway so far: the ways that have not been tried.
	var left: Array[PackedStringArray] = [_shuffled(dice, _HALLS)]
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
		var hall := left[turn][0]
		left[turn].remove_at(0)
		var fits := true
		var before := placed.size()
		for id: String in [hall, rooms[turn + 1]]:
			var step: Variant = joins.get("%s>%s" % [placed[-1]["id"], id])
			if not (step is Dictionary):
				fits = false
				break
			var at: Transform3D = (placed[-1]["at"] as Transform3D) * _frame(step)
			var space := _space(id, at)
			fits = _clear(space, placed)
			if not fits:
				break
			placed.append({"id": id, "at": at, "frame": step["frame"], "space": space})
		if fits:
			left.append(_shuffled(dice, _HALLS))
		else:
			placed.resize(before)
	return placed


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
		for row: Array in parts()["rooms"][id]["space"]:
			var low := Vector3(row[0], row[1], row[2])
			var box := AABB(low, Vector3(row[3], row[4], row[5]) - low).grow(-_TOUCH)
			own[0] = box if own.size() == 1 else own[0].merge(box)
			own.append(box)
		_spaces[id] = own
	var found: Array[AABB] = []
	for box: AABB in _spaces[id]:
		found.append(at * box)
	return found


## Put together the way it was, a floor has the original rooms and nothing is locked.
## "versions" is the version of each battle room, by its number.
static func _furnish(placed: Array[Dictionary], redesigned: bool = true, versions: Dictionary[String, int] = {}) -> Dictionary:
	var the_floor := {"spawn": [0.0, 0.0, 9.0], "spawn_h": 0.0, "pieces": [], "cogs": [], "blockers": [], "props": [], "goons": [], "locks": []}
	var book: Dictionary = parts()["rooms"]
	for index: int in placed.size():
		var id := String(placed[index]["id"])
		var at: Transform3D = placed[index]["at"]
		var piece := {"kind": "hall", "id": id}
		if not _HALLS.has(id):
			piece = {"kind": "room", "id": int(id)}
		piece.merge(_row(at))
		if index > 0:
			piece["frame"] = placed[index]["frame"]
		var version := int(versions.get(id, 0))
		if versions.has(id):
			piece["version"] = version
		(the_floor["pieces"] as Array).append(piece)
		var room: Dictionary = _REDESIGN.room(id, book[id], version) if redesigned else book[id]
		if room.has("locks"):
			(the_floor["locks"] as Array).append({"piece": index, "id": int(id), "rows": room["locks"], "version": version})
		var turned := rad_to_deg(at.basis.get_euler().y)
		for prop: Dictionary in room["props"]:
			var thing := {"kind": prop["kind"]}
			thing.merge(_row(at * _frame(prop)))
			(the_floor["props"] as Array).append(thing)
		for what: String in ["cogs", "blockers", "goons"]:
			for spec: Dictionary in room[what]:
				var thing := spec.duplicate()
				var spot: Array = spec["pos"]
				var stands := at * Vector3(spot[0], spot[1], spot[2])
				thing["pos"] = [stands.x, stands.y, stands.z]
				thing["yaw"] = wrapf(float(spec["yaw"]) + turned, -180.0, 180.0)
				if what != "goons":
					thing["room"] = index / 2
				else:
					thing["in"] = int(id)
				(the_floor[what] as Array).append(thing)
	return the_floor


static func _frame(row: Dictionary) -> Transform3D:
	var x: Array = row["x"]
	var y: Array = row["y"]
	var z: Array = row["z"]
	var o: Array = row["o"]
	return Transform3D(Basis(Vector3(x[0], x[1], x[2]), Vector3(y[0], y[1], y[2]), Vector3(z[0], z[1], z[2])), Vector3(o[0], o[1], o[2]))


static func _row(at: Transform3D) -> Dictionary:
	var x := at.basis.x
	var y := at.basis.y
	var z := at.basis.z
	return {"x": [x.x, x.y, x.z], "y": [y.x, y.y, y.z], "z": [z.x, z.y, z.z], "o": [at.origin.x, at.origin.y, at.origin.z]}
