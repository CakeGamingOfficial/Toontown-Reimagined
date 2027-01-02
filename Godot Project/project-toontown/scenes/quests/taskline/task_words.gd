extends RefCounted

## The words on a taskline ToonTask. They are worked out from what the task asks for, so a
## new task reads right by itself. A task can still bring its own.

const _PARTS := preload("res://scenes/quests/taskline/task_parts.gd")
const _ODDS := preload("res://scenes/quests/taskline/street_odds.gd")
const _JOKES := preload("res://scenes/quests/taskline/task_jokes.gd")
const _BOSSES := preload("res://scenes/buildings/boss_places.gd")
const _TITLES := preload("res://scenes/places/zone_title.gd")
const TRACKS: Array[String] = ["Toon-up", "Trap", "Lure", "Sound", "Throw", "Squirt", "Drop"]
const _DEPTS: Dictionary = {"s": "Sellbot", "m": "Cashbot", "l": "Lawbot", "c": "Bossbot", "p": "Protobot"}
## Facilities, big bosses and activities: the words for one, and for more than one.
const _CLEARS: Dictionary = {
	"factory": ["Clear a Sellbot Factory", "Clear %d Sellbot Factories"], "foreman": ["Defeat a Factory Foreman", "Defeat %d Factory Foremen"],
	"mint": ["Clear a Cashbot Mint", "Clear %d Cashbot Mints"], "supervisor": ["Defeat a Mint Supervisor", "Defeat %d Mint Supervisors"],
	"office": ["Clear a Lawbot Office", "Clear %d Lawbot Offices"], "course": ["Clear a Cog Golf Course", "Clear %d Cog Golf Courses"],
	"hall": ["Clear a Protobot Lab", "Clear %d Protobot Labs"],
	"vp": ["Defeat the V.P.", "Defeat the V.P. %d Times"], "cfo": ["Defeat the C.F.O.", "Defeat the C.F.O. %d Times"],
	"cj": ["Defeat the Chief Justice", "Defeat the Chief Justice %d Times"], "ceo": ["Defeat the C.E.O.", "Defeat the C.E.O. %d Times"],
	"crd": ["Defeat the C.R.D.", "Defeat the C.R.D. %d Times"],
	"miniboss": ["Defeat a Mini-Boss", "Defeat %d Mini-Bosses"], "megaboss": ["Defeat a Mega-Boss", "Defeat %d Mega-Bosses"],
	"race": ["Finish a Kart Race", "Finish %d Kart Races"], "golf": ["Finish a Round of MiniGolf", "Finish %d Rounds of MiniGolf"],
	"plant": ["Plant Something in Your Garden", "Plant %d Things in Your Garden"], "water": ["Water a Garden Plant", "Water Garden Plants %d Times"],
	"flower": ["Pick a Flower", "Pick %d Flowers"], "trick": ["Do a Doodle Trick", "Do %d Doodle Tricks"],
	"doodle": ["Care for Your Doodle", "Care for Your Doodle %d Times"], "mazeflower": ["Ride the Maze Flower", "Ride the Maze Flower %d Times"],
	"geyser": ["Ride the Geyser", "Ride the Geyser %d Times"],
}
## Where a task wants its Cogs beaten, when any building of that sort will do.
const _INSIDE: Dictionary = {
	"building": "Cog Buildings", "mixed": "Multi-Department Buildings", "field": "Field Offices", "factory": "Sellbot Factories",
	"mint": "Cashbot Mints", "office": "Lawbot Offices", "course": "Cog Golf Courses", "hall": "Protobot Labs", "facility": "Cog Facilities",
}
## Every Cog facility by its place number, and the names of what a suit has to earn.
const FACILITIES: Dictionary = {
	11500: "Oil Factory", 11600: "Gear Factory", 11700: "Wire Factory", 11800: "Body Factory",
	12500: "Coin Mint", 12600: "Dollar Mint", 12700: "Bullion Mint", 12800: "Gemstone Mint",
	13300: "A Office", 13400: "B Office", 13500: "C Office", 13600: "D Office",
	10500: "Front Two", 10600: "Middle Four", 10700: "Back Eight", 10800: "Side Six",
	14600: "Concept Lab", 14200: "Blueprint Hall", 14300: "Prototype Works", 14400: "Test Chamber",
}
## One of them, when a task leaves the choice to the Toon.
const _FACILITY_KIND: Dictionary = {"factory": "Factory", "mint": "Mint", "office": "Office", "course": "Golf Course", "hall": "Protobot Lab"}
## The three labs are too long for one line on a small card.
const _SHORT: Dictionary = {14400: "Any lab but the Concept Lab"}
const _MONEY: Dictionary = {"c": "Stock Options", "l": "Jury Notices", "m": "Cogbucks", "s": "Merits", "p": "Schematics"}
const _SMALL: Array[String] = ["No", "One", "Two", "Three", "Four", "Five", "Six"]
## What the poster shows for each kind that has no picture of its own.
const _LOOK: Dictionary = {"hit": "cog", "damage": "cog", "aim": "cog", "win": "cog", "heal": "cog", "combo": "cog", "fish": "recover", "beans": "trolley",
	"treat": "recover", "guard": "recover", "quiz": "visit", "gags": "visit", "follow": "cog", "listen": "cog", "wanted": "cog", "hold": "cog", "use": "cog", "boss": "cog",
	"find": "recover", "suit": "cogpart", "merits": "cogpart"}
