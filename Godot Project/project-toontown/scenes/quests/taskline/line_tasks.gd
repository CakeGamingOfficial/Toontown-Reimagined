extends RefCounted

## The taskline: its ToonTasks, the helpers who hand them out, and the order they come in.
## Every playground and Cog HQ has one file. A file holds lanes, one for each helper. A lane
## holds steps, and a step holds the versions a Toon can get.
##
## A task with a street, a department or a Cog picked at random has one number for every
## way it can turn out: FIRST + its own number * 100 + the pick. So the number alone says
## everything about it, the same way special_tasks.gd does it.
##
## A file:     hood, tiers (the old reward tiers it takes over), next_tier, ready, rare, lanes
##             after_training: it waits for a Toon who is still training a gag the old way
## A lane:     id, name, from (who offers it, 0 for HQ), to (who takes it back), hq, needs, steps
##
## A Cog HQ has no tiers, so it runs next to the playgrounds. It has opens instead: tier (how far
## a Toon has to be), after (the lane that comes first) and hint (what is said until then).
## A step there can have its own from, and also: a Toon who gives it as well, and skips the
## visit to himself. nation, in opens: it waits for the tunnel in Chip 'n Dale's Park to open. story: it waits for the end of the main story, and waits is what is said.
## A lane with no steps yet is a place kept for later. Everybody gets its tasks once it has some.
##
## A side taskline is like a Cog HQ, with side: its tasks are offered after all the others. A step
## there can have tier and waits, for a chapter that opens later: how far a Toon has to be, and
## what is said until then.
##
## A step:     pay (a reward id), two (offer two sorts), done_by (old tasks), and versions
##             or pool, the name of a list in the file's pools
## A version:  n (its own number), sort, and then the fields of a part, or parts and mode.
##             street: a zone, "any", "two" or "each", or "trio" for one in each of three playgrounds. dept_pick and cog_pick: one of these, or a list of pairs of departments.
##             per_dept: this many from each. cover: all of these are among them, cover_each of them.
##             tally: every tall Cog building since this playground began counts already. ride: a playground this opens on the map, for one trip when a later task pays for good.
##             then: the next part of the same task, given by whoever took this one. Every task asks for
##             one thing at a time, so anything with steps is written this way.
##             now: the next part comes by itself as soon as this one is done, for what happens in one place.
##             same: the next part is on the same street, when the street was picked at random.
##             knows: other lines for a Toon who has done one of its tasks. The first that fits is used.
##             scene: what is played when the task is handed in. party: the ending, in Toon Hall.
##             beside: the battle has to be next to a hydrant, a mailbox or a trash can.
##             zones: any of these Cog facilities will do, in the order of how hard they are. It takes the place of zone.
##             who: the Toon to walk home, when it is somebody special. drips: the Cog leaves puddles.
##             trail: which of the missing Rangers' clues, or which talking Cogs, in ranger_trail.gd.
##             told: what this Toon finds out when a part with now is done. It waits for the battle to be over.

const _PARTS := preload("res://scenes/quests/taskline/task_parts.gd")
const _ODDS := preload("res://scenes/quests/taskline/street_odds.gd")
const _WORDS := preload("res://scenes/quests/taskline/task_words.gd")
const _RULES := preload("res://scenes/buildings/building_rules.gd")
const FIRST := 1000000
const _PICKS := 100
## Hard Mode has the same tasks, and this much is added to their numbers. What is different about
## each one is in hard.json, which tools/taskline/make_hard.py writes.
const HARD := 1000000
const _HARD_FILE := "res://scenes/quests/taskline/hard.json"
## Out of every hundred Cogs. A named street always has at least this many of the right one.
const _LEAST_ODDS := 4.0
## In the order a Toon plays them. A file that is not ready stays off for everyone who has
## not turned it on with ~taskline. Everyone else plays the ready ones without asking.
const _FILES: Array[String] = [
	"res://scenes/quests/taskline/toontown_central.json",
	"res://scenes/quests/taskline/donalds_dock.json",
	"res://scenes/quests/taskline/daisy_gardens.json",
	"res://scenes/quests/taskline/minnies_melodyland.json",
	"res://scenes/quests/taskline/donalds_dreamland.json",
	"res://scenes/quests/taskline/the_brrrgh.json",
	"res://scenes/quests/taskline/acorn_acres.json",
	"res://scenes/quests/taskline/funny_farm.json",
	"res://scenes/quests/taskline/sellbot_hq.json",
	"res://scenes/quests/taskline/cashbot_hq.json",
	"res://scenes/quests/taskline/lawbot_hq.json",
	"res://scenes/quests/taskline/bossbot_hq.json",
	"res://scenes/quests/taskline/protobot_hq.json",
	"res://scenes/quests/taskline/silly_meter.json",
	"res://scenes/quests/taskline/chairman.json",
]
## These happen in one place anyway, so they count wherever a Toon does them.
const _ANYWHERE: Array[String] = ["phone", "trolley", "beans", "race", "golf", "visit", "quiz", "gags",
	"plant", "water", "flower", "trick", "doodle", "mazeflower", "geyser"]
