class_name ToonLoadout
extends RefCounted

## The gags and laff a toon carries. Tracks follow ToontownBattleGlobals:
## toon-up, trap, lure, sound, throw, squirt, drop. Level 0 of throw is the
## Cupcake and level 0 of squirt is the Squirting Flower.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _SAVES := preload("res://scenes/toons/toon_saves.gd")
const _KNOW := preload("res://scenes/know_how/know_how.gd")
const TRACK_COUNT := 7
const LEVEL_COUNT := 7
const TOON_UP := 0
const THROW := 4
const SQUIRT := 5
const START_HP := 15
const NEXT_GAG := 10
const POCKET := 10
## A new toon holds 20 gags. ~max raises the pouch to the game limit.
const CARRY := 20
const MAX_CARRY := 120
## The most Laff a Toon can earn. It goes up when there is a new way to earn some.
const MAX_LAFF := 173
## The most Laff any Toon can ever have. Only the testing words go past MAX_LAFF.
const TOP_LAFF := 200
## A battle choice with this track calls an online friend. Its level is that friend's number.
const CALL_FRIEND := -8
const SKILL_CREDIT := 1


## InventoryNew.setDetailCredit. level + 1 is one use, times the fight's credit.
static func experience_line(level: int, mult: float) -> String:
	var shown := snappedf(float(level + 1) * mult, 0.1)
	if is_equal_approx(shown, roundf(shown)):
		return "Experience: %d" % int(roundf(shown))
	return "Experience: %.1f" % shown


## BattleCalculatorAI.itemIsCredit. Gag level 0 is tier 1. creditLevel is the
## highest cog's displayed level (SuitBase.getActualLevel), so a tier 4 gag
## (level 3) earns nothing from a level 3 cog, and a tier 5 gag does from a
## level 5 cog.
static func earns_experience(gag_level: int, cog_level: int) -> bool:
	return gag_level >= 0 and gag_level < cog_level


## Highest displayed level among cogs still standing at the start of the round.
static func credit_level(cogs: Array) -> int:
	var highest := 0
	for item in cogs:
		if not (item is Dictionary):
			continue
		var suit: Dictionary = item
		if int(suit.get("hp", 0)) <= 0:
			continue
		highest = maxi(highest, int(suit.get("level", 1)))
	return highest

# ToontownBattleGlobals AvPropDamage, level by level, and AvPropAccuracy.
const _DAMAGE_MIN: Array = [
	[8, 15, 25, 40, 60, 90, 210],
	[10, 18, 30, 45, 60, 90, 195],
	[0, 0, 0, 0, 0, 0, 0],
	[3, 5, 9, 14, 19, 25, 90],
	[4, 8, 14, 24, 36, 48, 120],
	[3, 6, 10, 18, 27, 36, 105],
	[10, 18, 30, 45, 60, 85, 180],
]
const _DAMAGE_MAX: Array = [
	[10, 18, 30, 45, 70, 120, 210],
	[12, 20, 35, 50, 70, 180, 195],
	[0, 0, 0, 0, 0, 0, 0],
	[4, 7, 11, 16, 21, 50, 90],
	[6, 10, 17, 27, 40, 100, 120],
	[4, 8, 12, 21, 30, 80, 105],
	[10, 18, 30, 45, 60, 170, 180],
]
# ToontownBattleGlobals.Levels. A gag's damage climbs from its minimum at
# the first point to its maximum at the next point. The last gag of a track
# runs on to MaxSkill (regMaxSkill + UberSkill).
const _SKILL: Array = [
	[0, 20, 200, 800, 2000, 6000, 10000],
	[0, 20, 100, 800, 2000, 6000, 10000],
	[0, 20, 100, 800, 2000, 6000, 10000],
	[0, 40, 200, 1000, 2500, 7500, 10000],
	[0, 10, 50, 400, 2000, 6000, 10000],
	[0, 10, 50, 400, 2000, 6000, 10000],
	[0, 20, 100, 500, 2000, 6000, 10000],
]
const _MAX_SKILL := 10500


static func max_skill() -> int:
	return _MAX_SKILL
const _ACCURACY: Array = [
	[70, 70, 70, 70, 70, 70, 100],
	[0, 0, 0, 0, 0, 0, 0],
	[50, 50, 60, 60, 70, 70, 90],
	[95, 95, 95, 95, 95, 95, 95],
	[75, 75, 75, 75, 75, 75, 75],
	[95, 95, 95, 95, 95, 95, 95],
	[50, 50, 50, 50, 50, 50, 50],
]