const _HEADLINE: Dictionary = {
	"recover": "RECOVER", "fish": "FISHING", "visit": "VISIT", "hit": "BATTLE", "damage": "BATTLE", "aim": "BATTLE", "win": "BATTLE",
	"heal": "BATTLE", "combo": "BATTLE", "use": "BATTLE", "exp": "BATTLE", "trolley": "TROLLEY", "beans": "TROLLEY", "phone": "CLARABELLE", "catch": "FISHING",
	"joke": "KNOCK, KNOCK", "treat": "TREAT HUNT", "quiz": "PUNCHLINE", "follow": "FOLLOW", "listen": "LISTEN IN", "guard": "FIND",
	"hold": "DEFEND", "escort": "LOST TOON", "boat": "ALL ABOARD", "reach": "EXPLORE", "fort": "WANTED", "open": "EXPLORE", "gags": "DELIVER", "building": "WANTED",
	"race": "RACING", "golf": "MINIGOLF", "plant": "GARDENING", "water": "GARDENING", "flower": "GARDENING",
	"find": "FIND", "suit": "COG SUIT", "merits": "COG SUIT", "factory": "FACILITY", "mint": "FACILITY", "office": "FACILITY", "course": "FACILITY", "hall": "FACILITY",
	"trick": "DOODLE", "doodle": "DOODLE", "mazeflower": "GOING UP", "geyser": "SPLASH",
}
## The kinds whose words are only the Cogs to beat, and need "Defeat" in front.
const _BEATEN: Array[String] = ["cog", "skelecog", "revive", "v3", "laser", "waiter"]
## What a step is called on the list of what is left, for the ones that aren't just Cogs to beat.
const _STEP_NAME: Dictionary = {
	"listen": "Listen In", "follow": "Follow", "win": "Battles Won", "joke": "Jokes", "trolley": "Trolley Rides", "beans": "Jellybeans",
	"trick": "Tricks", "race": "Races", "golf": "MiniGolf", "damage": "Damage", "heal": "Healing", "aim": "Gags in a Row", "combo": "Repeats",
	"catch": "Fish", "escort": "Walk Home", "phone": "Clarabelle", "boat": "Boat Rides", "building": "Buildings",
}
## One short line on how a task is done, for everyone who skipped what the shopkeeper said.
const _HOW: Dictionary = {
	"recover": "Beat them until one drops it", "follow": "Stay in its ring, but don't touch it", "listen": "Stay in its ring, but don't touch it",
	"escort": "Find them, then lead the way", "guard": "Each one has a Cog guarding it", "wanted": "Look for that name over a Cog",
	"hold": "Touch the Cog at the door to start", "treat": "Walk into them to pick them up", "quiz": "Pick the right end to their joke",
	"gags": "Have the gags with you",
}
## Words that are only capitals on a poster. Everything else is a name.
const _PLAIN_WORDS: Array[String] = [
	"A", "An", "Each", "Win", "Battle", "Battles", "Using", "Only", "Turn", "Turns", "Fewer", "More", "Gag", "Gags", "Row", "Damage",
	"Finish", "Off", "Defeat", "Without", "Getting", "Hit", "First", "Department", "Departments", "Catch", "Fish", "Land", "Earn",
	"Jellybeans", "Ride", "Minutes", "One", "Two", "Three", "Five", "Losing", "Less", "Piece", "Pieces", "Page", "Pages", "Get", "Visit", "Do",
	"Different", "Parts", "Password", "Against", "Twice", "Same", "Track", "Tracks", "Heal", "Other", "Call", "Use", "Repeat", "Times", "Bag", "Bags",
	"Bottle", "Bottles", "Pair", "Half", "Halves", "Can", "Recover", "Item", "Trickier", "Rarer",
	"Hear", "Pick", "Up", "Any", "Pond", "Tell", "Right", "Punchline", "Follow", "Seconds", "Listen", "In", "Down", "Track", "Defend", "Walk",
	"Lost", "Home", "Both", "Riddle", "Riddles", "Find", "Take", "Rolls", "Roll", "Cans", "Coins", "The", "Wave", "Waves", "Carry", "Ask", "About",
	"Party", "Shopkeepers", "Garage", "Bring", "Boat", "Rescue", "Shopkeeper", "Back", "Building", "Buildings", "Then", "Key", "Full",
	"Stories", "Use", "Your", "Newest", "Times", "Another", "Against", "Oily", "Footprints", "Oil",
	"Tougher", "Set", "From", "Night", "What", "They", "Saw", "Fragile", "Before", "Named", "Two",
	"Clear", "During", "Invasion", "Gain", "Any", "Mini-Boss", "Mini-Bosses", "Mega-Boss", "Mega-Bosses",
	"Kart", "Race", "Races", "Round", "Rounds", "Plant", "Plants", "Something",
	"Things", "Star", "Stars", "Garden", "Water", "Flower", "Flowers", "Trick", "Tricks", "Care", "Maze", "Geyser", "Facilities",
	"Multi-Department",
	"Wet", "Going", "Sad", "Tough", "Switch", "Enough", "Suit", "Toons", "Stolen",
]
const DONE_WORD: Dictionary = {
	"recover": "recovered", "fish": "fished up", "hit": "landed", "aim": "landed", "damage": "damage", "win": "won",
	"heal": "healed", "combo": "done", "visit": "visited", "catch": "caught", "beans": "earned", "trolley": "done",
	"race": "finished", "golf": "finished", "plant": "planted", "water": "done", "flower": "picked",
	"trick": "done", "doodle": "done", "mazeflower": "ridden", "geyser": "ridden",
	"joke": "heard", "treat": "found", "quiz": "told", "follow": "seconds", "listen": "heard", "guard": "found", "hold": "saved", "escort": "home",
	"boat": "sailed", "reach": "reached", "fort": "defeated", "open": "opened", "gags": "delivered", "use": "used", "exp": "earned",
	"find": "found", "suit": "done", "merits": "earned",
	"factory": "cleared", "mint": "cleared", "office": "cleared", "course": "cleared", "hall": "cleared",
}
## About how many Cogs' worth of work one step is. Jellybeans are paid by it.
const _WORK: Dictionary = {
	"hit": 0.35, "aim": 0.35, "damage": 0.06, "win": 1.5, "heal": 0.05, "combo": 0.7, "visit": 0.7, "fish": 0.8,
	"catch": 0.5, "beans": 0.05, "trolley": 1.0, "building": 8.0,
	"joke": 0.4, "treat": 0.3, "quiz": 0.7, "follow": 0.05, "listen": 0.8, "wanted": 2.0, "guard": 1.4, "hold": 1.0, "escort": 1.5,
	"boat": 1.0, "reach": 1.0, "fort": 30.0, "open": 1.0, "gags": 0.7, "use": 0.35, "boss": 6.0,
	"v3": 3.0, "laser": 1.5, "waiter": 1.5,
	"factory": 20.0, "foreman": 20.0, "mint": 18.0, "supervisor": 18.0, "office": 22.0, "course": 26.0, "hall": 26.0, "field": 12.0,
	"vp": 45.0, "cfo": 45.0, "cj": 55.0, "ceo": 60.0, "crd": 60.0, "miniboss": 15.0, "megaboss": 50.0,
	"exp": 0.15, "find": 1.0, "suit": 10.0, "merits": 20.0,
	"race": 3.0, "golf": 8.0, "plant": 1.0, "water": 0.3, "flower": 1.0, "trick": 0.5, "doodle": 0.3, "mazeflower": 1.0, "geyser": 1.0,
}


