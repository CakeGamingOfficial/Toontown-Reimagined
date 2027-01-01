extends RefCounted

## One doodle per toon, the way DistributedToon.hasPet is one pet. The record
## is the name chosen in the pet shop and the nine PetDNA fields.

const _SAVES := preload("res://scenes/toons/toon_saves.gd")
const _PATH := "user://doodle.json"

static var _loaded := false
static var _slots: Array = []
static var _facts: Dictionary = {}
static var _facts_until := 0

## Doodle Training from the Cattlelog. The doodle starts this far along.
const TRAINED := 0.4
## A trick that worked in a battle teaches about as much as one missed treat in training.
const _BATTLE_LESSON := 0.01


static func has_pet() -> bool:
	return not current().is_empty()


static func current() -> Dictionary:
	_ensure()
	var the_slot := _slot()
	if the_slot < 0 or the_slot >= _slots.size():
		return {}
	var record = _slots[the_slot]
	if record is Dictionary and (record as Dictionary).has("dna"):
		return record
	return {}


static func save_pet(pet_name: String, dna: Array, zone: int, traits: Array = []) -> void:
	_ensure()
	var the_slot := _slot()
	if the_slot < 0:
		return
	var kept: Variant = (_slots[the_slot] as Dictionary).get("wardrobe", [])
	_slots[the_slot] = {
		"name": pet_name,
		"wardrobe": kept,
		"dna": dna,
		"zone": zone,
		"traits": traits,
		"mood": {},
		"tricks": [],
		"mood_at": Time.get_unix_time_from_system(),
	}
	_write()


## The doodle of the Toon in a seat, for the Developer page. A copy, or empty without one.
static func of_slot(index: int) -> Dictionary:
	_ensure()
	if index < 0 or index >= _slots.size() or not (_slots[index] as Dictionary).has("dna"):
		return {}
	return (_slots[index] as Dictionary).duplicate(true)


static func put_slot(index: int, record: Dictionary) -> void:
	_ensure()
	if index >= 0 and index < _slots.size():
		if not record.has("wardrobe") and (_slots[index] as Dictionary).has("wardrobe"):
			record["wardrobe"] = _slots[index]["wardrobe"]
		_slots[index] = record
		_write()


## Whether the trick works, and how much it heals. The district rolls this from
## what the owner's game sent, because the doodle itself is saved on their computer.
static func roll_trick(trick_id: int, skill: Array, happy: bool, tired: int = 0) -> int:
	if trick_id < 0 or trick_id > 6:
		return 0
	var odds := trick_odds(trick_id, skill, happy, tired)
	return 0 if randf() >= odds.x else int(odds.y)


## What each trick does besides the Laff. It lasts for the round, and a second doodle doing
## the same thing adds nothing. Against a boss it is worth about half.
const EFFECTS: PackedStringArray = [
	"Never gets tired of this one.",
	"Toon-Ups heal 10% more this round.",
	"A Cog picks on you instead of a friend.",
	"The most hurt Toon heals half again as much.",
	"Everyone gets back a small gag they used.",
	"Gags hit 10% more often this round.",
	"Cogs hit 15% less often this round.",
]
const JUMP := 0
const BEG := 1
const PLAY_DEAD := 2
const ROLLOVER := 3
const BACKFLIP := 4
const DANCE := 5
const SPEAK := 6
## The same trick again in one battle works this much less often each time.
const TIRING := 0.75


## The chance that a trick works, and the Laff it gives. tired is how often it has already
## done that trick in this battle.
static func trick_odds(trick_id: int, skill: Array, happy: bool, tired: int = 0) -> Vector2:
	var aptitude := 0.0
	if trick_id < skill.size():
		aptitude = clampf(float(skill[trick_id]), 0.0, 1.0)
	# attemptBattleTrick, then TrickHeals lerped by aptitude.
	var low := 0.5 if happy else 0.1
	var high := 0.97 if happy else 0.6
	var accuracy := float([1.0, 0.9, 0.8, 0.7, 0.6, 0.5, 0.4][trick_id])
	var heals := [[5, 10], [6, 12], [7, 14], [8, 16], [9, 18], [10, 20], [11, 22]]
	var pair: Array = heals[trick_id]
	if trick_id != JUMP:
		accuracy *= pow(TIRING, tired)
	return Vector2(lerpf(low, high, aptitude) * accuracy, roundf(lerpf(float(pair[0]), float(pair[1]), aptitude)))


static func boost(trick_id: int) -> float:
	return TRAINED if CatalogCloset.catalog_tokens().has("trick:%d:0" % trick_id) else 0.0


## How good the doodle is at each trick, and whether it is in a good mood.
## Asked for many times a second, so the answer is kept for two seconds.
static func battle_facts() -> Dictionary:
	var now := Time.get_ticks_msec()
	if now < _facts_until and int(_facts.get("slot", -1)) == _slot():
		return _facts
	var record := current()
	_facts = {"slot": _slot(), "skill": [], "happy": true}
	_facts_until = now + 2000
	if record.is_empty():
		return _facts
	var tricks: Array = record.get("tricks", [])
	var skill: Array = []
	for index in 7:
		var known := float(tricks[index]) if index < tricks.size() else 0.0
		skill.append(snappedf(minf(known + boost(index), 1.0), 0.001))
	var life := preload("res://scenes/pets/doodle_traits.gd")
	var rows: Array = record.get("traits", [])
	var mood: Dictionary = record.get("mood", {})
	var stamp := float(record.get("mood_at", 0.0))
	if stamp > 0.0:
		mood = life.drift(mood, rows, clampf(Time.get_unix_time_from_system() - stamp, 0.0, 48.0 * 3600.0))
	_facts["skill"] = skill
	_facts["happy"] = life.contented(mood, rows)
	return _facts