const TRACK_NAMES: PackedStringArray = [
	"Toon-Up", "Trap", "Lure", "Sound", "Throw", "Squirt", "Drop",
]
const TRACK_COLORS: Array[Color] = [
	Color(211.0 / 255.0, 148.0 / 255.0, 255.0 / 255.0),
	Color(249.0 / 255.0, 255.0 / 255.0, 93.0 / 255.0),
	Color(79.0 / 255.0, 190.0 / 255.0, 76.0 / 255.0),
	Color(93.0 / 255.0, 108.0 / 255.0, 239.0 / 255.0),
	Color(255.0 / 255.0, 145.0 / 255.0, 66.0 / 255.0),
	Color(255.0 / 255.0, 65.0 / 255.0, 199.0 / 255.0),
	Color(67.0 / 255.0, 243.0 / 255.0, 255.0 / 255.0),
]
const GAG_NAMES: Array = [
	["Feather", "Megaphone", "Lipstick", "Bamboo Cane", "Pixie Dust", "Juggling Balls", "High Dive"],
	["Banana Peel", "Rake", "Marbles", "Quicksand", "Trapdoor", "TNT", "Railroad"],
	["$1 Bill", "Small Magnet", "$5 Bill", "Big Magnet", "$10 Bill", "Hypno-goggles", "Presentation"],
	["Bike Horn", "Whistle", "Bugle", "Aoogah", "Elephant Trunk", "Foghorn", "Opera Singer"],
	["Cupcake", "Fruit Pie Slice", "Cream Pie Slice", "Whole Fruit Pie", "Whole Cream Pie", "Birthday Cake", "Wedding Cake"],
	["Squirting Flower", "Glass of Water", "Squirt Gun", "Seltzer Bottle", "Fire Hose", "Storm Cloud", "Geyser"],
	["Flower Pot", "Sandbag", "Anvil", "Big Weight", "Safe", "Grand Piano", "Toontanic"],
]

const _PATH := "user://toon_loadout.json"

signal hp_changed(current: int, maximum: int)

var hp := START_HP
var max_hp := START_HP
var max_carry := CARRY
## An Uber Toon's Laff never goes over this. 0 is no limit. It is picked in Make a Toon and is
## below zero until the Toontorial is over, since the Flunky's lesson needs 15 Laff.
var laff_cap := 0
## Permadeath, picked in Make a Toon: the first time this Toon goes sad, Pick a Toon asks the
## player to let them go for good or to keep them without permadeath.
## 0 is off, and it is below zero until the Toontorial is over, like the limit above.
var one_life := 0
## They went sad and the player kept them, so permadeath is over for this Toon.
const SPARED := 2
## They went sad, so Pick a Toon asks what happens to them. It is saved, and quitting does not get out of it.
var fallen := false
var _counts: Array = []
var _unlocked: Array = []
var _exp: Array[int] = []
## checkGagBonus. -1 means no gag of that track is organic yet.
var _organic: Array[int] = []
var _slot := -1
# The tutorial Flunky fight sets this. It is not written into the save.
var _tutorial_accuracy := false


func grant_tutorial_accuracy() -> void:
	_tutorial_accuracy = true


func clear_tutorial_accuracy() -> void:
	_tutorial_accuracy = false


func rolled_accuracy(track: int, level: int) -> int:
	if _tutorial_accuracy:
		return 100
	if track == 2 and is_organic(track, level):
		return _LURE_ORGANIC[clampi(level, 0, _LURE_ORGANIC.size() - 1)]
	return gag_accuracy(track, level)


func is_organic(track: int, level: int) -> bool:
	if track < 0 or track >= _organic.size() or level < 0:
		return false
	return _organic[track] >= level


func organic_levels() -> Array:
	var row: Array = []
	for level in _organic:
		row.append(int(level))
	return row


## A ripe gag tree covers that level and every weaker gag on the track.
func raise_organic(track: int, level: int) -> void:
	if track < 0 or track >= _organic.size() or level < 0:
		return
	if _organic[track] >= level:
		return
	_organic[track] = level
	save()


static func for_selected() -> ToonLoadout:
	return for_slot(ToonRoster.selected_index())