static func fill(made: Dictionary, row: Dictionary, choice: Dictionary) -> void:
	if not made.has("parts"):
		_plain(made)
		return
	var parts: Array = made["parts"]
	var first: Dictionary = parts[0]
	var kind := String(first["kind"])
	made["kind"] = _LOOK.get(kind, kind)
	# The picture is the first gag of the track, when there is only one.
	if kind == "use" and not first.has("newest"):
		made["kind"] = kind
	if kind in ["exp", "use"] and (first.get("tracks", []) as Array).size() == 1:
		made["gag_track"] = int(first["tracks"][0])
	made["done_word"] = String(first.get("word", DONE_WORD.get(kind, "defeated")))
	# One picture on the poster only when the whole task is about that one thing.
	if (parts.size() == 1 or String(made["mode"]) == "steps") and not bool(first.get("riddle", false)):
		if first.get("cog", "") is String and String(first.get("cog", "")) != "":
			made["cog"] = first["cog"]
		if kind == "boss":
			_boss_look(made, String(first["boss"]))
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
		made["where"] = "%s\n%s" % [home["title"], home["street"]] if not home.is_empty() else "In the " + String(CogGallery.mini_boss(String(first["boss"])).get("place", "Cog HQs"))
	if not made.has("where"):
		made["where"] = place_words(parts, choice)
	var caption := String(made["caption"])
	var inner := caption.left(1).to_lower() + caption.substr(1) if caption.begins_with("A ") or caption.begins_with("An ") else caption
	if String(made["where"]) == "In the playground" and int(first["zone"]) != 0:
		made["where"] = "In the %s playground" % street_name(int(first["zone"]) - posmod(int(first["zone"]), 1000))
	made["title"] = caption if _is_deed(made) or not (made["kind"] == "recover" or kind in _BEATEN) else ("Recover " if made["kind"] == "recover" else "Defeat ") + inner
	if not made.has("speech"):
		made["speech"] = "I need to %s." % spoken(made).replace(" your ", " my ")
	# The kind of building goes on the line for the place, where there is room for it.
	var tail := " in " + String(_INSIDE.get(first.get("inside", ""), "?"))
	if parts.size() == 1 and String(made["where"]) == "Anywhere" and caption.ends_with(tail):
		made["caption"] = caption.trim_suffix(tail)
		made["where"] = "In" + tail.substr(3)
	if kind == "fish":
		made["pond"] = true
	# "4 Cogs" is only clear to somebody who read what the shopkeeper said.
	if String(made["title"]).begins_with("Defeat ") and not String(made["caption"]).begins_with("Defeat "):
		var short := String(made["caption"])
		made["caption"] = "Defeat " + (short.left(1).to_lower() + short.substr(1) if short.begins_with("A ") or short.begins_with("An ") else short)