const _PART_KEYS: Array[String] = [
	"kind", "goal", "zone", "zones", "dept", "cog", "level", "top", "npc", "item", "chance", "tracks", "damage",
	"then_after", "mine", "breaks", "clean", "rounds", "finish", "only", "uses", "lose", "cogs", "depts",
	"party", "different", "floors", "say", "word",
	"comes", "bare", "look", "friends", "single", "variety", "newest", "with", "group", "hq",
	"called", "boss", "giver", "hot", "fragile", "ambush", "stops", "waves", "riddle", "lost", "fish", "bring",
	"mixed", "stars", "invasion", "inside",
	"tough", "upright", "beside", "who", "drips", "trail",
]

static var _files: Array[Dictionary] = []
static var _lanes: Dictionary = {}
static var _tasks: Dictionary = {}
static var _made: Dictionary = {}
static var _hard: Dictionary = {}
static var _read := false


## Words that depend on the size of the group are written again after this.
static func forget() -> void:
	_made.clear()


static func is_line(quest_id: int) -> bool:
	return quest_id >= FIRST


static func number_of(quest_id: int) -> int:
	return floori(((quest_id - FIRST) % HARD) / float(_PICKS))


static func is_hard(quest_id: int) -> bool:
	return quest_id >= FIRST + HARD


## The same task in Hard Mode, or out of it. Anything that is not on the taskline stays as it is.
static func sized(quest_id: int, hard: bool) -> int:
	if not is_line(quest_id) or is_hard(quest_id) == hard:
		return quest_id
	return quest_id + HARD if hard else quest_id - HARD


## How many tasks a file has, and how many of them are behind a Toon who is at these steps.
static func count(file: Dictionary, at: Dictionary) -> Vector2i:
	var found := Vector2i.ZERO
	for home: Dictionary in file.get("lanes", []):
		var steps: int = (home.get("steps", []) as Array).size()
		found += Vector2i(clampi(int(at.get(String(home["id"]), 0)), 0, steps), steps)
	return found


static func files() -> Array[Dictionary]:
	_load()
	return _files


## The file that has taken over this part of the old taskline, or nothing.
static func file_for(tier: int, trying: bool) -> Dictionary:
	for file in files():
		if (bool(file.get("ready", false)) or trying) and (file.get("tiers", []) as Array).has(tier):
			return file
	return {}


static func lane(lane_id: String) -> Dictionary:
	_load()
	return _lanes.get(lane_id, {})


## Whether this Toon hands out that step. Most lanes have one helper for all of it.
static func gives(home: Dictionary, index: int, npc_id: int) -> bool:
	var spot := step(String(home["id"]), index)
	return int(spot.get("from", home.get("from", 0))) == npc_id or int(spot.get("also", -1)) == npc_id


static func step(lane_id: String, index: int) -> Dictionary:
	var steps: Array = lane(lane_id).get("steps", [])
	return steps[index] if index >= 0 and index < steps.size() else {}


## Every version a step can turn out as, by its own number.
static func versions(lane_id: String, index: int) -> Array[int]:
	var found: Array[int] = []
	for row: Variant in _rows(lane(lane_id), step(lane_id, index)):
		found.append(int((row as Dictionary)["n"]))
	return found


static func _rows(home: Dictionary, spot: Dictionary) -> Array:
	if spot.has("pool"):
		return ((home.get("file", {}) as Dictionary).get("pools", {}) as Dictionary).get(String(spot["pool"]), [])
	return spot.get("versions", [])