## The copy the Toon on the screen is using, which the laff meter follows.
## A separate copy would leave the meter behind, and the next save would undo it.
static func in_play() -> ToonLoadout:
	var tree := Engine.get_main_loop() as SceneTree
	var toon := tree.current_scene.get_node_or_null("PlaygroundToon") if tree != null and tree.current_scene != null else null
	if toon != null and toon.has_method("battle_loadout"):
		var live := toon.call("battle_loadout") as ToonLoadout
		if live != null and live._slot == ToonRoster.selected_index():
			return live
	return for_selected()


static func for_slot(index: int) -> ToonLoadout:
	var loadout := ToonLoadout.new()
	loadout._slot = index
	loadout._blank()
	loadout._load()
	return loadout


static func reset_slot(index: int) -> void:
	if index < 0 or index >= ToonRoster.SLOT_COUNT:
		return
	var loadout := ToonLoadout.new()
	loadout._slot = index
	loadout._blank()
	loadout.hp = START_HP
	loadout.max_hp = START_HP
	loadout.max_carry = CARRY
	loadout.save()


func gag_name(track: int, level: int) -> String:
	var edited := String(_gag_edit(track, level).get("name", ""))
	if not edited.is_empty():
		return edited
	if track < 0 or track >= GAG_NAMES.size():
		return ""
	var names: Array = GAG_NAMES[track]
	if level < 0 or level >= names.size():
		return ""
	return String(names[level])


func count_of(track: int, level: int) -> int:
	if not _valid(track, level):
		return 0
	return int(_counts[track][level])


func unlocked(track: int, level: int) -> bool:
	if not _valid(track, level):
		return false
	return bool(_unlocked[track][level])


func set_gag(track: int, level: int, amount: int, owned: bool) -> void:
	if not _valid(track, level):
		return
	_unlocked[track][level] = owned
	_counts[track][level] = maxi(amount, 0)


## InventoryBase.zeroInv. Going sad empties every pocket, including the level 7 gag.
func zero_gags() -> void:
	for track in TRACK_COUNT:
		for level in LEVEL_COUNT:
			if _valid(track, level):
				_counts[track][level] = 0


## Going sad. Soft Landing keeps half of the gags.
func spill_gags() -> void:
	if not _in_play() or not _KNOW.knows("landing"):
		zero_gags()
		return
	for track in TRACK_COUNT:
		for level in LEVEL_COUNT:
			if _valid(track, level):
				_counts[track][level] = preload("res://scenes/know_how/battle_skills.gd").landed(int(_counts[track][level]), level)


## Whether this is the Toon being played, whose Know-How counts.
func _in_play() -> bool:
	return _slot >= 0 and _slot == ToonRoster.selected_index()


func spend_gag(track: int, level: int) -> bool:
	if count_of(track, level) <= 0:
		return false
	_counts[track][level] = count_of(track, level) - 1
	return true


func refund_gag(track: int, level: int) -> void:
	if not _valid(track, level):
		return
	_unlocked[track][level] = true
	_counts[track][level] = count_of(track, level) + 1


func experience_of(track: int) -> int:
	if track < 0 or track >= _exp.size():
		return 0
	return _exp[track]


## InventoryNew.getCurAndNextExpValues. The bar runs up to the next gag's point.
func next_skill(track: int) -> int:
	return goal_for(track, experience_of(track))


## The next ToontownBattleGlobals.Levels point above this much experience.
func goal_for(track: int, the_exp: int) -> int:
	if track < 0 or track >= _SKILL.size():
		return _MAX_SKILL
	var points: Array = _SKILL[track]
	for amount in points:
		var point := int(amount)
		if the_exp < point:
			return point
	return _MAX_SKILL


## Every point is kept, including the ones past a gag this reward just unlocked.
## The only stop is max skill.
func add_experience(track: int, amount: int) -> int:
	if track < 0 or track >= _exp.size() or amount <= 0:
		return 0
	var room := _MAX_SKILL - _exp[track]
	var kept := mini(amount, maxi(room, 0))
	_exp[track] += kept
	return kept


func set_experience(track: int, amount: int) -> void:
	if track < 0 or track >= _exp.size():
		return
	_exp[track] = maxi(amount, 0)


## A quit or a crash leaves the Flunky's experience and any lost Laff on the
## bank row. merge_exp keeps the higher number, so this writes the lesson's
## starting values directly. A playground toon never comes back through here.
func resume_tutorial() -> void:
	for track in TRACK_COUNT:
		if track < _exp.size():
			_exp[track] = 0
	set_hp(max_hp, max_hp)
	ToonNet.silence_keep(true)
	save()
	ToonNet.silence_keep(false)
	var avatar := ToonRoster.avatar_id()
	ToonNet.persist_exp(avatar, track_experience(), true)
	ToonNet.persist_laff(avatar, hp, max_hp)


