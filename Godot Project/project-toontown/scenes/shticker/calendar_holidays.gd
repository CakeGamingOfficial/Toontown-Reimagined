extends RefCounted

## Holiday names are HolidayNamesInCalendar. Weekly rows match the calendar's
## weekday list. Yearly rows are the start and end the calendar actually drew:
## the first day, then the last day. ~startholiday adds one to today.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _HENCHMEN := preload("res://scenes/cogs/henchmen.gd")
const _LEVELS := preload("res://scenes/cogs/cog_levels.gd")
const _NAMES := {
	1: "Summer Fireworks",
	2: "New Year Fireworks",
	3: "Bloodsucker Invasion",
	4: "Winter Holiday",
	5: "Skelecog Invasion",
	6: "Mr. Hollywood Invasion",
	7: "Fish Bingo",
	8: "Toon Species Election",
	9: "Black Cat Day",
	13: "Trick or Treat",
	14: "Grand Prix",
	16: "Grand Prix Weekend",
	17: "Trolley Tracks",
	19: "Silly Saturdays",
	24: "Ides of March",
	25: "Double Gag Experience",
	26: "Halloween Decor",
	28: "Winter Invasion",
	29: "April Toons' Week",
	33: "Sellbot Surprise 1",
	34: "Sellbot Surprise 2",
	35: "Sellbot Surprise 3",
	36: "Sellbot Surprise 4",
	37: "A Cashbot Conundrum 1",
	38: "A Cashbot Conundrum 2",
	39: "A Cashbot Conundrum 3",
	40: "A Cashbot Conundrum 4",
	41: "The Lawbot Gambit 1",
	42: "The Lawbot Gambit 2",
	43: "The Lawbot Gambit 3",
	44: "The Lawbot Gambit 4",
	45: "The Trouble With Bossbots 1",
	46: "The Trouble With Bossbots 2",
	47: "The Trouble With Bossbots 3",
	48: "The Trouble With Bossbots 4",
	49: "Jellybean Day",
	53: "Cold Caller Invasion",
	54: "Bean Counter Invasion",
	55: "Double Talker Invasion",
	56: "Downsizer Invasion",
	57: "Caroling",
	59: "ValenToon's Day",
	60: "Silly Meter",
	67: "Silly Chatter 1",
	68: "Silly Chatter 2",
	69: "Silly Chatter 3",
	70: "Silly Chatter 4",
	72: "Yes Men Invasion",
	73: "Tightwad Invasion",
	74: "Telemarketers Invasion",
	75: "Head Hunter Invasion",
	76: "Spin Doctor Invasion",
	77: "Moneybags Invasion",
	78: "Two-faces Invasion",
	79: "Mingler Invasion",
	80: "Loan Shark Invasion",
	81: "Corporate Raider Invasion",
	82: "Robber Baron Invasion",
	83: "Legal Eagle Invasion",
	84: "Big Wig Invasion",
	85: "Big Cheese Invasion",
	86: "Down Sizer Invasion",
	87: "Mover And Shaker Invasion",
	88: "Double Talker Invasion",
	89: "Penny Pincher Invasion",
	90: "Name Dropper Invasion",
	91: "Ambulance Chaser Invasion",
	92: "Micro Manager Invasion",
	93: "Number Cruncher Invasion",
	94: "Silly Chatter 5",
	95: "Victory Parties",
	96: "Operation: Storm Sellbot",
	97: "Double Bean Days - Trolley Games",
	98: "Double Bean Days - Fishing",
	99: "Jellybean Week",
	101: "Top Toons New Year's Day Marathon",
	102: "Sellbot Invasion",
	103: "Sellbot Field Offices",
	105: "Toons go GREEN!",
	116: "Silly Meter Extended",
	200: "Double Jellybeans",
}

## NewsManager.setSystemMessage lines. A missing end falls back to the holiday name.
const _HOLIDAY_LINES := {
	2: ["Toon HQ: Happy New Year! Enjoy the fireworks show!", "Toon HQ: Hope you enjoyed the show! Happy New Year!"],
	4: ["It's Winter Holiday time in Toontown!", "Winter Holiday is over - Happy New Year!"],
	7: ["It's time for Fish Bingo! Go to any available pier to play!", "Hope you had fun playing Fish Bingo."],
	9: ["Create a Black Cat - Today only!", "Black Cat day has ended!"],
	25: ["Good news! Double gag experience time has started.", "Double gag experience time has ended."],
	14: ["The Toontown Grand Prix at Goofy Speedway is about to begin! Collect the most points in three races in a row to win!", "That's all for today's Toontown Grand Prix at Goofy Speedway. See you next week!"],
	16: ["It's Grand Prix Weekend at Goofy Speedway! Collect the most points in three races in a row to win!", "That's all for Grand Prix Weekend. See you next year."],
	17: ["Trolley Tracks is about to begin! Board any trolley with 2 or more toons to play.", "That's all for today's Trolley Tracks. See you next week!"],
	26: ["It's Halloween in Toontown!", "Halloween has ended. Boo!"],
	49: ["It's Jellybean Day! Get Double Jellybean rewards at Parties!", "That's all for Jellybean Day. See you next year."],
	57: ["Caroling has come to Toontown! Sing a carol to your fellow Toons!", ""],
	59: ["Happy ValenToon's Day!", "That's all for ValenToon's Day!"],
	96: ["Operation: Storm Sellbot is happening now! Battle the VP today!", "Operation: Storm Sellbot has ended. Great work, Toons!"],
	97: ["Double Bean Days for Trolley Games have begun!", "Double Bean Days for Trolley Games have ended!"],
	98: ["Double Bean Days for Fishing have begun!", "Double Bean Days for Fishing have ended!"],
	99: ["It's Jellybean Week! Get Double Jellybean rewards at Parties!", "That's all for Jellybean Week. See you next year."],
	101: ["The Top Toons New Year's Day Marathon has begun!", "The Top Toons New Year's Day Marathon has ended."],
	105: ["Toons go GREEN!", ""],
	200: ["Double Jellybeans have begun!", "Double Jellybeans have ended!"],
}

const _DEPT_NAME := {"c": "Bossbot", "l": "Lawbot", "m": "Cashbot", "s": "Sellbot", "p": "Protobot"}
const _DEPT_PLURAL := {"c": "Bossbots", "l": "Lawbots", "m": "Cashbots", "s": "Sellbots", "p": "Protobots"}

## Godot weekday, Sunday = 0. Monday Grand Prix, Wednesday Fish Bingo,
## Thursday Trolley Tracks, Saturday Silly Saturdays.
const _WEEKLY := {1: 14, 3: 7, 4: 17, 6: 19}

## The three weekly events: their name, weekday, and the holidays that also start them.
const _EVENTS := {
	"bingo": ["Fish Bingo", 3, [7]],
	"race": ["The Toontown Grand Prix", 1, [14, 16]],
	"tracks": ["Trolley Tracks", 4, [17]],
}
const _SILLY_SATURDAY := 19
## Silly Saturdays take turns with the three events, two hours each, from midnight.
const _SILLY_TURNS: PackedStringArray = ["bingo", "race", "tracks"]
const _SILLY_HOURS := 2