## The head on the poster. The boss of a facility may be one of several Cogs, so his first
## one stands in, or his department when he has a head nobody else does.
static func _boss_look(made: Dictionary, id: String) -> void:
	var place := _BOSSES.of(id)
	if not place.is_empty():
		made["cog"] = String(place["boss"]["outfit"])
		return
	var about := CogGallery.mini_boss(id)
	made["dept"] = String(about.get("dept", ""))
	var code := String((about.get("codes", [""]) as Array)[0])
	if _ODDS.cog_name(code) != "Cog":
		made["cog"] = code


## A riddle never says which Cog it means. The poster and the speech bubble only give the hint.
static func _riddle(made: Dictionary, parts: Array) -> void:
	var hints: PackedStringArray = []
	for part: Dictionary in parts:
		hints.append(String((_JOKES.riddle(String(part["cog"])))["hint"]))
	var both := parts.size() > 1
	_put(made, {"headline": "WHO IS IT?", "caption": ("All %d Cogs in the Riddles" % hints.size() if hints.size() > 2 else "Both Cogs in the Riddles") if both else "The Cog in the Riddle", "where": "\n".join(hints)})
	made["speech"] = "I need to work out %s!" % ("%s riddles" % _SMALL[mini(hints.size(), 6)].to_lower() if both else "a riddle")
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
	# The title of these does not say which facilities, and the speech does.
	if made.has("speech") and made.has("parts") and (made["parts"][0] as Dictionary).has("zones"):
		return String(made["speech"]).trim_prefix("I need to ").trim_suffix(".")
	var words: PackedStringArray = String(made["title"]).split(" ")
	for index in words.size():
		if words[index].trim_suffix(",") in _PLAIN_WORDS:
			words[index] = words[index].to_lower()
		elif index == 0:
			words[index] = words[index].left(1).to_lower() + words[index].substr(1)
	var said := " ".join(words).replace("each Street", "each street").replace("back Stabber", "Back Stabber").replace("Four or more", "four or more").replace("using Four gag", "using four gag").replace("finish It", "finish it")
	var where := String(made["where"])
	if not where.contains("\n") and (where.begins_with("On ") or where.begins_with("In ")) and not made["kind"] in ["phone", "trolley"]:
		# "Finish the Oil Factory" already says where, and its name keeps its capitals.
		if said.containsn(where.substr(3)):
			said = said.replacen(where.substr(3), where.substr(3))
		else:
			said += " " + where.left(1).to_lower() + where.substr(1)
	return said


