extends RefCounted

## Optional ToonTasks from Toon HQ, for the slots the storyline leaves open. They pay jellybeans,
## a Clothing Ticket or a cheesy effect, as the original's optional tasks did, and they can be
## done again and again.
##
## A task's number says everything about it: FIRST, then its row, the step of the way it was
## sized for, and its prize. To add a task, put a row at the END of the list: a Toon's saved
## task remembers its row. The rows work like the ones in special_tasks.gd.

const _SPECIAL := preload("res://scenes/quests/special_tasks.gd")
const _FIRST := 960000
const _LAST := 999999
const _ROW := 200
const _STEP := 20
const HEADLINE := "SIDE TASK"

const _ROWS: Array[Dictionary] = [
	{"kind": "cog", "words": "%d Cogs", "goal": [10, 15, 20, 25, 30, 35, 50, 60, 100]},
	{"kind": "cog", "words": "%d Sellbots", "goal": [6, 10, 12, 15, 20, 25, 30, 35, 60], "dept": "s"},
	{"kind": "cog", "words": "%d Cashbots", "goal": [6, 10, 12, 15, 20, 25, 30, 35, 60], "dept": "m"},
	{"kind": "cog", "words": "%d Lawbots", "goal": [6, 10, 12, 15, 20, 25, 30, 35, 60], "dept": "l"},
	{"kind": "cog", "words": "%d Bossbots", "goal": [6, 10, 12, 15, 20, 25, 30, 35, 60], "dept": "c"},
	{"kind": "cog", "words": "%d Protobots", "goal": [6, 10, 12, 15, 20, 25, 30, 35, 60], "dept": "p", "from": 2},
	{"kind": "cog", "words": "%d Level %d+ Cogs", "goal": [6, 8, 12, 15, 18, 20, 25, 30, 50], "level": [2, 4, 4, 5, 7, 7, 8, 9, 9]},
	{"kind": "cog", "words": "%d Cogs in Cog Buildings", "goal": [6, 8, 12, 15, 20, 25, 30, 35, 50], "inside": "building"},
	{"kind": "building", "words": "%d Cog Buildings", "goal": [2, 2, 3, 3, 4, 5, 6, 8, 15]},
	{"kind": "building", "words": "%d Sellbot Buildings", "one": "A Sellbot Building", "goal": [1, 1, 2, 2, 3, 3, 4, 4, 10], "dept": "s", "from": 1},
	{"kind": "building", "words": "%d Cashbot Buildings", "one": "A Cashbot Building", "goal": [1, 1, 2, 2, 3, 3, 4, 4, 10], "dept": "m", "from": 1},
	{"kind": "building", "words": "%d Lawbot Buildings", "one": "A Lawbot Building", "goal": [1, 1, 2, 2, 3, 3, 4, 4, 10], "dept": "l", "from": 1},
	{"kind": "building", "words": "%d Bossbot Buildings", "one": "A Bossbot Building", "goal": [1, 1, 2, 2, 3, 3, 4, 4, 10], "dept": "c", "from": 1},
	{"kind": "building", "words": "%d Protobot Buildings", "one": "A Protobot Building", "goal": [1, 1, 1, 2, 3, 3, 4, 4, 10], "dept": "p", "from": 2},
	{"kind": "building", "words": "%d Cog Buildings with %d+ Departments", "one": "A Cog Building with %d+ Departments", "goal": [1, 2, 2, 3, 3, 4, 4, 5, 10], "mixed": 2, "from": 1},
	{"kind": "field", "words": "%d Field Offices", "one": "A Field Office", "goal": [1, 1, 2, 2, 3, 3, 4, 4, 8], "from": 1},
	{"kind": "cog", "words": "%d Cogs in Field Offices", "goal": [6, 6, 8, 12, 15, 20, 25, 30, 40], "inside": "field", "from": 1},
	{"kind": "factory", "words": "Clear %d Sellbot Factories", "goal": [2, 2, 2, 2, 2, 2, 3, 3, 5], "where": "At Sellbot HQ", "from": 3, "needs": "facility:factory"},
	{"kind": "mint", "words": "Clear %d Cashbot Mints", "goal": [2, 2, 2, 2, 2, 2, 3, 3, 5], "where": "At Cashbot HQ", "from": 4, "needs": "facility:mint"},
	{"kind": "office", "words": "Clear %d Lawbot Offices", "goal": [2, 2, 2, 2, 2, 2, 2, 3, 5], "where": "At Lawbot HQ", "from": 5, "needs": "facility:office"},
	{"kind": "course", "words": "Clear %d Cog Golf Courses", "goal": [2, 2, 2, 2, 2, 2, 2, 2, 4], "where": "At Bossbot HQ", "from": 6, "needs": "facility:course"},
	{"kind": "hall", "words": "Clear %d Protobot Labs", "goal": [2, 2, 2, 2, 2, 2, 2, 2, 4], "where": "At Protobot HQ", "from": 7, "needs": "facility:hall"},
	{"kind": "miniboss", "words": "Defeat %d Mini-Bosses", "one": "Defeat a Mini-Boss", "goal": [1, 1, 1, 1, 2, 2, 2, 3, 4], "needs": "mini"},
	{"kind": "megaboss", "words": "Defeat %d Mega-Bosses", "goal": [2, 2, 2, 2, 2, 2, 2, 2, 3], "where": "At any Cog HQ", "from": 8, "needs": "mega"},
]

