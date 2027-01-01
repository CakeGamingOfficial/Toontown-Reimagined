extends RefCounted

## The three ToonTasks every Toon has a slot of its own for: a Daily Task, a Weekly Task
## and one that is Just for Fun. The first two come by themselves, and an HQ Officer offers
## the last. Every one of them is turned in to an HQ Officer.
##
## Everyone in Toontown gets the same Daily and Weekly kind of task, sized to how far
## each Toon has come, so friends can do them together. To add a task, put a row at the
## END of its list: a Toon's saved task remembers its row number.

const _PARTS := preload("res://scenes/quests/taskline/task_parts.gd")
const _ODDS := preload("res://scenes/quests/taskline/street_odds.gd")
const _RULES := preload("res://scenes/buildings/building_rules.gd")
const DAILY := "daily"
const WEEKLY := "weekly"
const FUN := "fun"
const SLOTS: Array[String] = [DAILY, WEEKLY, FUN]
const NAMES: Dictionary = {DAILY: "Daily Task", WEEKLY: "Weekly Task", FUN: "Just for Fun"}

## Kinds that only these tasks use. The pond, the race track and the golf course report them.
const CATCH := "catch"
const RACE := "race"
const GOLF := "golf"

## A step for each playground, and one more for after the storyline. See ToonTasks.step.
const BANDS := 9
const _FIRST: Dictionary = {DAILY: 910000, WEEKLY: 920000, FUN: 930000}
const _LAST := 939999
const _DAY := 86400
## The number of the first row in _ROWS. The rows before it are the ones in _OLD.
const _NEW := 100
## When the row whose turn it is doesn't fit a Toon, the one this many places on is tried.
## Taking the very next one would give that Toon the same task again a day later.
const _HOP := 7
## Saved resets never pile up higher than this.
const MOST_RESETS := 3

## The jellybeans each one pays, from a Toon in Toontown Central to one
## who has finished the storyline.
const _PRIZE: Dictionary = {
	DAILY: [50, 70, 85, 105, 120, 140, 155, 175, 200],
	WEEKLY: [250, 340, 425, 515, 600, 700, 800, 900, 1000],
	FUN: [20, 25, 30, 30, 35, 40, 45, 50, 60],
}
const _OLD_PRIZE: Dictionary = {
	DAILY: [50, 75, 100, 125, 150, 200],
	WEEKLY: [250, 350, 450, 600, 800, 1000],
	FUN: [20, 25, 30, 40, 50, 60],
}

## The playground each step of the way opens.
const _OPENS: Array[int] = [2000, 1000, 5000, 4000, 9000, 3000, 19000, 7000]
## The strongest Cog in the Cog HQs for a Toon with this much Laff. Each row is a Laff, then a
## level. The bosses past level 15 are smaller when fewer than four Toons come.
const _HQ_TOPS: Array[Vector2i] = [Vector2i(100, 15), Vector2i(105, 18), Vector2i(130, 20)]
const _HQ_STEP := 5

## The facilities a task can send a Toon to: the lobby's row in boarding_party.gd, and which
## of its buildings, or -1 for the easiest one.
const _LOBBIES: Dictionary = {
	"factory": ["sellbot_factory_exterior.tscn", -1], "mint": ["cashbot_trainyard.tscn", -1], "office": ["lawbot_da_lobby.tscn", -1],
	"course": ["bossbot_country_club.tscn", -1], "hall": ["protobot_yard.tscn", -1], "works": ["protobot_yard.tscn", 1],
}

