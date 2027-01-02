extends Node

## One country club trip. The layout is chosen when the kart leaves, and the same
## layout is kept for every floor, matching CountryClubManagerAI. Most are made up by
## course_maker.gd, and the originals are still there to compare with.

const _MAKER := preload("res://scenes/cog_hq/course_maker.gd")
const _NAMES: PackedStringArray = ["The Front Two", "The Middle Four", "The Back Eight", "Side Six"]
const _LAFF: PackedInt32Array = [0, 101, 106, 103]
const _STOCK: PackedInt32Array = [8, 14, 20, 17]
const _CREDIT: PackedFloat32Array = [2.0, 2.5, 3.0, 2.75]

static var trip := ""
static var course := 0
static var layout := 0
@warning_ignore("shadowed_global_identifier")
static var floor := 0
static var serial := 0


static func begin(which: int) -> void:
	course = clampi(which, 0, 3)
	layout = _MAKER.pick(course)
	_open()


static func begin_at(which: int, layout_index: int) -> void:
	course = clampi(which, 0, 3)
	layout = layout_index
	_open()


static func _open() -> void:
	floor = 0
	serial += 1
	trip = "in"


static func zone() -> int:
	return 10500 + course * 100


static func title() -> String:
	return _NAMES[course]


static func laff_min() -> int:
	return _LAFF[course]


static func book() -> Dictionary:
	return _MAKER.book()


## One floor of any run. The server asks for runs this player is not on.
static func plan(which: int, layout_index: int, floor_num: int) -> Dictionary:
	var floors := _MAKER.floors(which, layout_index)
	return floors[floor_num] if floor_num >= 0 and floor_num < floors.size() else {}


static func floor_plan() -> Dictionary:
	return plan(course, layout, floor)


static func has_next() -> bool:
	return not plan(course, layout, floor + 1).is_empty()


static func stops() -> int:
	return _MAKER.floors(course, layout).size()


static func advance() -> void:
	floor += 1
	trip = "in"