## The jellybean prizes for each step of the way, on top of what every ToonTask pays.
const _BEANS: Array[Array] = [
	[20, 30, 40], [40, 50, 60], [60, 80, 100], [100, 125, 150], [150, 200, 250],
	[200, 250, 300], [300, 350, 400], [400, 450, 500], [500, 900, 1300],
]
## Prizes 0 to 2 are the jellybeans above and 3 is a Clothing Ticket. After that they are the
## cheesy effects, in the order cheesy.gd numbers them.
const _CLOTHING := 3
const _EFFECT := 3
const _EFFECT_LAST := 15

static var _made: Dictionary = {}


static func is_side(quest_id: int) -> bool:
	return quest_id >= _FIRST and quest_id <= _LAST


static func row_of(quest_id: int) -> int:
	return floori((quest_id - _FIRST) / float(_ROW))


static func step_of(quest_id: int) -> int:
	return floori(posmod(quest_id - _FIRST, _ROW) / float(_STEP))


static func prize_of(quest_id: int) -> int:
	return posmod(quest_id - _FIRST, _STEP)


static func id_of(row: int, step: int, prize: int) -> int:
	return _FIRST + row * _ROW + step * _STEP + prize


## One more side task, not about the same thing as the held and the offered ones. effects are the cheesy
## effects that can be won, and prizes that are on offer already come up again only when
## nothing else is left.
static func draw(step: int, can: Dictionary, held: Array[int], offered: Array[int], effects: Array) -> int:
	step = clampi(step, 0, _SPECIAL.BANDS - 1)
	var rows: Array[int] = []
	var sorts: Array[String] = []
	var had: Array[String] = []
	for quest_id in held + offered:
		rows.append(row_of(quest_id))
		sorts.append(_SPECIAL._sort(_ROWS[row_of(quest_id)]))
	for quest_id in offered:
		had.append(_prize_sort(prize_of(quest_id)))
	var fresh: Array[int] = []
	var left: Array[int] = []
	for index: int in _ROWS.size():
		if rows.has(index) or not _SPECIAL.fits(_ROWS[index], step, can):
			continue
		left.append(index)
		if not sorts.has(_SPECIAL._sort(_ROWS[index])):
			fresh.append(index)
	if left.is_empty():
		return 0
	# Jellybeans twice as often as either of the others.
	var prizes: Array[String] = ["beans", "beans", "effect", "clothing"]
	var other := prizes.filter(func(sort: String) -> bool: return not had.has(sort))
	var sort: String = (other if not other.is_empty() else prizes).pick_random()
	var prize := randi() % 3
	if sort == "clothing":
		prize = _CLOTHING
	elif sort == "effect" and not effects.is_empty():
		prize = _EFFECT + int(effects.pick_random())
	return id_of((fresh if not fresh.is_empty() else left).pick_random(), step, prize)


static func _prize_sort(prize: int) -> String:
	return "beans" if prize < _CLOTHING else "clothing" if prize == _CLOTHING else "effect"


## The same sort of row the ToonTask files have, or empty for a number that means nothing.
static func info(quest_id: int) -> Dictionary:
	if _made.has(quest_id):
		return _made[quest_id]
	if not is_side(quest_id):
		return {}
	var row := row_of(quest_id)
	var step := step_of(quest_id)
	var prize := prize_of(quest_id)
	if row >= _ROWS.size() or step >= _SPECIAL.BANDS or prize > _EFFECT + _EFFECT_LAST:
		return {}
	var made := _SPECIAL.make(_ROWS[row], _SPECIAL.FUN, step)
	made.erase("special")
	made.erase("prize")
	made["side"] = true
	made["headline"] = HEADLINE
	var ask := String(made["speech"]).trim_prefix("I need to ").trim_suffix(".")
	# These cards have room to say what to do, like those of the storyline.
	var words := String(made["caption"])
	if String(made["kind"]) in ["cog", "building", "field"]:
		if words.begins_with("A "):
			words = "a" + words.substr(1)
		var plain := String(made["kind"]) == "building" and int(made.get("mixed", 0)) < 2
		made["caption"] = ("Take Back " if plain else "Defeat ") + words
		if plain:
			ask = ask.replace("defeat ", "take back ")
	made["lines"] = ["Here is a side task for you: %s. Take all the time you need!" % ask]
	made["size"] = step
	if prize < _CLOTHING:
		made["extra"] = {"kind": "beans", "amount": int(_BEANS[step][prize])}
	elif prize == _CLOTHING:
		made["extra"] = {"kind": "clothing"}
	else:
		made["extra"] = {"kind": "effect", "id": prize - _EFFECT}
	_made[quest_id] = made
	return made
