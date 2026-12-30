extends RefCounted

## The words on a taskline ToonTask. They are worked out from what the task asks for, so a
## new task reads right by itself. A task can still bring its own.

const _ODDS := preload("res://scenes/quests/taskline/street_odds.gd")
const _JOKES := preload("res://scenes/quests/taskline/task_jokes.gd")
const _BOSSES := preload("res://scenes/buildings/boss_places.gd")
const _TITLES := preload("res://scenes/places/zone_title.gd")
const TRACKS: Array[String] = ["Toon-up", "Trap", "Lure", "Sound", "Throw", "Squirt", "Drop"]
const _DEPTS: Dictionary = {"s": "Sellbot", "m": "Cashbot", "l": "Lawbot", "c": "Bossbot", "p": "Protobot"}
const _SMALL: Array[String] = ["No", "One", "Two", "Three", "Four", "Five", "Six"]
## What the poster shows for each kind that has no picture of its own.
const _LOOK: Dictionary = {"hit": "cog", "damage": "cog", "aim": "cog", "win": "cog", "heal": "cog", "combo": "cog", "fish": "recover", "beans": "trolley",
	"treat": "recover", "guard": "recover", "quiz": "visit", "gags": "visit", "follow": "cog", "listen": "cog", "wanted": "cog", "hold": "cog", "use": "cog", "boss": "cog"}
const _HEADLINE: Dictionary = {
	"recover": "RECOVER", "fish": "RECOVER", "visit": "VISIT", "hit": "BATTLE", "damage": "BATTLE", "aim": "BATTLE", "win": "BATTLE",
	"heal": "BATTLE", "combo": "BATTLE", "use": "BATTLE", "trolley": "TROLLEY", "beans": "TROLLEY", "phone": "CLARABELLE", "catch": "FISHING",
	"joke": "KNOCK, KNOCK", "treat": "TREAT HUNT", "quiz": "PUNCHLINE", "follow": "FOLLOW", "listen": "LISTEN IN", "guard": "FIND",
	"hold": "DEFEND", "escort": "LOST TOON", "boat": "ALL ABOARD", "gags": "DELIVER", "building": "WANTED",
}
## Words that are only capitals on a poster. Everything else is a name.
const _PLAIN_WORDS: Array[String] = [
	"A", "An", "Each", "Win", "Battle", "Battles", "Using", "Only", "Turn", "Turns", "Fewer", "More", "Gag", "Gags", "Row", "Damage",
	"Finish", "Off", "Defeat", "Without", "Getting", "Hit", "First", "Department", "Departments", "Catch", "Fish", "Land", "Earn",
	"Jellybeans", "Ride", "Minutes", "One", "Two", "Three", "Losing", "Less", "Piece", "Pieces", "Page", "Pages", "Get", "Visit", "Do",
	"Different", "Parts", "Password", "Against", "Twice", "Same", "Track", "Tracks", "Heal", "Other", "Call", "Use", "Repeat", "Times", "Bag", "Bags",
	"Bottle", "Bottles", "Pair", "Half", "Halves", "Can", "Recover", "Item", "Trickier", "Rarer",
	"Hear", "Pick", "Up", "Tell", "Right", "Punchline", "Follow", "Seconds", "Listen", "In", "Down", "Track", "Defend", "Walk",
	"Lost", "Home", "Both", "Riddle", "Riddles", "Find", "Take", "Rolls", "Roll", "Cans", "Coins", "The", "Wave", "Waves", "Carry", "Ask", "About",
	"Party", "Shopkeepers", "Garage", "Bring", "Boat", "Rescue", "Shopkeeper", "Back", "Building", "Buildings", "Then", "Key", "Full",
	"Stories", "Use", "Your", "Newest", "Times", "Another", "Against", "Oily", "Footprints", "Oil",
	"Tougher", "Set", "From", "Night", "What", "They", "Saw", "Fragile", "Before", "Named", "Two",
	"Multi-Department", "Three-Department", "Four-Department", "Five-Department",
]
const _DONE_WORD: Dictionary = {
	"recover": "recovered", "fish": "recovered", "hit": "landed", "aim": "landed", "damage": "damage", "win": "won",
	"heal": "healed", "combo": "done", "visit": "visited", "catch": "caught", "beans": "earned", "trolley": "done",
	"race": "finished", "golf": "finished",
	"joke": "heard", "treat": "found", "quiz": "told", "follow": "seconds", "listen": "heard", "guard": "found", "hold": "saved", "escort": "home",
	"boat": "sailed", "gags": "delivered", "use": "used",
}
## About how many Cogs' worth of work one step is. Jellybeans are paid by it.
const _WORK: Dictionary = {
	"hit": 0.35, "aim": 0.35, "damage": 0.06, "win": 1.5, "heal": 0.05, "combo": 0.7, "visit": 0.7, "fish": 0.8,
	"catch": 0.5, "beans": 0.05, "trolley": 1.0, "building": 8.0,
	"joke": 0.4, "treat": 0.3, "quiz": 0.7, "follow": 0.05, "listen": 0.8, "wanted": 2.0, "guard": 1.4, "hold": 1.0, "escort": 1.5,
	"boat": 1.0, "gags": 0.7, "use": 0.35, "boss": 6.0,
}