## A trick that worked in battle makes the doodle a little better at it.
static func learn(trick_id: int) -> void:
	var record := current()
	if record.is_empty() or trick_id < 0 or trick_id > 6:
		return
	var tricks: Array = record.get("tricks", [])
	while tricks.size() < 7:
		tricks.append(0.0)
	tricks[trick_id] = minf(float(tricks[trick_id]) + _BATTLE_LESSON, 1.0)
	record["tricks"] = tricks
	_write()


static func slot() -> int:
	return _slot()


static func update_life(mood: Dictionary, tricks: Array) -> void:
	_ensure()
	var the_slot := _slot()
	if the_slot < 0:
		return
	var kept = _slots[the_slot]
	if not (kept is Dictionary) or not (kept as Dictionary).has("dna"):
		return
	var record: Dictionary = kept
	record["mood"] = mood
	record["tricks"] = tricks
	record["mood_at"] = Time.get_unix_time_from_system()
	_slots[the_slot] = record
	_write()


## How many more times it digs something up today.
static func digs_left(most: int) -> int:
	var dug: Variant = current().get("dug", [])
	if not dug is Array or (dug as Array).size() < 2 or int(dug[0]) != _today():
		return most
	return maxi(most - int(dug[1]), 0)


static func note_dig() -> void:
	var record := current()
	if record.is_empty():
		return
	var dug: Variant = record.get("dug", [])
	var so_far := int(dug[1]) if dug is Array and (dug as Array).size() > 1 and int(dug[0]) == _today() else 0
	record["dug"] = [_today(), so_far + 1]
	_write()


## Days change when the daily gift does.
static func _today() -> int:
	return int((load("res://scenes/quests/special_tasks.gd") as GDScript).call("stamp", "daily"))


static func clear() -> void:
	_ensure()
	var the_slot := _slot()
	if the_slot < 0:
		return
	# The clothes stay in the closet for the next doodle.
	var clothes: Array = (_slots[the_slot] as Dictionary).get("wardrobe", [])
	_slots[the_slot] = {} if clothes.is_empty() else {"wardrobe": clothes}
	_write()


# ---- Clothes ----
# Each piece owned is a number: the slot times a hundred, plus which one it is. What the
# doodle has on comes after its DNA, so every picture of it shows that too.

static func owns(slot_at: int, pick: int) -> bool:
	_ensure()
	var the_slot := _slot()
	if the_slot < 0:
		return false
	for token: Variant in (_slots[the_slot] as Dictionary).get("wardrobe", []):
		if int(token) == slot_at * 100 + pick:
			return true
	return false


static func own(slot_at: int, pick: int) -> void:
	var the_slot := _slot()
	if the_slot < 0 or owns(slot_at, pick):
		return
	var clothes: Array = (_slots[the_slot] as Dictionary).get("wardrobe", [])
	clothes.append(slot_at * 100 + pick)
	_slots[the_slot]["wardrobe"] = clothes
	_write()


## The hat, collar and bow it has on, with -1 for none.
static func worn() -> Array:
	var dna: Array = current().get("dna", [])
	var found: Array = [-1, -1, -1]
	for at: int in 3:
		if dna.size() > 9 + at:
			found[at] = int(dna[9 + at])
	return found


static func wear(slot_at: int, pick: int) -> void:
	var record := current()
	if record.is_empty() or slot_at < 0 or slot_at > 2:
		return
	var now := worn()
	now[slot_at] = pick
	record["dna"] = (record["dna"] as Array).slice(0, 9) + now
	_write()


## A deleted Toon takes their doodle with them. The next Toon in the seat starts without one.
static func reset_slot(index: int) -> void:
	_ensure()
	if index < 0 or index >= _slots.size() or (_slots[index] as Dictionary).is_empty():
		return
	_slots[index] = {}
	_write()


## What another player's Details shows about this Toon's doodle. Empty without one.
static func detail_card() -> Dictionary:
	var record := current()
	if record.is_empty():
		return {}
	var life := preload("res://scenes/pets/doodle_traits.gd")
	var rows: Array = record.get("traits", [])
	var mood: Dictionary = record.get("mood", {})
	var stamp := float(record.get("mood_at", 0.0))
	if stamp > 0.0:
		mood = life.drift(mood, rows, clampf(Time.get_unix_time_from_system() - stamp, 0.0, 48.0 * 3600.0))
	return {
		"name": String(record.get("name", "")),
		"dna": (record["dna"] as Array).map(func(gene: Variant) -> int: return int(gene)),
		"tricks": (battle_facts()["skill"] as Array).map(func(known: Variant) -> int: return int(round(float(known) * 100.0))),
		"mood": life.dominant(mood, rows),
		"traits": Array(life.lines_of(rows)).slice(0, 4),
	}


static func _slot() -> int:
	var index := ToonRoster.selected_index()
	if index < 0 or index >= ToonRoster.SLOT_COUNT:
		return -1
	return index


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	_slots.resize(ToonRoster.SLOT_COUNT)
	for index in _slots.size():
		_slots[index] = {}
	var saved := _SAVES.rows(_PATH)
	for index in saved.size():
		_slots[index] = saved[index]


static func _write() -> void:
	_facts_until = 0
	var rows := {}
	for index in _slots.size():
		rows[index] = _slots[index]
	_SAVES.keep_all(_PATH, rows, false)