## InventoryBase.calcTotalProps. Level 7 gags are carried, but they do not
## take a spot in the pouch.
func gag_count() -> int:
	return _regular_count()


## InventoryBase CarryLimits. The row is Experience.getExpLevel, the highest
## gag the toon has trained. Trap holds fewer of each gag than the other tracks.
const _CARRY_STANDARD: Array = [
	[10, 0, 0, 0, 0, 0, 0],
	[10, 5, 0, 0, 0, 0, 0],
	[15, 10, 5, 0, 0, 0, 0],
	[20, 15, 10, 5, 0, 0, 0],
	[25, 20, 15, 10, 3, 0, 0],
	[30, 25, 20, 15, 7, 3, 0],
	[30, 25, 20, 15, 7, 3, 1],
]
const _CARRY_TRAP: Array = [
	[5, 0, 0, 0, 0, 0, 0],
	[7, 3, 0, 0, 0, 0, 0],
	[10, 7, 3, 0, 0, 0, 0],
	[15, 10, 7, 3, 0, 0, 0],
	[15, 15, 10, 5, 3, 0, 0],
	[20, 15, 15, 10, 5, 2, 0],
	[20, 15, 15, 10, 5, 2, 1],
]
## Level 6 is the boss gag. LAST_REGULAR_GAG_LEVEL is 5, and the shop will not sell it.
const LAST_REGULAR := 5


## ToontownBattleGlobals.Levels. The detail panel stops drawing a track here.
static func skill_at(track: int, level: int) -> int:
	if track < 0 or track >= _SKILL.size():
		return 0
	var points: Array = _SKILL[track]
	if level < 0 or level >= points.size():
		return 0
	return int(points[level])


## Experience.getExpLevel. Skill at or past a gag's point counts as that level.
func skill_level(track: int) -> int:
	if track < 0 or track >= _SKILL.size():
		return 0
	var points: Array = _SKILL[track]
	var the_exp := experience_of(track)
	var level := 0
	for index in points.size():
		if the_exp >= int(points[index]):
			level = index
	return level


## DistributedToon avatar details: laff plus the seven tracks, level by level.
func detail_card() -> Dictionary:
	var the_exp: Array = []
	var open: Array = []
	var counts: Array = []
	for track in TRACK_COUNT:
		the_exp.append(experience_of(track))
		open.append(1 if track_open(track) else 0)
		for level in LEVEL_COUNT:
			counts.append(count_of(track, level))
	return {"hp": hp, "max": max_hp, "exp": the_exp, "open": open, "counts": counts}


## A new toon starts with throw and squirt. Later tracks open when one gag is owned.
func track_open(track: int) -> bool:
	if track == THROW or track == SQUIRT:
		return true
	if experience_of(track) > 0:
		return true
	for level in LEVEL_COUNT:
		if unlocked(track, level):
			return true
	return false


func gag_usable(track: int, level: int) -> bool:
	if not _valid(track, level) or not track_open(track):
		return false
	var points: Array = _SKILL[track]
	var need := int(points[level])
	var edited := _gag_edit(track, level)
	if edited.has("skill"):
		need = int(edited["skill"])
	if bool(edited.get("off", false)):
		return false
	return experience_of(track) >= need


func carry_limit(track: int, level: int) -> int:
	if not _valid(track, level):
		return 0
	var table: Array = _CARRY_TRAP if track == 1 else _CARRY_STANDARD
	var row: Array = table[clampi(skill_level(track), 0, table.size() - 1)]
	return int(row[level])


## InventoryBase.addItem. A positive result is the new count. 0 means the toon
## has not trained that gag, -1 means that pocket is full, -2 means the pouch is.
func purchase(track: int, level: int) -> int:
	if not gag_usable(track, level) or level > LAST_REGULAR:
		return 0
	if count_of(track, level) >= carry_limit(track, level):
		return -1
	if pouch_full():
		return -2
	var next := count_of(track, level) + 1
	set_gag(track, level, next, true)
	save()
	return next


func toss_gag(track: int, level: int) -> bool:
	if count_of(track, level) <= 0:
		return false
	set_gag(track, level, count_of(track, level) - 1, true)
	save()
	return true