static func fill(made: Dictionary, row: Dictionary, choice: Dictionary) -> void:
	if not made.has("parts"):
		_plain(made)
		return
	var parts: Array = made["parts"]
	var first: Dictionary = parts[0]
	var kind := String(first["kind"])
	made["kind"] = _LOOK.get(kind, kind)
	made["done_word"] = String(first.get("word", _DONE_WORD.get(kind, "defeated")))
	# One picture on the poster only when the whole task is about that one thing.
	if (parts.size() == 1 or String(made["mode"]) == "steps") and not bool(first.get("riddle", false)):
		if first.get("cog", "") is String and String(first.get("cog", "")) != "":
			made["cog"] = first["cog"]
		if kind == "boss":
			made["cog"] = String(_BOSSES.of(String(first["boss"]))["boss"]["outfit"])
		if String(first.get("dept", "")).length() == 1:
			made["dept"] = first["dept"]
	if bool(first.get("riddle", false)):
		_riddle(made, parts)
	if made["kind"] == "recover":
		_holder(made, first, kind)
	if not made.has("headline"):
		made["headline"] = _HEADLINE.get(kind, "WANTED")
	if not made.has("caption"):
		var said := _caption(made, row, choice)
		made["caption"] = said.left(1) + said.substr(1).replace(" A ", " a ").replace(" An ", " an ")
	if kind == "boss" and not made.has("where"):
		var home := _BOSSES.of(String(first["boss"]))
		made["where"] = "%s\n%s" % [home["title"], home["street"]]
	if not made.has("where"):
		made["where"] = place_words(parts, choice)
	var caption := String(made["caption"])
	made["title"] = caption if _is_deed(made) else ("Recover " if made["kind"] == "recover" else "Defeat ") + caption
	if not made.has("speech"):
		made["speech"] = "I need to %s." % spoken(made)


## A riddle never says which Cog it means. The poster and the speech bubble only give the hint.
static func _riddle(made: Dictionary, parts: Array) -> void:
	var hints: PackedStringArray = []
	for part: Dictionary in parts:
		hints.append(String((_JOKES.riddle(String(part["cog"])))["hint"]))
	var both := parts.size() > 1
	_put(made, {"headline": "WHO IS IT?", "caption": "Both Cogs in the Riddles" if both else "The Cog in the Riddle", "where": "\n".join(hints)})
	made["speech"] = "I need to work out %s!" % ("two riddles" if both else "a riddle")
	var said: PackedStringArray = []
	for part: Dictionary in parts:
		said.append(String((_JOKES.riddle(String(part["cog"])))["riddle"]))
	made["lines"] = Array(made.get("lines", [])) + Array(said)
	made["busy"] = Array(said)


