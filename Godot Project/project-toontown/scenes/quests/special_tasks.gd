extends RefCounted

## The three ToonTasks every Toon has a slot of its own for: a Daily Task, a Weekly Task
## and one that is Just for Fun. Nobody hands them out and nobody has to be visited. They
## are picked here, and their jellybeans are collected on the ToonTasks page.
##
## Everyone in Toontown gets the same Daily and Weekly kind of task, sized to how far
## each Toon has come, so friends can do them together. To add a task, put a row at the
## END of its list: a Toon's saved task remembers its row number.

const DAILY := "daily"
const WEEKLY := "weekly"
const FUN := "fun"
const SLOTS: Array[String] = [DAILY, WEEKLY, FUN]
const NAMES: Dictionary = {DAILY: "Daily Task", WEEKLY: "Weekly Task", FUN: "Just for Fun"}

## Kinds that only these tasks use. The pond, the race track and the golf course report them.
const CATCH := "catch"
const RACE := "race"
const GOLF := "golf"

const BANDS := 6
const _FIRST: Dictionary = {DAILY: 910000, WEEKLY: 920000, FUN: 930000}
const _LAST := 939999
const _DAY := 86400

## The jellybeans each one pays, from a Toon in Toontown Central to one in Dreamland and past.
const _PRIZE: Dictionary = {
	DAILY: [50, 75, 100, 125, 150, 200],
	WEEKLY: [250, 350, 450, 600, 800, 1000],
	FUN: [20, 25, 30, 40, 50, 60],
}

## goal is how many, one number for each step of the way. words is the task for more than
## one, with %d for the number, and one is the words when the number is 1.
const _ROWS: Dictionary = {
	DAILY: [
		{"kind": "cog", "words": "%d Cogs", "goal": [5, 8, 10, 12, 15, 20]},
		{"kind": "cog", "dept": "s", "words": "%d Sellbots", "goal": [3, 5, 6, 8, 10, 12]},
		{"kind": CATCH, "words": "Catch %d Fish", "goal": [4, 5, 6, 7, 8, 10], "where": "At any pond"},
		{"kind": "cog", "dept": "m", "words": "%d Cashbots", "goal": [3, 5, 6, 8, 10, 12]},
		{"kind": "cog", "words": "%d Level %d+ Cogs", "goal": [3, 4, 5, 6, 8, 8], "level": [2, 3, 4, 5, 6, 7]},
		{"kind": "cog", "dept": "l", "words": "%d Lawbots", "goal": [3, 5, 6, 8, 10, 12]},
		{"kind": "building", "words": "%d Cog Buildings", "one": "A Cog Building", "goal": [1, 1, 1, 1, 2, 2]},
		{"kind": "cog", "dept": "c", "words": "%d Bossbots", "goal": [3, 5, 6, 8, 10, 12]},
	],
	WEEKLY: [
		{"kind": "cog", "words": "%d Cogs", "goal": [25, 40, 50, 60, 80, 100]},
		{"kind": "building", "words": "%d Cog Buildings", "one": "A Cog Building", "goal": [2, 3, 3, 4, 5, 6]},
		{"kind": "cog", "words": "%d Level %d+ Cogs", "goal": [12, 18, 20, 25, 30, 40], "level": [2, 3, 4, 5, 6, 7]},
		{"kind": CATCH, "words": "Catch %d Fish", "goal": [20, 25, 30, 35, 40, 50], "where": "At any pond"},
	],
	FUN: [
		{"kind": "trolley", "words": "Ride the Trolley %d Times", "goal": [2, 2, 2, 3, 3, 3], "where": "In any playground"},
		{"kind": CATCH, "words": "Catch %d Fish", "goal": [3, 3, 4, 4, 5, 5], "where": "At any pond"},
		{"kind": "cog", "cog": "f", "words": "%d Flunkies", "goal": [2, 2, 3, 3, 3, 3]},
		{"kind": RACE, "words": "Finish %d Kart Races", "one": "Finish a Kart Race", "goal": [1, 1, 1, 1, 2, 2], "where": "At Goofy Speedway", "needs": "kart"},
		{"kind": "cog", "cog": "cc", "words": "%d Cold Callers", "goal": [2, 2, 3, 3, 3, 3]},
		{"kind": GOLF, "words": "Finish %d Rounds of MiniGolf", "one": "Finish a Round of MiniGolf", "goal": [1, 1, 1, 1, 1, 1], "where": "At Chip 'n Dale's MiniGolf", "needs": "golf"},
		{"kind": "cog", "cog": "sc", "words": "%d Short Changes", "goal": [2, 2, 3, 3, 3, 3]},
		{"kind": "cog", "cog": "bf", "words": "%d Bottom Feeders", "goal": [2, 2, 3, 3, 3, 3]},
	],
}