static func _put(made: Dictionary, words: Dictionary) -> void:
	for key: String in words:
		if not made.has(key):
			made[key] = words[key]


## Whether the caption says what to do by itself, such as "Win 2 Battles".
static func _is_deed(made: Dictionary) -> bool:
	for word: String in ["Fish ", "Clear ", "Gain ", "Bring ", "Take ", "Rescue ", "Repeat ", "Carry ", "Ask ", "Cheer ", "Hear ", "Pick ", "Tell ", "Follow ", "Listen ", "Track ", "Find ", "Defend ", "Walk ", "Hit ", "Do ", "Land ", "Win ", "Finish ", "Defeat ", "Catch ", "Visit ", "Heal ", "Earn ", "Ride ", "Get ", "Use ", "Call ", "Plant ", "Water ", "Care ", "Play ", "Switch ", "Meet "]:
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
	if String(made["mode"]) == "steps" and FACILITIES.has(int(parts[-1]["zone"])) and _CLEARS.has(String(parts[-1]["kind"])):
		return "%s, then Finish %s" % [part_words(first), "One" if (parts[-1] as Dictionary).has("zones") else "It"]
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
		"find":
			return "%s %s" % ["Switch Off" if String(part.get("look", "")) == "box" else "Find", _count(goal, String(part["item"]))]
		"suit":
			return "Finish Your %s Suit" % _DEPTS[part["dept"]]
		"merits":
			return "Earn Enough %s" % _MONEY[part["dept"]]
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
			var home := _BOSSES.of(String(part["boss"]))
			var called := String(home["boss"]["name"]) if not home.is_empty() else String(CogGallery.mini_boss(String(part["boss"])).get("name", "A Mini-Boss"))
			return "Defeat %s" % _count(goal, called) if goal == 1 or not called.begins_with("The ") else "Defeat %s %d Times" % [called, goal]
		"wanted":
			return "Track Down %s" % String(part["called"])
		"guard":
			return "Find %s" % _count(goal, String(part.get("item", "Clue")))
		"hold":
			return "Defend %s" % shop_name(int(part.get("npc", 0)))
		"escort":
			return "Walk %s Home" % (ToonTasks.npc_name(int(part["who"])) if part.has("who") else "a Lost Toon")
		"fish":
			return "Fish Up %s" % _count(goal, String(part.get("item", "Item")))
		"recover":
			return _count(goal, String(part.get("item", "Item")))
		"hit":
			return _hit_words(part, goal)
		"damage":
			return "Do %d %sDamage to Cogs" % [goal, _track_words(part)]
		"exp":
			return "Gain %d EXP in %s" % [goal, _exp_track(part)]
		"aim":
			return "Land %d Gags in a Row" % goal
		"use":
			if part.has("newest"):
				return "Use Your Newest Gag Track %d Times" % goal
			var gags: PackedStringArray = []
			for called: String in _track_names(part):
				gags.append(called + " Gag")
			return "Use %s" % _count(goal, "Gag" if gags.is_empty() else " or ".join(gags))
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
		"fort":
			return "Defeat a Cog Stronghold" if goal == 1 else "Defeat %d Cog Strongholds" % goal
		"open":
			return "Open the Broom Closet"
		"reach":
			return "Find %s" % street_name(int(part["zone"]))
		"boat":
			return "Ride Donald's Boat" if goal == 1 else "Ride Donald's Boat %d Times" % goal
		"gags":
			return "Bring %s %d %sGags" % [ToonTasks.npc_name(int(part.get("npc", 0))), int(part.get("bring", 1)), _track_words(part)]
		"beans":
			return "Earn %d Trolley Jellybeans" % goal
		"trolley":
			return "Ride the Trolley" if goal == 1 else "Ride the Trolley %d Times" % goal
		"phone":
			return "Call Clarabelle"
		"building":
			return _building_words(part, goal)
		"field":
			return _field_words(part, goal)
	if _CLEARS.has(String(part["kind"])) and FACILITIES.has(int(part.get("zone", 0))):
		return "Finish the %s" % facility_name(part) + (" Without Going Sad" if part.has("upright") else "") + ("" if goal == 1 else " %d Times" % goal)
	if _CLEARS.has(String(part["kind"])):
		return String(_CLEARS[part["kind"]][0]) if goal == 1 else String(_CLEARS[part["kind"]][1]) % goal
	return _cog_words(part, goal)


