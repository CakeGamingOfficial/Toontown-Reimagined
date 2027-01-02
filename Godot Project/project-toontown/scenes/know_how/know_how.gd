extends RefCounted

## Know-How: points a Toon earns from the main taskline and the Cog HQ tasklines, and the skills
## they buy with them on the Know-How page of the Shticker Book.
##
## The points are never saved. They are counted from the finished tasks each time, so they cannot
## be lost or earned twice, and a Toon who played before this existed has them at once. Only the
## skills that were learned are saved, by Toon ID.
##
## Organic gags have skills of their own, with their own points. Nothing here touches those.

const _SAVES := preload("res://scenes/toons/toon_saves.gd")
const _DAYS := preload("res://scenes/quests/special_tasks.gd")
const _PLACES := preload("res://scenes/places/hood_places.gd")
const _BATTLE := preload("res://scenes/know_how/battle_skills.gd")
const PATH := "user://know_how.json"
## What taking every skill back costs at Toon HQ after the first time.
const RESET_COST := 250
const ART := "res://assets/gui/know_how/%s.png"

## Where the points come from, in the order Toons get there. lane and step: the helper in
## quests/taskline and which of their steps it is, from 1. early: the first of a playground's two
## points, which Hard Mode does not get. boss: the playground that this one's boss belongs to.
const POINTS: Array[Dictionary] = [
	{"place": "Toontown Central", "title": "Meet Flippy", "lane": "ttc.start", "step": 4, "early": true},
	{"place": "Toontown Central", "title": "The Joke Thief", "lane": "ttc.finale", "step": 3, "boss": 2000},
	{"place": "Donald's Dock", "title": "Dock patrol", "lane": "dd.start", "step": 3, "early": true},
	{"place": "Donald's Dock", "title": "The Smuggler", "lane": "dd.finale", "step": 4, "boss": 1000},
	{"place": "Daisy Gardens", "title": "Hard evidence", "lane": "dg.lima", "step": 3, "early": true},
	{"place": "Daisy Gardens", "title": "The Groundbreaker", "lane": "dg.finale", "step": 2, "boss": 5000},
	{"place": "Minnie's Melodyland", "title": "The Metronome", "lane": "mm.finale", "step": 4, "early": true},
	{"place": "Minnie's Melodyland", "title": "The Critic", "lane": "mm.critic", "step": 4, "boss": 4000},
	{"place": "Donald's Dreamland", "title": "Hard cash", "lane": "dl.nat", "step": 3, "early": true},
	{"place": "Donald's Dreamland", "title": "The Night Auditor", "lane": "dl.finale", "step": 2, "boss": 9000},
	{"place": "The Brrrgh", "title": "Behind the courthouse", "lane": "br.blake", "step": 2, "early": true},
	{"place": "The Brrrgh", "title": "The Abominable Lawbot", "lane": "br.finale", "step": 3, "boss": 3000},
	{"place": "Acorn Acres", "title": "The paper trail", "lane": "aa.penny", "step": 4, "early": true},
	{"place": "Acorn Acres", "title": "The Branch Manager", "lane": "aa.finale", "step": 4, "boss": 19000},
	{"place": "Funny Farm", "title": "Field report", "lane": "ff.watson", "step": 3, "early": true},
	{"place": "Funny Farm", "title": "The Mastermind", "lane": "ff.finale", "step": 2, "boss": 7000},
	{"place": "Sellbot HQ", "title": "The V.P.", "lane": "sell.hq", "step": 7},
	{"place": "Cashbot HQ", "title": "The C.F.O.", "lane": "cash.hq", "step": 7},
	{"place": "Lawbot HQ", "title": "The C.J.", "lane": "law.hq", "step": 7},
	{"place": "Bossbot HQ", "title": "The C.E.O.", "lane": "boss.hq", "step": 7},
	{"place": "Protobot HQ", "title": "The C.R.D.", "lane": "proto.hq", "step": 7},
]