## id, start month, day, hour, minute, end month, day, hour, minute.
const _YEARLY: Array = [
	[59, 2, 9, 0, 0, 2, 16, 23, 59],
	[24, 3, 14, 0, 0, 3, 15, 23, 59],
	[105, 3, 14, 0, 0, 3, 20, 23, 59],
	[29, 3, 29, 0, 0, 4, 11, 23, 59],
	[16, 5, 25, 0, 0, 5, 28, 23, 59],
	[99, 6, 6, 0, 0, 6, 14, 23, 59],
	[93, 4, 15, 0, 0, 4, 15, 23, 59],
	[1, 6, 29, 0, 0, 7, 16, 23, 59],
	[26, 10, 21, 0, 0, 11, 1, 23, 59],
	[13, 10, 21, 0, 0, 11, 1, 23, 59],
	[9, 10, 31, 0, 0, 10, 31, 23, 59],
	[3, 10, 31, 0, 0, 10, 31, 23, 59],
	[4, 12, 14, 0, 0, 1, 4, 23, 59],
	[57, 12, 16, 0, 0, 1, 4, 23, 59],
	[2, 12, 30, 0, 0, 1, 2, 23, 59],
	[101, 12, 31, 0, 0, 1, 1, 23, 59],
]

## code forces that cog. dept forces that department. skeleton makes a Skelecog.
const _INVASION := {
	3: {"code": "b"},
	5: {"skeleton": true},
	6: {"code": "mh"},
	24: {"code": "bs"},
	28: {"dept": "s"},
	33: {"code": "cc"},
	34: {"code": "nd"},
	35: {"code": "gh"},
	36: {"code": "ms"},
	37: {"code": "sc"},
	38: {"code": "pp"},
	39: {"code": "bc"},
	40: {"code": "nc"},
	41: {"code": "bf"},
	42: {"code": "dt"},
	43: {"code": "ac"},
	44: {"code": "bs"},
	45: {"code": "f"},
	46: {"code": "p"},
	47: {"code": "mm"},
	48: {"code": "ds"},
	53: {"code": "cc"},
	54: {"code": "bc"},
	55: {"code": "dt"},
	56: {"code": "ds"},
	72: {"code": "ym"},
	73: {"code": "tw"},
	74: {"code": "tm"},
	75: {"code": "hh"},
	76: {"code": "sd"},
	77: {"code": "mb"},
	78: {"code": "tf"},
	79: {"code": "m"},
	80: {"code": "ls"},
	81: {"code": "cr"},
	82: {"code": "rb"},
	83: {"code": "le"},
	84: {"code": "bw"},
	85: {"code": "tbc"},
	86: {"code": "ds"},
	87: {"code": "ms"},
	88: {"code": "dt"},
	89: {"code": "pp"},
	90: {"code": "nd"},
	91: {"code": "ac"},
	92: {"code": "mm"},
	93: {"code": "nc"},
}

static var _running: Dictionary = {}
static var _begun: Dictionary = {}


## The yearly holidays today's date has already switched on, and when that was last checked.
static var _dated: Dictionary = {}
static var _dates_seen := 0


## Starts and ends the calendar's yearly holidays. Only the host does this, and the list is
## shared, so everyone has the same ones. A date only acts on the day it begins or ends, so
## ~startholiday and ~endholiday still have the last word in between.
static func _follow_dates() -> void:
	var now := ToonNet.clock()
	var today := int(now.get("month", 1)) * 100 + int(now.get("day", 1))
	if today != _dates_seen:
		_dates_seen = today
		_turn_to(today)


## The server keeps its holidays in a file, so a restart does not end them.
const _HOLIDAY_PATH := "user://holidays_on.json"
static var _holidays_loaded := false


static func _load_holidays() -> void:
	if _holidays_loaded or not ToonNet.is_dedicated():
		return
	_holidays_loaded = true
	if not _SAFE.has(_HOLIDAY_PATH):
		return
	var parsed: Variant = JSON.parse_string(_SAFE.read(_HOLIDAY_PATH))
	if not (parsed is Dictionary):
		return
	_running = _saved_ids((parsed as Dictionary).get("on"))
	# The yearly ones its date has already started. One that was ended by hand stays ended.
	_dated = _saved_ids((parsed as Dictionary).get("dated"))
	_dates_seen = 0


static func _saved_ids(raw: Variant) -> Dictionary:
	var found := {}
	if raw is Array:
		for item: Variant in raw as Array:
			if (item is int or item is float) and _NAMES.has(int(item)):
				found[int(item)] = true
	return found


## Called by the server whenever its list of holidays changes.
static func save_holidays() -> void:
	if not _holidays_loaded or not ToonNet.is_dedicated():
		return
	_SAFE.write(_HOLIDAY_PATH, JSON.stringify({"on": _on().keys(), "dated": _dated.keys()}))


static func _turn_to(today: int) -> void:
	_load_holidays()
	_adopt_net()
	var due := {}
	var changed := false
	for row: Array in _YEARLY:
		var holiday_id := int(row[0])
		if not _in_dates(row, today):
			continue
		due[holiday_id] = true
		if not _dated.has(holiday_id) and not _running.has(holiday_id):
			_running[holiday_id] = true
			_begun[holiday_id] = Time.get_unix_time_from_system()
			changed = true
	for holiday_id: int in _dated:
		if not due.has(holiday_id) and _running.erase(holiday_id):
			_begun.erase(holiday_id)
			changed = true
	var moved := _dated.keys() != due.keys()
	_dated = due
	if changed:
		_publish()
	elif moved:
		save_holidays()


## Whether a day, written as month * 100 + day, is inside a yearly holiday's dates.
static func _in_dates(row: Array, today: int) -> bool:
	var from := int(row[1]) * 100 + int(row[2])
	var to := int(row[5]) * 100 + int(row[6])
	return today >= from and today <= to if from <= to else today >= from or today <= to


## Whether "bingo", "race" or "tracks" is on right now. Everyone goes by the host's clock.
static func event_on(event: String) -> bool:
	var row: Array = _EVENTS[event]
	for holiday_id: int in row[2]:
		if running(holiday_id):
			return true
	return int(ToonNet.clock().get("weekday", 0)) == int(row[1]) or silly_event() == event


## The event Silly Saturdays has on this hour, or "" on any other day.
static func silly_event() -> String:
	var now := ToonNet.clock()
	if int(now.get("weekday", 0)) != 6 and not running(_SILLY_SATURDAY):
		return ""
	return _SILLY_TURNS[int(now.get("hour", 0)) / _SILLY_HOURS % _SILLY_TURNS.size()]


## The turns of Silly Saturdays, for the calendar. They repeat every six hours, so the morning
## and the afternoon are the same.
static func silly_turns() -> PackedStringArray:
	var rows: PackedStringArray = ["Every %d hours, AM and PM:" % _SILLY_HOURS]
	for index: int in _SILLY_TURNS.size():
		var spans: PackedStringArray = []
		var hour := index * _SILLY_HOURS
		while hour < 12:
			spans.append("%d to %d" % [12 if hour == 0 else hour, hour + _SILLY_HOURS])
			hour += _SILLY_TURNS.size() * _SILLY_HOURS
		rows.append("%s: %s" % [String(_EVENTS[_SILLY_TURNS[index]][0]).trim_prefix("The Toontown "), " and ".join(spans)])
	return rows


static func is_silly_day(row: String) -> bool:
	return row == String(_NAMES[_SILLY_SATURDAY])


## How long this turn has left, and what comes after it.
static func _silly_rest() -> String:
	var now := ToonNet.clock()
	var hour := int(now.get("hour", 0))
	var left := (_SILLY_HOURS - hour % _SILLY_HOURS) * 60 - int(now.get("minute", 0))
	var time := "%d hours" % _SILLY_HOURS if left > _SILLY_HOURS * 60 - 5 else ("%d minutes" % left if left != 1 else "minute")
	var words := "It's on for the next %s" % time
	# Midnight ends the day, unless the holiday was started by hand.
	if hour + _SILLY_HOURS >= 24 and not running(_SILLY_SATURDAY):
		return words + "."
	var next := _SILLY_TURNS[(hour / _SILLY_HOURS + 1) % _SILLY_TURNS.size()]
	return words + ", and then %s." % _event_name(next)