static func numbers() -> Array[int]:
	_load()
	var found: Array[int] = []
	for number: int in _tasks:
		found.append(number)
	found.sort()
	return found


static func sort_of(number: int) -> String:
	_load()
	return String(((_tasks.get(number, {}) as Dictionary).get("row", {}) as Dictionary).get("sort", ""))


## The ways a task can turn out that make sense here. Streets where the right Cog is too rare
## are left out, so this is empty for a task nobody could finish.
static func picks(number: int) -> Array[int]:
	_load()
	var found: Array[int] = []
	if not _tasks.has(number):
		return found
	var all := _all_picks(number)
	for index in mini(all.size(), _PICKS):
		if _fair(number, all[index]):
			found.append(FIRST + number * _PICKS + index)
	return found


## One of those at random. The street is picked first, so a street where more would work
## does not come up more often.
static func pick(number: int) -> int:
	var by_street: Dictionary = {}
	var all := _all_picks(number)
	for quest_id in picks(number):
		var key := str(all[(quest_id - FIRST) % _PICKS]["zones"])
		if not by_street.has(key):
			by_street[key] = []
		(by_street[key] as Array).append(quest_id)
	if by_street.is_empty():
		return 0
	var streets := by_street.keys()
	var open: Array = by_street[streets[randi() % streets.size()]]
	return int(open[randi() % open.size()])


## The same sort of row the ToonTask files have, or empty for a number that means nothing.
static func info(quest_id: int) -> Dictionary:
	if _made.has(quest_id):
		return _made[quest_id]
	_load()
	var number := number_of(quest_id)
	if not is_line(quest_id) or not _tasks.has(number):
		return {}
	var all := _all_picks(number)
	var which := (quest_id - FIRST) % _PICKS
	if which >= all.size():
		return {}
	var made := _make(number, all[which], is_hard(quest_id))
	_made[quest_id] = made
	return made


static func _make(number: int, choice: Dictionary, hard: bool) -> Dictionary:
	var home: Dictionary = _tasks[number]
	var row: Dictionary = _harder(number, home["row"]) if hard else home["row"]
	var from: Dictionary = home["lane"]
	var hood := int((from["file"] as Dictionary)["hood"])
	var made := {
		"n": number, "lane": String(from["id"]), "sort": String(row.get("sort", "")), "hood": hood,
		"npc": int(row.get("to", from.get("to", 0))), "from": int(from.get("from", 0)), "show_count": false,
		"next": [], "start": not bool(home["later"]),
	}
	if bool(row.get("hq", from.get("hq", false))) and int(made["npc"]) != 0:
		made["also_hq"] = true
	for key: String in ["lines", "busy", "after", "choice", "tracks", "by_toon", "within", "headline", "caption", "where", "speech", "tally", "ride", "scene", "knows", "told", "key", "opens"]:
		if row.has(key):
			made[key] = row[key]
	if made.has("within"):
		made["within"] = int(made["within"])
	if row.has("then"):
		var after := int((row["then"] as Dictionary)["n"])
		var ways := picks(after)
		var here := FIRST + after * _PICKS + _all_picks(number).find(choice)
		if bool(row.get("same", false)) and ways.has(here):
			ways = [here]
		made["next"] = ways.map(func(next: int) -> int: return sized(next, hard))
		if bool(row.get("now", false)):
			made["now"] = true
	var kind := String(row.get("kind", ""))
	if kind == "track" or (kind == "visit" and not row.has("parts")):
		# These two are finished by talking to somebody, the way they always were.
		made["kind"] = kind
		made["goal"] = 1
		made["npc"] = int(row.get("npc", made["npc"]))
		made.erase("also_hq")
	else:
		made["parts"] = _parts(row, choice, hood)
		for index: int in (made["parts"] as Array).size():
			# Friends with the same task have the same Cogs, so one battle counts for both.
			(made["parts"][index] as Dictionary)["key"] = "%d:%d" % [number, index]
		made["mode"] = String(row.get("mode", _PARTS.COVER if row.has("cover") else _PARTS.ALL))
		made["goal"] = _PARTS.goal(made)
		made["show_count"] = int(made["goal"]) > 1
		made["worth"] = _WORDS.worth(made)
	_WORDS.fill(made, row, choice)
	if hard:
		made["hard"] = true
	return made


