extends RefCounted

## Every achievement in the game, and which ones each Toon has earned.
##
## To add one, add a line in `_build`:
##   _add(id, group, title, words, goal, fact, art, tint)
##     id     a name nobody sees. Never use one twice, and never change it later
##     goal   how many it takes, or 1 for something that is done once
##     fact   what is counted. `_facts` works these out from what the game already saves,
##            so a Toon gets credit for things it did before achievements were added
##     art    a picture: the path of a file, "cog_f" or "boss_vp" for a Cog's picture, or
##            "map_2000" for a place on the map
## Something the game does not save can be counted with `note`, and its fact is "did:name".

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _MAP := preload("res://scenes/shticker/map_places.gd")
const _FISH := preload("res://scenes/fishing/fish_tank.gd")
const _GOLF := preload("res://scenes/golf/golf_records.gd")
const _GUILD := preload("res://scenes/guilds/guild_book.gd")
const _GAGS := preload("res://scenes/battle/battle_menu.gd")
const _PATH := "user://achievements.json"
const PLACES := 0
const GAGS := 1
const COGS := 2
const SUITS := 3
const LIFE := 4
const GROUPS: PackedStringArray = ["Places", "Gags", "Cogs", "Cog Suits", "Toon Life"]
const _ICONS := "res://assets/gui/quests/icons/%s.png"
const _MAPS := "res://assets/gui/worldmap/%s.png"
const _DEPTS: PackedStringArray = ["Bossbot", "Lawbot", "Cashbot", "Sellbot", "Protobot"]
const _DEPT_ART: PackedStringArray = ["boss", "law", "cash", "sell", "proto"]
const _TINTS: Array[Color] = [Color(0.66, 0.47, 0.32), Color(0.36, 0.48, 0.76), Color(0.33, 0.66, 0.45), Color(0.66, 0.36, 0.55), Color(0.38, 0.56, 0.78)]
const _HQS: PackedInt32Array = [11000, 12000, 13000, 10000, 14000]
const _GREEN := Color(0.35, 0.75, 0.3)
const _PINK := Color(0.95, 0.45, 0.7)
const _BLUE := Color(0.22, 0.6, 0.96)
const _GOLD := Color(0.98, 0.7, 0.15)

static var _rows: Array[Dictionary] = []
static var _saved := {}
static var _loaded := false


static func rows() -> Array[Dictionary]:
	if _rows.is_empty():
		_build()
	return _rows


static func _add(id: String, group: int, title: String, words: String, goal: int, fact: String, art: String, tint: Color) -> void:
	_rows.append({"id": id, "group": group, "title": title, "words": words, "goal": goal, "fact": fact, "art": art, "tint": tint})