## Who has the item, for the right side of the poster.
static func _holder(made: Dictionary, part: Dictionary, kind: String) -> void:
	var codes := _ODDS.codes_of(part)
	var dept := String(part.get("dept", ""))
	made["holder"] = "any"
	made["holder_name"] = plural(_thing(part)) if kind != "fish" else ""
	if kind == "treat":
		made["holder_name"] = ""
	if kind in ["fish", "treat"]:
		made["holder"] = "fish"
	elif codes.size() == 1:
		made["holder"] = codes[0]
		made["holder_type"] = "type"
	elif dept.length() == 1:
		made["holder"] = dept
		made["holder_type"] = "track"
	if made["holder_name"] == "Cogs":
		made["holder_name"] = "The Cogs"


static func _plain(made: Dictionary) -> void:
	if made["kind"] == "track":
		_put(made, {"headline": "GAG TRAINING", "caption": "Choose a gag track", "where": "", "speech": "I need to choose a gag track."})
		return
	var who := String(ToonTasks.npc_name(int(made["npc"])))
	_put(made, {"headline": "VISIT", "caption": who, "where": "", "speech": "I need to see %s." % who})


## The task in the middle of a sentence: "defeat 4 Cogs on Silly Street".
static func spoken(made: Dictionary) -> String:
	var words: PackedStringArray = String(made["title"]).split(" ")
	for index in words.size():
		if words[index].trim_suffix(",") in _PLAIN_WORDS or index == 0:
			words[index] = words[index].left(1).to_lower() + words[index].substr(1)
	var said := " ".join(words).replace("each Street", "each street")
	var where := String(made["where"])
	if not where.contains("\n") and (where.begins_with("On ") or where.begins_with("In ")) and not made["kind"] in ["phone", "trolley"]:
		said += " " + where.left(1).to_lower() + where.substr(1)
	return said


static func _put(made: Dictionary, words: Dictionary) -> void:
	for key: String in words:
		if not made.has(key):
			made[key] = words[key]


## Whether the caption says what to do by itself, such as "Win 2 Battles".
static func _is_deed(made: Dictionary) -> bool:
	for word: String in ["Bring ", "Take ", "Rescue ", "Repeat ", "Carry ", "Ask ", "Cheer ", "Hear ", "Pick ", "Tell ", "Follow ", "Listen ", "Track ", "Find ", "Defend ", "Walk ", "Hit ", "Do ", "Land ", "Win ", "Finish ", "Defeat ", "Catch ", "Visit ", "Heal ", "Earn ", "Ride ", "Get ", "Use ", "Call "]:
		if String(made["caption"]).begins_with(word):
			return true
	return false


static func _caption(made: Dictionary, row: Dictionary, choice: Dictionary) -> String:
	var parts: Array = made["parts"]
	var first: Dictionary = parts[0]
	if parts.size() == 1:
		var one := part_words(first)
		if made.has("within"):
			one += " in %d Minutes" % roundi(float(made["within"]) / 60.0)
		return one
	if String(made["mode"]) == "cover":
		return "%s, with One from Each Department" % part_words(first)
	if (choice["zones"] as Array).size() > 1:
		return "%s on Each Street" % part_words(first)
	if row.has("per_dept"):
		var any := first.duplicate()
		any.erase("dept")
		return "%s from Each Department" % part_words(any)
	var said: PackedStringArray = []
	for part: Dictionary in parts:
		said.append(part_words(part))
	var between := " or " if String(made["mode"]) == "either" else ", then " if String(made["mode"]) == "steps" else " and "
	if said.size() == 2:
		return said[0] + between + said[1]
	return ", ".join(said.slice(0, -1)) + "," + between.trim_prefix(",") + said[-1]