func pouch_full() -> bool:
	return _regular_count() >= pouch_size()


## How many gags fit. max_carry is what the ToonTasks gave, and the Bigger Bag skill comes on top.
func pouch_size() -> int:
	return max_carry + (_KNOW.pouch_room() if _in_play() else 0)


func _regular_count() -> int:
	var total := 0
	for track in TRACK_COUNT:
		for level in LAST_REGULAR + 1:
			total += count_of(track, level)
	return total


## ToontownBattleGlobals.getDamageBonus. Ten percent, and at least one.
static func damage_bonus(dealt: int) -> int:
	if dealt <= 0:
		return 0
	var bonus := int(float(dealt) * 0.1)
	if bonus < 1:
		bonus = 1
	return bonus


## ToontownBattleGlobals.getAvPropDamage. Experience between this gag's
## skill point and the next one climbs from the minimum damage to the maximum.
## organic is checkGagBonus for the toon who used the gag.
static func gag_damage(track: int, level: int, the_exp: int, organic: bool = false) -> int:
	if track < 0 or track >= _DAMAGE_MIN.size():
		return 0
	var lows: Array = _DAMAGE_MIN[track]
	var highs: Array = _DAMAGE_MAX[track]
	if level < 0 or level >= lows.size():
		return 0
	var edited := _gag_edit(track, level)
	if bool(edited.get("off", false)):
		return 0
	var low := int(edited["min"]) if edited.has("min") else int(lows[level])
	var high := int(edited["max"]) if edited.has("max") else int(highs[level])
	if high <= low:
		return low + (damage_bonus(low) if organic else 0)
	var points: Array = _SKILL[track]
	var min_exp := int(points[level])
	if edited.has("skill"):
		min_exp = int(edited["skill"])
	var max_exp := _MAX_SKILL
	if level + 1 < points.size():
		max_exp = int(points[level + 1])
	var exp_val := mini(the_exp, max_exp)
	var per_point := float(max_exp - min_exp + 1) / float(high - low + 1)
	var dealt := int(floor(float(exp_val - min_exp) / per_point)) + low
	if dealt <= 0:
		dealt = low
	if organic:
		dealt += damage_bonus(dealt)
	return dealt


static func gag_accuracy(track: int, level: int) -> int:
	if track < 0 or track >= _ACCURACY.size():
		return 0
	var row: Array = _ACCURACY[track]
	if level < 0 or level >= row.size():
		return 0
	var edited := _gag_edit(track, level)
	var percent := int(edited["accuracy"]) if edited.has("accuracy") else int(row[level])
	# Trap stores 0 because it does not roll this table.
	if percent <= 0:
		return 100
	return percent


const _GAG_EDITS := "user://dev_gags.json"
static var _gag_edits: Dictionary = {}
static var _gag_edits_ready := false


static func gag_record(track: int, level: int) -> Dictionary:
	if track < 0 or track >= TRACK_COUNT or level < 0 or level >= LEVEL_COUNT:
		return {}
	var edited := _gag_edit(track, level)
	var lows: Array = _DAMAGE_MIN[track]
	var highs: Array = _DAMAGE_MAX[track]
	var points: Array = _SKILL[track]
	var row: Array = _ACCURACY[track]
	var names: Array = GAG_NAMES[track]
	return {
		"name": String(edited["name"]) if edited.has("name") else String(names[level]),
		"min": int(edited["min"]) if edited.has("min") else int(lows[level]),
		"max": int(edited["max"]) if edited.has("max") else int(highs[level]),
		"accuracy": int(edited["accuracy"]) if edited.has("accuracy") else int(row[level]),
		"skill": int(edited["skill"]) if edited.has("skill") else int(points[level]),
		"off": bool(edited.get("off", false)),
	}


static func store_gag(track: int, level: int, record: Dictionary) -> String:
	if track < 0 or track >= TRACK_COUNT or level < 0 or level >= LEVEL_COUNT:
		return "That gag is outside the seven tracks."
	var table := _gag_table()
	table["%d:%d" % [track, level]] = {
		"name": String(record.get("name", "")),
		"min": int(record.get("min", 0)),
		"max": int(record.get("max", 0)),
		"accuracy": int(record.get("accuracy", 0)),
		"skill": int(record.get("skill", 0)),
		"off": bool(record.get("off", false)),
	}
	_gag_edits = table
	_write_gag_edits()
	return ""


