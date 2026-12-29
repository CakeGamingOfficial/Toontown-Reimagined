extends Node

## One D.A. Office trip. The layout is chosen when the lobby elevator leaves,
## and the same layout is kept for every floor, matching LawOfficeManagerAI. Most are
## made up by office_maker.gd, and the originals are still there to compare with.

const _MAKER := preload("res://scenes/cog_hq/office_maker.gd")
const _NAMES: PackedStringArray = ["Lawbot A Office", "Lawbot B Office", "Lawbot C Office", "Lawbot D Office"]
const _LAFF: PackedInt32Array = [0, 81, 86, 96]
const _NOTICES: PackedInt32Array = [75, 150, 225, 300]

static var trip := ""
static var office := 0
static var layout := 0
@warning_ignore("shadowed_global_identifier")
static var floor := 0
static var reward := 5
static var serial := 0


static func begin(which: int) -> void:
	office = clampi(which, 0, 3)
	layout = _MAKER.pick(office)
	_open()


static func begin_at(which: int, layout_index: int) -> void:
	office = clampi(which, 0, 3)
	layout = layout_index
	_open()


static func _open() -> void:
	floor = 0
	reward = 5
	serial += 1
	trip = "in"


static func zone() -> int:
	return 13300 + office * 100


static func title() -> String:
	return _NAMES[office]


static func laff_min() -> int:
	return _LAFF[office]


static func book() -> Dictionary:
	return _MAKER.book()


## One floor of any run. The server asks for runs this player is not on.
static func plan(which: int, layout_index: int, floor_num: int) -> Dictionary:
	var floors := _MAKER.floors(which, layout_index)
	return floors[floor_num] if floor_num >= 0 and floor_num < floors.size() else {}


static func floor_plan() -> Dictionary:
	return plan(office, layout, floor)


static func has_next() -> bool:
	return not plan(office, layout, floor + 1).is_empty()


static func advance() -> void:
	floor += 1
	trip = "in"