## A task with its Hard Mode numbers in it, and in everything that is said about it.
static func _harder(number: int, row: Dictionary) -> Dictionary:
	var more: Dictionary = _hard.get(str(number), {})
	if more.is_empty():
		return row
	var said: Dictionary = {}
	for pair: Array in more.get("say", []):
		said[pair[0]] = pair[1]
	var made: Dictionary = _resay(row, said)
	for key: String in more:
		if key == "parts":
			for index: String in more[key]:
				((made["parts"] as Array)[int(index)] as Dictionary).merge(more[key][index], true)
		elif key != "say":
			made[key] = more[key]
	return made


static func _resay(what: Variant, said: Dictionary) -> Variant:
	if what is String:
		return said.get(what, what)
	if what is Array:
		return (what as Array).map(func(item: Variant) -> Variant: return _resay(item, said))
	if what is Dictionary:
		var made: Dictionary = {}
		for key: Variant in what:
			made[key] = _resay(what[key], said)
		return made
	return what


static func _parts(row: Dictionary, choice: Dictionary, hood: int) -> Array:
	var made: Array = []
	var zones: Array = choice["zones"]
	if row.has("parts"):
		for item: Variant in row["parts"]:
			made.append(_part(item, choice, hood, int(zones[0]) if zones.size() == 1 else 0))
		return made
	if zones.size() > 1:
		for zone: int in zones:
			made.append(_part(row, choice, hood, zone))
		return made
	var one := _part(row, choice, hood, int(zones[0]) if zones.size() == 1 else 0)
	if String(choice["cog"]).contains("+"):
		for code in String(choice["cog"]).split("+"):
			var copy := one.duplicate(true)
			copy["cog"] = code
			made.append(copy)
		return made
	if row.has("per_dept"):
		for letter in String(row["per_dept"]):
			var copy := one.duplicate(true)
			copy["dept"] = letter
			made.append(copy)
		return made
	made.append(one)
	if row.has("cover"):
		for letter in String(row["cover"]):
			var copy := one.duplicate(true)
			copy["dept"] = letter
			copy["goal"] = int(row.get("cover_each", 1))
			made.append(copy)
	return made


static func _part(from: Dictionary, choice: Dictionary, hood: int, zone: int) -> Dictionary:
	var part := {"goal": 1}
	for key in _PART_KEYS:
		if from.has(key):
			part[key] = from[key]
	for key: String in ["goal", "zone", "level", "top", "npc", "chance", "damage", "then_after", "rounds", "only", "lose", "cogs", "depts", "party", "variety", "floors", "giver", "hot", "stops", "waves", "bring", "bare", "friends", "group", "hq", "mixed", "stars", "who"]:
		if part.has(key):
			part[key] = int(part[key])
	for key: String in ["tracks", "finish", "uses", "fish", "tough", "zones"]:
		if part.has(key):
			var whole: Array = []
			for item: Variant in part[key]:
				whole.append(int(item))
			part[key] = whole
	# then is what comes after the whole task, so the gag that has to come first is then_after.
	if part.has("then_after"):
		part["then"] = part["then_after"]
		part.erase("then_after")
	if String(choice["dept"]) != "":
		part["dept"] = choice["dept"]
	if String(choice["cog"]) != "":
		part["cog"] = choice["cog"]
	if String(part["kind"]) == "guard":
		part["different"] = "spot"
	if part.has("zones"):
		part["zone"] = (part["zones"] as Array)[-1]
	elif not part.has("zone"):
		part["zone"] = zone if zone != 0 else (0 if bool(from.get("anywhere", false)) or String(from["kind"]) in _ANYWHERE else hood)
	return part