static func gag_edited(track: int, level: int) -> bool:
	return not _gag_edit(track, level).is_empty()


static func restore_gag(track: int, level: int) -> void:
	var table := _gag_table()
	table.erase("%d:%d" % [track, level])
	_gag_edits = table
	_write_gag_edits()


static func _gag_edit(track: int, level: int) -> Dictionary:
	var raw: Variant = _gag_table().get("%d:%d" % [track, level], {})
	if raw is Dictionary:
		return raw
	return {}


static func _gag_table() -> Dictionary:
	if not _gag_edits_ready:
		_gag_edits_ready = true
		if _SAFE.has(_GAG_EDITS):
			var parsed: Variant = JSON.parse_string(_SAFE.read(_GAG_EDITS))
			if typeof(parsed) == TYPE_DICTIONARY:
				_gag_edits = parsed
	var snap := ToonNet.latest("dev:gags")
	var shared: Variant = snap.get("edits", null)
	if shared is Dictionary:
		return (shared as Dictionary).duplicate(true)
	return _gag_edits.duplicate(true)


static func _write_gag_edits() -> void:
	_SAFE.write(_GAG_EDITS, JSON.stringify(_gag_edits, "\t"))
	ToonNet.share_dev("gags", {"edits": _gag_edits})


## The inventory names a gag from its own AvPropAccuracy, not the track's
## one word. 50 and 60 were both "Low", so a $1 bill and a $5 bill read the same.
## AvLureBonusAccuracy. An organic lure uses this table instead of AvPropAccuracy.
const _LURE_ORGANIC: Array[int] = [60, 60, 70, 70, 80, 80, 100]


static func lure_organic_accuracy(level: int) -> int:
	return _LURE_ORGANIC[clampi(level, 0, _LURE_ORGANIC.size() - 1)]


static func accuracy_label(track: int, level: int, organic: bool = false) -> String:
	if track == 1:
		return "Perfect"
	var percent := gag_accuracy(track, level)
	if organic and track == 2:
		percent = _LURE_ORGANIC[clampi(level, 0, _LURE_ORGANIC.size() - 1)]
	return "%s (%d%%)" % [accuracy_word(percent), percent]


static func accuracy_word(percent: int) -> String:
	if percent >= 90:
		return "High"
	if percent >= 70:
		return "Medium"
	if percent >= 60:
		return "Low"
	return "Very Low"


## ToontownBattleGlobals.isGroup. AvPropTarget picks the row, AvPropTargetCat the level.
static func affects_group(track: int, level: int) -> bool:
	var cats: Array = [
		[0, 1, 0, 1, 0, 1, 1],
		[0, 0, 0, 0, 0, 0, 1],
		[1, 1, 1, 1, 1, 1, 1],
		[0, 0, 0, 0, 0, 0, 1],
	]
	var which: Array[int] = [0, 3, 0, 2, 3, 3, 3]
	if track < 0 or track >= which.size():
		return false
	var row: Array = cats[which[track]]
	if level < 0 or level >= row.size():
		return false
	return int(row[level]) == 1


static func affects_label(track: int, level: int = -1) -> String:
	if level < 0:
		if track == TOON_UP:
			return "One Toon"
		if track == 3 or track == 6:
			return "All Cogs"
		return "One Cog"
	if affects_group(track, level):
		if track == TOON_UP:
			return "All Other Toons"
		return "All Cogs"
	if track == TOON_UP:
		return "One Toon"
	return "One Cog"


func apply_dict(record: Dictionary) -> void:
	var limit := int(record.get("laff_cap", 0))
	if limit > 0 or laff_cap == 0:
		laff_cap = limit
	# A spared Toon stays spared, even when an older copy still has the mark.
	one_life = maxi(one_life, int(record.get("one_life", 0))) if int(record.get("one_life", 0)) > 0 else one_life
	max_hp = maxi(int(record.get("max_hp", max_hp)), 1)
	if laff_cap > 0:
		max_hp = mini(max_hp, laff_cap)
	hp = clampi(int(record.get("hp", hp)), 0, max_hp)
	max_carry = clampi(int(record.get("max_carry", max_carry)), 1, MAX_CARRY)
	var counts: Array = record.get("counts", [])
	var owned: Array = record.get("unlocked", [])
	if not counts.is_empty():
		_blank()
		for track in mini(counts.size(), TRACK_COUNT):
			var row: Array = counts[track]
			var flags: Array = owned[track] if track < owned.size() and owned[track] is Array else []
			for level in mini(row.size(), LEVEL_COUNT):
				_counts[track][level] = maxi(int(row[level]), 0)
				if level < flags.size():
					_unlocked[track][level] = bool(flags[level])
	var experience: Array = record.get("exp", [])
	for track in mini(experience.size(), TRACK_COUNT):
		_exp[track] = maxi(int(experience[track]), 0)
	var grown: Array = record.get("organic", [])
	for track in mini(grown.size(), TRACK_COUNT):
		_organic[track] = int(grown[track])
	hp_changed.emit(hp, max_hp)


