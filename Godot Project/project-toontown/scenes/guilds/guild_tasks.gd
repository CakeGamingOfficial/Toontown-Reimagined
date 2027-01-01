extends RefCounted

## Every guild ToonTask there is. The whole guild shares up to four at once, everything a member does counts
## toward them, and when one is finished everyone in the guild can collect jellybeans, and the
## guild itself earns guild coins.
##
## A guild has a level from 1 to 6. It is how far along its members are on average, and then
## one more, so its tasks are always a little harder than they are used to.
##
## To add a task, add a line to ROWS:
##   id     a name nobody sees. Never use one twice, and never change it later
##   title  the name of the task
##   words  what to do, with %d where the number goes
##   goal   how many for a guild of one or two Toons at level 1
##   beans  what every member can collect, and coins what the guild earns, both at level 1
##   from   the lowest guild level that is offered this task
##   part   what counts, written like a part of a taskline task. See task_parts.gd
##   above  for Cogs of at least a certain level: how far that is above the guild's level.
##          The words then need a second %d for it
const ROWS: Array[Dictionary] = [
	{"id": "cogs", "title": "Cog Cleanup", "words": "Defeat %d Cogs", "goal": 40, "beans": 150, "coins": 10, "from": 1, "part": {"kind": "cog"}},
	{"id": "tall", "title": "Pick on Someone Big", "words": "Defeat %d Level %d+ Cogs", "goal": 20, "beans": 200, "coins": 15, "from": 1, "above": 2, "part": {"kind": "cog"}},
	{"id": "fish", "title": "Gone Fishin'", "words": "Catch %d Fish", "goal": 30, "beans": 150, "coins": 10, "from": 1, "part": {"kind": "catch"}},
	{"id": "trolley", "title": "All Aboard!", "words": "Ride the Trolley %d Times", "goal": 10, "beans": 150, "coins": 10, "from": 1, "part": {"kind": "trolley"}},
	{"id": "sell", "title": "Not Buying It", "words": "Defeat %d Sellbots", "goal": 20, "beans": 175, "coins": 12, "from": 1, "part": {"kind": "cog", "dept": "s"}},
	{"id": "race", "title": "Need for Tweed", "words": "Finish %d Kart Races", "goal": 6, "beans": 175, "coins": 12, "from": 2, "part": {"kind": "race"}},
	{"id": "golf", "title": "Putt-Putt Party", "words": "Finish %d Rounds of MiniGolf", "goal": 5, "beans": 175, "coins": 12, "from": 1, "part": {"kind": "golf"}},
	{"id": "cash", "title": "Spare Change", "words": "Defeat %d Cashbots", "goal": 20, "beans": 175, "coins": 12, "from": 1, "part": {"kind": "cog", "dept": "m"}},
	{"id": "law", "title": "Objection!", "words": "Defeat %d Lawbots", "goal": 20, "beans": 175, "coins": 12, "from": 1, "part": {"kind": "cog", "dept": "l"}},
	{"id": "boss", "title": "You're Fired!", "words": "Defeat %d Bossbots", "goal": 20, "beans": 175, "coins": 12, "from": 1, "part": {"kind": "cog", "dept": "c"}},
	{"id": "building", "title": "Home Sweet Shop", "words": "Take Back %d Cog Buildings", "goal": 4, "beans": 225, "coins": 18, "from": 2, "part": {"kind": "building"}},
	{"id": "skele", "title": "Bare Bones", "words": "Defeat %d Skelecogs", "goal": 12, "beans": 275, "coins": 22, "from": 4, "part": {"kind": "skelecog"}},
	{"id": "factory", "title": "Factory Recall", "words": "Finish the Sellbot Factory %d Times", "goal": 2, "beans": 300, "coins": 25, "from": 4, "part": {"kind": "factory"}},
	{"id": "vp", "title": "Pie in the Face", "words": "Defeat the V.P. %d Times", "goal": 2, "beans": 325, "coins": 30, "from": 4, "part": {"kind": "vp"}},
	{"id": "mint", "title": "Mint Condition", "words": "Finish %d Cashbot Mints", "goal": 2, "beans": 300, "coins": 25, "from": 5, "part": {"kind": "mint"}},
	{"id": "cfo", "title": "Crane Game", "words": "Defeat the C.F.O. %d Times", "goal": 2, "beans": 325, "coins": 30, "from": 5, "part": {"kind": "cfo"}},
	{"id": "cj", "title": "Order in the Court", "words": "Defeat the C.J. %d Times", "goal": 2, "beans": 350, "coins": 35, "from": 6, "part": {"kind": "cj"}},
	{"id": "ceo", "title": "Clean Plate Club", "words": "Defeat the C.E.O. %d Times", "goal": 2, "beans": 350, "coins": 35, "from": 6, "part": {"kind": "ceo"}},
]
const TOP := 6
## How many tasks a guild chooses between, and how many of them are close to its own level.
const _OFFERS := 4
const _NEAR := 2
## What each level past the first adds to a goal and to what is paid. The pay grows faster.
const _HARDER := 0.1
const _RICHER := 0.2
## A guild with this many Toons or more has to do this many times the goal.
const _TIMES: Array[Array] = [[21, 8], [11, 5], [6, 3], [3, 2], [0, 1]]
## Laff goes from 15 to 137, and a Toon's place in the ToonTasks from 0 to 5.
const _LAFF := Vector2(15.0, 137.0)
const _BANDS := 5.0