static func _events_on() -> Dictionary:
	var found := {}
	for event: String in _EVENTS:
		if event_on(event):
			found[event] = silly_event() == event
	return found


## Toon HQ tells everyone when a weekly event starts, ends, or is already on as they arrive.
static func _event_lines(before: Dictionary, now: Dictionary) -> Array[String]:
	var found: Array[String] = []
	for event: String in before:
		if now.has(event):
			continue
		if before[event] and silly_event() != "":
			# The next turn is starting, and its own line says so.
			continue
		if before[event]:
			found.append("That's all for %s for now!" % _event_name(event))
		else:
			found.append(_holiday_end_line(_EVENTS[event][2][0]))
	for event: String in now:
		if before.has(event):
			continue
		var line := _holiday_start_line(_EVENTS[event][2][0])
		found.append("Silly Saturday! %s %s" % [line.replace(" is about to begin!", " has begun!"), _silly_rest()] if now[event] else line)
	return found


## These start and end with their event, which has its own lines.
static func _is_event(holiday_id: int) -> bool:
	return holiday_id == 7 or holiday_id == 14 or holiday_id == 17


static func _event_name(event: String) -> String:
	return String(_EVENTS[event][0]).replace("The ", "the ")


static func start(holiday_id: int) -> String:
	if not _NAMES.has(holiday_id):
		return "Could not start holiday ID: %d" % holiday_id
	_adopt_net()
	_running[holiday_id] = true
	_begun[holiday_id] = Time.get_unix_time_from_system()
	_publish()
	return "Started holiday %d, %s." % [holiday_id, String(_NAMES[holiday_id])]


static func stop(holiday_id: int) -> String:
	if not _NAMES.has(holiday_id):
		return "Could not end holiday ID: %d" % holiday_id
	_adopt_net()
	if not _running.has(holiday_id):
		return "Could not end holiday ID: %d" % holiday_id
	_running.erase(holiday_id)
	_begun.erase(holiday_id)
	_publish()
	return "Ended holiday %d, %s." % [holiday_id, String(_NAMES[holiday_id])]


static func start_text(text: String) -> String:
	var holiday_id := resolve(text)
	if holiday_id == -2:
		return "That matches more than one holiday. Use the id, like ~startholiday 33."
	if holiday_id < 0:
		return "Could not start holiday ID: %s" % text
	return start(holiday_id)


static func stop_text(text: String) -> String:
	var holiday_id := resolve(text)
	if holiday_id == -2:
		return "That matches more than one holiday. Use the id, like ~endholiday 33."
	if holiday_id < 0:
		return "Could not end holiday ID: %s" % text
	return stop(holiday_id)


static func toggle(text: String) -> String:
	var holiday_id := resolve(text)
	if holiday_id == -2:
		return "That matches more than one holiday. Use the id, like ~holiday 33."
	if holiday_id < 0:
		return "Unknown holiday. Try ~holiday 7, ~holiday Fish Bingo, or ~startholiday 3."
	if _on().has(holiday_id):
		return stop(holiday_id)
	return start(holiday_id)


## Short ways to say the ones people ask for most.
const _SHORT := {
	"double gag xp": 25, "double gags": 25, "double xp": 25, "gag xp": 25, "2x xp": 25, "xp": 25,
	"double beans": 200, "double jellybean": 200, "jellybeans": 200, "2x beans": 200, "beans": 200,
	"bingo": 7, "grand prix": 14, "tracks": 17,
}


## `tt holiday` on the server: nothing, "all", or a holiday with "stop" in front or behind.
static func order(text: String) -> String:
	var words := text.strip_edges()
	var asked := words.to_lower()
	if asked == "" or asked == "list" or asked == "all":
		var rows: PackedStringArray = []
		for holiday_id: int in (_NAMES if asked == "all" else _on()):
			rows.append("  %d  %s" % [holiday_id, String(_NAMES[holiday_id])])
		if asked == "all":
			return "Every holiday:\n" + "\n".join(rows)
		var now := "No holidays are on." if rows.is_empty() else "On right now:\n" + "\n".join(rows)
		return now + "\nStart one:  tt holiday double xp   or   tt holiday double beans\nEnd one:    tt holiday stop double xp\nSee them all: tt holiday all"
	var ending := false
	for word: String in ["stop ", "end ", "off "]:
		if asked.begins_with(word):
			ending = true
			words = words.substr(word.length())
	for word: String in ["start ", "on "]:
		if asked.begins_with(word):
			words = words.substr(word.length())
	for word: String in [" stop", " end", " off"]:
		if words.to_lower().ends_with(word):
			ending = true
			words = words.left(-word.length())
	if words.to_lower().ends_with(" on"):
		words = words.left(-3)
	var holiday_id := resolve(words)
	if holiday_id == -2:
		return "More than one holiday starts with that. Use its number, from tt holiday all."
	if holiday_id < 0:
		return "There is no holiday called %s. See them with tt holiday all." % words
	var called := String(_NAMES[holiday_id])
	if ending:
		if not _on().has(holiday_id):
			return "%s is not on." % called
		stop(holiday_id)
		return "%s has ended." % called
	if _on().has(holiday_id):
		return "%s is already on." % called
	start(holiday_id)
	return "%s has started. It stays on, even through a restart, until you type tt holiday stop %d." % [called, holiday_id]


static func resolve(text: String) -> int:
	var key := text.strip_edges().to_lower()
	if _SHORT.has(key):
		return int(_SHORT[key])
	if key.is_valid_int():
		var holiday_id := int(key)
		return holiday_id if _NAMES.has(holiday_id) else -1
	var found := -1
	for holiday_id in _NAMES.keys():
		var name := String(_NAMES[holiday_id]).to_lower()
		if name != key and not name.begins_with(key):
			continue
		if found != -1:
			return -2
		found = int(holiday_id)
	return found


static func bean_scale(kind: String) -> int:
	# A guild's booster doubles the same payouts.
	var scale := preload("res://scenes/guilds/guild_boosts.gd").times("beans")
	var on := _on()
	# Double Jellybeans covers every payout and stacks with a specific one. Jellybean Day and
	# Jellybean Week only ever doubled party beans.
	if on.has(200):
		scale *= 2
	if kind == "fish" and on.has(98):
		scale *= 2
	elif kind == "trolley" and on.has(97):
		scale *= 2
	elif kind == "party" and (on.has(49) or on.has(99)):
		scale *= 2
	return scale


## What the Double Jellybeans event alone makes of ToonTasks, Bounties and Fish Bingo. A guild's
## booster leaves those out.
static func double_beans() -> int:
	return 2 if _on().has(200) else 1


## ToontownBattleGlobals.getInvasionMultiplier. Welcome Valley never has one.
static func invasion_scale(district: int) -> int:
	if district <= 0 or plan_for(district).is_empty():
		return 1
	return 2


## Floor credit, then an invasion or Double Gag Experience. Those two never add up, like
## DistributedBattleBaseAI, where the event takes the invasion's place.
static func gag_credit(district: int, building: bool, the_floor: int) -> float:
	var mult := 1.0
	if building:
		mult = 1.0 + float(the_floor) * 0.5
	return mult * float(maxi(invasion_scale(district), exp_scale()))


## ToontownBattleGlobals.getMoreXpHolidayMultiplier.
static func exp_scale() -> int:
	if _on().has(25):
		return 2
	return 1


## The newest invasion holiday wins. Empty when the streets should stay normal.
static func invasion() -> Dictionary:
	var plan := {}
	for holiday_id in _on().keys():
		if _INVASION.has(int(holiday_id)):
			plan = _INVASION[int(holiday_id)]
	return plan