func pocket_counts() -> Array:
	return _counts.duplicate(true)


func pocket_unlocked() -> Array:
	return _unlocked.duplicate(true)


func track_experience() -> Array:
	var row: Array = []
	for amount in _exp:
		row.append(int(amount))
	return row


## The most Laff this Toon can ever have.
func most_laff() -> int:
	return laff_cap if laff_cap > 0 else MAX_LAFF


## This Toon just went sad. True when it was their only life. Nothing brings them back then.
func fall() -> bool:
	if one_life != 1:
		return false
	# Saved every time, in case an older copy of this Toon was saved in between.
	fallen = true
	save()
	return true


func has_one_life() -> bool:
	return one_life == 1 or one_life < 0


## The player keeps a Toon that fell. They are a normal Toon from now on.
func spare() -> void:
	one_life = SPARED
	fallen = false
	save()


## The first step outside the Toontorial, where an Uber Toon's limit and a permadeath Toon's
## one life start to count.
func begin_cap() -> void:
	if one_life < 0:
		one_life = 1
		save()
	if laff_cap >= 0:
		return
	laff_cap = -laff_cap
	set_hp(max_hp, max_hp)
	save()


func set_hp(current: int, maximum: int) -> void:
	var before := hp
	max_hp = maxi(maximum, 1)
	if laff_cap > 0:
		max_hp = mini(max_hp, laff_cap)
	hp = clampi(current, 0, max_hp)
	if hp == 0 and before > 0:
		load("res://scenes/achievements/achievements.gd").note("sad")
	hp_changed.emit(hp, max_hp)


## InventoryBase.maxOutInv. One of each gag you can hold, then fill from the
## strongest gag down. Each pocket stops at CarryLimits. A level 7 gag does
## not take a pouch slot, and only one of them is carried.
func restock() -> int:
	for track in TRACK_COUNT:
		for level in LEVEL_COUNT:
			if _can_carry(track, level):
				set_gag(track, level, 0, true)
	for track in TRACK_COUNT:
		for level in LEVEL_COUNT:
			if _can_carry(track, level):
				_add_carried(track, level)
	var added := true
	while added:
		added = false
		for track in TRACK_COUNT:
			var level := LEVEL_COUNT - 1
			var result := 0
			while result <= 0 and level >= 0:
				result = _add_carried(track, level) if _can_carry(track, level) else 0
				if result <= 0:
					level -= 1
			if result > 0:
				added = true
	save()
	return gag_count()


func _can_carry(track: int, level: int) -> bool:
	if not track_open(track):
		return false
	if level > LAST_REGULAR:
		return experience_of(track) >= skill_at(track, level)
	return gag_usable(track, level)


## InventoryBase.addItem. Positive is the new count. -1 is that gag's cap,
## -2 is a full pouch, and 0 means the gag is not trained.
func _add_carried(track: int, level: int) -> int:
	if not _can_carry(track, level):
		return 0
	if count_of(track, level) >= carry_limit(track, level):
		return -1
	if level <= LAST_REGULAR and pouch_full():
		return -2
	var next := count_of(track, level) + 1
	set_gag(track, level, next, true)
	return next


## InventoryBase.NPCMaxOutInv. The strongest gags of every track go in first, one of each in
## turn, until the pouch is full. A track number fills only that track.
func max_out(only: int = -1) -> void:
	for level: int in range(LAST_REGULAR, -1, -1):
		var added := true
		while added:
			added = false
			for track: int in TRACK_COUNT:
				if only >= 0 and track != only:
					continue
				var result := _add_carried(track, level)
				if result == -2:
					save()
					return
				added = added or result > 0
	save()


