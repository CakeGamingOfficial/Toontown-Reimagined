extends RefCounted

## Guild levels, what each one gives, and the weekly goal. A guild earns points when it
## finishes a guild ToonTask, as many as the guild coins that task is worth. Points are never
## spent. The level in guild_tasks.gd is something else: how hard a guild's tasks are.
##
## To change how long a level takes, edit POINTS. To change what a level gives, edit PERKS.

## The points each level starts at, for levels 1 to 10.
const POINTS: Array[int] = [0, 50, 125, 225, 350, 500, 700, 950, 1250, 1600]
## level    when it starts
## words    what the Level page says about it
## The rest is what it does. The last one a guild has reached counts.
##   more     extra jellybeans from guild ToonTasks, as a share
##   off      how much cheaper boosters are, as a share
##   reroll   what new ToonTasks to choose from cost
##   message, inks and gold unlock the guild message, the name colors, and the gold one
const PERKS: Array[Dictionary] = [
	{"level": 2, "words": "Pick a guild message", "message": true},
	{"level": 3, "words": "10% more jellybeans from guild ToonTasks", "more": 0.1},
	{"level": 4, "words": "Pick a color for your guild's name", "inks": true},
	{"level": 5, "words": "Boosters cost 10% less", "off": 0.1},
	{"level": 6, "words": "20% more jellybeans from guild ToonTasks", "more": 0.2},
	{"level": 7, "words": "Rerolls cost half as much", "reroll": 50},
	{"level": 8, "words": "Boosters cost 25% less", "off": 0.25},
	{"level": 9, "words": "35% more jellybeans from guild ToonTasks", "more": 0.35},
	{"level": 10, "words": "A golden guild name", "gold": true},
]
## Every member can collect this many jellybeans for each new level, times the level.
const LEVEL_BEANS := 50
## Guilds from before levels get this many points for each ToonTask they had finished.
const OLD_TASK := 15
## The weekly goal: how many guild ToonTasks, what everyone gets, and what the guild gets.
const WEEK: Array[Dictionary] = [
	{"tasks": 3, "beans": 100, "coins": 10},
	{"tasks": 6, "beans": 200, "coins": 20},
	{"tasks": 10, "beans": 400, "coins": 40},
]
## The colors of a guild's name under a Toon. The first is what everyone has, the last is gold.
const INKS: Array[Color] = [
	Color(0.5, 0.27, 0.78), Color(0.8, 0.12, 0.12), Color(0.78, 0.36, 0.0), Color(0.05, 0.5, 0.14),
	Color(0.0, 0.42, 0.62), Color(0.1, 0.2, 0.75), Color(0.8, 0.14, 0.5), Color(0.72, 0.5, 0.0),
]
## A guild message is picked and not typed, because not everyone in a guild may read typed chat.
const MESSAGES: Array[String] = [
	"Welcome to the guild!",
	"Let's finish our weekly goal!",
	"Let's work on our guild ToonTasks!",
	"Let's take over some Cog buildings!",
	"Let's go to Sellbot Headquarters!",
	"Let's go to Cashbot Headquarters!",
	"Let's go to Lawbot Headquarters!",
	"Let's go to Bossbot Headquarters!",
	"Let's go racing!",
	"Let's go golfing!",
	"Let's go fishing!",
	"Let's ride the trolley!",
	"Come to my party!",
	"Please donate to the guild bank!",
	"Great job, everyone!",
	"Stay Toontastic!",
]


static func level(points: int) -> int:
	var found := 1
	for index: int in POINTS.size():
		if points >= POINTS[index]:
			found = index + 1
	return found


## What a guild at this level has for one of the words above.
static func perk(at: int, what: String, plain: Variant) -> Variant:
	var found: Variant = plain
	for row: Dictionary in PERKS:
		if int(row["level"]) <= at and row.has(what):
			found = row[what]
	return found


## Rounded to fives, like everything else a guild pays.
static func beans(plain: int, at: int) -> int:
	return roundi(plain * (1.0 + float(perk(at, "more", 0.0))) / 5.0) * 5


static func cost(coins: int, at: int) -> int:
	return ceili(coins * (1.0 - float(perk(at, "off", 0.0))) - 0.001)


static func ink_open(ink: int, at: int) -> bool:
	if ink == 0:
		return true
	return ink > 0 and ink < INKS.size() and bool(perk(at, "gold" if ink == INKS.size() - 1 else "inks", false))


static func ink(which: int) -> Color:
	return INKS[clampi(which, 0, INKS.size() - 1)]


## Weeks start on Monday, by the server's clock. 1970 started on a Thursday.
static func week(unix: int) -> int:
	return floori((floori(unix / 86400.0) + 3) / 7.0)


static func days_left(unix: int) -> int:
	return 7 - posmod(floori(unix / 86400.0) + 3, 7)