## goal is how many, one number for each step of the way. words is the task for more than
## one, with %d for the number, and one is the words when the number is 1.
## These can be one number for every step or a list like goal, and the words can have a %d
## for each of them, in this order: level (the lowest level of the Cogs), stars (the fewest
## stars of a Field Office), mixed (the fewest departments sharing a building) and floors.
## top is the highest level that counts. dept is the department of the Cogs, the building or
## the Field Office. A task with mixed counts every combination, so it has no dept. inside is
## where the Cogs have to be beaten. gag_track is the gag track, or -1 for any of them.
## cogs is false for something to do away from the Cogs. from and to are the first and the
## last step that are offered it. needs is what a Toon must have, see _has.
## A task about Cogs or Field Offices too strong for a Toon is never picked, and neither is
## one about gags the Toon doesn't own.
const _ROWS: Dictionary = {
	DAILY: [
		{"kind": "cog", "words": "%d Cogs", "goal": [6, 8, 9, 10, 11, 12, 13, 14, 15]},
		{"kind": "trolley", "words": "Ride the Trolley %d Times", "goal": [4, 4, 5, 5, 5, 5, 6, 6, 6], "cogs": false, "where": "In any playground"},
		{"kind": "cog", "words": "%d Sellbots", "one": "A Sellbot", "goal": [4, 5, 6, 7, 8, 8, 9, 10, 11], "dept": "s"},
		{"kind": "building", "words": "%d Cog Buildings", "one": "A Cog Building", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1]},
		{"kind": "cog", "words": "%d Level %d+ Cogs", "one": "A Level %d+ Cog", "goal": [1, 1, 1, 2, 3, 3, 4, 5, 6], "level": 10},
		{"kind": "use", "words": "Use %d Throw Gags", "goal": [12, 14, 16, 17, 18, 19, 20, 22, 24], "gag_track": 4},
		{"kind": CATCH, "words": "Catch %d Fish", "goal": [12, 13, 14, 15, 16, 17, 18, 19, 20], "cogs": false, "where": "At any pond"},
		{"kind": "cog", "words": "%d Cashbots", "one": "A Cashbot", "goal": [4, 6, 7, 7, 8, 8, 9, 10, 11], "dept": "m"},
		{"kind": "cog", "words": "%d Cogs in Cog Buildings", "goal": [4, 5, 6, 7, 8, 8, 9, 10, 10], "inside": "building"},
		{"kind": "cog", "words": "%d Level %d+ Cogs", "one": "A Level %d+ Cog", "goal": [1, 1, 1, 1, 1, 1, 2, 2, 3], "level": 12},
		{"kind": "treat", "words": "Find %d Treasures", "goal": [8, 9, 10, 10, 11, 11, 12, 12, 12], "cogs": false, "where": "In any playground"},
		{"kind": "cog", "words": "%d Lawbots", "one": "A Lawbot", "goal": [5, 6, 6, 7, 7, 8, 9, 10, 11], "dept": "l"},
		{"kind": "use", "words": "Use %d Squirt Gags", "goal": [12, 14, 16, 17, 18, 19, 20, 22, 24], "gag_track": 5},
		{"kind": "field", "words": "%d Field Offices", "one": "A Field Office", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1], "from": 1},
		{"kind": "cog", "words": "%d Level %d+ Cogs", "one": "A Level %d+ Cog", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 2], "level": 13},
		{"kind": RACE, "words": "Finish %d Kart Races", "goal": [3, 3, 3, 3, 4, 4, 4, 4, 4], "cogs": false, "where": "At Goofy Speedway", "needs": "kart"},
		{"kind": "cog", "words": "%d Bossbots", "one": "A Bossbot", "goal": [3, 6, 6, 7, 7, 8, 9, 10, 11], "dept": "c"},
		{"kind": "exp", "words": "Gain %d Gag Experience", "goal": [40, 60, 80, 100, 130, 150, 175, 200, 220], "gag_track": -1},
		{"kind": "building", "words": "%d Cog Buildings with %d+ Departments", "one": "A Cog Building with %d+ Departments", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1], "mixed": 2, "from": 1},
		{"kind": "cog", "words": "%d Level %d+ Cogs", "one": "A Level %d+ Cog", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1], "level": 15},
		{"kind": "joke", "words": "Hear %d Knock-Knock Jokes", "goal": [8, 9, 10, 10, 11, 11, 12, 12, 12], "cogs": false, "where": "At doors on any street"},
		{"kind": "miniboss", "words": "Defeat %d Mini-Bosses", "one": "Defeat a Mini-Boss", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1], "needs": "mini"},
		{"kind": "cog", "words": "%d Level %d+ Cogs", "goal": [5, 6, 7, 7, 8, 8, 9, 10, 11], "level": [2, 4, 4, 5, 7, 7, 8, 9, 9]},
		{"kind": "cog", "words": "%d Level %d+ Cogs", "one": "A Level %d+ Cog", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1], "level": 18},
		{"kind": GOLF, "words": "Finish %d Rounds of MiniGolf", "one": "Finish a Round of MiniGolf", "goal": [1, 1, 1, 1, 2, 2, 2, 2, 2], "cogs": false, "where": "At Chip 'n Dale's MiniGolf", "needs": "golf"},
		{"kind": "cog", "words": "%d Cogs in Field Offices", "goal": [2, 2, 3, 4, 5, 6, 6, 7, 8], "inside": "field", "from": 1},
		{"kind": "use", "words": "Use %d Sound Gags", "goal": [10, 11, 12, 13, 14, 15, 16, 17, 18], "gag_track": 3},
		{"kind": "cog", "words": "%d Level %d+ Cogs", "one": "A Level %d+ Cog", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1], "level": 20},
		{"kind": "cog", "words": "%d Protobots", "one": "A Protobot", "goal": [3, 3, 5, 6, 7, 8, 9, 10, 11], "dept": "p", "from": 2},
		{"kind": "water", "words": "Water Garden Plants %d Times", "goal": [4, 4, 5, 5, 6, 6, 6, 6, 6], "cogs": false, "where": "On your estate", "needs": "garden"},
		{"kind": "use", "words": "Use %d Drop Gags", "goal": [8, 9, 10, 11, 12, 13, 14, 15, 16], "gag_track": 6},
		{"kind": "cog", "words": "%d Cogs in Cog Facilities", "goal": [6, 6, 6, 6, 7, 8, 9, 10, 10], "inside": "facility", "from": 3, "needs": "facility:any"},
		{"kind": "trick", "words": "Do %d Doodle Tricks", "goal": [6, 6, 7, 7, 8, 8, 8, 9, 9], "cogs": false, "where": "With your Doodle", "needs": "doodle"},
	],
	WEEKLY: [
		{"kind": "cog", "words": "%d Cogs", "goal": [35, 45, 50, 55, 65, 70, 80, 90, 100]},
		{"kind": CATCH, "words": "Catch %d Fish", "goal": [65, 70, 75, 80, 85, 90, 95, 100, 110], "cogs": false, "where": "At any pond"},
		{"kind": "building", "words": "%d Cog Buildings", "goal": [4, 5, 5, 6, 6, 7, 7, 8, 8]},
		{"kind": "joke", "words": "Hear %d Knock-Knock Jokes", "goal": [45, 50, 50, 55, 55, 60, 60, 65, 70], "cogs": false, "where": "At doors on any street"},
		{"kind": "use", "words": "Use %d Throw Gags", "goal": [80, 90, 100, 105, 110, 115, 120, 130, 140], "gag_track": 4},
		{"kind": "cog", "words": "%d Sellbots", "goal": [22, 25, 30, 35, 40, 45, 50, 55, 60], "dept": "s"},
		{"kind": "building", "words": "%d Bossbot Buildings", "goal": [2, 2, 3, 3, 4, 4, 5, 5, 6], "dept": "c", "from": 1},
		{"kind": "cog", "words": "%d Level %d+ Cogs", "one": "A Level %d+ Cog", "goal": [3, 3, 3, 5, 10, 12, 20, 25, 30], "level": 10},
		{"kind": "exp", "words": "Gain %d Throw Experience", "goal": [120, 180, 230, 290, 360, 420, 480, 540, 600], "gag_track": 4},
		{"kind": "factory", "words": "Clear %d Sellbot Factories", "goal": [2, 2, 2, 2, 3, 3, 3, 4, 4], "where": "At Sellbot HQ", "from": 3, "needs": "facility:factory"},
		{"kind": "trolley", "words": "Ride the Trolley %d Times", "goal": [22, 24, 26, 28, 30, 30, 32, 34, 35], "cogs": false, "where": "In any playground"},
		{"kind": "field", "words": "%d Field Offices", "goal": [3, 3, 3, 4, 4, 5, 5, 6, 6], "from": 1},
		{"kind": "cog", "words": "%d Level %d+ Cogs", "one": "A Level %d+ Cog", "goal": [1, 1, 1, 2, 5, 6, 8, 10, 12], "level": 12},
		{"kind": "building", "words": "%d Cog Buildings with %d+ Departments", "one": "A Cog Building with %d+ Departments", "goal": [2, 2, 3, 3, 4, 4, 5, 5, 6], "mixed": 2, "from": 1},
		{"kind": "miniboss", "words": "Defeat %d Mini-Bosses", "goal": [2, 2, 3, 3, 4, 4, 5, 5, 6], "needs": "mini"},
		{"kind": "exp", "words": "Gain %d Squirt Experience", "goal": [120, 180, 230, 290, 360, 420, 480, 540, 600], "gag_track": 5},
		{"kind": "mint", "words": "Clear %d Cashbot Mints", "goal": [2, 2, 2, 2, 3, 3, 3, 4, 4], "where": "At Cashbot HQ", "needs": "facility:mint"},
		{"kind": "cog", "words": "%d Level %d+ Cogs", "one": "A Level %d+ Cog", "goal": [1, 1, 1, 1, 2, 2, 3, 3, 3], "level": 13},
		{"kind": RACE, "words": "Finish %d Kart Races", "goal": [16, 16, 17, 18, 19, 20, 21, 22, 24], "cogs": false, "where": "At Goofy Speedway", "needs": "kart"},
		{"kind": "cog", "words": "%d Cogs in Cog Buildings", "goal": [25, 30, 35, 40, 45, 50, 55, 60, 65], "inside": "building"},
		{"kind": "building", "words": "%d Cog Buildings with %d+ Departments", "one": "A Cog Building with %d+ Departments", "goal": [2, 2, 2, 3, 3, 4, 4, 4, 5], "mixed": 3, "from": 2},
		{"kind": "exp", "words": "Gain %d Sound Experience", "goal": [80, 120, 160, 200, 250, 300, 340, 380, 420], "gag_track": 3},
		{"kind": "cog", "words": "%d Level %d+ Cogs", "one": "A Level %d+ Cog", "goal": [1, 1, 1, 1, 1, 1, 2, 2, 3], "level": 15},
		{"kind": "office", "words": "Clear %d Lawbot Offices", "goal": [2, 2, 2, 2, 2, 3, 3, 3, 4], "where": "At Lawbot HQ", "needs": "facility:office"},
		{"kind": "treat", "words": "Find %d Treasures", "goal": [45, 50, 50, 55, 55, 60, 60, 65, 70], "cogs": false, "where": "In any playground"},
		{"kind": "field", "words": "%d Field Offices with %d+ Stars", "goal": [2, 2, 2, 3, 3, 3, 4, 4, 4], "stars": 3, "from": 3},
		{"kind": "cog", "words": "%d Level %d+ Cogs", "goal": [28, 35, 40, 45, 50, 55, 60, 65, 70], "level": [2, 4, 4, 5, 7, 7, 8, 9, 9]},
		{"kind": "megaboss", "words": "Defeat %d Mega-Bosses", "one": "Defeat a Mega-Boss", "goal": [1, 1, 1, 1, 1, 2, 2, 2, 3], "where": "At any Cog HQ", "needs": "mega"},
		{"kind": "building", "words": "%d Cog Buildings with %d+ Departments", "one": "A Cog Building with %d+ Departments", "goal": [1, 1, 1, 1, 2, 2, 2, 3, 3], "mixed": 4, "from": 4},
		{"kind": GOLF, "words": "Finish %d Rounds of MiniGolf", "goal": [6, 6, 6, 7, 7, 8, 8, 9, 9], "cogs": false, "where": "At Chip 'n Dale's MiniGolf", "needs": "golf"},
		{"kind": "cog", "words": "%d Level %d+ Cogs", "one": "A Level %d+ Cog", "goal": [1, 1, 1, 1, 1, 1, 1, 2, 2], "level": 18},
		{"kind": "cog", "words": "%d Cogs in Field Offices", "goal": [10, 12, 15, 20, 25, 30, 35, 40, 45], "inside": "field", "from": 1},
		{"kind": "exp", "words": "Gain %d Drop Experience", "goal": [60, 90, 120, 160, 200, 240, 280, 320, 360], "gag_track": 6},
		{"kind": "course", "words": "Clear %d Cog Golf Courses", "goal": [2, 2, 2, 2, 2, 2, 2, 3, 3], "where": "At Bossbot HQ", "needs": "facility:course"},
		{"kind": "cog", "words": "%d Cashbots", "goal": [22, 25, 30, 35, 40, 45, 50, 55, 60], "dept": "m"},
		{"kind": "use", "words": "Use %d Squirt Gags", "goal": [80, 90, 100, 105, 110, 115, 120, 130, 140], "gag_track": 5},
		{"kind": "building", "words": "%d Sellbot Buildings", "goal": [2, 2, 3, 3, 4, 4, 5, 5, 6], "dept": "s", "from": 1},
		{"kind": "revive", "words": "Defeat %d v2.0 Cogs", "goal": [15, 15, 15, 15, 18, 20, 22, 24, 26], "where": "In Lawbot Offices, Cog Golf Courses\nand Protobot Labs", "needs": "facility:office"},
		{"kind": "building", "words": "%d Cog Buildings with %d+ Departments", "one": "A Cog Building with %d+ Departments", "goal": [1, 1, 1, 1, 1, 1, 2, 2, 2], "mixed": 5, "from": 5},
		{"kind": "trick", "words": "Do %d Doodle Tricks", "goal": [35, 35, 38, 40, 42, 44, 46, 48, 50], "cogs": false, "where": "With your Doodle", "needs": "doodle"},
		{"kind": "hall", "words": "Clear %d Protobot Labs", "goal": [2, 2, 2, 2, 2, 2, 2, 2, 3], "where": "At Protobot HQ", "needs": "facility:hall"},
		{"kind": "cog", "words": "%d Level %d+ Cogs", "one": "A Level %d+ Cog", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1], "level": 20},
		{"kind": "cog", "words": "%d Cogs in Cog Facilities", "goal": [40, 40, 40, 40, 45, 50, 55, 60, 65], "inside": "facility", "from": 3, "needs": "facility:any"},
		{"kind": "v3", "words": "Defeat %d v3.0 Cogs", "goal": [6, 6, 6, 6, 6, 6, 8, 8, 10], "where": "In the Prototype Works\nand the Test Chamber", "needs": "facility:works"},
		{"kind": "flower", "words": "Pick %d Flowers", "goal": [5, 5, 6, 6, 7, 7, 8, 8, 9], "cogs": false, "where": "On your estate", "needs": "garden"},
	],
	FUN: [
		{"kind": "cog", "words": "%d Cogs", "goal": [4, 5, 6, 7, 8, 8, 9, 10, 10]},
		{"kind": "cog", "words": "%d Flunkies", "goal": [3, 3, 3, 4, 4, 4, 4, 4, 4], "cog": "f", "to": 4},
		{"kind": "cog", "words": "%d Cold Callers", "goal": [3, 3, 3, 4, 4, 4, 4, 4, 4], "cog": "cc", "to": 4},
		{"kind": "cog", "words": "%d Short Changes", "goal": [3, 3, 3, 4, 4, 4, 4, 4, 4], "cog": "sc", "to": 4},
		{"kind": "cog", "words": "%d Bottom Feeders", "goal": [3, 3, 3, 4, 4, 4, 4, 4, 4], "cog": "bf", "to": 4},
		{"kind": "cog", "words": "%d Name Droppers", "goal": [3, 3, 3, 4, 4, 4, 4, 4, 4], "cog": "nd", "from": 2, "to": 5},
		{"kind": "cog", "words": "%d Penny Pinchers", "goal": [3, 3, 3, 3, 4, 4, 4, 4, 4], "cog": "pp", "from": 1, "to": 5},
		{"kind": "cog", "words": "%d Number Crunchers", "goal": [4, 4, 4, 4, 4, 5, 5, 5, 5], "cog": "nc", "from": 4},
		{"kind": "cog", "words": "%d Money Bags", "goal": [4, 4, 4, 4, 4, 5, 5, 5, 5], "cog": "mb", "from": 4},
		{"kind": "cog", "words": "%d Back Stabbers", "goal": [4, 4, 4, 4, 4, 4, 5, 5, 5], "cog": "bs", "from": 5},
		{"kind": "cog", "words": "%d Head Hunters", "goal": [4, 4, 4, 4, 4, 4, 5, 5, 5], "cog": "hh", "from": 6},
		{"kind": "cog", "words": "%d Test Subjects", "goal": [4, 4, 4, 4, 4, 4, 5, 5, 6], "cog": "ts", "from": 7},
		{"kind": "trolley", "words": "Ride the Trolley %d Times", "goal": [2, 2, 3, 3, 3, 3, 4, 4, 4], "cogs": false, "where": "In any playground"},
		{"kind": CATCH, "words": "Catch %d Fish", "goal": [6, 7, 7, 8, 8, 9, 9, 10, 10], "cogs": false, "where": "At any pond"},
		{"kind": RACE, "words": "Finish %d Kart Races", "goal": [2, 2, 2, 2, 2, 2, 3, 3, 3], "cogs": false, "where": "At Goofy Speedway", "needs": "kart"},
		{"kind": GOLF, "words": "Finish %d Rounds of MiniGolf", "one": "Finish a Round of MiniGolf", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1], "cogs": false, "where": "At Chip 'n Dale's MiniGolf", "needs": "golf"},
		{"kind": "treat", "words": "Find %d Treasures", "goal": [4, 5, 5, 6, 6, 6, 7, 7, 8], "cogs": false, "where": "In any playground"},
		{"kind": "joke", "words": "Hear %d Knock-Knock Jokes", "goal": [4, 5, 5, 6, 6, 6, 7, 7, 8], "cogs": false, "where": "At doors on any street"},
		{"kind": "plant", "words": "Plant %d Things in Your Garden", "goal": [2, 2, 2, 2, 3, 3, 3, 3, 3], "cogs": false, "where": "On your estate", "needs": "garden"},
		{"kind": "trick", "words": "Do %d Doodle Tricks", "goal": [3, 3, 4, 4, 4, 4, 5, 5, 5], "cogs": false, "where": "With your Doodle", "needs": "doodle"},
		{"kind": "doodle", "words": "Care for Your Doodle %d Times", "goal": [4, 4, 5, 5, 5, 5, 6, 6, 6], "cogs": false, "where": "With your Doodle", "needs": "doodle"},
		{"kind": "building", "words": "%d Sellbot Buildings", "one": "A Sellbot Building", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1], "dept": "s", "from": 1},
		{"kind": "building", "words": "%d Cashbot Buildings", "one": "A Cashbot Building", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1], "dept": "m", "from": 1},
		{"kind": "building", "words": "%d Lawbot Buildings", "one": "A Lawbot Building", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1], "dept": "l", "from": 1},
		{"kind": "building", "words": "%d Bossbot Buildings", "one": "A Bossbot Building", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1], "dept": "c", "from": 1},
		{"kind": "building", "words": "%d Protobot Buildings", "one": "A Protobot Building", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1], "dept": "p", "from": 2},
		{"kind": "field", "words": "%d Sellbot Field Offices", "one": "A Sellbot Field Office", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1], "dept": "s", "from": 1},
		{"kind": "field", "words": "%d Cashbot Field Offices", "one": "A Cashbot Field Office", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1], "dept": "m", "from": 1},
		{"kind": "field", "words": "%d Lawbot Field Offices", "one": "A Lawbot Field Office", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1], "dept": "l", "from": 1},
		{"kind": "field", "words": "%d Bossbot Field Offices", "one": "A Bossbot Field Office", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1], "dept": "c", "from": 1},
		{"kind": "field", "words": "%d Protobot Field Offices", "one": "A Protobot Field Office", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1], "dept": "p", "from": 2},
		{"kind": "use", "words": "Use %d Lure Gags", "goal": [5, 6, 7, 8, 8, 9, 9, 10, 10], "gag_track": 2},
		{"kind": "use", "words": "Use %d Trap Gags", "goal": [5, 6, 7, 8, 8, 9, 9, 10, 10], "gag_track": 1},
		{"kind": "use", "words": "Use %d Toon-up Gags", "goal": [4, 5, 6, 7, 7, 8, 8, 9, 9], "gag_track": 0},
		{"kind": "cog", "words": "%d Cogs in Cog Buildings", "goal": [3, 3, 4, 4, 5, 5, 6, 6, 7], "inside": "building"},
		{"kind": "miniboss", "words": "Defeat %d Mini-Bosses", "one": "Defeat a Mini-Boss", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1], "needs": "mini"},
		{"kind": "cog", "words": "%d Level %d+ Cogs", "one": "A Level %d+ Cog", "goal": [1, 1, 1, 1, 2, 2, 3, 3, 4], "level": 10},
		{"kind": "cog", "words": "%d Level %d+ Cogs", "one": "A Level %d+ Cog", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 2], "level": 12},
		{"kind": "cog", "words": "%d Level %d+ Cogs", "one": "A Level %d+ Cog", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1], "level": 13},
		{"kind": "cog", "words": "%d Level %d+ Cogs", "one": "A Level %d+ Cog", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1], "level": 15},
		{"kind": "cog", "words": "%d Level %d+ Cogs", "one": "A Level %d+ Cog", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1], "level": 18},
		{"kind": "cog", "words": "%d Level %d+ Cogs", "one": "A Level %d+ Cog", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1], "level": 20},
	],
}
## The tasks from when there were six steps. Nobody is given one any more, but a Toon who
## still has one can finish it.
const _OLD: Dictionary = {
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
static var _reach: Dictionary = {}
static var _advised: Dictionary = {}
static var _offices := ""


static func is_special(quest_id: int) -> bool:
	return quest_id >= int(_FIRST[DAILY]) and quest_id <= _LAST


static func slot_of(quest_id: int) -> String:
	for slot: String in SLOTS:
		if quest_id >= int(_FIRST[slot]) and quest_id < int(_FIRST[slot]) + 10000:
			return slot
	return ""


## The number of the row a task was made from, or -1.
static func row_of(quest_id: int) -> int:
	var slot := slot_of(quest_id)
	return -1 if slot == "" else floori((quest_id - int(_FIRST[slot])) / 10.0)


static func step_of(quest_id: int) -> int:
	return posmod(quest_id, 10)


## How far along the taskline a Toon is, from 0 in Toontown Central to 5. Guilds go by this
## one. The tasks here go by ToonTasks.step.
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
	return _stamp(slot, _clock())


static func _stamp(slot: String, clock: float) -> int:
	var day := floori(clock / float(_DAY))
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


## The strongest Cog a Toon on this step of the way can go and find: the last one in the
## hardest building or Field Office of the playgrounds that are open to them. The Cog HQs can
## have stronger ones, but only a Toon past Donald's Dreamland with enough Laff is sent there.
static func reachable_level(step: int, max_hp: int = 0) -> int:
	var best := _reached(step).x
	if step >= _HQ_STEP:
		for row: Vector2i in _HQ_TOPS:
			if max_hp >= row.x:
				best = maxi(best, row.y)
	return best


## The most stars a Field Office can have in the playgrounds that are open on this step.
static func reachable_stars(step: int) -> int:
	return _reached(step).y


## Reads what the files say about this step, so choosing a task later doesn't have to.
static func warm(step: int) -> void:
	_reached(step)
	_office_open("s")
	for facility: String in _LOBBIES:
		advised_laff(facility)


## The best level and the most stars. Looking through every street takes a while, and the
## answer never changes.
static func _reached(step: int) -> Vector2i:
	if _reach.has(step):
		return _reach[step]
	var best := Vector2i(1, 1)
	for hood: int in _OPENS.slice(0, clampi(step, 0, BANDS - 1) + 1):
		for zone: int in _ODDS.streets(hood):
			var levels := _ODDS.levels(zone)
			if levels.is_empty():
				continue
			var top := int(levels.max())
			var stars := mini(_RULES.most_stars(top + 1), _RULES.hood_stars(hood).y)
			best = Vector2i(maxi(best.x, maxi(_RULES.boss_level(top - 1), _RULES.star_boss(stars))), maxi(best.y, stars))
	_reach[step] = best
	return best


## The Laff a lobby advises for a facility. The easiest building decides when any will do.
static func advised_laff(facility: String) -> int:
	if _advised.has(facility):
		return _advised[facility]
	var home: Array = _LOBBIES[facility]
	# Loaded here, since the lobbies know about ToonTasks and those know about this.
	var zones: Dictionary = (load("res://scenes/cog_hq/boarding_party.gd") as GDScript).get_script_constant_map()["_ZONES"]
	var laffs: Array = (zones[home[0]] as Dictionary)["laff"]
	var least := int(laffs.min()) if int(home[1]) < 0 else int(laffs[int(home[1])])
	_advised[facility] = least
	return least


## Whether a Toon has what a task needs. can is what ToonTasks knows about them: "laff", the
## gag "tracks" they own, and true for "kart", "golf", "doodle", "garden", "mini" (a mini-boss
## they beat and can fight again) and "mega" (a boss they have the Cog suit for).
static func _has(needs: String, can: Dictionary) -> bool:
	if needs == "":
		return true
	if not needs.begins_with("facility:"):
		return bool(can.get(needs, false))
	var facility := needs.trim_prefix("facility:")
	return int(can.get("laff", 0)) >= advised_laff("factory" if facility == "any" else facility)


## Whether Toons can go into this department's Field Offices yet. Street buildings know.
static func _office_open(dept: String) -> bool:
	if dept == "":
		return true
	if _offices == "":
		_offices = String((load("res://scenes/streets/street_buildings.gd") as GDScript).get_script_constant_map()["OPEN_FIELD_OFFICES"])
	return _offices.contains(dept)


## Whether a row is something a Toon on this step can do.
static func fits(row: Dictionary, step: int, can: Dictionary) -> bool:
	if step < int(row.get("from", 0)) or step > int(row.get("to", BANDS)):
		return false
	if int(row.get("gag_track", -1)) >= 0 and not (can.get("tracks", []) as Array).has(int(row["gag_track"])):
		return false
	if _at_step(row, "level", step) > reachable_level(step, int(can.get("laff", 0))) or _at_step(row, "stars", step) > reachable_stars(step):
		return false
	if row.get("kind") == "field" and not _office_open(String(row.get("dept", ""))):
		return false
	return _has(String(row.get("needs", "")), can)


## The task for this day or this week. which counts the days or the weeks.
static func pick(slot: String, which: int, level: int, can: Dictionary) -> int:
	var step := clampi(level, 0, BANDS - 1)
	return id_of(slot, first_fit(_ROWS[slot], which, step, can), step)


## The place in the list of the one whose turn it is. When it doesn't fit this Toon, it is
## another one that does, so everyone else still has the same task.
static func first_fit(rows: Array, which: int, step: int, can: Dictionary) -> int:
	for hop: int in [_HOP, 1]:
		for turn in rows.size():
			var index := posmod(which + turn * hop, rows.size())
			if fits(rows[index], step, can):
				return index
	return posmod(which, rows.size())


static func id_of(slot: String, index: int, step: int) -> int:
	return int(_FIRST[slot]) + (_NEW + index) * 10 + step


## Whether a task is about Cogs, gags, or the places and bosses that are full of them.
static func about_cogs(quest_id: int) -> bool:
	return bool(_row(quest_id).get("cogs", true))


## Tasks to choose from, in a random order: this many about Cogs, then this many that are
## not. No two of them are the same kind of thing, as long as there are enough kinds.
## without is a list of row numbers to leave out.
static func choices(slot: String, level: int, can: Dictionary, with_cogs: int, away: int, without: Array) -> Array[int]:
	var step := clampi(level, 0, BANDS - 1)
	var rows: Array = _ROWS[slot]
	var kinds: Array[Dictionary] = [{}, {}]
	for index: int in rows.size():
		var row: Dictionary = rows[index]
		if without.has(_NEW + index) or not fits(row, step, can):
			continue
		var group: Dictionary = kinds[0 if bool(row.get("cogs", true)) else 1]
		var kind := _sort(row)
		if not group.has(kind):
			group[kind] = []
		(group[kind] as Array).append(index)
	var found: Array[int] = []
	for which: int in 2:
		var group := kinds[which]
		var wanted := with_cogs if which == 0 else away
		while wanted > 0 and not group.is_empty():
			var order := group.keys()
			order.shuffle()
			for kind: String in order.slice(0, wanted):
				var left: Array = group[kind]
				var index := int(left.pick_random())
				left.erase(index)
				if left.is_empty():
					group.erase(kind)
				found.append(id_of(slot, index, step))
				wanted -= 1
	return found


## Tasks that feel the same to do.
static func _sort(row: Dictionary) -> String:
	var kind := String(row["kind"])
	for key: String in ["inside", "level", "cog", "mixed"]:
		if row.has(key):
			return kind + " " + key
	return kind


static func _at_step(row: Dictionary, key: String, step: int) -> int:
	var value: Variant = row.get(key, 0)
	return int((value as Array)[mini(step, (value as Array).size() - 1)]) if value is Array else int(value)


## The row a task was made from, or empty for a number that means nothing.
static func _row(quest_id: int) -> Dictionary:
	var slot := slot_of(quest_id)
	if slot == "":
		return {}
	var number := row_of(quest_id)
	var rows: Array = _OLD[slot] if number < _NEW else _ROWS[slot]
	var steps: int = (_OLD_PRIZE[slot] as Array).size() if number < _NEW else BANDS
	var index := number if number < _NEW else number - _NEW
	return rows[index] if index < rows.size() and step_of(quest_id) < steps else {}


## The same sort of row the ToonTask files have, or empty for a number that means nothing.
static func info(quest_id: int) -> Dictionary:
	if _made.has(quest_id):
		return _made[quest_id]
	var row := _row(quest_id)
	if row.is_empty():
		return {}
	var slot := slot_of(quest_id)
	var step := step_of(quest_id)
	var made := make(row, slot, step)
	if row_of(quest_id) < _NEW:
		made["prize"] = int((_OLD_PRIZE[slot] as Array)[step])
	_made[quest_id] = made
	return made


static func make(row: Dictionary, slot: String, step: int) -> Dictionary:
	var goal := _at_step(row, "goal", step)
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
	for key: String in ["cog", "dept", "inside", "invasion", "gag_track", "top"]:
		if row.has(key):
			made[key] = row[key]
	var alone := goal == 1 and row.has("one")
	var words := String(row["one"] if alone else row["words"])
	var numbers: Array = [] if alone else [goal]
	for key: String in ["level", "stars", "mixed", "floors"]:
		if row.has(key):
			made[key] = _at_step(row, key, step)
			if numbers.size() < words.count("%d"):
				numbers.append(made[key])
	if made["kind"] == "building":
		made["track"] = String(row.get("dept", "any")) if _PARTS.least_depts(made) < 2 else "any"
		made["floors"] = maxi(int(made.get("floors", 1)), 1)
	words = _PARTS.at_the_top(words % numbers)
	made["caption"] = words
	# Most of them say what to do. The rest are things to defeat.
	made["speech"] = "I need to %s%s." % ["defeat " if made["kind"] in ["cog", "building", "field"] else "", words if made["kind"] == "cog" and goal > 1 else words.left(1).to_lower() + words.substr(1)]
	made["speech"] = String(made["speech"]).replace(" Your ", " my ")
	return made