## One part, the way the poster says it: "4 Sellbots", or "Win 2 Battles Using Only Squirt".
static func part_words(part: Dictionary) -> String:
	var goal := int(part["goal"])
	match String(part["kind"]):
		"joke":
			return "Hear %d Knock-Knock Jokes" % goal
		"treat":
			return "Pick Up %s" % _count(goal, String(part.get("item", "Treat")))
		"quiz":
			return "Tell %s the Right Punchline" % ToonTasks.npc_name(int(part.get("npc", 0)))
		"follow":
			return "Follow %s for %d Seconds" % [_count(1, _thing(part)), goal]
		"listen":
			return "Listen In on %s" % _count(goal, _thing(part))
		"boss":
			return "Defeat %s" % String(_BOSSES.of(String(part["boss"]))["boss"]["name"])
		"wanted":
			return "Track Down %s" % String(part["called"])
		"guard":
			return "Find %s" % _count(goal, String(part.get("item", "Clue")))
		"hold":
			return "Defend %s" % shop_name(int(part.get("npc", 0)))
		"escort":
			return "Walk a Lost Toon Home"
		"recover", "fish":
			return _count(goal, String(part.get("item", "Item")))
		"hit":
			return _hit_words(part, goal)
		"damage":
			return "Do %d %sDamage to Cogs" % [goal, _track_words(part)]
		"aim":
			return "Land %d Gags in a Row" % goal
		"use":
			return "Use %s %d Times" % ["Your Newest Gag Track" if part.has("newest") else "a Gag", goal]
		"win":
			return _win_words(part, goal)
		"heal":
			return "Heal Other Toons by %d" % goal
		"combo":
			return "Use the Same Gag Track Twice in a Row" if goal == 1 else "Repeat a Gag Track %d Times" % goal
		"visit":
			return "Visit %s" % ToonTasks.npc_name(int(part.get("npc", 0)))
		"catch":
			if part.has("fish"):
				return "Catch %s" % _count(goal, _fish_name(part["fish"]))
			return "Catch %d Fish" % goal
		"boat":
			return "Ride Donald's Boat"
		"gags":
			return "Bring %s %d %sGags" % [ToonTasks.npc_name(int(part.get("npc", 0))), int(part.get("bring", 1)), _track_words(part)]
		"beans":
			return "Earn %d Trolley Jellybeans" % goal
		"trolley":
			return "Ride the Trolley" if goal == 1 else "Ride the Trolley %d Times" % goal
		"phone":
			return "Call Clarabelle"
		"building":
			return "Take Back %s" % _building_words(part, goal)
	return _cog_words(part, goal)


## "2 Sellbot Buildings", "A Multi-Department Building with Lawbots", or
## "A Sellbot and Cashbot Building with Three or More Stories".
static func _building_words(part: Dictionary, goal: int) -> String:
	var mixed := int(part.get("mixed", 0))
	var names: PackedStringArray = []
	for letter in String(part.get("dept", "")):
		names.append(String(_DEPTS[letter]))
	var thing := _thing({"dept": part.get("dept", "")})
	var has: PackedStringArray = []
	if bool(part.get("together", false)) and names.size() > 1:
		thing = " and ".join(names) if names.size() == 2 else ", ".join(names.slice(0, -1)) + " and " + names[-1]
	elif mixed > 1:
		thing = "Multi-Department" if mixed == 2 else "%s-Department" % _SMALL[mini(mixed, _SMALL.size() - 1)]
		if not names.is_empty():
			has.append("s or ".join(names) + "s")
	if int(part.get("floors", 1)) > 1:
		has.append("%s or More Stories" % _SMALL[mini(int(part["floors"]), _SMALL.size() - 1)])
	return _count(goal, thing + " Building") + ("" if has.is_empty() else " with " + " and ".join(has))


static func _fish_name(fish: Array) -> String:
	return String((load("res://scenes/fishing/fish_tank.gd") as GDScript).call("species_name", int(fish[0]), int(fish[1])))