static var _made: Dictionary = {}


static func is_special(quest_id: int) -> bool:
	return quest_id >= int(_FIRST[DAILY]) and quest_id <= _LAST


static func slot_of(quest_id: int) -> String:
	for slot: String in SLOTS:
		if quest_id >= int(_FIRST[slot]) and quest_id < int(_FIRST[slot]) + 10000:
			return slot
	return ""


## How far along the taskline a Toon is, from 0 in Toontown Central to 5.
static func band(reward_tier: int) -> int:
	if reward_tier >= 14:
		return 5
	if reward_tier >= 11:
		return 4
	if reward_tier >= 8:
		return 3
	if reward_tier >= 7:
		return 2
	return 1 if reward_tier >= 4 else 0


## The day or the week it is on this computer's own clock. Weeks start on a Monday.
static func stamp(slot: String) -> int:
	var day := floori(_clock() / float(_DAY))
	return floori((day + 3) / 7.0) if slot == WEEKLY else day


## Seconds until the next one, or 0 for a task that waits as long as it takes.
static func time_left(slot: String) -> int:
	if slot == FUN:
		return 0
	var now := int(_clock())
	var next := stamp(slot) + 1
	return maxi((next * 7 - 3 if slot == WEEKLY else next) * _DAY - now, 0)


static func _clock() -> float:
	return Time.get_unix_time_from_system() + float(int(Time.get_time_zone_from_system().get("bias", 0)) * 60)


## which counts the days, the weeks, or the fun tasks this Toon has finished. can holds
## what a task may need first, such as a kart.
static func pick(slot: String, which: int, level: int, can: Dictionary) -> int:
	var rows: Array = _ROWS[slot]
	var open: Array[int] = []
	for index: int in rows.size():
		var needs := String((rows[index] as Dictionary).get("needs", ""))
		if needs == "" or bool(can.get(needs, false)):
			open.append(index)
	return int(_FIRST[slot]) + open[posmod(which, open.size())] * 10 + clampi(level, 0, BANDS - 1)


## The same sort of row the ToonTask files have, or empty for a number that means nothing.
static func info(quest_id: int) -> Dictionary:
	if _made.has(quest_id):
		return _made[quest_id]
	var slot := slot_of(quest_id)
	if slot == "":
		return {}
	var inside := quest_id - int(_FIRST[slot])
	var step := inside % 10
	var index := floori(inside / 10.0)
	var rows: Array = _ROWS[slot]
	if step >= BANDS or index >= rows.size():
		return {}
	var row: Dictionary = rows[index]
	var goal := int((row["goal"] as Array)[step])
	var made := {
		"special": slot,
		"headline": String(NAMES[slot]),
		"kind": String(row["kind"]),
		"where": String(row.get("where", "Anywhere")),
		"goal": goal,
		"show_count": goal > 1,
		"prize": int((_PRIZE[slot] as Array)[step]),
		"next": 0,
	}
	for key: String in ["cog", "dept"]:
		if row.has(key):
			made[key] = row[key]
	if made["kind"] == "building":
		made["track"] = "any"
		made["floors"] = 1
	var words := String(row["words"])
	if row.has("level"):
		var least := int((row["level"] as Array)[step])
		made["level"] = least
		words = words % [goal, least]
	elif goal == 1 and row.has("one"):
		words = String(row["one"])
	else:
		words = words % goal
	made["caption"] = words
	made["speech"] = "I need to %s." % (("defeat " if made["kind"] in ["cog", "building"] else "") + (words if made["kind"] == "cog" else words.left(1).to_lower() + words.substr(1)))
	_made[quest_id] = made
	return made