## ~invasion start. One invasion runs per district. Another start waits until it ends.
static var _rows: Array = []
static var _queue: Array = []


static func invading() -> bool:
	var district := ToonNet.district_id()
	if not _command_for(district).is_empty():
		return true
	return district > 0 and not is_county(district) and not invasion().is_empty()


## What the street should spawn. The magic-word invasion wins over a holiday.
static func spawn_plan() -> Dictionary:
	return plan_for(ToonNet.district_id())


## Empty when the district is quiet, and in Cog Nation, where nobody invades. Changes when the
## invading cog changes.
static func invasion_sig(district: int, zone: int = 0) -> String:
	var plan := plan_at(district, zone)
	return "" if plan.is_empty() else _plan_key(plan)


## Who an invasion brings and what they wear. Two with the same key are the same invasion.
static func _plan_key(plan: Dictionary) -> String:
	var parts := PackedStringArray([String(plan.get("code", "")), "1" if bool(plan.get("skeleton", false)) else "0", String(plan.get("dept", ""))])
	for look: String in ["revives", "laser", "waiter", "third"]:
		parts.append("1" if bool(plan.get(look, false)) else "0")
	parts.append(str(int(plan.get("level", 0))))
	parts.append("1" if bool(plan.get("henchmen", false)) else "0")
	parts.append("1" if bool(plan.get("all", false)) else "0")
	return "|".join(parts)


## The department that takes over shops during this invasion. Buildings that already stand keep
## their own. Empty when the invasion does not force one, such as a Skelecog invasion, and in
## a Cog County, where any department gets a building whoever is invading.
static func building_track(district: int) -> String:
	if is_county(district):
		return ""
	var plan := plan_for(district)
	var dept := String(plan.get("dept", ""))
	var code := String(plan.get("code", ""))
	return _dept_of(code) if dept == "" and code != "" else dept


## How many Cogs an invasion has when nobody says. DistributedToonAI.doCogInvasion.
const INVASION_COGS := 1000
const _LOOKS: Array[String] = ["skeleton", "revives", "third", "laser", "waiter"]
## 48 chances in a day. One in 32 starts an invasion in a Toon District, which is one or two a day.
const _NATURAL_ODDS := 32

static var _county: Dictionary = {}
static var _cog_rows: Array = []
## Toontown Central, where new Toons start, has no v3.0 invaders and none above this level.
const _CENTRAL := 2000
const _CENTRAL_TOP := 8
## The half hour already rolled for each district. A stopped invasion stays quiet until the next :00 or :30.
static var _natural_given: Dictionary = {}
## The last invasion seen in each Cog County, so the next one is never the same.
static var _last_keys: Dictionary = {}
## The half-hour invasion has to survive a restart, or the street reads it as over and flies every cog away.
const _INVASION_PATH := "user://invasion_state.json"
static var _invasion_loaded := false


## What the district page draws between the name and the population.
## Empty when that district has no invasion.
static func district_invasion(district: int) -> Dictionary:
	if district <= 0:
		return {}
	var commanded := _command_for(district)
	if commanded.is_empty():
		return {}
	var dept := String(commanded.get("dept", ""))
	var code := String(commanded.get("code", ""))
	return {
		"code": code,
		"dept": _dept_of(code) if dept == "" and code != "" else dept,
		"level": int(commanded.get("level", 0)),
		"all": bool(commanded.get("all", false)),
		"name": String(commanded.get("name", "Cog")),
		"left": _clock_left(commanded) if bool(commanded.get("timed", false)) else "%d left" % int(commanded.get("remaining", 0)),
	}


static func _seconds_left(row: Dictionary) -> int:
	return maxi(ceili(float(row.get("until", 0.0)) - ToonNet.now()), 0)


static func _clock_left(row: Dictionary) -> String:
	var seconds := _seconds_left(row)
	return "%d:%02d" % [floori(seconds / 60.0), seconds % 60]


## A Cog County's name ends in County, like Corporate County. Welcome Valley does not.
static func is_county(district: int) -> bool:
	return district > 0 and _is_cog_county(ToonNet.name_of(district))


## Who is invading this district: one Cog ("code"), a department ("dept"), every Cog of a
## "level" or "all" five departments, and what they wear. A holiday invasion is in every Toon
## District. Cog Counties always have their own.
static func plan_for(district: int) -> Dictionary:
	var commanded := _command_for(district)
	if commanded.is_empty():
		return {} if is_county(district) else invasion()
	var plan := {"code": String(commanded.get("code", ""))}
	for look in _LOOKS:
		plan[look] = bool(commanded.get(look, false))
	for who: String in ["dept", "level", "all", "henchmen"]:
		if commanded.has(who):
			plan[who] = commanded[who]
	return plan


## The same for one street. Toontown Central never gets a v3.0 or a Cog above level 8, and
## nobody invades Cog Nation.
static func plan_at(district: int, zone: int) -> Dictionary:
	if _HENCHMEN.at_home(zone):
		return {}
	var plan := plan_for(district)
	if zone - posmod(zone, 1000) != _CENTRAL or plan.is_empty():
		return plan
	var milder := plan.duplicate()
	milder["third"] = false
	if int(plan.get("level", 0)) > _CENTRAL_TOP:
		milder["level"] = _CENTRAL_TOP
	return milder


static func republish_county() -> void:
	var row := _county_live()
	if not row.is_empty():
		ToonNet.share_county(row)


static func tick_county(_delta: float) -> void:
	if not ToonNet.is_authority():
		return
	_load_invasion()
	_follow_dates()
	_tick_natural()


## The next :00 or :30 on this machine.
static func _next_half_hour() -> float:
	var now := Time.get_unix_time_from_system()
	var clock := Time.get_datetime_dict_from_system()
	var minute := int(clock.get("minute", 0))
	var second := int(clock.get("second", 0))
	var left := (30 - (minute % 30)) * 60 - second
	if left <= 0:
		left = 30 * 60
	return now + float(left)


## Every random invasion lasts from one :00 or :30 to the next. A Cog County always has one, and
## never the same twice in a row. Each Toon District rolls on its own, but not during a holiday
## invasion. One that staff started has to be beaten, and nothing random starts before it is over.
## Welcome Valley never has any.
static func _tick_natural() -> void:
	var slot := _half_slot()
	var next: Array = []
	var have := {}
	var changed := false
	var noted := false
	for row: Dictionary in _read_rows():
		var id := int(row.get("district", 0))
		_last_keys[id] = _plan_key(row)
		if not bool(row.get("timed", false)):
			_natural_given[id] = slot
		elif String(_natural_given.get(id, "")) != slot:
			changed = true
			continue
		next.append(row)
		have[id] = true
	for district in ToonNet.district_rows():
		var id := int(district.get("id", 0))
		if id <= 0 or have.has(id):
			continue
		var county := _is_cog_county(String(district.get("name", "")))
		var row := _pull_queue(id) if _can_promote(id) else {}
		if row.is_empty() and not county:
			if String(_natural_given.get(id, "")) == slot:
				continue
			noted = true
		_natural_given[id] = slot
		if row.is_empty() and (county or invasion().is_empty() and randi() % _NATURAL_ODDS == 0):
			row = _natural_row(id, _next_half_hour(), String(_last_keys.get(id, "")) if county else "")
		if not row.is_empty():
			next.append(row)
			changed = true
	if changed:
		_write_rows(next)
	elif noted:
		_save_invasion()


static func _half_slot() -> String:
	var clock := Time.get_datetime_dict_from_system()
	var half := int(int(clock.get("minute", 0)) / 30)
	return "%s-%s-%s-%s-%s" % [clock.get("year", 0), clock.get("month", 0), clock.get("day", 0), clock.get("hour", 0), half]