## The five branches. A branch is learned from the left. A skill with "later" is on the page, but
## nobody can learn it yet, and it does not hold up the ones after it. Take "later" away once it works.
const BRANCHES: Array[Dictionary] = [
	{"name": "Bright Side", "words": "Staying happy", "art": "bright", "tint": Color(0.98, 0.62, 0.16), "skills": [
		{"id": "sweet", "name": "Sweet Tooth", "cost": 1, "art": "res://assets/gui/quests/icons/treat.png", "words": "Treasures give you 2 more Laff."},
		{"id": "shake", "name": "Shake It Off", "cost": 1, "art": "shake", "words": "Get 5 Laff back when you win a battle."},
		{"id": "landing", "name": "Soft Landing", "cost": 2, "art": "landing", "words": "Keep half of your gags when you go sad. Level 7 gags are still lost."},
		{"id": "laugh", "name": "Last Laugh", "cost": 3, "art": "laugh", "words": "Once in each Cog building, facility or boss fight, you keep 1 Laff instead of going sad. It works if you had at least 15 Laff before the hit."},
	]},
	{"name": "Deep Pockets", "words": "Gags and beans", "art": "pockets", "tint": Color(0.2, 0.55, 0.95), "skills": [
		{"id": "bag", "name": "Bigger Bag", "cost": 1, "art": "res://assets/gui/quests/icons/bag.png", "words": "Carry 5 more gags."},
		{"id": "beans", "name": "Bean Counter", "cost": 1, "art": "res://assets/gui/quests/icons/jar.png", "words": "Earn 10% more jellybeans."},
		{"id": "waste", "name": "Waste Not", "cost": 2, "art": "waste", "words": "After you win a battle, one of the gags you used comes back. Level 1 to 4 gags only."},
		{"id": "stash", "name": "Emergency Stash", "cost": 3, "art": "stash", "use": "Fill My Gags", "words": "Once a day, fill your gag pouch anywhere outside a battle. It's free! Level 7 gags are not in the stash."},
	]},
	{"name": "Street Smarts", "words": "Getting around", "art": "street", "tint": Color(0.3, 0.72, 0.3), "skills": [
		{"id": "feet", "name": "Quick Feet", "cost": 1, "art": "feet", "words": "Run 5% faster."},
		{"id": "eyes", "name": "Sharp Eyes", "cost": 1, "art": "eyes", "later": true, "words": "Cogs that your ToonTasks need get a small marker when they are on your street."},
		{"id": "twice", "name": "Counts Twice", "cost": 2, "art": "twice", "words": "1 in 10 Cogs counts twice for a ToonTask that asks you to defeat Cogs."},
		{"id": "hero", "name": "Local Hero", "cost": 3, "art": "hero", "use": "Pick a Street", "words": "Teleport straight to any street in a playground whose boss you beat. Click a star on your map!"},
	]},
	{"name": "Teamwork", "words": "Helping the group", "art": "team", "tint": Color(0.95, 0.4, 0.62), "skills": [
		{"id": "company", "name": "Good Company", "cost": 1, "art": "company", "words": "Earn 10% more gag experience when you fight beside another Toon."},
		{"id": "cheer", "name": "Cheer Up", "cost": 1, "art": "cheer", "words": "When you defeat a Cog, every Toon in the battle gets 2 Laff."},
		{"id": "friends", "name": "Good Friends", "cost": 2, "art": "friends", "words": "1 in 5 times, an SOS card you call is not used up."},
		{"id": "rally", "name": "Rally", "cost": 3, "art": "rally", "words": "Once a battle, click Rally! and everyone's gags are 10% more likely to hit that round. You still get to pick a gag."},
	]},
	{"name": "Undercover", "words": "Cog suits and HQs", "art": "undercover", "tint": Color(0.52, 0.42, 0.78), "skills": [
		{"id": "fine", "name": "Fine Print", "cost": 1, "art": "fine", "words": "Earn 10% more toward your Cog suit promotions."},
		{"id": "barrel", "name": "Barrel Buddy", "cost": 1, "art": "barrel", "later": true, "words": "Barrels give you 10% more Laff and gags."},
		{"id": "tip", "name": "Inside Tip", "cost": 2, "art": "tip", "later": true, "words": "Barrels show on your map of a Cog facility."},
		{"id": "badge", "name": "Badge Access", "cost": 3, "art": "badge", "later": true, "words": "See the next Cog battle in a facility before you walk in, with the first attack of every Cog."},
	]},
]

## What Flippy, or whoever pays a Toon's first point, says about them.
const LESSON: PackedStringArray = [
	"Oh, and you have learned something! That is called Know-How.",
	"Big jobs on the way give you Know-How points, and you can spend them on skills that help you out.",
	"Here, let me open your Shticker Book. You have a point, so pick a skill!",
]

## Goes up each time a skill is learned or given back.
static var changes := 0
## The Toon these belong to.
static var _av := 0
static var _known: PackedStringArray = []
## How many times this Toon took their skills back.
static var _resets := 0
## The day the Emergency Stash was opened last.
static var _stash_day := 0
## Whether somebody told this Toon about Know-How.
static var _told := false
## The Cog building, facility or boss fight where Last Laugh was used last.
static var _laughed_at := ""
## What the district heard last.
static var _sent: Array = []
static var _pictures: Dictionary[String, Texture2D] = {}


# ---- Skills ----

static func skill(id: String) -> Dictionary:
	for branch: Dictionary in BRANCHES:
		for row: Dictionary in branch["skills"]:
			if row["id"] == id:
				return row
	return {}


## Whether the Toon being played has learned this skill.
static func knows(id: String) -> bool:
	_load()
	return _known.has(id)