static func _build() -> void:
	var playgrounds := 0
	for area: Dictionary in _MAP.AREAS:
		var zone := int(area["zone"])
		if not _HQS.has(zone):
			playgrounds += 1
			_add("visit_%d" % zone, PLACES, String(area["name"]), "Visit %s" % area["name"], 1, "visit:%d" % zone, "map_%d" % zone, _GREEN)
	_add("visit_17000", PLACES, "MiniGolf", "Visit MiniGolf", 1, "visit:17000", _ICONS % "golf", _GREEN)
	_add("visit_home", PLACES, "Home Sweet Home", "Visit an estate", 1, "did:home", _ICONS % "sprout", _GREEN)
	_add("visit_party", PLACES, "Party Time", "Go to a party", 1, "did:party", _ICONS % "treat", _GREEN)
	for zone: int in _HQS:
		var area := _MAP.area(zone)
		_add("visit_%d" % zone, PLACES, String(area["name"]), "Visit %s" % area["name"], 1, "visit:%d" % zone, "map_%d" % zone, _TINTS[_dept_at(zone)])
	_add("visit_all", PLACES, "World Traveler", "Visit every playground on the map", playgrounds, "playgrounds", _MAPS % "pin", _GOLD)
	_add("visit_hqs", PLACES, "Behind Enemy Lines", "Visit every Cog HQ", _HQS.size(), "hqs", _ICONS % "cog", _GOLD)
	for track: int in ToonLoadout.TRACK_COUNT:
		var called := ToonLoadout.TRACK_NAMES[track]
		_add("gag_%d" % track, GAGS, "%s Master" % called, "Fill up the %s track" % called, ToonLoadout.max_skill(), "exp:%d" % track, _GAGS._ICONS[track * ToonLoadout.LEVEL_COUNT + ToonLoadout.LEVEL_COUNT - 1].resource_path, ToonLoadout.TRACK_COLORS[track].darkened(0.1))
	_add("gag_all", GAGS, "Gag Genius", "Fill up every gag track", ToonLoadout.TRACK_COUNT, "tracks", _ICONS % "pie", _GOLD)
	for dept: int in _DEPTS.size():
		_add("gallery_%d" % dept, COGS, "%s Expert" % _DEPTS[dept], "Finish the %ss in your Cog Gallery" % _DEPTS[dept], 8, "gallery:%d" % dept, _ICONS % _DEPT_ART[dept], _TINTS[dept])
	_add("gallery_all", COGS, "Cog Know-It-All", "Finish your whole Cog Gallery", _DEPTS.size(), "galleries", _ICONS % "cog", _GOLD)
	for about: Dictionary in CogGallery._BOSSES:
		var called := String(about["name"])
		if not called.begins_with("The "):
			called = "the " + called
		var dept := maxi("clmsp".find(String(about["dept"])), 0)
		_add(String(about["id"]), COGS, String(about["name"]), "Defeat %s" % called.replace("The ", "the "), 1, "beat:%s" % about["id"], String(about["id"]), _TINTS[dept])
	for dept: int in _DEPTS.size():
		for rank: int in 8:
			var called := DisguisePage._COGS[dept * 8 + rank]
			_add("suit_%d_%d" % [dept, rank], SUITS, called, "Reach level %d as %s" % [rank + 5, called], rank + 5, "suit:%d:%d" % [dept, rank], "cog_" + CogGallery._CODES[dept * 8 + rank], _TINTS[dept])
		_add("suit_%d" % dept, SUITS, "Top %s" % _DEPTS[dept], "Get your %s suit to level 50" % _DEPTS[dept], 50, "top:%d" % dept, _ICONS % _DEPT_ART[dept], _TINTS[dept])
	_add("suit_all", SUITS, "Master of Disguise", "Get every Cog suit to level 50", _DEPTS.size(), "tops", _ICONS % "part", _GOLD)
	_add("sad", LIFE, "Turn That Frown Around", "Go sad for the first time", 1, "did:sad", _ICONS % "laff", _BLUE)
	_add("laff_50", LIFE, "Good Humor", "Have 50 Laff", 50, "laff", _ICONS % "laff", _PINK)
	_add("laff_100", LIFE, "Barrel of Laughs", "Have 100 Laff", 100, "laff", _ICONS % "laff", _PINK)
	_add("laff_max", LIFE, "Laugh Riot", "Have the most Laff a Toon can have", ToonLoadout.MAX_LAFF, "laff", _ICONS % "laff", _GOLD)
	_add("friend_1", LIFE, "Pal Around", "Make a friend", 1, "friends", _ICONS % "friend", _GREEN)
	_add("friend_10", LIFE, "Life of the Party", "Have 10 friends", 10, "friends", _ICONS % "friend", _GREEN)
	_add("guild", LIFE, "Better Together", "Join or start a guild", 1, "guild", _ICONS % "friend", _PINK)
	_add("fish_1", LIFE, "First Catch", "Catch a fish", 1, "fish", _ICONS % "fish", _BLUE)
	_add("fish_35", LIFE, "Reel Deal", "Catch 35 kinds of fish", 35, "fish", _ICONS % "fish", _BLUE)
	_add("fish_all", LIFE, "Something Fishy", "Catch every kind of fish", _FISH.TOTAL, "fish", _ICONS % "fish", _GOLD)
	_add("ending", LIFE, "The End... for Now", "Finish the main story and go to the party in Toon Hall", 1, "did:ending", _ICONS % "treat", _GOLD)
	_add("kart", LIFE, "New Set of Wheels", "Get a kart", 1, "kart", _ICONS % "kart", _PINK)
	_add("race_1", LIFE, "Checkered Flag", "Win a racing trophy", 1, "races", _ICONS % "kart", _PINK)
	_add("golf_1", LIFE, "Fore!", "Win a golf trophy", 1, "golf", _ICONS % "golf", _GREEN)


static func _dept_at(zone: int) -> int:
	return {10000: 0, 13000: 1, 12000: 2, 11000: 3, 14000: 4}.get(zone, 0)


