extends RefCounted

## The Cog Strongholds: the hardest Cog buildings there are, one for each department, in the
## walls of Pipeline Pass. They always belong to the Cogs, so nobody ever takes one back, and
## any number of groups can be inside one at a time.
##
## boss_places.gd hands these out next to the mini-bosses' buildings, and building_runs.gd runs
## a visit the same way: a waiting room, and then the lift. Here it stops at six floors. The
## models come from tools/pipeline_pass/strongholds.py.

const SLUG := "pipeline_pass"
const ZONE := 20100
## The waiting room counts as one.
const FLOORS := 7
const BEANS := 750
## Which SOS Toons the prize is picked from. 4 and up is the best kind.
const SOS := 5
const WHAT := "a Cog Stronghold"

const _ART := "res://assets/cog_nation/"
const _ROOMS := {
	"lobby": _ART + "deep_lobby.glb", "press": _ART + "deep_press.glb", "forge": _ART + "deep_forge.glb",
	"store": _ART + "deep_store.glb", "office": _ART + "deep_office.glb",
}
const _WIN: Array = [_ART + "deep_banner.glb"]
const _WON := ""
const _LOST := "The Cogs kept their Stronghold. You can try again."

## What each floor is like for four Toons: its room, the lowest and the highest level, how many
## Cogs come up after the first row, and the chance of a v2.0. "bare" is a floor of Skelecogs.
const _STORIES: Array[Dictionary] = [
	{"room": "lobby"},
	{"room": "press", "low": 10, "high": 11, "more": 2, "twice": 0.0},
	{"room": "forge", "low": 11, "high": 12, "more": 3, "twice": 0.0},
	{"room": "store", "low": 11, "high": 12, "more": 4, "twice": 0.0, "bare": true},
	{"room": "press", "low": 12, "high": 13, "more": 4, "twice": 0.25},
	{"room": "forge", "low": 13, "high": 14, "more": 4, "twice": 0.5},
	{"room": "office", "low": 13, "high": 14, "more": 4, "twice": 0.5},
]
## The Cogs in here are all at least this high up in the company.
const _LEAST_TYPE := 5

## block also says where its rooms are, so these are far enough apart for the widest one.
const OFFICES := {
	"deep_bossbot": {
		"slug": SLUG, "block": 2, "zone": ZONE, "floors": FLOORS, "deep": true, "title": "Boring Meetings", "track": "c",
		"boss": {"code": "tbc", "name": "The Head of Boring", "level": 15, "size": 1.3, "more_hp": Vector2i(0, 90)},
		"rooms": _ROOMS, "lift": _ART + "deep_lift.glb", "ahead": [], "win": _WIN, "won": _WON, "lost": _LOST,
	},
	"deep_cashbot": {
		"slug": SLUG, "block": 5, "zone": ZONE, "floors": FLOORS, "deep": true, "title": "Deep Pockets", "track": "m",
		"boss": {"code": "rb", "name": "The Sinking Fund", "level": 15, "size": 1.3, "more_hp": Vector2i(0, 90)},
		"rooms": _ROOMS, "lift": _ART + "deep_lift.glb", "ahead": [], "win": _WIN, "won": _WON, "lost": _LOST,
	},
	"deep_protobot": {
		"slug": SLUG, "block": 8, "zone": ZONE, "floors": FLOORS, "deep": true, "title": "Test Tubes", "track": "p",
		"boss": {"code": "cl", "name": "The Control Group", "level": 15, "size": 1.3, "more_hp": Vector2i(0, 90)},
		"rooms": _ROOMS, "lift": _ART + "deep_lift.glb", "ahead": [], "win": _WIN, "won": _WON, "lost": _LOST,
	},
	"deep_lawbot": {
		"slug": SLUG, "block": 11, "zone": ZONE, "floors": FLOORS, "deep": true, "title": "The Hole Truth", "track": "l",
		"boss": {"code": "bw", "name": "The Fine Printer", "level": 15, "size": 1.3, "more_hp": Vector2i(0, 90)},
		"rooms": _ROOMS, "lift": _ART + "deep_lift.glb", "ahead": [], "win": _WIN, "won": _WON, "lost": _LOST,
	},
	"deep_sellbot": {
		"slug": SLUG, "block": 14, "zone": ZONE, "floors": FLOORS, "deep": true, "title": "Pressure Sales", "track": "s",
		"boss": {"code": "mh", "name": "The Hard Seller", "level": 15, "size": 1.3, "more_hp": Vector2i(0, 90)},
		"rooms": _ROOMS, "lift": _ART + "deep_lift.glb", "ahead": [], "win": _WIN, "won": _WON, "lost": _LOST,
	},
}


static func of(id: String) -> Dictionary:
	return OFFICES.get(id, {})


static func at(slug: String, block: int) -> String:
	if slug != SLUG:
		return ""
	for id: String in OFFICES:
		if int(OFFICES[id]["block"]) == block:
			return id
	return ""


static func room(story: int) -> String:
	return String(_STORIES[clampi(story, 0, _STORIES.size() - 1)]["room"])


static func depth(kind: String) -> float:
	return 37.5 if kind == "office" else 40.0


## The Cogs of one floor, as what each one should be: type, level, bare, twice, boss and wave.
## Wave 0 is there when the lift opens. The next one comes up once those are beaten.
static func plan(story: int, party: int) -> Array[Dictionary]:
	const SCALE := preload("res://scenes/cog_hq/party_scale.gd")
	var about := _STORIES[clampi(story, 1, _STORIES.size() - 1)]
	var row := SCALE.row_size(party)
	var more := maxi(int(about["more"]) - (4 - clampi(party, 1, 4)), 1)
	var top := story == _STORIES.size() - 1
	var made: Array[Dictionary] = []
	for index: int in row + more:
		var level := SCALE.level(randi_range(int(about["low"]), int(about["high"])), party)
		made.append({
			"type": randi_range(_LEAST_TYPE, 8), "level": level, "bare": bool(about.get("bare", false)),
			"twice": not bool(about.get("bare", false)) and randf() < float(about["twice"]), "boss": false, "wave": 0 if index < row else 1,
		})
	# The boss comes up last, in the middle of what is left.
	if top:
		made[row + mini(1, more - 1)]["boss"] = true
	return made