static func known_count() -> int:
	_load()
	return _known.size()


## Kept, because a picture that nothing holds on to is gone before it is on the screen.
static func picture(art: String) -> Texture2D:
	if not _pictures.has(art):
		_pictures[art] = load(art if art.begins_with("res://") else ART % art)
	return _pictures[art]


## What has to be learned before this skill: the nearest one to its left that is ready, or "".
static func needs(id: String) -> String:
	for branch: Dictionary in BRANCHES:
		var before := ""
		for row: Dictionary in branch["skills"]:
			if row["id"] == id:
				return "" if before == "" or knows(before) else before
			if not bool(row.get("later", false)):
				before = row["id"]
	return ""


## Everything but the price.
static func is_next(id: String) -> bool:
	var row := skill(id)
	return not row.is_empty() and not bool(row.get("later", false)) and not knows(id) and needs(id) == ""


static func can_learn(id: String, tasks: ToonTasks) -> bool:
	return is_next(id) and points_left(tasks) >= int(skill(id)["cost"])


## Whether there is anything to spend points on.
static func can_spend(tasks: ToonTasks) -> bool:
	var left := points_left(tasks)
	if left <= 0:
		return false
	for branch: Dictionary in BRANCHES:
		for row: Dictionary in branch["skills"]:
			if int(row["cost"]) <= left and is_next(row["id"]):
				return true
	return false


static func learn(id: String, tasks: ToonTasks) -> bool:
	if not can_learn(id, tasks):
		return false
	_known.append(id)
	_told = true
	_save()
	return true


# ---- Points ----

static func for_toon(row: Dictionary, tasks: ToonTasks) -> bool:
	return not (bool(row.get("early", false)) and tasks.hard_on())


static func earned(row: Dictionary, tasks: ToonTasks) -> bool:
	var lane := String(row["lane"])
	return tasks._line_at(lane) >= int(row["step"]) or tasks.lane_done(lane)


static func points_earned(tasks: ToonTasks) -> int:
	var count := 0
	if tasks != null:
		for row: Dictionary in POINTS:
			count += 1 if for_toon(row, tasks) and earned(row, tasks) else 0
	return count


## The most this Toon can ever earn.
static func points_most(tasks: ToonTasks) -> int:
	var count := 0
	for row: Dictionary in POINTS:
		count += 1 if tasks == null or for_toon(row, tasks) else 0
	return count


static func points_spent() -> int:
	_load()
	var spent := 0
	for id: String in _known:
		spent += int(skill(id).get("cost", 0))
	return spent


static func points_left(tasks: ToonTasks) -> int:
	return maxi(points_earned(tasks) - points_spent(), 0)


## The next place to get one, or {} when there are none left.
static func next_point(tasks: ToonTasks) -> Dictionary:
	if tasks != null:
		for row: Dictionary in POINTS:
			if for_toon(row, tasks) and not earned(row, tasks):
				return row
	return {}


## Whether finishing this task gives a point. Only the last task of a step does.
static func pays(info: Dictionary, tasks: ToonTasks) -> bool:
	if not info.has("lane") or tasks == null or not tasks._pays(info):
		return false
	for row: Dictionary in POINTS:
		if row["lane"] == info["lane"] and for_toon(row, tasks) and not earned(row, tasks):
			return tasks._line_at(String(row["lane"])) == int(row["step"]) - 1
	return false


# ---- Taking the points back ----

static func reset_cost() -> int:
	_load()
	return RESET_COST if _resets > 0 else 0


## Only an HQ Officer can do it.
static func at_officer() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	return tree != null and tree.current_scene != null and _PLACES.has_officers(tree.current_scene.scene_file_path)


static func reset() -> bool:
	_load()
	if _known.is_empty() or not at_officer():
		return false
	var cost := reset_cost()
	if cost > 0 and not bool((load("res://scenes/toons/jellybeans.gd") as GDScript).call("take_beans", cost)):
		return false
	_known.clear()
	_resets += 1
	_save()
	return true


# ---- The lesson ----

## True once for each Toon, when they have a point and nobody has told them what it is for.
static func take_lesson(tasks: ToonTasks) -> bool:
	_load()
	if _told or _av == 0 or points_earned(tasks) == 0:
		return false
	_told = true
	_save()
	return true


# ---- What the skills do ----

## Laff on top of what a treasure gives.
static func treasure_laff() -> int:
	return 2 if knows("sweet") else 0


## Gags on top of what the pouch holds.
static func pouch_room() -> int:
	return 5 if knows("bag") else 0


## Percent on top of a Toon's own boosts.
static func more_beans() -> int:
	return 10 if knows("beans") else 0


static func more_promotion() -> int:
	return 10 if knows("fine") else 0


static func run_speed() -> float:
	return 1.05 if knows("feet") else 1.0