## "Take Back 2 Sellbot Buildings with Three or More Stories", or
## "Defeat 3 Cog Buildings with 2+ Departments".
static func _building_words(part: Dictionary, goal: int) -> String:
	var fewest := _PARTS.least_depts(part)
	var has: PackedStringArray = []
	if fewest > 1:
		has.append(_PARTS.at_the_top("%d+ Departments" % fewest))
	if int(part.get("floors", 1)) > 1:
		has.append("%s or More Stories" % _SMALL[mini(int(part["floors"]), _SMALL.size() - 1)])
	return ("Defeat " if fewest > 1 else "Take Back ") + _count_places(goal, _place_name(part)) + ("" if has.is_empty() else " with " + " and ".join(has))


## "Defeat a Sellbot Field Office", or "Defeat 2 Field Offices with 3+ Stars".
static func _field_words(part: Dictionary, goal: int) -> String:
	return "Defeat " + _count_places(goal, _place_name(part)) + _star_words(part)


static func _star_words(part: Dictionary) -> String:
	var fewest := _PARTS.least_stars(part)
	return _PARTS.at_the_top(" with %d+ Stars" % fewest) if fewest > 1 else ""


## One building or Field Office: "Sellbot Building", "Lawbot or Cashbot Field Office". A
## Field Office from any department is only a Field Office.
static func _place_name(part: Dictionary) -> String:
	var dept := String(part.get("dept", ""))
	if String(part["kind"]) == "field":
		return "Field Office" if dept == "" else _thing({"dept": dept}) + " Field Office"
	return _thing({"dept": "" if _PARTS.least_depts(part) > 1 else dept}) + " Building"


static func _count_places(goal: int, thing: String) -> String:
	return _count(1, thing) if goal == 1 else "%d %ss" % [goal, thing]


static func _fish_name(fish: Array) -> String:
	return String((load("res://scenes/fishing/fish_tank.gd") as GDScript).call("species_name", int(fish[0]), int(fish[1])))


static func _cog_words(part: Dictionary, goal: int) -> String:
	var thing := _thing(part)
	if String(part["kind"]) == "skelecog":
		thing = "Skelecog"
	elif String(part["kind"]) == "revive":
		thing = "Version 2.0 Cog"
	elif String(part["kind"]) == "v3":
		thing = "Version 3.0 " + thing
	elif String(part["kind"]) == "waiter":
		thing = "Waiter " + thing
	elif String(part["kind"]) == "laser":
		thing = thing.trim_suffix("Cog") + ("" if thing.ends_with("Cog") else " ") + "Laser Skelecog"
	var said := _count(goal, thing)
	if part.has("inside"):
		said += " in " + String(_INSIDE[part["inside"]])
		if String(part["inside"]) == "field":
			said += _star_words(part)
	if bool(part.get("invasion", false)):
		return "Defeat %s During an Invasion" % said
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
	if part.has("beside"):
		said += " Next to a Hydrant, Mailbox or Trash Can"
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
	if part.has("tough"):
		# How tough that is depends on the group, so the level shows on the way in.
		return "Level %d+ %s" % [_PARTS.tough(part, _PARTS.group), said] if _PARTS.group > 0 else "Tough " + said
	return _PARTS.at_the_top("Level %d+ %s" % [int(part["level"]), said]) if part.has("level") else said


static func _track_names(part: Dictionary) -> PackedStringArray:
	var names: PackedStringArray = []
	for track: int in part.get("tracks", []):
		names.append(TRACKS[track])
	return names