static func _is_cog_county(district_name: String) -> bool:
	return district_name.to_lower().ends_with("county")


static func _pick_by(weights: Array) -> int:
	var total := 0
	for weight: Variant in weights:
		total += maxi(int(weight), 0)
	var roll := randi() % maxi(total, 1)
	for index in weights.size():
		roll -= maxi(int(weights[index]), 0)
		if roll < 0:
			return index
	return -1


## A random invasion: who comes, then what they wear. The chances are in cog_rules.gd and on
## the Developer page. Empty when they are all 0.
static func _roll_row() -> Dictionary:
	CogRules.note_shared(ToonNet.latest("dev:rules"))
	var form := CogRules.invasion_form()
	var odds: Dictionary = form["who"]
	var kind := _pick_by(CogRules.WHO.map(func(row: Array) -> int: return int(odds.get(row[0], 0))))
	var look := _pick_by(form["suits"])
	if kind < 0 or look < 0:
		return {}
	var who := {}
	match String(CogRules.WHO[kind][0]):
		"cog":
			who["code"] = _any_cog()
		"dept":
			who["dept"] = _DEPT_NAME.keys().pick_random()
		"level":
			var band := _pick_by(form["levels"])
			if band < 0:
				return {}
			who["level"] = randi_range(CogRules.INVASION_LEVELS[band][0], CogRules.INVASION_LEVELS[band][1])
		"all":
			who["all"] = true
		"henchmen":
			who["henchmen"] = true
			if randi() % 4 == 0:
				who["dept"] = _DEPT_NAME.keys().pick_random()
			else:
				who["code"] = _any_cog()
	return _row_for(who, CogRules.SUITS[look])


static func _any_cog() -> String:
	var cogs := CogCatalog.cog_rows().filter(func(cog: Dictionary) -> bool: return not bool(cog.get("summon_only", false)))
	return String((cogs.pick_random() as Dictionary)["code"])


static func _natural_row(district: int, until: float, avoid: String) -> Dictionary:
	var row := {}
	# The Developer page can leave only one invasion to pick from, so this doesn't try forever.
	for attempt in 200:
		row = _roll_row()
		if row.is_empty() or _plan_key(row) != avoid:
			break
	if not row.is_empty():
		row.merge({"district": district, "timed": true, "until": until})
	return row


## An invasion without its district or how long it lasts. A laser Cog is a Skelecog too, and a
## v3.0 comes back like a v2.0.
static func _row_for(who: Dictionary, look: Dictionary) -> Dictionary:
	var row := {"code": String(who.get("code", ""))}
	for key: String in ["dept", "level", "all", "henchmen"]:
		if who.has(key):
			row[key] = who[key]
	for key in _LOOKS:
		row[key] = bool(look.get(key, false))
	row["skeleton"] = row["skeleton"] or row["laser"]
	row["revives"] = row["revives"] or row["third"]
	row.merge(_named(row))
	return row


static func _dept_of(code: String) -> String:
	_ensure_cogs()
	for item in _cog_rows:
		if item is Dictionary and String((item as Dictionary).get("code", "")) == code:
			return String((item as Dictionary).get("dept", "c"))
	return "c"


static func _ensure_cogs() -> void:
	if not _cog_rows.is_empty():
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/cogs/catalog.json"))
	if parsed is Dictionary:
		var rows: Variant = (parsed as Dictionary).get("cogs", [])
		if rows is Array:
			_cog_rows = rows


static func _county_live() -> Dictionary:
	var snap := ToonNet.latest("county")
	if snap.has("active"):
		if not bool(snap.get("active", false)):
			_county = {}
			return {}
		_county = snap.duplicate()
		return _county
	return _county


## Starts one that ends when that many of its Cogs are beaten. who has a "code", a "dept", a
## "level" or "all", and look is what they wear.
static func begin(who: Dictionary, amount: int, look: Dictionary = {}) -> String:
	if amount < 10 or amount > 25000:
		return "Can't the invasion amount to %d! Specify a value between 10 and 25,000." % amount
	var row := _row_for(who, look)
	if row["skeleton"] and row["revives"]:
		return "A v2.0 or v3.0 Cog can't be a Skelecog."
	if row["waiter"] and row["skeleton"]:
		return "A waiter Cog can't be a Skelecog."
	if row.has("dept") and not _DEPT_NAME.has(row["dept"]):
		return "That department does not exist! Departments are Bossbot, Lawbot, Cashbot, Sellbot, and Protobot."
	if row.has("level") and (int(row["level"]) < 1 or int(row["level"]) > _LEVELS.HIGH_TOP):
		return "Cogs only go from level 1 to %d." % _LEVELS.HIGH_TOP
	if row["code"] == "" and not (row.has("dept") or row.has("level") or row.has("all")) or row["code"] != "" and _cog_by_code(row["code"]).is_empty():
		return "This cog does not exist!"
	var district := ToonNet.district_id()
	if district <= 0:
		return "There is no invasion on the current AI!"
	row.merge({"district": district, "remaining": amount, "total": amount})
	return _hold_or_start(district, row)


static func dept_named(query: String) -> String:
	var folded := query.to_lower()
	var key := ""
	for index in folded.length():
		var letter := folded.substr(index, 1)
		if letter >= "a" and letter <= "z":
			key += letter
	var aliases := {
		"c": "c",
		"boss": "c",
		"bossbot": "c",
		"bossbots": "c",
		"corporate": "c",
		"corp": "c",
		"l": "l",
		"law": "l",
		"lawbot": "l",
		"lawbots": "l",
		"legal": "l",
		"m": "m",
		"cash": "m",
		"cashbot": "m",
		"cashbots": "m",
		"money": "m",
		"s": "s",
		"sell": "s",
		"sellbot": "s",
		"sellbots": "s",
		"sales": "s",
		"p": "p",
		"proto": "p",
		"protobot": "p",
		"protobots": "p",
	}
	return String(aliases.get(key, ""))


static func end_invasion() -> String:
	var district := ToonNet.district_id()
	var commanded := _command_for(district)
	if is_county(district) and bool(commanded.get("timed", true)):
		return "A Cog County is always being invaded. The next invasion comes at :00 or :30."
	if commanded.is_empty():
		if district > 0 and not invasion().is_empty():
			return "The current invasion is a mega invasion, you must stop the holiday to stop the invasion."
		return "There is no invasion on the current AI!"
	var shown := String(commanded["name"])
	if not ToonNet.is_authority():
		ToonNet.ask_invasion(district, {"stop": true})
		return _ENDED_WORDS % shown
	var kept: Array = []
	for item in _read_rows():
		if item is Dictionary and int((item as Dictionary).get("district", 0)) != district:
			kept.append(item)
	var started := ""
	if _can_promote(district):
		var waiting := _pull_queue(district)
		if not waiting.is_empty():
			kept.append(waiting)
			started = String(waiting["plural"])
	_write_rows(kept)
	if started != "":
		return "Toon HQ: The %s Invasion has ended!!!\nToon HQ: %s have taken over Toontown!!!" % [shown, started]
	return _ENDED_WORDS % shown


static func snapshot() -> Dictionary:
	return {
		"county": _county_live().duplicate(true),
		"rows": _read_rows().duplicate(true),
		"queue": _queue.duplicate(true),
		"given": _natural_given.duplicate(true),
	}