## Everything the achievements look at, for the Toon that is playing.
static func facts(tasks: ToonTasks, loadout: ToonLoadout) -> Dictionary:
	var known := {}
	var mine := _mine()
	for what: String in mine.get("did", {}):
		known["did:" + what] = int(mine["did"][what])
	var playgrounds := 0
	var hqs := 0
	for hood: int in tasks.visited:
		known["visit:%d" % hood] = 1
		if _HQS.has(hood):
			hqs += 1
		elif not _MAP.area(hood).is_empty():
			playgrounds += 1
	known["playgrounds"] = playgrounds
	known["hqs"] = hqs
	var full := 0
	for track: int in ToonLoadout.TRACK_COUNT:
		known["exp:%d" % track] = loadout.experience_of(track)
		full += int(loadout.experience_of(track) >= ToonLoadout.max_skill())
	known["tracks"] = full
	known["laff"] = loadout.max_hp
	var counts := CogGallery._counts()
	var galleries := 0
	for dept: int in _DEPTS.size():
		var done := 0
		for index: int in range(dept * 8, dept * 8 + 8):
			done += int(CogGallery._tier(index, int(counts.get(CogGallery._CODES[index], 0))) >= 2)
		known["gallery:%d" % dept] = done
		galleries += int(done == 8)
	known["galleries"] = galleries
	for about: Dictionary in CogGallery._BOSSES:
		known["beat:%s" % about["id"]] = int(counts.get(String(about["id"]), 0))
	var tops := 0
	for dept: int in _DEPTS.size():
		if not DisguisePage.suit_complete(dept):
			continue
		var suit := DisguisePage.suit_progress(dept)
		var level := int(suit["level"]) + 1
		for rank: int in 8:
			if rank < int(suit["type"]):
				known["suit:%d:%d" % [dept, rank]] = rank + 5
			elif rank == int(suit["type"]):
				known["suit:%d:%d" % [dept, rank]] = level
		known["top:%d" % dept] = level
		tops += int(DisguisePage.suit_maxed(dept))
	known["tops"] = tops
	known["friends"] = FriendsBook.count()
	known["guild"] = int(_GUILD.called() != "")
	known["fish"] = _FISH.collected()
	known["kart"] = int(KartGarage.has_kart())
	known["races"] = KartGarage.trophy_flags().filter(func(won: Variant) -> bool: return bool(won)).size()
	known["golf"] = Array(_GOLF.trophies()).filter(func(won: int) -> bool: return won > 0).size()
	return known


static func have(row: Dictionary, known: Dictionary) -> int:
	return clampi(int(known.get(String(row["fact"]), 0)), 0, int(row["goal"]))


## When this was earned, or 0. It stays earned, whatever happens afterwards.
static func earned(id: String) -> int:
	return int((_mine().get("earned", {}) as Dictionary).get(id, 0))


static func earned_count(group := -1) -> int:
	var many := 0
	for row: Dictionary in rows():
		if (group < 0 or int(row["group"]) == group) and earned(String(row["id"])) > 0:
			many += 1
	return many


static func total(group := -1) -> int:
	return rows().filter(func(row: Dictionary) -> bool: return group < 0 or int(row["group"]) == group).size()


## Writes down whatever was reached since the last look, and gives it back.
static func look(tasks: ToonTasks, loadout: ToonLoadout) -> Array[Dictionary]:
	var fresh: Array[Dictionary] = []
	if ToonRoster.avatar_id() <= 0:
		return fresh
	var known := facts(tasks, loadout)
	for row: Dictionary in rows():
		if earned(String(row["id"])) == 0 and have(row, known) >= int(row["goal"]):
			fresh.append(row)
	if not fresh.is_empty():
		var mine := _mine()
		var done: Dictionary = mine.get("earned", {})
		for row: Dictionary in fresh:
			done[String(row["id"])] = int(Time.get_unix_time_from_system())
		mine["earned"] = done
		_keep(mine)
	return fresh


## Counts something the game does not save anywhere else, such as "sad".
static func note(what: String) -> void:
	if ToonRoster.avatar_id() <= 0:
		return
	var mine := _mine()
	var did: Dictionary = mine.get("did", {})
	did[what] = int(did.get(what, 0)) + 1
	mine["did"] = did
	_keep(mine)


static func _mine() -> Dictionary:
	if not _loaded:
		_loaded = true
		var parsed: Variant = JSON.parse_string(_SAFE.read(_PATH)) if _SAFE.has(_PATH) else null
		_saved = parsed if parsed is Dictionary else {}
	return _saved.get(str(ToonRoster.avatar_id()), {})


static func _keep(mine: Dictionary) -> void:
	_saved[str(ToonRoster.avatar_id())] = mine
	_SAFE.write_soon(_PATH, JSON.stringify(_saved))