## ~gag. Train the track far enough to hold this gag, then add one to the pouch.
func grant_one(track: int, level: int) -> String:
	if not _valid(track, level):
		return "That gag is outside the seven tracks."
	var names: Array = GAG_NAMES[track]
	var the_gag_name := String(names[level])
	var need := skill_at(track, level)
	if experience_of(track) < need:
		set_experience(track, need)
	if count_of(track, level) >= carry_limit(track, level):
		save()
		return "You already carry the maximum %s." % the_gag_name
	if level <= LAST_REGULAR and count_of(track, level) == 0 and pouch_full():
		save()
		return "The pouch is full. %s is trained." % the_gag_name
	set_gag(track, level, count_of(track, level) + 1, true)
	save()
	return "Added one %s." % the_gag_name


## ~max. Every gag is owned, the tracks are maxed, the pouch is raised to
## ToontownGlobals.MaxCarryLimit, then that pouch is filled.
func unlock_all() -> int:
	for track in TRACK_COUNT:
		for level in LEVEL_COUNT:
			if _valid(track, level):
				_unlocked[track][level] = true
		_exp[track] = _MAX_SKILL
	max_carry = MAX_CARRY
	return restock()


## DistributedAvatar.takeDamage. The popup is the laff that was actually lost.
func take_damage(amount: int) -> int:
	if MagicWords.ignores_damage():
		return 0
	var before := hp
	set_hp(before - maxi(_KNOW.last_laugh(before, amount) if _in_play() else amount, 0), max_hp)
	return before - hp


## DistributedAvatar.toonUp. The popup is the laff that was actually gained.
func gain_hp(amount: int) -> int:
	var before := hp
	set_hp(before + maxi(amount, 0), max_hp)
	return hp - before


func save() -> void:
	if _slot < 0 or _slot >= ToonRoster.SLOT_COUNT:
		return
	var row := {
		"hp": hp,
		"max_hp": max_hp,
		"max_carry": max_carry,
		"laff_cap": laff_cap,
		"one_life": one_life,
		"fallen": fallen,
		"counts": _counts,
		"unlocked": _unlocked,
		"exp": _exp,
		"organic": organic_levels(),
	}
	if not _SAVES.keep(_PATH, _slot, row):
		return
	ToonNet.keep_toon()


func _blank() -> void:
	_counts = []
	_unlocked = []
	for _track in TRACK_COUNT:
		var counts: Array = []
		var owned: Array = []
		counts.resize(LEVEL_COUNT)
		owned.resize(LEVEL_COUNT)
		counts.fill(0)
		owned.fill(false)
		_counts.append(counts)
		_unlocked.append(owned)
	_exp.clear()
	_exp.resize(TRACK_COUNT)
	_exp.fill(0)
	_organic.clear()
	_organic.resize(TRACK_COUNT)
	_organic.fill(-1)


func _load() -> void:
	if _slot < 0:
		return
	var stored := _SAVES.row(_PATH, _slot)
	if stored.is_empty():
		return
	hp = int(stored.get("hp", START_HP))
	max_hp = int(stored.get("max_hp", START_HP))
	laff_cap = int(stored.get("laff_cap", 0))
	one_life = int(stored.get("one_life", 0))
	fallen = bool(stored.get("fallen", false))
	max_carry = clampi(int(stored.get("max_carry", CARRY)), 1, MAX_CARRY)
	var counts: Array = stored.get("counts", [])
	var owned: Array = stored.get("unlocked", [])
	for track in mini(counts.size(), TRACK_COUNT):
		var row: Array = counts[track]
		var flags: Array = owned[track] if track < owned.size() else []
		for level in mini(row.size(), LEVEL_COUNT):
			_counts[track][level] = int(row[level])
			if level < flags.size():
				_unlocked[track][level] = bool(flags[level])
	var experience: Array = stored.get("exp", [])
	for track in mini(experience.size(), TRACK_COUNT):
		_exp[track] = int(experience[track])
	var grown: Array = stored.get("organic", [])
	for track in mini(grown.size(), TRACK_COUNT):
		_organic[track] = int(grown[track])
	# A tree picked before this was saved on the toon still counts.
	var garden := load("res://scenes/estate/garden.gd") as GDScript
	if garden != null:
		for track in TRACK_COUNT:
			_organic[track] = maxi(_organic[track], int(garden.organic_level(track)))


func _valid(track: int, level: int) -> bool:
	return track >= 0 and track < TRACK_COUNT and level >= 0 and level < LEVEL_COUNT