static func restore(saved: Dictionary) -> void:
	_invasion_loaded = true
	var county: Variant = saved.get("county", {})
	if county is Dictionary and bool((county as Dictionary).get("active", false)):
		_county = (county as Dictionary).duplicate(true)
		ToonNet.share_county(_county)
	var waiting: Variant = saved.get("queue", [])
	if waiting is Array:
		_queue = (waiting as Array).duplicate(true)
	var given: Variant = saved.get("given", {})
	if given is Dictionary:
		_natural_given = (given as Dictionary).duplicate(true)
	var rows: Variant = saved.get("rows", [])
	if rows is Array:
		_write_rows(rows)


static var _alerts_ready := false
static var _seen_holidays: Dictionary = {}
static var _seen_events: Dictionary = {}
static var _seen_street: Dictionary = {}
## Invasion lines waiting for their turn: when, in milliseconds, and the words.
static var _coming: Array[Array] = []
static var _seen_county: Dictionary = {}


## New system-alert lines since the last call. The first call only remembers
## what is already running, so joining does not replay it. A district seat
## changes before the teleport-out finishes, so invasion lines wait until the
## place on screen is the district you actually entered.
static func take_alerts() -> PackedStringArray:
	if _between_districts():
		return PackedStringArray()
	var the_lines: Array[String] = []
	while not _coming.is_empty() and Time.get_ticks_msec() >= int(_coming[0][0]):
		the_lines.append(String(_coming.pop_front()[1]))
	var holidays := _holiday_ids()
	var events := _events_on()
	var street := _street_face()
	var county := _county_face()
	if not _alerts_ready:
		if not ToonNet.is_authority() and ToonNet.latest("clock").is_empty():
			return PackedStringArray()
		_seen_holidays = holidays
		_seen_events = events
		for event: String in events:
			if events[event]:
				the_lines.append("Welcome! It's Silly Saturday, and %s is in progress. %s" % [_event_name(event), _silly_rest()])
			else:
				the_lines.append("Welcome! %s is currently in progress." % _EVENTS[event][0])
		# TTLocalizer.MoreXpHolidayOngoing.
		if holidays.has(25):
			the_lines.append("Welcome! Double gag experience time is currently ongoing.")
		_seen_street = street
		_seen_county = county
		_tell_bulletin(street)
		_alerts_ready = true
		return PackedStringArray(the_lines)
	var street_changed := _face_key(street) != _face_key(_seen_street)
	for holiday_id in _seen_holidays.keys():
		var ended := int(holiday_id)
		if holidays.has(ended) or _is_event(ended):
			continue
		if _INVASION.has(ended) and street_changed:
			continue
		the_lines.append(_holiday_end_line(ended))
	for holiday_id in holidays.keys():
		var started := int(holiday_id)
		if _seen_holidays.has(started) or _is_event(started):
			continue
		if _INVASION.has(started) and street_changed:
			continue
		the_lines.append(_holiday_start_line(started))
	_seen_holidays = holidays
	the_lines.append_array(_event_lines(_seen_events, events))
	_seen_events = events
	_tell_invasion(_seen_street, street)
	_seen_street = street
	_seen_county = county
	return PackedStringArray(the_lines)


## The loading screen, or a playground that was entered under a different
## district than the seat just accepted.
static func _between_districts() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return false
	var screen := tree.root.get_node_or_null("ToonLoadingScreen") as CanvasLayer
	if screen != null and screen.visible:
		return true
	var scene := tree.current_scene
	if scene == null:
		return false
	var arrival := scene.get_node_or_null("PlaygroundToon")
	if arrival == null or not arrival.has_method("district_entered"):
		return false
	return int(arrival.call("district_entered")) != ToonNet.district_id()


static func invasion_status() -> String:
	var commanded := _command_for(ToonNet.district_id())
	if commanded.is_empty():
		if ToonNet.district_id() > 0 and not invasion().is_empty():
			return "Toon HQ: There is a Cog Invasion in progress!!!"
		return "There is no invasion in progress!"
	var at := _clock_left(commanded) if bool(commanded.get("timed", false)) else "%d Cogs" % int(commanded.get("remaining", 0))
	return "Toon HQ: The Cog Invasion is now at %s!!!\nToon HQ: We must defeat those %s!!!" % [at, _foes(commanded)]


## One defeated street cog of the invading type. Buildings do not count, and only an invasion
## that staff started is counted. A v2.0 is a Skelecog by the time it is beaten, so the fight
## says which it was.
static func note_cog(district: int, code: String, skeleton: bool, level: int, henchman: bool) -> void:
	if not ToonNet.is_authority():
		return
	var next: Array = []
	var changed := false
	for row: Dictionary in _read_rows():
		if int(row.get("district", 0)) == district and not bool(row.get("timed", false)) and bool(row.get("henchmen", false)) == henchman and _row_matches(row, code, skeleton, level):
			changed = true
			row["remaining"] = int(row.get("remaining", 0)) - 1
			if int(row["remaining"]) <= 0:
				row = _pull_queue(district) if _can_promote(district) else {}
		if not row.is_empty():
			next.append(row)
	if changed:
		_write_rows(next)


static func _row_matches(row: Dictionary, code: String, skeleton: bool, level: int) -> bool:
	if bool(row.get("skeleton", false)) != skeleton:
		return false
	if bool(row.get("all", false)):
		return true
	var asked := int(row.get("level", 0))
	if asked > 0:
		return level == asked or level == mini(asked, _CENTRAL_TOP)
	var wanted := String(row.get("code", ""))
	if wanted != "":
		return wanted == code
	var dept := String(row.get("dept", ""))
	return dept != "" and _dept_of(code) == dept


static func _command_for(district: int) -> Dictionary:
	if district <= 0:
		return {}
	for item in _read_rows():
		if item is Dictionary and int((item as Dictionary).get("district", 0)) == district:
			return item
	return {}


static func _read_rows() -> Array:
	var snap := ToonNet.latest("invasion")
	if snap.has("rows") or snap.has("active") or snap.has("queue"):
		if not bool(snap.get("active", false)):
			_rows = []
			_queue = []
			return []
		var waiting: Variant = snap.get("queue", [])
		if waiting is Array:
			_queue = (waiting as Array).duplicate(true)
		else:
			_queue = []
		var raw: Variant = snap.get("rows", [])
		if raw is Array:
			_rows = (raw as Array).duplicate(true)
			return _rows
		if int(snap.get("district", 0)) > 0:
			_rows = [snap.duplicate()]
			return _rows
		_rows = []
		return []
	return _rows


static func _write_rows(rows: Array) -> void:
	_rows = rows.duplicate(true)
	if _rows.is_empty() and _queue.is_empty():
		_publish_command({"active": false, "rows": [], "queue": []})
	else:
		_publish_command({"active": true, "rows": _rows, "queue": _queue.duplicate(true)})
	_save_invasion()


static func _load_invasion() -> void:
	if _invasion_loaded:
		return
	_invasion_loaded = true
	if not _SAFE.has(_INVASION_PATH):
		_remember_half_hour()
		_save_invasion()
		return
	var parsed: Variant = JSON.parse_string(_SAFE.read(_INVASION_PATH))
	if not (parsed is Dictionary):
		_remember_half_hour()
		_save_invasion()
		return
	var root: Dictionary = parsed
	var waiting: Variant = root.get("queue", [])
	if waiting is Array:
		_queue = (waiting as Array).duplicate(true)
	var raw: Variant = root.get("rows", [])
	if raw is Array:
		_rows = (raw as Array).duplicate(true)
	var given: Variant = root.get("given", {})
	if given is Dictionary:
		_natural_given = {}
		for key in (given as Dictionary).keys():
			_natural_given[int(String(key))] = String((given as Dictionary)[key])
	if _rows.is_empty() and _natural_given.is_empty():
		_remember_half_hour()
		_save_invasion()
	if _rows.is_empty() and _queue.is_empty():
		_publish_command({"active": false, "rows": [], "queue": []})
		return
	_publish_command({"active": true, "rows": _rows, "queue": _queue.duplicate(true)})


