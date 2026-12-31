extends RefCounted

## GolfGlobals history, hole best, and course best. A finished round updates
## the same counters DistributedGolfCourseAI writes, then the cups that come
## from that history raise max laff by one and fill the meter.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _PATH := "user://golf.json"
const _ROSTER := preload("res://scenes/toons/toon_roster.gd")
const _RULES := preload("res://scenes/golf/minigolf_rules.gd")
const _LEVELS := preload("res://scenes/activities/activity_levels.gd")

const _KINDS := 10
## TrophyRequirements, three levels each. Par Or Better is the one counter
## the original increments with no cap.
const _NEED := [
	[4, 40, 400],
	[1, 10, 100],
	[1, 10, 100],
	[2, 20, 200],
	[3, 30, 300],
	[4, 40, 400],
	[6, 60, 600],
	[1, 10, 100],
	[1, 10, 100],
	[1, 10, 100],
]
const _CAP: PackedInt32Array = [400, 100, 100, 200, 300, 0, 600, 100, 100, 100]
const _COURSES_COMPLETED := 0
const _UNDER_PAR := 1
const _HOLE_IN_ONE := 2
const _EAGLE := 3
const _BIRDIE := 4
const _PAR := 5
const _MULTIPLAYER := 6
const _CUPS := 3

static var _loaded := false
static var _rows: Dictionary = {}
static var _seen: Dictionary = {}
static var _note := ""


static func history() -> PackedInt32Array:
	return _copy_ints(_row().get("history", []), _KINDS)


static func hole_best() -> PackedInt32Array:
	return _copy_ints(_row().get("holes", []), _RULES.HOLE_TITLES.size())


static func course_best() -> PackedInt32Array:
	return _copy_ints(_row().get("courses", []), _RULES.COURSE_TITLES.size())


## Cups from before there were levels: one for every ten trophies, and each gave a Laff point.
static func old_cups() -> int:
	var counts := history()
	var won := 0
	for index: int in _NEED.size():
		for goal: int in _NEED[index]:
			won += int(counts[index] >= goal)
	return mini(won / 10, _CUPS)


static func note() -> String:
	return _note


## One award per match. The client applies it when the score card appears.
static func award(match_id: int, game: Dictionary) -> bool:
	var av := _ROSTER.avatar_id()
	# The district counts rounds from one again after a restart, so the holes
	# and the clock keep a new round from looking like one already counted.
	var key := "%s:%d:%s:%.1f" % [_who(), match_id, str(game.get("holes", [])), float(game.get("ended", 0.0))]
	if _seen.has(key):
		return true
	var avs: Array = game.get("avs", [])
	var slot := avs.find(av)
	if slot < 0:
		return false
	var scores: Array = game.get("scores", [])
	if slot >= scores.size():
		return false
	var row: Array = scores[slot]
	var holes: Array = game.get("holes", [])
	var record := _row()
	var counts := _copy_ints(record.get("history", []), _KINDS)
	var holes_best := _copy_ints(record.get("holes", []), _RULES.HOLE_TITLES.size())
	var courses_best := _copy_ints(record.get("courses", []), _RULES.COURSE_TITLES.size())
	var earned := []
	var lines: PackedStringArray = []
	var total := 0
	var par_sum := 0
	var played := 0
	for index in holes.size():
		if index >= row.size():
			break
		var strokes := int(row[index])
		if strokes <= 0:
			continue
		played += 1
		total += strokes
		var hole_id := int(holes[index])
		var par := int(_RULES.hole(hole_id).get("par", 3))
		par_sum += par
		var diff := strokes - par
		earned.append(["Hole", _worth(strokes, diff)])
		if strokes == 1:
			_bump(counts, _HOLE_IN_ONE)
		if diff <= -2:
			_bump(counts, _EAGLE)
		if diff <= -1:
			_bump(counts, _BIRDIE)
		if diff <= 0:
			counts[_PAR] += 1
		if hole_id >= 0 and hole_id < holes_best.size():
			if holes_best[hole_id] == 0 or strokes < holes_best[hole_id]:
				holes_best[hole_id] = strokes
				if lines.size() < 2:
					lines.append("New best: %s %d" % [_RULES.hole_title(hole_id), strokes])
	if played <= 0 or played < holes.size():
		_seen[key] = true
		return true
	_seen[key] = true
	_bump(counts, _COURSES_COMPLETED)
	if total < par_sum:
		_bump(counts, _UNDER_PAR)
		earned.append(["Under par", 30])
	var course := int(game.get("course", 0))
	var names: Array = game.get("names", [])
	if names.size() > 1:
		_bump(counts, _MULTIPLAYER)
		if _won_course(slot, scores, game.get("aims", [])):
			earned.append(["Won the round", 40])
		if _won_course(slot, scores, game.get("aims", [])) and course >= 0 and course < 3:
			_bump(counts, 7 + course)
	if course >= 0 and course < courses_best.size():
		if courses_best[course] == 0 or total < courses_best[course]:
			courses_best[course] = total
			lines.append("New best: %s %d" % [_RULES.course_title(course), total])
	var gained := _LEVELS.earn(_LEVELS.GOLF, earned)
	if not gained.is_empty():
		lines.append("+%d golf experience" % gained["gained"])
		if bool(gained["up"]):
			lines.append("Golf " + _LEVELS.up_words(gained))
	record["history"] = counts
	record["holes"] = holes_best
	record["courses"] = courses_best
	_write()
	_note = "\n".join(lines)
	return true


## Every hole counts, and a good score on it counts for more.
static func _worth(strokes: int, over: int) -> int:
	if strokes == 1:
		return 85
	if over <= -2:
		return 60
	if over == -1:
		return 45
	return 35 if over == 0 else 25


static func _won_course(slot: int, scores: Array, aims: Array) -> bool:
	var mine := _total(scores[slot] if slot < scores.size() else [])
	var mine_aim := float(aims[slot]) if slot < aims.size() else 0.0
	for index in scores.size():
		if index == slot:
			continue
		var other := _total(scores[index])
		if other < mine:
			return false
		if other == mine:
			var other_aim := float(aims[index]) if index < aims.size() else 0.0
			if other_aim <= mine_aim:
				return false
	return true


static func _total(row: Array) -> int:
	var sum := 0
	for score in row:
		sum += int(score)
	return sum


static func _bump(counts: PackedInt32Array, index: int) -> void:
	if index < 0 or index >= counts.size():
		return
	var cap := _CAP[index] if index < _CAP.size() else 0
	if cap > 0 and counts[index] >= cap:
		return
	counts[index] += 1


static func _row() -> Dictionary:
	_ensure()
	var key := _who()
	if not _rows.has(key):
		_rows[key] = {"history": PackedInt32Array(), "holes": PackedInt32Array(), "courses": PackedInt32Array()}
	return _rows[key]


static func _who() -> String:
	var av := _ROSTER.avatar_id()
	if av != 0:
		return str(av)
	return "slot:%d" % _ROSTER.selected_index()


static func _copy_ints(source: Variant, size: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(size)
	if source is PackedInt32Array:
		var packed: PackedInt32Array = source
		for index in mini(packed.size(), size):
			out[index] = packed[index]
		return out
	if source is Array:
		var row: Array = source
		for index in mini(row.size(), size):
			out[index] = int(row[index])
	return out


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	if not _SAFE.has(_PATH):
		return
	var parsed = JSON.parse_string(_SAFE.read(_PATH))
	if parsed is Dictionary:
		_rows = parsed


static func _write() -> void:
	_SAFE.write(_PATH, JSON.stringify(_rows))