const _PARTS := preload("res://scenes/quests/taskline/task_parts.gd")
const _LEVELS := preload("res://scenes/cogs/cog_levels.gd")


static func row(id: String) -> Dictionary:
	for task: Dictionary in ROWS:
		if String(task["id"]) == id:
			return task
	return {}


## How far along one Toon is, from 0 to 5. Laff and ToonTasks count the same.
static func place(max_hp: int, band: int) -> float:
	var laff := clampf(inverse_lerp(_LAFF.x, _LAFF.y, float(max_hp)), 0.0, 1.0) * _BANDS
	return (laff + clampf(float(band), 0.0, _BANDS)) * 0.5


static func level(places: Array[float]) -> int:
	var sum := 0.0
	for one: float in places:
		sum += one
	return clampi(roundi(sum / maxi(places.size(), 1)) + 1, 1, TOP)


static func goal(id: String, at: int, members: int) -> int:
	var times := 1
	for step: Array in _TIMES:
		if members >= int(step[0]):
			times = int(step[1])
			break
	return roundi(int(row(id).get("goal", 1)) * (1.0 + _HARDER * (at - 1))) * times


static func words(id: String, at: int, many: int) -> String:
	var said := String(row(id).get("words", "%d"))
	return _PARTS.at_the_top(said % [many, _least(id, at)] if row(id).has("above") else said % many)


static func beans(id: String, at: int) -> int:
	return roundi(int(row(id).get("beans", 0)) * (1.0 + _RICHER * (at - 1)) / 5.0) * 5


static func coins(id: String, at: int) -> int:
	return roundi(int(row(id).get("coins", 0)) * (1.0 + _RICHER * (at - 1)))


static func _least(id: String, at: int) -> int:
	return mini(at + int(row(id).get("above", 0)), _LEVELS.HIGH_TOP)


## Two that are close to the guild's level, then two of any it can do. The ones it is busy
## with, and the one it just finished, are left out.
static func offers(at: int, without: Array[String]) -> Array[String]:
	var all := ROWS.filter(func(task: Dictionary) -> bool: return int(task["from"]) <= at and not without.has(String(task["id"])))
	all.shuffle()
	var found: Array[String] = []
	for task: Dictionary in all:
		if found.size() < _NEAR and int(task["from"]) >= at - 1:
			found.append(String(task["id"]))
	for task: Dictionary in all:
		if found.size() < _OFFERS and not found.has(String(task["id"])):
			found.append(String(task["id"]))
	return found


## How much the things that just happened are worth to a guild task.
static func worth(id: String, at: int, events: Array[Dictionary]) -> int:
	if row(id).is_empty():
		return 0
	var part: Dictionary = (row(id)["part"] as Dictionary).duplicate()
	if row(id).has("above"):
		part["level"] = _least(id, at)
	var sum := 0
	for event: Dictionary in events:
		sum += _PARTS.steps(part, event)
	return sum