## Opening the game in the middle of a half hour is not a new invasion.
static func _remember_half_hour() -> void:
	var slot := _half_slot()
	for district in ToonNet.district_rows():
		var id := int(district.get("id", 0))
		if id > 0 and not _natural_given.has(id):
			_natural_given[id] = slot


static func _save_invasion() -> void:
	if not ToonNet.is_authority():
		return
	var given := {}
	for key in _natural_given.keys():
		given[str(int(key))] = String(_natural_given[key])
	_SAFE.write(_INVASION_PATH, JSON.stringify({
		"rows": _rows,
		"queue": _queue,
		"given": given,
	}))


const _ENDED_WORDS := "Toon HQ: The %s Invasion has ended!!!\nToon HQ: The Toons have saved the day once again!!!"
const _BEGUN_WORDS := "Toon HQ: A Cog Invasion has begun!!!\nToon HQ: %s have taken over Toontown!!!"


## What a player's game asked the server for. Only what it asked is read, and the server makes
## the invasion itself, so nobody can send a made-up one or change the count.
static func grant(wish: Dictionary) -> void:
	if bool(wish.get("stop", false)):
		end_invasion()
		return
	var who := {}
	for key: String in ["dept", "level", "all"]:
		if wish.has(key):
			who[key] = int(wish[key]) if key == "level" else String(wish[key]) if key == "dept" else true
	if String(wish.get("code", "")) != "":
		who = {"code": String(wish["code"])}
	if bool(wish.get("henchmen", false)):
		who["henchmen"] = true
	begin(who, int(wish.get("total", INVASION_COGS)), wish)


## A start while one is already running waits. The next one begins when that one ends.
static func _hold_or_start(district: int, row: Dictionary) -> String:
	var shown := String(row["plural"])
	var rows := _read_rows()
	if not ToonNet.is_authority():
		ToonNet.ask_invasion(district, row)
	elif invading():
		_queue.append(row)
		_write_rows(rows)
	else:
		rows.append(row)
		_write_rows(rows)
		return _BEGUN_WORDS % shown
	if invading():
		return "Toon HQ: %s will invade after the current Cog Invasion ends!" % shown
	return _BEGUN_WORDS % shown


static func _pull_queue(district: int) -> Dictionary:
	var kept: Array = []
	var found := {}
	for item in _queue:
		if found.is_empty() and item is Dictionary and int((item as Dictionary).get("district", 0)) == district:
			found = (item as Dictionary).duplicate(true)
			continue
		kept.append(item)
	if not found.is_empty():
		_queue = kept
	return found


static func _active_for(rows: Array, district: int) -> bool:
	for item in rows:
		if item is Dictionary and int((item as Dictionary).get("district", 0)) == district:
			return true
	return false


## A holiday invasion is still the current one, so a queued start waits for it too.
## A Cog County's own invasion is the one that has to finish.
static func _can_promote(district: int) -> bool:
	if is_county(district):
		return true
	return invasion().is_empty()


static func _publish_command(state: Dictionary) -> void:
	ToonNet.share_invasion(state)


static func _holiday_ids() -> Dictionary:
	var found := {}
	for holiday_id in _on().keys():
		found[int(holiday_id)] = true
	return found


static func _holiday_start_line(holiday_id: int) -> String:
	var written := _holiday_written(holiday_id, 0)
	if written != "":
		return written
	return "Toon HQ: %s has started!" % String(_NAMES.get(holiday_id, "A holiday"))


static func _holiday_end_line(holiday_id: int) -> String:
	var written := _holiday_written(holiday_id, 1)
	if written != "":
		return written
	return "Toon HQ: %s has ended!" % String(_NAMES.get(holiday_id, "A holiday"))


static func _holiday_written(holiday_id: int, slot: int) -> String:
	if not _HOLIDAY_LINES.has(holiday_id):
		return ""
	var pair: Array = _HOLIDAY_LINES[holiday_id]
	if slot < 0 or slot >= pair.size():
		return ""
	return String(pair[slot])


static func _street_face() -> Dictionary:
	var district := ToonNet.district_id()
	if district <= 0:
		return {}
	var commanded := _command_for(district)
	if not commanded.is_empty():
		return {
			"district": district,
			"code": String(commanded.get("code", "")),
			"name": String(commanded.get("name", "Cog")),
			"plural": String(commanded.get("plural", "Cogs")),
			"foes": _foes(commanded),
			"until": float(commanded.get("until", 0.0)),
			"seconds": _seconds_left(commanded),
			"remaining": int(commanded.get("remaining", 0)),
			"total": int(commanded.get("total", 0)),
		}
	var face := _face_from_plan(invasion())
	face["district"] = district
	return face


static func _county_face() -> Dictionary:
	var row := _county_live()
	if row.is_empty():
		return {}
	return {
		"code": String(row.get("code", "")),
		"name": String(row.get("name", "Cog")),
		"plural": String(row.get("plural", "Cogs")),
		"skeleton": bool(row.get("skeleton", false)),
		"until": float(row.get("until", 0.0)),
	}


static func _face_from_plan(plan: Dictionary) -> Dictionary:
	if plan.is_empty():
		return {}
	var face := _named(plan)
	face["code"] = String(plan.get("code", ""))
	return face


static func _cog_by_code(code: String) -> Dictionary:
	_ensure_cogs()
	for item in _cog_rows:
		if item is Dictionary and String((item as Dictionary).get("code", "")) == code:
			return item
	return {}


static func _face_key(face: Dictionary) -> String:
	if String(face.get("name", "")) == "":
		return ""
	return "%s|%s|%s" % [str(face.get("code", "")), str(face.get("name", "")), str(face.get("until", ""))]


## A random invasion says how much time is left at these minutes.
const _TIME_NEWS: Array[int] = [5, 15]


## NewsManager.setInvasionStatus. Another district's invasion is no news: a Toon who arrives
## during one only hears that it is on.
static func _tell_invasion(before: Dictionary, after: Dictionary) -> void:
	if int(before.get("district", 0)) != int(after.get("district", 0)):
		_coming.clear()
		_tell_bulletin(after)
		return
	if _face_key(before) != _face_key(after):
		_coming.clear()
		if String(before.get("name", "")) != "":
			_tell("The %s Invasion has ended!!!" % String(before["name"]), "The Toons have saved the day once again!!!")
		if String(after.get("name", "")) != "":
			_tell("A Cog Invasion has begun!!!", "%s have taken over Toontown!!!" % String(after["plural"]))
		return
	if float(after.get("until", 0.0)) > 0.0:
		for minutes: int in _TIME_NEWS:
			if int(after["seconds"]) <= minutes * 60 and int(before.get("seconds", 0)) > minutes * 60:
				_tell("The Cog Invasion will be over in %d minutes!!!" % minutes, "We must defeat those %s!!!" % _foes(after))
				return
		return
	# The original has this news but not when it came. This is at three quarters, half and a quarter.
	var total := int(after.get("total", 0))
	var left := int(after.get("remaining", 0))
	if total <= 0 or left <= 0 or ceili(left * 4.0 / total) >= ceili(int(before.get("remaining", 0)) * 4.0 / total):
		return
	_tell("The Cog Invasion is now at %d Cogs!!!" % left, "We must defeat those %s!!!" % _foes(after))


static func _tell_bulletin(face: Dictionary) -> void:
	if String(face.get("name", "")) != "":
		_tell("There is a Cog Invasion in progress!!!", "%s have taken over Toontown!!!" % String(face["plural"]))