static func _cog_words(part: Dictionary, goal: int) -> String:
	var thing := _thing(part)
	if String(part["kind"]) == "skelecog":
		thing = "Skelecog"
	elif String(part["kind"]) == "revive":
		thing = "Version 2.0 Cog"
	var said := _count(goal, thing)
	if part.has("clean"):
		return "Defeat %s Without Getting Hit" % said
	if String(part.get("breaks", "")) == "hurt":
		return "Defeat %s in a Row Without Getting Hit" % said
	if part.has("rounds"):
		return "Defeat %s on the First Turn" % said if int(part["rounds"]) == 1 else "Defeat %s in %d Turns or Fewer" % [said, int(part["rounds"])]
	if part.has("finish"):
		return "Finish Off %s with %s" % [said, TRACKS[int((part["finish"] as Array)[0])]]
	if part.has("only"):
		return "Defeat %s Using Only %s" % [said, TRACKS[int(part["only"])]]
	return said


static func _hit_words(part: Dictionary, goal: int) -> String:
	var target := _count(1, _thing(part)) if part.has("cog") or part.has("dept") else "Cogs"
	if part.has("then"):
		return "Hit a Cog with %s, then %s" % [TRACKS[int(part["then"])], TRACKS[int((part["tracks"] as Array)[0])]]
	if part.has("damage"):
		return "Hit %s for %d+ Damage" % ["a Cog" if goal == 1 else "Cogs %d Times" % goal, int(part["damage"])]
	return "Hit %s with %s" % [target, _count(goal, _track_words(part) + "Gag")]


static func _win_words(part: Dictionary, goal: int) -> String:
	var said := "Win a Battle" if goal == 1 else "Win %d Battles" % goal
	if part.has("only"):
		said += " Using Only %s" % TRACKS[int(part["only"])]
	if part.has("single"):
		said += " with One Gag Track" + (" Each" if goal > 1 else "")
	if part.has("variety"):
		said += " Using %s Gag Tracks" % _SMALL[mini(int(part["variety"]), _SMALL.size() - 1)] + (" Each" if goal > 1 else "")
	if part.has("uses"):
		var names: PackedStringArray = []
		for track: Variant in part["uses"]:
			names.append(TRACKS[int(track)])
		said += " Using %s" % " and ".join(names)
	if part.has("rounds"):
		said += " in %d Turns or Fewer" % int(part["rounds"])
	if part.has("lose"):
		said += ", Losing %d Laff or Less" % int(part["lose"])
	if part.has("cogs"):
		said += " Against %s or More Cogs" % _SMALL[mini(int(part["cogs"]), _SMALL.size() - 1)]
	if part.has("with"):
		said += " Against %s and Another Department" % _count(1, String(_DEPTS[part["with"]]))
	elif part.has("depts"):
		said += " Against %s Departments" % _SMALL[mini(int(part["depts"]), _SMALL.size() - 1)]
	if int(part.get("party", 1)) > 1:
		said += " with Another Toon"
	if part.has("breaks") and goal > 1:
		said += " in a Row"
	return said


## What Professor Pete says about each gag track, when he can't know ahead of time which two
## he will be offering.
const TRACK_TALK: Array[String] = [
	"Toon-up makes your friends laugh, and that gives them their Laff back.",
	"Trap leaves a surprise in front of a Cog. Lure the Cog, and it walks right into it.",
	"Lure makes Cogs walk up to you, and then they cannot attack.",
	"Sound is so loud that it hits every Cog at once.",
	"Throw is all about pies. You know this one already!",
	"Squirt is all about water. You know this one already!",
	"Drop is for dropping heavy things on Cogs.",
]


static func _track_words(part: Dictionary) -> String:
	var tracks: Array = part.get("tracks", [])
	return "" if tracks.size() != 1 else TRACKS[int(tracks[0])] + " "


