extends RefCounted

## The Chairman's Henchmen, the elite Cogs of Cog Nation. A Henchman is a regular Cog with
## "henchman" set in its row. It wears a black suit, has half again as much health and gives
## half again as much promotion experience.

const _LEVELS := preload("res://scenes/cogs/cog_levels.gd")
const _ART := "res://assets/cogs/henchmen/"
const TITLE := "Chairman's Henchman"
const MORE := 1.5
## Out of the Henchmen at level 10 and below, how many are one of the four smallest Cogs.
const SMALL := 0.5
## The streets and the city of Cog Nation. Nobody else walks there, and no invasion gets in.
const _HOME := 20000
const HOME_STREETS: Array[String] = ["pipeline_pass", "red_tape_row", "cog_city"]
const _PARTS: Dictionary[String, String] = {"torso": "blazer", "arms": "sleeve", "legs": "leg"}
## The pictures of a Skelecog that have a black version, and its name.
const _BONES: Dictionary[String, String] = {
	"metal": "metal", "rib": "rib", "gear": "gear", "spring": "spring", "hook": "hook", "ceo_11": "prop",
	"chest": "chest", "tie": "tie",
}

static var _kept: Dictionary[String, Texture2D] = {}


static func at_home(zone: int) -> bool:
	return zone - posmod(zone, 1000) == _HOME


static func health(usual: int) -> int:
	return roundi(usual * MORE)


## Promotion experience. Halves are rounded up.
static func merits(usual: int) -> int:
	return ceili(usual * MORE)


## Turns a Cog picked for a street in Cog Nation into a Henchman of the same department and
## level. Every one has its own chance to be a Skelecog, a Waiter and so on.
static func enlist(cog: Dictionary, catalog: Array) -> Dictionary:
	var level := int(cog.get("level", 1))
	var made := cog
	var type := pick_type(level)
	for item: Variant in catalog:
		if item is Dictionary and int((item as Dictionary).get("type", 0)) == type and String((item as Dictionary).get("dept", "")) == String(cog.get("dept", "")):
			made = (item as Dictionary).duplicate()
			break
	made["level"] = level
	made["henchman"] = true
	return made


## The chance of each tier at this level, as {tier: chance}. The bigger four share theirs like
## any other Cogs do.
static func odds(level: int) -> Dictionary:
	var small := SMALL if level <= _LEVELS.LOW_TOP else 0.0
	var out := {}
	if small > 0.0:
		for type: int in range(1, _LEVELS.LOW_TIERS + 1):
			out[type] = small / _LEVELS.LOW_TIERS
	var usual := _LEVELS.odds(level)
	var total := 0.0
	for type: int in usual:
		total += float(usual[type]) if type > _LEVELS.LOW_TIERS else 0.0
	for type: int in usual:
		if type > _LEVELS.LOW_TIERS:
			out[type] = (1.0 - small) * float(usual[type]) / total
	return out


static func pick_type(level: int) -> int:
	var roll := randf()
	var chances := odds(level)
	for type: int in chances:
		roll -= float(chances[type])
		if roll < 0.0:
			return type
	return chances.keys().back()


## What a Henchman wears, as often as a random invasion would.
static func pick_look() -> Dictionary:
	var total := 0
	for look: Dictionary in CogRules.SUITS:
		total += int(look["rarity"])
	var roll := randi() % total
	for look: Dictionary in CogRules.SUITS:
		roll -= int(look["rarity"])
		if roll < 0:
			return look
	return {}


## The black cloth for the "torso", "arms" or "legs", or null for any other part.
static func cloth(part: String, dept: String, waiter: bool) -> Texture2D:
	if not _PARTS.has(part):
		return null
	return _picture(("waiter_" if waiter else "suit_") + _PARTS[part], dept)


## The black version of one of a Skelecog's pictures, or null when it has none.
static func bones(old: Texture2D, dept: String) -> Texture2D:
	var called := old.resource_path.get_file().get_basename() if old != null else ""
	return _picture("bones_" + _BONES[called], dept) if _BONES.has(called) else null


## Some pictures come in every department's color. One without its own borrows the Bossbots'.
static func _picture(called: String, dept: String) -> Texture2D:
	var key := called + "_" + dept
	if not _kept.has(key):
		for path: String in [_ART + key + ".png", _ART + called + ".png", _ART + called + "_c.png"]:
			if ResourceLoader.exists(path):
				_kept[key] = load(path) as Texture2D
				break
	return _kept.get(key)