## The first line comes after one second and the second five seconds later. News that is
## still waiting goes first.
static func _tell(first: String, second: String) -> void:
	var at := Time.get_ticks_msec() + 1000
	if not _coming.is_empty():
		at = maxi(at, int(_coming[-1][0]) + 5000)
	_coming.append([at, "Toon HQ: " + first])
	_coming.append([at + 5000, "Toon HQ: " + second])


## What to call them in "We must defeat those".
static func _foes(face: Dictionary) -> String:
	return String(face.get("foes", face.get("plural", "Cogs")))


static func _plural(cog_name: String) -> String:
	# TTLocalizer spells these two their own way.
	if cog_name == "Money Bags":
		return cog_name
	if cog_name == "Mover & Shaker":
		return "Movers & Shakers"
	if cog_name.ends_with("man"):
		return cog_name.substr(0, cog_name.length() - 3) + "men"
	if cog_name.ends_with("y") and cog_name.length() > 1:
		var previous := cog_name.substr(cog_name.length() - 2, 1)
		if previous != "a" and previous != "e" and previous != "i" and previous != "o" and previous != "u":
			return cog_name.substr(0, cog_name.length() - 1) + "ies"
	if cog_name.ends_with("s") or cog_name.ends_with("x") or cog_name.ends_with("z") or cog_name.ends_with("ch") or cog_name.ends_with("sh"):
		return cog_name + "es"
	return cog_name + "s"


## What an invasion is called: "name" for one of them, "plural" for who has taken over Toontown,
## and "foes" where that doesn't fit into a sentence.
static func _named(plan: Dictionary) -> Dictionary:
	var suit := ""
	if bool(plan.get("laser", false)):
		suit = "Laser Skelecog"
	elif bool(plan.get("skeleton", false)):
		suit = "Skelecog"
	else:
		suit = ("Waiter " if bool(plan.get("waiter", false)) else "") + ("v3.0" if bool(plan.get("third", false)) else "v2.0" if bool(plan.get("revives", false)) else "")
		suit = suit.strip_edges()
	var front := suit + " " if suit != "" else ""
	var code := String(plan.get("code", ""))
	var dept := String(plan.get("dept", ""))
	if code != "":
		var cog_name := String(_cog_by_code(code).get("name", "Cog"))
		if bool(plan.get("henchmen", false)):
			cog_name += " Henchman"
		return {"name": front + cog_name, "plural": front + _plural(cog_name)}
	if _DEPT_NAME.has(dept) and bool(plan.get("henchmen", false)):
		return {"name": front + "%s Henchman" % _DEPT_NAME[dept], "plural": front + "%s Henchmen" % _DEPT_NAME[dept]}
	if _DEPT_NAME.has(dept):
		return {"name": front + String(_DEPT_NAME[dept]), "plural": front + String(_DEPT_PLURAL[dept])}
	var cog := suit if suit.ends_with("Skelecog") else front + "Cog"
	if bool(plan.get("all", false)):
		return {
			"name": ("All-Department " + suit).strip_edges(),
			"plural": "All five Cog departments" if suit == "" else "%ss from all five departments" % cog,
			"foes": cog + "s",
		}
	if int(plan.get("level", 0)) > 0:
		cog = "Level %d %s" % [int(plan["level"]), cog]
	return {"name": cog, "plural": cog + "s"}


## A host sends what is already running, so toons who join have the same holidays.
static func republish() -> void:
	_load_holidays()
	_publish()


static func back_to_own_dates() -> void:
	_running.clear()
	_begun.clear()
	_dated.clear()
	_dates_seen = 0


static func _publish() -> void:
	var ids: Array = []
	for holiday_id in _running.keys():
		ids.append(int(holiday_id))
	ToonNet.share_holidays(ids)


static func _adopt_net() -> void:
	var snap := ToonNet.latest("holidays")
	var raw: Variant = snap.get("ids", null)
	if not (raw is Array):
		return
	_running.clear()
	for item in raw as Array:
		var holiday_id := int(item)
		if _NAMES.has(holiday_id):
			_running[holiday_id] = true


static func known(holiday_id: int) -> bool:
	return _NAMES.has(holiday_id)


static func running(holiday_id: int) -> bool:
	return _on().has(holiday_id)


## The clock on the wall as a number, and the same for the minute a yearly holiday is over. Only
## good next to each other. One that somebody started on another day ends a day from now.
static func local_now() -> float:
	return float(Time.get_unix_time_from_datetime_dict(ToonNet.clock()))


static func end_of(holiday_id: int) -> float:
	var day := ToonNet.clock()
	var today := int(day["month"]) * 100 + int(day["day"])
	for row: Array in _YEARLY:
		if int(row[0]) != holiday_id or not _in_dates(row, today):
			continue
		var over := int(row[5]) * 100 + int(row[6]) < today
		return float(Time.get_unix_time_from_datetime_dict({
			"year": int(day["year"]) + int(over), "month": int(row[5]), "day": int(row[6]),
			"hour": int(row[7]), "minute": int(row[8]), "second": 59,
		}))
	return local_now() + 86400.0


## "july4" or "newyear" while that firework holiday is on.
static func firework_season() -> String:
	if running(2):
		return "newyear"
	if running(1):
		return "july4"
	return ""


static func begun(holiday_id: int) -> float:
	_on()
	return float(_begun.get(holiday_id, 0.0))


static func _on() -> Dictionary:
	_adopt_net()
	return _running


static func lines(year: int, month: int, day: int, include: bool) -> PackedStringArray:
	var rows: Array[String] = []
	if not include:
		return PackedStringArray(rows)
	var seen := {}
	var weekday := _weekday(year, month, day)
	if _WEEKLY.has(weekday):
		var weekly_id := int(_WEEKLY[weekday])
		_push(rows, seen, weekly_id, String(_NAMES[weekly_id]))
	var timed: Array = []
	for item in _YEARLY:
		var holiday_id := int(item[0])
		var starts := int(item[1]) == month and int(item[2]) == day
		var ends := int(item[5]) == month and int(item[6]) == day
		if starts:
			timed.append([int(item[3]) * 60 + int(item[4]), holiday_id, "%s %s" % [_clock(int(item[3]), int(item[4])), _NAMES[holiday_id]]])
		elif ends:
			timed.append([int(item[7]) * 60 + int(item[8]), holiday_id, "%s End-%s" % [_clock(int(item[7]), int(item[8])), _NAMES[holiday_id]]])
	timed.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	for entry in timed:
		_push(rows, seen, int(entry[1]), String(entry[2]))
	if _is_today(year, month, day):
		for holiday_id in _on():
			var running_id := int(holiday_id)
			if seen.has(running_id) or not _NAMES.has(running_id):
				continue
			_push(rows, seen, running_id, String(_NAMES[running_id]))
	return PackedStringArray(rows)


static func _push(rows: Array[String], seen: Dictionary, holiday_id: int, text: String) -> void:
	if rows.size() >= 4 or seen.has(holiday_id):
		return
	seen[holiday_id] = true
	rows.append(text)


static func _clock(hour: int, minute: int) -> String:
	var suffix := "AM"
	var shown := hour
	if hour >= 12:
		suffix = "PM"
		shown = hour - 12
	if shown == 0:
		shown = 12
	return "%d:%02d %s" % [shown, minute, suffix]


static func _weekday(year: int, month: int, day: int) -> int:
	var stamp := Time.get_unix_time_from_datetime_dict({"year": year, "month": month, "day": day, "hour": 12})
	return int(Time.get_datetime_dict_from_unix_time(stamp).get("weekday", 0))


static func _is_today(year: int, month: int, day: int) -> bool:
	var now := ToonNet.clock()
	return int(now.get("year", 0)) == year and int(now.get("month", 0)) == month and int(now.get("day", 0)) == day