static func _exp_track(part: Dictionary) -> String:
	var names := _track_names(part)
	return "Any Gag Track" if names.is_empty() else "the %s Gag Track" % " or ".join(names)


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
	if thing.ends_with("ch") or thing.ends_with("x") or (thing.ends_with("sh") and not thing.ends_with("Fish")):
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
	match String((parts[0] as Dictionary)["kind"]):
		"fish", "catch" when zone != 0 and parts.size() == 1:
			return ("In any pond in %s" if posmod(zone, 1000) == 0 else "In the pond on %s") % street_name(zone)
		"trolley", "beans":
			return "In any playground"
		"race":
			return "At Goofy Speedway"
		"golf":
			return "At Chip 'n Dale's MiniGolf"
		"plant", "water", "flower":
			return "At your estate"
		"mazeflower":
			return "In Daisy Gardens"
		"geyser":
			return "In Chip 'n Dale's Park"
		"boat":
			return "In Donald's Dock" if zone == 0 else "In " + street_name(zone)
	if zone == 0:
		return "Anywhere"
	if FACILITIES.has(zone):
		return "In the " + facility_name(parts[0])
	return ("In %s" if posmod(zone, 1000) == 0 else "On %s") % street_name(zone)


## "Body Factory", or "Gear, Wire or Body Factory" when any of them will do.
static func facility_name(part: Dictionary) -> String:
	var names: PackedStringArray = []
	for zone: int in part.get("zones", [int(part["zone"])]):
		names.append(String(FACILITIES[zone]))
	if names.size() == 1:
		return names[0]
	var last := " " + names[-1].get_slice(" ", names[-1].get_slice_count(" ") - 1)
	if Array(names).all(func(name: String) -> bool: return name.ends_with(last)):
		for index in names.size() - 1:
			names[index] = names[index].trim_suffix(last)
	return ", ".join(names.slice(0, -1)) + " or " + names[-1]


## What is left of each part, for a task with more than one: "Sellbots 1/2, Cashbots 0/2".
static func checklist(info: Dictionary, counts: Array, short := false) -> String:
	var parts: Array = info["parts"]
	if parts.size() < 2:
		return ""
	var streets: Dictionary = {}
	var npcs := true
	for part: Dictionary in parts:
		if int(part["zone"]) != 0:
			streets[int(part["zone"])] = true
		npcs = npcs and String(part["kind"]) in ["visit", "quiz", "gags"]
	var said: PackedStringArray = []
	for index in parts.size():
		var part: Dictionary = parts[index]
		var name := _place_name(part) if String(part["kind"]) in ["building", "field"] else _thing(part)
		if bool(part.get("riddle", false)):
			name = "Riddle %d" % (index + 1)
		elif String(part["kind"]) == "suit":
			name = "%s Suit" % _DEPTS[part["dept"]]
		elif String(part["kind"]) == "merits":
			var dept := DisguisePage.DEPT_LETTERS.find(String(part["dept"]))
			if float(counts[index]) < 1.0 and DisguisePage.suit_complete(dept):
				said.append("%s %d/%d" % [_MONEY[part["dept"]], mini(DisguisePage.merits(dept), DisguisePage.promotion_cap(dept)), DisguisePage.promotion_cap(dept)])
				continue
			name = _MONEY[part["dept"]]
		elif FACILITIES.has(int(part["zone"])) and _CLEARS.has(String(part["kind"])):
			name = String(_FACILITY_KIND[part["kind"]] if part.has("zones") else FACILITIES[int(part["zone"])])
		elif npcs:
			name = ToonTasks.npc_name(int(part.get("npc", 0)))
		elif String(part["kind"]) == "building" and String(part.get("dept", "")) != "":
			name = _thing({"dept": part["dept"]}) + " Building"
		elif _STEP_NAME.has(String(part["kind"])):
			name = String(_STEP_NAME[part["kind"]])
		elif String(part["kind"]) in ["visit", "quiz", "gags"]:
			name = ToonTasks.npc_name(int(part.get("npc", 0)))
		elif String(part["kind"]) == "wanted" and part.has("called"):
			name = String(part["called"])
		elif part.has("item") and not parts.any(func(other: Dictionary) -> bool: return other != part and other.get("item") == part["item"]):
			name = String(part["item"])
		elif streets.size() == parts.size():
			name = street_name(int(part["zone"]))
		elif String(info["mode"]) == "cover" and index == 0:
			name = "Cogs"
		elif part.has("finish"):
			name = TRACKS[int((part["finish"] as Array)[0])]
		elif part.has("tracks"):
			name = _track_words(part).strip_edges()
		elif int(part["goal"]) > 1:
			name = plural(name)
		var apart := _apart(part, parts)
		if apart != "":
			name = apart
		said.append("%s %d/%d" % [name, mini(floori(float(counts[index]) + 0.0001), int(part["goal"])), int(part["goal"])])
	# Too many steps to read on a card. It shows the one to do now.
	if short and said.size() > 6 and said.size() == parts.size():
		for index in parts.size():
			if float(counts[index]) + 0.0001 < float(parts[index]["goal"]):
				return "Step %d of %d: %s" % [index + 1, said.size(), said[index]]
	if said.size() < 3:
		return ", ".join(said)
	var half := ceili(said.size() / 2.0)
	return ", ".join(said.slice(0, half)) + "\n" + ", ".join(said.slice(half))