static func stash_ready() -> bool:
	return knows("stash") and _DAYS.stamp("daily") != _stash_day


## Fills the pouch, the strongest gags first. Gives back how many went in. A pouch that was full
## already does not use up the day.
static func open_stash() -> int:
	if not stash_ready():
		return 0
	var loadout := ToonLoadout.in_play()
	var had := loadout.gag_count()
	loadout.max_out()
	var added := loadout.gag_count() - had
	if added > 0:
		_stash_day = _DAYS.stamp("daily")
		_save()
	return added


# ---- Skills in battles. The district runs those: see battle_skills.gd ----

## Goes to the district with the Toon's other saves.
static func for_district() -> Array:
	_sent = _ready_skills()
	return _sent


## Last Laugh is left out while it is used up.
static func _ready_skills() -> Array:
	_load()
	var used_up := _laughed_at != "" and _laughed_at == laugh_place()
	return _BATTLE.TOLD.filter(func(id: String) -> bool: return _known.has(id) and not (id == "laugh" and used_up))


## At the start of a battle, when the district has to hear that Last Laugh is back.
static func catch_up() -> void:
	if _ready_skills() != _sent:
		ToonNet.keep_toon()


## The Cog building, facility or boss fight this Toon is in, or "". Each visit is a new one.
static func laugh_place() -> String:
	var tree := Engine.get_main_loop() as SceneTree
	var scene := tree.current_scene if tree != null else null
	if scene == null:
		return ""
	var file := scene.scene_file_path.get_file()
	if file == "sellbot_factory.tscn":
		return "factory:%d" % int((load("res://scenes/cog_hq/factory_elevator.gd") as GDScript).get("trip_id"))
	var trips := load("res://scenes/cog_hq/facility_trips.gd") as GDScript
	if String(trips.call("kind_of", file.get_basename())) != "" or bool(trips.call("inside", file)):
		return "%s:%d" % [file, int((trips.call("mine") as Dictionary).get("trip", 0))]
	var tower := scene.get_node_or_null("CogBuilding")
	if tower != null and not (tower.call("ride_view") as Dictionary).is_empty():
		return "building:%d" % int((tower.call("_mine") as Dictionary).get("id", 0))
	return ""


## A hit from something other than a Cog's turn in a battle, like a stomper or a boss. Gives back
## how much of it is left.
static func last_laugh(hp: int, damage: int) -> int:
	if hp < _BATTLE.LAUGH_FROM or damage < hp or not knows("laugh"):
		return damage
	var place := laugh_place()
	if place == "" or place == _laughed_at:
		return damage
	note_laugh(true)
	return hp - 1


## It is used up until the next place. In a battle the number over the Toon says so.
static func note_laugh(aloud := false) -> void:
	_laughed_at = laugh_place()
	ToonNet.keep_toon.call_deferred()
	if aloud:
		_say_laugh.call_deferred()


static func _say_laugh() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var toon := tree.current_scene.get_node_or_null("PlaygroundToon") if tree != null and tree.current_scene != null else null
	var actor: Node3D = toon.call("battle_actor") if toon != null else null
	if actor != null:
		ToonSpeech.speak(actor, "Ha ha! You'll have to do better than that!")


## 1 in 10 Cogs.
static func counts_twice() -> bool:
	return knows("twice") and randi() % 10 == 0


## 1 in 5 SOS cards.
static func keeps_card() -> bool:
	return knows("friends") and randi() % 5 == 0


## The playgrounds whose streets Local Hero opens.
static func hero_hoods(tasks: ToonTasks) -> Array[int]:
	var hoods: Array[int] = []
	if tasks != null and knows("hero"):
		for row: Dictionary in POINTS:
			if row.has("boss") and earned(row, tasks):
				hoods.append(int(row["boss"]))
	return hoods


# ---- The save ----

static func _load() -> void:
	var av := ToonRoster.avatar_id()
	if av == _av:
		return
	_av = av
	_known.clear()
	_resets = 0
	_stash_day = 0
	_told = false
	_laughed_at = ""
	_sent = []
	changes += 1
	if av <= 0:
		return
	var row: Dictionary = _SAVES.row(PATH, ToonRoster.selected_index())
	if row.get("known") is Array:
		for id: Variant in row["known"] as Array:
			if id is String and not skill(id).is_empty() and not _known.has(id):
				_known.append(id)
	_resets = _whole(row.get("resets"))
	_stash_day = _whole(row.get("stash"))
	_told = row.get("told") == true


static func _whole(raw: Variant) -> int:
	return int(raw) if (raw is float or raw is int) and is_finite(float(raw)) else 0


static func _save() -> void:
	changes += 1
	if _av > 0:
		_SAVES.keep(PATH, ToonRoster.selected_index(), {"known": Array(_known), "resets": _resets, "stash": _stash_day, "told": _told})
		catch_up()
