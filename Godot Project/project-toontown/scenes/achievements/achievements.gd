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
## Two more words can follow the tint: a riddle that is shown until it is earned, and true
## for the ones that are rare.
## Something the game does not save can be counted with `note`, and its fact is "did:name".

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _MAP := preload("res://scenes/shticker/map_places.gd")
const _FISH := preload("res://scenes/fishing/fish_tank.gd")
const _GOLF := preload("res://scenes/golf/golf_records.gd")
const _LEVELS := preload("res://scenes/activities/activity_levels.gd")
const _GUILD := preload("res://scenes/guilds/guild_book.gd")
const _GAGS := preload("res://scenes/battle/battle_menu.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _PRIZES := preload("res://scenes/slots/slot_prizes.gd")
const _DAY := preload("res://scenes/sky/day_cycle.gd")
const _PATH := "user://achievements.json"
const PLACES := 0
const GAGS := 1
const COGS := 2
const SUITS := 3
const LIFE := 4
const WACKY := 5
const CASINO := 6
const NATION := 7
const GROUPS: PackedStringArray = ["Places", "Gags", "Cogs", "Cog Suits", "Toon Life", "Wacky", "Casino", "Cog Nation"]
const _ICONS := "res://assets/gui/quests/icons/%s.png"
const _FUNNY := "res://assets/gui/achievements/%s.svg"
const _MAPS := "res://assets/gui/worldmap/%s.png"
const _DEPTS: PackedStringArray = ["Bossbot", "Lawbot", "Cashbot", "Sellbot", "Protobot"]
const _DEPT_ART: PackedStringArray = ["boss", "law", "cash", "sell", "proto"]
const _TINTS: Array[Color] = [Color(0.66, 0.47, 0.32), Color(0.36, 0.48, 0.76), Color(0.33, 0.66, 0.45), Color(0.66, 0.36, 0.55), Color(0.38, 0.56, 0.78)]
const _HQS: PackedInt32Array = [11000, 12000, 13000, 10000, 14000]
const _GREEN := Color(0.35, 0.75, 0.3)
const _PINK := Color(0.95, 0.45, 0.7)
const _BLUE := Color(0.22, 0.6, 0.96)
const _GOLD := Color(0.98, 0.7, 0.15)
## The Daily and Weekly ToonTasks that "Busy Toon" takes.
const DAILIES := 50
const WEEKLIES := 10
const _PURPLE := Color(0.6, 0.42, 0.85)
## The gate into the Cog Nation city is still shut in the game that is handed out, so what can
## only be earned there is left out. Make this true in the release that opens the gate.
const _CITY_OPEN := false
const _MILE := 5280.0
const _BLACK := 26

static var _rows: Array[Dictionary] = []
static var _saved := {}
static var _loaded := false
static var _ran := 0.0


static func rows() -> Array[Dictionary]:
	if _rows.is_empty():
		_build()
	return _rows


## One achievement by its id, or nothing.
static func by_id(id: String) -> Dictionary:
	var at := rows().find_custom(func(one: Dictionary) -> bool: return String(one["id"]) == id)
	return rows()[at] if at >= 0 else {}


static func _add(id: String, group: int, title: String, words: String, goal: int, fact: String, art: String, tint: Color, riddle := "", rare := false) -> void:
	_rows.append({"id": id, "group": group, "title": title, "words": words, "goal": goal, "fact": fact, "art": art, "tint": tint, "riddle": riddle, "rare": rare})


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
	_add("street_1400", PLACES, "Catch My Drift", "Visit Driftwood Drive", 1, "did:in:1400", _FUNNY % "street_drift", _BLUE)
	_add("street_19100", PLACES, "Hickory Dickory Dock", "Visit Hickory Hollow", 1, "did:in:19100", _FUNNY % "street_hickory", _GOLD)
	_add("street_19200", PLACES, "Gimme S'more", "Visit S'more Street", 1, "did:in:19200", _FUNNY % "street_smore", _PINK)
	_add("street_19300", PLACES, "Flat Out Tasty", "Visit Pancake Pass", 1, "did:in:19300", _FUNNY % "street_pancake", _PURPLE)
	_add("visit_all", PLACES, "World Traveler", "Visit every playground on the map", playgrounds, "playgrounds", _MAPS % "pin", _GOLD)
	_add("visit_hqs", PLACES, "Behind Enemy Lines", "Visit every Cog HQ", _HQS.size(), "hqs", _ICONS % "cog", _GOLD)
	for track: int in ToonLoadout.TRACK_COUNT:
		var called := ToonLoadout.TRACK_NAMES[track]
		_add("gag_%d" % track, GAGS, "%s Master" % called, "Fill up the %s track" % called, ToonLoadout.max_skill(), "exp:%d" % track, _GAGS._ICONS[track * ToonLoadout.LEVEL_COUNT + ToonLoadout.LEVEL_COUNT - 1].resource_path, ToonLoadout.TRACK_COLORS[track].darkened(0.1))
	_add("gag_all", GAGS, "Gag Genius", "Fill up every gag track a Toon can have", ToonTasks.ALL_TRACKS, "tracks", _ICONS % "pie", _GOLD)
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
	_add("race_1", LIFE, "Checkered Flag", "Qualify in a race", 1, "races", _ICONS % "kart", _PINK)
	_add("golf_1", LIFE, "Fore!", "Finish a round of MiniGolf", 1, "golf", _ICONS % "golf", _GREEN)
	_add("race_20", LIFE, "Racing Legend", "Reach racing level %d" % _LEVELS.TOP, _LEVELS.TOP, "racing_level", _ICONS % "kart", _GOLD)
	_add("golf_20", LIFE, "Golf Legend", "Reach golf level %d" % _LEVELS.TOP, _LEVELS.TOP, "golf_level", _ICONS % "golf", _GOLD)
	const GARDEN := preload("res://scenes/estate/garden.gd")
	var flowers := GARDEN.PER_TROPHY * GARDEN.TROPHY_NAME.size()
	_add("garden_all", LIFE, "Master Gardener", "Pick %d kinds of flowers and win the last garden trophy" % flowers, flowers, "flowers", _ICONS % "sprout", _GOLD)
	_add("tasks_all", LIFE, "Busy Toon", "Finish %d Daily and %d Weekly ToonTasks" % [DAILIES, WEEKLIES], DAILIES + WEEKLIES, "doer", _ICONS % "scroll", _GOLD)
	_build_wacky()
	_build_casino()
	_build_nation()


static func _build_wacky() -> void:
	_add("jump", WACKY, "Spring in Your Step", "Jump 1,000 times", 1000, "did:jump", _FUNNY % "spring", _GREEN)
	_add("miles", WACKY, "Toon Marathon", "Run 26 miles", 26, "miles", _FUNNY % "shoe", _BLUE)
	_add("cannon", WACKY, "Loose Cannon", "Get shot out of a cannon 25 times", 25, "did:cannon", _FUNNY % "cannon", _GOLD)
	_add("holes", WACKY, "Hole-y Moly", "Teleport 100 times", 100, "did:hole", _ICONS % "hole", _PURPLE)
	_add("chatty", WACKY, "Motor Mouth", "Say 500 things out loud", 500, "did:said", _FUNNY % "mouth", _PINK)
	_add("scratch", WACKY, "You Scratch My Back", "Scratch a Doodle 50 times", 50, "did:scratch", _FUNNY % "paw", _PURPLE)
	_add("boots", WACKY, "If the Boot Fits", "Reel in 10 old boots", 10, "did:boot", _FUNNY % "boot", _BLUE)
	_add("anvils", WACKY, "Heavy Headed", "Get bonked by 10 anvils in Party Catch", 10, "did:anvil", _FUNNY % "anvil", _BLUE)
	_add("missed", WACKY, "Is This Thing On?", "Miss with 100 gags", 100, "did:miss", _FUNNY % "mic", _PURPLE)
	_add("sad_25", WACKY, "Drama Club", "Go sad 25 times", 25, "did:sad", _FUNNY % "mask", _GOLD)
	_add("slips", WACKY, "You're Fired!", "Get rid of 10 Cogs with pink slips", 10, "did:slip", _FUNNY % "slip", _GREEN)
	_add("cupcake", WACKY, "Just Desserts", "Finish off a level 8 or higher Cog with a Cupcake", 1, "did:cupcake", _GAGS._ICONS[ToonLoadout.TRACK_NAMES.find("Throw") * ToonLoadout.LEVEL_COUNT].resource_path, _PINK)
	_add("too_much", WACKY, "A Bit Much", "Finish off a level 1 Cog with a level 7 gag", 1, "did:too_much", _GAGS._ICONS[ToonLoadout.TRACK_NAMES.find("Drop") * ToonLoadout.LEVEL_COUNT + 6].resource_path, _GREEN)
	_add("broke", WACKY, "Not a Bean", "Have no jellybeans at all, not even in the bank", 1, "broke", _FUNNY % "moth", _PURPLE)
	_add("bank", WACKY, "Full of Beans", "Fill up your jellybean bank", 1, "bank", _FUNNY % "bank", _GREEN)
	_add("dressy", WACKY, "Fashion Disaster", "Wear a hat, glasses, a backpack, shoes and gloves all at once", 5, "dressy", _FUNNY % "fancy", _GREEN)
	_add("ace", WACKY, "Hole Lot of Luck", "Get 10 holes in one", 10, "aces", _FUNNY % "ace", _PINK, "", true)
	_add("strike", WACKY, "Strike!", "Be there when 4 Cogs go down in one round", 1, "did:strike", _FUNNY % "pins", _BLUE, "", true)
	_add("whisker", WACKY, "By a Whisker", "Finish off a Cog with only 1 Laff left", 1, "did:whisker", _FUNNY % "whisker", _BLUE, "", true)
	_add("solo", WACKY, "One-Toon Show", "Take back a five-story Cog building all by yourself", 1, "did:solo", _FUNNY % "spot", _PURPLE, "", true)
	_add("last", WACKY, "Fashionably Late", "Qualify in a race of 4, and still come in last", 1, "did:last", _FUNNY % "snail", _PURPLE, "", true)
	_add("sevens", WACKY, "Lucky Sevens", "Have exactly 777 jellybeans in your jar", 1, "sevens", _FUNNY % "seven", _PINK, "Some jars are luckier than others...", true)
	_add("sleepy", WACKY, "Sleepwalker", "Be in Donald's Dreamland at midnight in Toontown", 1, "sleepy", _FUNNY % "moon", _BLUE, "Where do you go when the clock strikes twelve?")
	_add("black_cat", WACKY, "Bad Luck Charm", "Play as a black Cat on Halloween or on Friday the 13th", 1, "black_cat", _FUNNY % "cat", _PURPLE, "Cross your own path on a very unlucky day...", true)
	_add("new_year", WACKY, "Happy Toon Year!", "Play on New Year's Day", 1, "new_year", _FUNNY % "hat", _PINK, "Start things off with a laugh...", true)
	_add("fool", WACKY, "April Toon", "Play on April Toons' Day", 1, "fool", _FUNNY % "fool", _GREEN, "The silliest day of the year. No kidding...", true)
	_add("wacky_all", WACKY, "Certifiably Silly", "Earn every other Wacky achievement", _rows.filter(func(row: Dictionary) -> bool: return int(row["group"]) == WACKY).size(), "wacky", _FUNNY % "silly", _GOLD, "", true)


## What the slot machine gives for playing it. slot_odds.gd counts the spins.
static func _build_casino() -> void:
	_add("slot_1", CASINO, "Beginner's Luck", "Spin the slot machine", 1, "did:slot:spins", _FUNNY % "lever", _PINK)
	_add("slot_100", CASINO, "Regular Customer", "Spin the slot machine 100 times", 100, "did:slot:spins", _FUNNY % "chip", _BLUE)
	_add("slot_1000", CASINO, "Lever Puller", "Spin the slot machine 1,000 times", 1000, "did:slot:spins", _FUNNY % "arm", _PURPLE, "", true)
	_add("slot_spent", CASINO, "Big Spender", "Spend 10,000 jellybeans on spins", 10000, "did:slot:spent", _FUNNY % "wallet", _GREEN)
	_add("slot_won", CASINO, "Bean Machine", "Win 10,000 jellybeans", 10000, "did:slot:won", _FUNNY % "beans", _GOLD)
	_add("slot_best", CASINO, "High Roller", "Win 5,000 jellybeans at once", 5000, "did:slot:best", _FUNNY % "tophat", _PURPLE)
	_add("slot_jackpot", CASINO, "Piece of Cake", "Hit a jackpot", 1, "did:slot:jackpots", _FUNNY % "cakes", _PINK, "", true)
	_add("slot_mega", CASINO, "Rolling in It", "Win the Mega Jackpot", 1, "did:slot:mega", _FUNNY % "dive", _GOLD, "", true)
	_add("slot_aboard", CASINO, "All Aboard!", "Line up three Trolleys", 1, "did:slot:aboard", _ICONS % "trolley", _BLUE)
	_add("slot_free", CASINO, "On the House", "Play 50 free games", 50, "did:slot:free", _FUNNY % "ticket", _GREEN)
	_add("slot_pies", CASINO, "Food Fight", "Play the pie throw", 1, "did:slot:pies", _FUNNY % "pie", _GOLD)
	_add("slot_pied", CASINO, "Just My Pie Cup of Tea", "Splat 100 Cogs in the pie throw", 100, "did:slot:pied", _FUNNY % "splat", _BLUE)
	_add("slot_perfect", CASINO, "Pie-Perfect", "Splat every Cog in one pie throw", 1, "did:slot:perfect", _FUNNY % "bullseye", _PINK, "", true)
	_add("slot_cogs", CASINO, "The House Always Wins", "Lose your bet to two Cogs 25 times", 25, "did:slot:cogs", _FUNNY % "house", _PURPLE)
	_add("slot_gifts", CASINO, "Gift Horse", "Win 5 presents", 5, "did:slot:gifts", _FUNNY % "present", _GREEN)
	_add("slot_all", CASINO, "Casino Collection", "Own every casino prize", _PRIZES.LIST.size(), "casino", _FUNNY % "crown", _GOLD, "", true)


## What is under the cabin in Chip 'n Dale's Park.
static func _build_nation() -> void:
	_add("nation_20300", NATION, "Going Down?", "Ride the secret elevator under the cabin", 1, "did:in:20300", _FUNNY % "nation_lift", _BLUE)
	_add("nation_20100", NATION, "Pipe Dreams", "Reach Pipeline Pass", 1, "did:in:20100", _FUNNY % "nation_pipe", _GREEN)
	_add("nation_20200", NATION, "Caught on Tape", "Reach Red Tape Row", 1, "did:in:20200", _FUNNY % "nation_tape", _PINK)
	_add("nation_closet", NATION, "Supply and Demand", "Find the Resistance behind the supply closet", 1, "did:closet", _FUNNY % "nation_closet", _GOLD, "Not every door on Red Tape Row is really a closet...")
	_add("nation_keys", NATION, "Key Player", "Beat The Lockout", 1, "beat:boss_lockout", _FUNNY % "nation_keys", _GOLD)
	_add("nation_broom", NATION, "Clean Getaway", "Let the missing Rangers out of the Broom Closet", 1, "did:broom", _FUNNY % "nation_broom", _GREEN, "Somebody is behind that door. Knock, knock...")
	_add("fort_1", NATION, "Hold the Fort", "Beat a Cog Stronghold", 1, "did:fort", _FUNNY % "nation_fort", _BLUE)
	_add("fort_pass", NATION, "Pipe Cleaner", "Beat all five Strongholds on Pipeline Pass", 5, "forts:deep", _FUNNY % "nation_forts", _GREEN)
	_add("fort_row", NATION, "Cut the Red Tape", "Beat all five Strongholds on Red Tape Row", 5, "forts:row", _FUNNY % "nation_row", _PINK, "", true)
	_add("fort_25", NATION, "School of Hard Knocks", "Beat 25 Cog Strongholds", 25, "did:fort", _FUNNY % "nation_fort", _GOLD, "", true)
	if _CITY_OPEN or OS.has_feature("editor"):
		_add("nation_20400", NATION, "City Slicker", "Reach the Cog Nation city", 1, "did:in:20400", _FUNNY % "nation_city", _PURPLE)
		_add("nation_20000", NATION, "Finders Keepers", "Find the Hideout in the Lost and Found", 1, "did:in:20000", _FUNNY % "nation_hide", _GOLD, "The Cogs say they never lose anything...")
		_add("train_1", NATION, "Crazy Train", "Ride the Nine-to-Five", 1, "did:train", _FUNNY % "nation_train", _BLUE)
		_add("train_stops", NATION, "Whistle Stop Tour", "Hop off at every station in the city", 8, "stops", _FUNNY % "nation_map", _GREEN)
		_add("train_round", NATION, "What Goes Around", "Ride all the way around the city without hopping off", 1, "did:train_round", _FUNNY % "nation_loop", _PINK, "", true)
		_add("train_100", NATION, "Working Nine to Five", "Ride the Nine-to-Five to 100 stations", 100, "did:train", _FUNNY % "nation_pass", _GOLD, "", true)
	_add("nation_all", NATION, "Cog in the Machine", "Earn every other Cog Nation achievement", _rows.filter(func(row: Dictionary) -> bool: return int(row["group"]) == NATION).size(), "nation", _FUNNY % "nation_all", _GOLD, "", true)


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
	for kind: String in ["deep", "row"]:
		known["forts:" + kind] = _with(known, "did:fort:%s_" % kind)
	known["stops"] = _with(known, "did:stop:")
	known["nation"] = rows().filter(func(row: Dictionary) -> bool: return int(row["group"]) == NATION and String(row["id"]) != "nation_all" and earned(String(row["id"])) > 0).size()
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
	known["casino"] = _PRIZES.owned()
	known["guild"] = int(_GUILD.called() != "")
	known["fish"] = _FISH.collected()
	known["kart"] = int(KartGarage.has_kart())
	known["races"] = KartGarage.history().filter(func(times: Variant) -> bool: return int(times) > 0).size() + KartGarage.old_cups()
	known["golf"] = _GOLF.history()[0]
	known["racing_level"] = _LEVELS.level(_LEVELS.RACING)
	known["golf_level"] = _LEVELS.level(_LEVELS.GOLF)
	known["flowers"] = preload("res://scenes/estate/garden.gd").collected()
	# More Dailies than it takes do not make up for missing Weeklies.
	known["doer"] = mini(int(known.get("did:task_daily", 0)), DAILIES) + mini(int(known.get("did:task_weekly", 0)), WEEKLIES)
	# The journal remembers the party too, and goes along when the Toon plays on another computer.
	known["did:ending"] = maxi(int(known.get("did:ending", 0)), int(tasks.ending_seen()))
	known["aces"] = _GOLF.history()[2]
	known["miles"] = floori(float(known.get("did:feet", 0)) / _MILE)
	known["broke"] = int(_BEANS.spendable() == 0)
	known["bank"] = int(_BEANS.bank() >= _BEANS.BANK_MAX)
	known["sevens"] = int(_BEANS.pouch() == 777)
	var dressed := ((load("res://scenes/catalog/catalog_closet.gd") as GDScript).call("accessory_ids") as Dictionary).duplicate()
	for other: String in ["teleport", "nametag", "font"]:
		dressed.erase(other)
	# Gloves are kept apart from the accessories.
	var hands: Dictionary = (load("res://scenes/catalog/catalog_closet.gd") as GDScript).call("gloves")
	known["dressy"] = dressed.size() + int(int(hands.get("id", 0)) > 0)
	_add_days(known, Time.get_datetime_dict_from_system())
	known["wacky"] = rows().filter(func(row: Dictionary) -> bool: return int(row["group"]) == WACKY and String(row["id"]) != "wacky_all" and earned(String(row["id"])) > 0).size()
	return known


## How many different things that start like this have been counted.
static func _with(known: Dictionary, start: String) -> int:
	return known.keys().filter(func(what: String) -> bool: return what.begins_with(start)).size()


## The ones that only a certain day or hour can give.
static func _add_days(known: Dictionary, day: Dictionary) -> void:
	var month := int(day["month"])
	var date := int(day["day"])
	known["new_year"] = int(month == 1 and date == 1)
	known["fool"] = int(month == 4 and date == 1)
	var style := ToonRoster.selected_style()
	var unlucky := (month == 10 and date == 31) or (date == 13 and int(day["weekday"]) == Time.WEEKDAY_FRIDAY)
	known["black_cat"] = int(unlucky and style != null and style.species() == "c" and style.head_color == _BLACK)
	var tree := Engine.get_main_loop() as SceneTree
	var scene := tree.current_scene if tree != null else null
	var dreaming := scene != null and scene.scene_file_path.get_file() == "donalds_dreamland.tscn"
	known["sleepy"] = int(dreaming and _DAY.hour_now() < 1.0)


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
static func note(what: String, many := 1) -> void:
	if ToonRoster.avatar_id() <= 0:
		return
	var mine := _mine()
	var did: Dictionary = mine.get("did", {})
	did[what] = int(did.get(what, 0)) + many
	mine["did"] = did
	_keep(mine)


## Remembers something that only has to happen once, such as being in a place.
static func note_once(what: String) -> void:
	if int((_mine().get("did", {}) as Dictionary).get(what, 0)) == 0:
		note(what)


## Counts a few things at once. In `best`, only the highest number so far is kept.
static func note_all(added: Dictionary, best := {}) -> void:
	if ToonRoster.avatar_id() <= 0:
		return
	var mine := _mine()
	var did: Dictionary = mine.get("did", {})
	for what: String in added:
		if int(added[what]) != 0:
			did[what] = int(did.get(what, 0)) + int(added[what])
	for what: String in best:
		did[what] = maxi(int(did.get(what, 0)), int(best[what]))
	mine["did"] = did
	_keep(mine)


## Everything note() has counted for this Toon.
static func counted() -> Dictionary:
	return (_mine().get("did", {}) as Dictionary).duplicate()


## A little more running. It is written down every 200 feet.
static func ran(feet: float) -> void:
	_ran += feet
	if _ran >= 200.0:
		note("feet", int(_ran))
		_ran = 0.0


static func _mine() -> Dictionary:
	if not _loaded:
		_loaded = true
		var parsed: Variant = JSON.parse_string(_SAFE.read(_PATH)) if _SAFE.has(_PATH) else null
		_saved = parsed if parsed is Dictionary else {}
	return _saved.get(str(ToonRoster.avatar_id()), {})


static func _keep(mine: Dictionary) -> void:
	_saved[str(ToonRoster.avatar_id())] = mine
	_SAFE.write_soon(_PATH, JSON.stringify(_saved))