## Two steps of one kind would have the same name on the list. This is what sets this one apart.
static func _apart(part: Dictionary, parts: Array) -> String:
	var kind := String(part["kind"])
	if parts.size() != 2 or String(parts[0]["kind"]) != String(parts[1]["kind"]):
		return ""
	var other: Dictionary = parts[1] if String(part.get("key", "")) == String(parts[0].get("key", "")) else parts[0]
	if kind == "win" and part.has("cogs") and other.has("cogs"):
		return "Against %d%s Cogs" % [int(part["cogs"]), "" if int(part["cogs"]) >= 4 else "+"]
	if kind == "win" and part.has("party") != other.has("party"):
		return "With a Friend" if part.has("party") else "Alone"
	if kind == "building" and part.has("floors") != other.has("floors"):
		return "%d+ Stories" % int(part["floors"]) if part.has("floors") else "Any Other"
	if kind == "building" and not part.has("dept") and int(part["zone"]) != int(other["zone"]):
		return "Anywhere" if int(part["zone"]) == 0 else street_name(int(part["zone"]))
	return ""


## How the next open step is done, or "" when the card already says it all.
static func how(info: Dictionary, counts: Array) -> String:
	if not info.has("parts"):
		return String(_HOW["recover"]) if String(info.get("kind", "")) == "recover" and String(info.get("holder", "any")) != "fish" else ""
	var parts: Array = info["parts"]
	for index in parts.size():
		var part: Dictionary = parts[index]
		if index < counts.size() and float(counts[index]) + 0.0001 >= float(part["goal"]):
			continue
		if bool(part.get("riddle", false)):
			return "Beat the Cog that fits the hint"
		if part.has("hot"):
			return "Hurry! You have %d minutes" % maxi(roundi(float(part["hot"]) / 60.0), 1)
		if bool(part.get("fragile", false)):
			return "A battle on the way will break it"
		var said := String(_HOW.get(String(part["kind"]), ""))
		if said.begins_with("Beat them") and int(part["goal"]) > 1:
			return "Beat them until they drop them all"
		return said
	return ""


## One short line for the small cards and the bar on the screen: what is next, or where.
static func brief(info: Dictionary, counts: Array) -> String:
	var parts: Array = info["parts"]
	# Which facilities will do is the thing to know here. The bar shows how far along it is.
	if (parts[0] as Dictionary).has("zones"):
		return String(_SHORT.get(int((parts[0] as Dictionary)["zone"]), info["where"]))
	var list := checklist(info, counts).replace("\n", ", ").split(", ", false)
	if list.size() == parts.size() and String(info["mode"]) != "either":
		for index in parts.size():
			if String(info["mode"]) == "cover" and index == 0:
				continue
			if float(counts[index]) + 0.0001 < float(parts[index]["goal"]):
				var step := part_words(parts[index])
				if String(parts[index]["kind"]) == "recover":
					step = "Get " + step
				elif not _is_deed({"caption": step}):
					step = "Defeat " + step
				if int(parts[index]["goal"]) > 1:
					step += " (%s)" % list[index].get_slice(" ", list[index].get_slice_count(" ") - 1)
				step = step.replace(" A ", " a ").replace(" An ", " an ")
				return "Next: " + (step if step.length() <= 42 else list[index])
		return list[0]
	var where := String(info["where"])
	if not where.contains("\n"):
		return where
	var zone := int((parts[0] as Dictionary)["zone"])
	if zone == 0:
		return where.replace(",\n", ", ").replace("\n", " " if where.begins_with("At ") or where.begins_with("With ") else ", ")
	if FACILITIES.has(zone):
		return "In the " + String(FACILITIES[zone])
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
		if kind in ["building", "field"]:
			each *= _PARTS.toughness(part)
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