## The sort of Cog, for one of them: "Level 2+ Sellbot".
static func _thing(part: Dictionary) -> String:
	var codes := _ODDS.codes_of(part)
	var dept := String(part.get("dept", ""))
	var said := "Cog"
	if not codes.is_empty():
		var names: PackedStringArray = []
		for code: String in codes:
			names.append(_ODDS.cog_name(code))
		said = names[0] if names.size() == 1 else ", ".join(names.slice(0, -1)) + " or " + names[-1]
	elif dept.length() == 1:
		said = String(_DEPTS[dept])
	elif dept.length() > 1:
		var names: PackedStringArray = []
		for letter in dept:
			names.append(String(_DEPTS[letter]))
		said = " or ".join(names)
	if part.has("level") and part.has("top") and int(part["level"]) == int(part["top"]):
		return "Level %d %s" % [int(part["level"]), said]
	return "Level %d+ %s" % [int(part["level"]), said] if part.has("level") else said


static func _count(goal: int, thing: String) -> String:
	if goal != 1:
		return "%d %s" % [goal, plural(thing)]
	if thing.begins_with("The ") or thing.contains("'s ") or (thing.ends_with("s") and not thing.contains(" of ")) or thing.begins_with("Mr."):
		return thing
	return ("An " if "AEIOU".contains(thing.left(1)) else "A ") + thing


static func plural(thing: String) -> String:
	if thing.contains(" or "):
		var names: PackedStringArray = []
		for name: String in thing.replace(", ", " or ").split(" or "):
			names.append(plural(name))
		return " or ".join(names) if names.size() == 2 else ", ".join(names.slice(0, -1)) + " or " + names[-1]
	# A Bottle of Un-Glue is Bottles of Un-Glue.
	var cut := thing.find(" of ")
	if cut > 0:
		return plural(thing.left(cut)) + thing.substr(cut)
	if thing.ends_with("man"):
		return thing.trim_suffix("man") + "men"
	if thing.ends_with("y") and not "aeiou".contains(thing.substr(thing.length() - 2, 1)):
		return thing.trim_suffix("y") + "ies"
	if thing.ends_with("ch") or (thing.ends_with("sh") and not thing.ends_with("Fish")):
		return thing + "es"
	return thing if thing.ends_with("s") else thing + "s"


static func street_name(zone: int) -> String:
	return String(_TITLES._HOOD.get(zone, "") if posmod(zone, 1000) == 0 else _TITLES._PLACE.get(zone, ""))


static func place_words(parts: Array, choice: Dictionary) -> String:
	var zones: Dictionary = {}
	for part: Dictionary in parts:
		if String(part["kind"]) in ["visit", "quiz", "gags"]:
			continue
		zones[int(part["zone"])] = true
	if zones.size() != 1:
		var names: PackedStringArray = []
		for zone: int in choice["zones"]:
			names.append(street_name(zone))
		if names.size() == 2:
			return " and ".join(names)
		if names.size() == 3 and int(choice["zones"][0]) - posmod(int(choice["zones"][0]), 1000) != int(choice["zones"][2]) - posmod(int(choice["zones"][2]), 1000):
			return "%s, %s\nand %s" % [names[0], names[1], names[2]]
		var some := int(zones.keys()[0]) if not zones.is_empty() else 0
		return "" if some == 0 or names.is_empty() else "In " + street_name(some - posmod(some, 1000))
	var zone := int(zones.keys()[0])
	if String((parts[0] as Dictionary)["kind"]) in ["trolley", "beans"]:
		return "In any playground"
	if zone == 0:
		return "Anywhere"
	return ("In %s" if posmod(zone, 1000) == 0 else "On %s") % street_name(zone)