static func _all_picks(number: int) -> Array[Dictionary]:
	var home: Dictionary = _tasks[number]
	if home.has("picks"):
		return home["picks"]
	var row: Dictionary = home["row"]
	var hood := int(((home["lane"] as Dictionary)["file"] as Dictionary)["hood"])
	var places: Array = []
	var street: Variant = row.get("street", 0)
	var streets := _ODDS.streets(hood)
	if street is String and String(street) == "any":
		for zone in streets:
			places.append([zone])
	elif street is String and String(street) == "two":
		for first in streets.size():
			for second in range(first + 1, streets.size()):
				places.append([streets[first], streets[second]])
	elif street is String and String(street) == "each":
		places.append(streets)
	elif street is String and String(street) == "trio":
		for first in _ODDS.streets(2000):
			for second in _ODDS.streets(1000):
				for third in streets:
					places.append([first, second, third])
	elif street is Array:
		# One of these, for Cogs that are too big for the other streets.
		for zone: Variant in street:
			places.append([int(zone)])
	else:
		places.append([int(street)] if int(street) != 0 else [])
	var depts: Array = [""]
	if row.has("dept_pick"):
		# A list has pairs in it, for Cogs from either of two departments.
		depts = row["dept_pick"] if row["dept_pick"] is Array else Array(String(row["dept_pick"]).split(""))
	var cogs: Array = row.get("cog_pick", [""])
	var found: Array[Dictionary] = []
	for zones: Array in places:
		for dept: String in depts:
			for cog: String in cogs:
				found.append({"zones": zones, "dept": dept, "cog": cog})
	home["picks"] = found
	return found


## Whether every Cog this asks for walks where the task says, and often enough.
static func _fair(number: int, choice: Dictionary) -> bool:
	var home: Dictionary = _tasks[number]
	var file: Dictionary = (home["lane"] as Dictionary)["file"]
	var row: Dictionary = home["row"]
	var kind := String(row.get("kind", ""))
	if kind == "track" or kind == "visit":
		return true
	for part: Dictionary in _parts(row, choice, int(file["hood"])):
		if String(part["kind"]) == "field" and _PARTS.least_stars(part) > most_stars(int(part["zone"])):
			return false
		if not wants_cog(part):
			continue
		var zone := int(part["zone"])
		if zone == 0 or not _ODDS.streets(int(file["hood"])).has(zone):
			if zone == int(file["hood"]) and _ODDS.best_odds(zone, part) < _LEAST_ODDS:
				return false
			continue
		if _ODDS.odds(zone, part) < _LEAST_ODDS:
			return false
		# A department picked at random has to be one of the common ones on that street.
		if String(choice["dept"]) != "" and _ODDS.share(zone, String(choice["dept"])) < float(row.get("rare", file.get("rare", 20))):
			return false
	return true


## The most stars a Field Office can have on this street, or on any street of this playground.
## The Cog who takes the shop is one level above the strongest one there.
static func most_stars(zone: int) -> int:
	if zone == 0:
		return _RULES.MAX_STARS
	var most := 0
	for street: int in (_ODDS.streets(zone) if posmod(zone, 1000) == 0 else [zone] as Array[int]):
		var levels := _ODDS.levels(street)
		if not levels.is_empty():
			var span := _RULES.hood_stars(street)
			most = maxi(most, clampi(_RULES.most_stars(int(levels.max()) + 1), span.x, span.y))
	return most


static func wants_cog(part: Dictionary) -> bool:
	return String(part["kind"]) in ["cog", "recover", "hit"]


## Tests hand in a taskline of their own here. An empty list goes back to the real one.
static func use(own: Array) -> void:
	_read = false
	_load(own)


static func _load(own: Array = []) -> void:
	if _read:
		return
	_read = true
	_files.clear()
	_lanes.clear()
	_tasks.clear()
	_made.clear()
	_hard.clear()
	if own.is_empty():
		var sizes: Variant = JSON.parse_string(FileAccess.get_file_as_string(_HARD_FILE))
		if sizes is Dictionary:
			_hard = sizes
	var found: Array = own.duplicate(true)
	if found.is_empty():
		for path in _FILES:
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if parsed is Dictionary:
				found.append(parsed)
			else:
				push_error("Taskline file %s could not be read." % path)
	for file: Dictionary in found:
		var tiers: Array = []
		for tier: Variant in file.get("tiers", []):
			tiers.append(int(tier))
		file["tiers"] = tiers
		_files.append(file)
		for item: Variant in file.get("lanes", []):
			var home: Dictionary = item
			home["file"] = file
			_lanes[String(home["id"])] = home
			for spot: Variant in home.get("steps", []):
				for row: Variant in _rows(home, spot):
					_add(home, row, false)


static func _add(home: Dictionary, row: Dictionary, later: bool) -> void:
	var number := int(row["n"])
	if _tasks.has(number) and not is_same((_tasks[number] as Dictionary)["row"], row):
		push_error("Two taskline tasks are numbered %d." % number)
		return
	_tasks[number] = {"lane": home, "row": row, "later": later}
	if row.has("then"):
		_add(home, row["then"], true)