## What is left of each part, for a task with more than one: "Sellbots 1/2, Cashbots 0/2".
static func checklist(info: Dictionary, counts: Array) -> String:
	var parts: Array = info["parts"]
	if parts.size() < 2:
		return ""
	var streets: Dictionary = {}
	var npcs := true
	for part: Dictionary in parts:
		streets[int(part["zone"])] = true
		npcs = npcs and String(part["kind"]) in ["visit", "quiz", "gags"]
	var said: PackedStringArray = []
	for index in parts.size():
		var part: Dictionary = parts[index]
		var name := _thing(part)
		if bool(part.get("riddle", false)):
			name = "Riddle %d" % (index + 1)
		elif npcs:
			name = ToonTasks.npc_name(int(part.get("npc", 0)))
		elif streets.size() == parts.size():
			name = street_name(int(part["zone"]))
		elif String(info["mode"]) == "cover" and index == 0:
			name = "Cogs"
		elif part.has("finish"):
			name = TRACKS[int((part["finish"] as Array)[0])]
		elif part.has("tracks"):
			name = _track_words(part).strip_edges()
		elif part.has("item") and String(part.get("dept", "")) == "":
			name = String(part["item"])
		elif int(part["goal"]) > 1:
			name = plural(name)
		said.append("%s %d/%d" % [name, mini(floori(float(counts[index]) + 0.0001), int(part["goal"])), int(part["goal"])])
	if said.size() < 3:
		return ", ".join(said)
	var half := ceili(said.size() / 2.0)
	return ", ".join(said.slice(0, half)) + "\n" + ", ".join(said.slice(half))


## One short line for the small cards and the bar on the screen: what is next, or where.
static func brief(info: Dictionary, counts: Array) -> String:
	var parts: Array = info["parts"]
	var list := checklist(info, counts).replace("\n", ", ").split(", ", false)
	if list.size() == parts.size() and String(info["mode"]) != "either":
		for index in parts.size():
			if String(info["mode"]) == "cover" and index == 0:
				continue
			if float(counts[index]) + 0.0001 < float(parts[index]["goal"]):
				return "Next: " + list[index]
		return list[0]
	var where := String(info["where"])
	if not where.contains("\n"):
		return where
	var zone := int((parts[0] as Dictionary)["zone"])
	return ("In %s" if posmod(zone, 1000) == 0 else "On %s") % street_name(zone)


## About how many Cogs the whole task is, for the jellybeans it pays.
static func worth(info: Dictionary) -> float:
	var sum := 0.0
	var most := 0.0
	for index in (info["parts"] as Array).size():
		var part: Dictionary = info["parts"][index]
		var kind := String(part["kind"])
		var each := float(_WORK.get(kind, 1.0))
		if part.has("chance"):
			each *= 100.0 / maxf(float(part["chance"]), 5.0)
		if part.has("dept") or part.has("cog"):
			each *= 1.2
		if int(part.get("mixed", 0)) > 1:
			each *= 1.5
		each *= 1.0 + 0.2 * float(maxi(int(part.get("level", 1)) - 1, 0))
		if part.has("clean") or part.has("only") or part.has("rounds") or part.has("lose") or part.has("cogs") or part.has("finish") or part.has("variety") or String(part.get("breaks", "")) == "hurt":
			each *= 1.4
		var whole := each * float(part["goal"])
		sum += whole
		most = maxf(most, whole)
	return most if String(info["mode"]) in ["either", "cover"] else sum


## The shop a Toon has to defend: "the Toontown Post Office".
static func shop_name(npc_id: int) -> String:
	var tasks := ToonTasks.live()
	var where := String((tasks._npc_row(npc_id) if tasks != null else {}).get("where", "")).get_slice("\n", 0)
	return where if where != "" else "the Shop"


## What a shopkeeper says when a Toon comes back for a new one.
static func again(part: Dictionary, wrong: String) -> String:
	var item := String(part.get("item", "package")).to_lower()
	if wrong == "fragile":
		return "It broke? Don't worry, I have another. Here is a new %s. Stay away from the Cogs!" % item
	return "It took too long? No problem. Here is a fresh %s. Hurry!" % item


static func back_for(_part: Dictionary, giver: int) -> String:
	var who := "Toon HQ" if giver == 0 else ToonTasks.npc_name(giver)
	return "Get a new one from %s" % who


## The message on the screen when something is spoiled.
static func spoiled(part: Dictionary) -> String:
	var item := String(part.get("item", "package")).to_lower()
	var giver := int(part.get("giver", 0))
	return "Your %s %s! %s has a new one for you." % [item, String(part.get("lost", "is ruined")), "Toon HQ" if giver == 0 else ToonTasks.npc_name(giver)]
