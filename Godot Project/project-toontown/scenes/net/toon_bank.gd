extends RefCounted

## The district's copy of a toon. Original avatars lived in the server database:
## laff, gag inventory, experience, jellybeans, and the task journal. The id is
## the toon's avId. Disconnecting does not delete the row.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _PATH := "user://toon_bank.json"
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _BOOSTS := preload("res://scenes/quests/toon_boosts.gd")
const _KNOW := preload("res://scenes/know_how/know_how.gd")
const _BATTLE := preload("res://scenes/know_how/battle_skills.gd")

# A heal is written here before the Toon's next save arrives. An older save
# must not put the laff back. The Toon echoes this number once that save has
# the new total.
static var _laff_seq := 0
## What Soft Landing left each Toon who is going sad right now.
static var _landed: Dictionary[int, Array] = {}

const _MONEY: Array[String] = ["pouch", "bank", "max_money", "vault", "vault_tier"]
const _JOURNAL: Array[String] = [
	"has_book", "met_flippy", "in_playground", "last_hood", "visited", "teleport", "reward_tier",
	"reward_history", "quest_carry", "specials", "line", "clothing_tickets", "track_id",
	"track_progress", "badges", "effect", "active", "done", "tracked",
]


static func recall(av_id: int) -> Dictionary:
	if av_id <= 0:
		return {}
	var root := _read()
	var toons: Dictionary = root.get("toons", {})
	var row: Variant = toons.get(str(av_id), {})
	if row is Dictionary:
		return (row as Dictionary).duplicate(true)
	return {}


static func store(av_id: int, record: Dictionary) -> void:
	if av_id <= 0:
		return
	var root := _read()
	var toons: Dictionary = root.get("toons", {})
	toons[str(av_id)] = _clean(av_id, record)
	root["toons"] = toons
	_write(root)


static func set_laff(av_id: int, hp: int, max_hp: int) -> void:
	var row := recall(av_id)
	if row.is_empty():
		return
	var maximum := maxi(max_hp, 1)
	var current := clampi(hp, 0, maximum)
	# A battle tells this several times a round. Nothing new means nothing to save.
	if int(row.get("max_hp", -1)) == maximum and int(row.get("hp", -1)) == current:
		return
	row["max_hp"] = maximum
	row["hp"] = current
	store(av_id, row)


## SellbotBossGlobals.PieToonup. The district adds the laff, then tells that Toon.
static func heal(av_id: int, amount: int) -> Dictionary:
	var row := recall(av_id)
	if row.is_empty() or amount <= 0:
		return {}
	var maximum := maxi(int(row.get("max_hp", 1)), 1)
	var before := clampi(int(row.get("hp", 1)), 0, maximum)
	var hp := clampi(before + amount, 0, maximum)
	if hp == before:
		return {}
	row["hp"] = hp
	row["max_hp"] = maximum
	row["laff_seq"] = int(row.get("laff_seq", 0)) + 1
	row["laff_hold"] = int(row.get("laff_hold", 0)) + (hp - before)
	store(av_id, row)
	return {"hp": hp, "max_hp": maximum, "seq": int(row["laff_seq"]), "gained": hp - before}


## A district hit can take laff. The hold is the laff the Toon has not saved yet.
static func shift(av_id: int, delta: int) -> Dictionary:
	if delta >= 0:
		return heal(av_id, delta)
	var row := recall(av_id)
	if row.is_empty():
		return {}
	var maximum := maxi(int(row.get("max_hp", 1)), 1)
	var before := clampi(int(row.get("hp", 1)), 0, maximum)
	var hp := clampi(before + delta, 0, maximum)
	if hp == before:
		return {}
	row["hp"] = hp
	row["max_hp"] = maximum
	row["laff_seq"] = int(row.get("laff_seq", 0)) + 1
	row["laff_hold"] = int(row.get("laff_hold", 0)) + (hp - before)
	store(av_id, row)
	return {"hp": hp, "max_hp": maximum, "seq": int(row["laff_seq"]), "gained": hp - before}


static func note_laff_seq(seq: int) -> void:
	_laff_seq = maxi(_laff_seq, seq)


static func laff_seq() -> int:
	return _laff_seq


## A save that left before the district changed laff does not include it yet.
## laff_hold is that change, positive or negative. Damage in the save remains.
static func prefer_laff(incoming: Dictionary, kept: Dictionary) -> Dictionary:
	if kept.is_empty():
		return incoming
	var behind := int(kept.get("laff_seq", 0)) - int(incoming.get("laff_seq", 0))
	if behind <= 0:
		incoming["laff_hold"] = 0
		return incoming
	var cap := maxi(int(incoming.get("max_hp", 1)), int(kept.get("max_hp", 1)))
	var hold := int(kept.get("laff_hold", 0))
	incoming["max_hp"] = cap
	incoming["hp"] = clampi(int(incoming.get("hp", 1)) + hold, 0, cap)
	incoming["laff_seq"] = int(kept.get("laff_seq", 0))
	incoming["laff_hold"] = hold
	return incoming


## again: the end of the round where this Toon went sad. A save from the middle of it may have put
## gags back, and Soft Landing must not halve them twice.
static func zero_gags(av_id: int, again := false) -> void:
	var row := recall(av_id)
	if row.is_empty():
		return
	var counts: Array = row.get("counts", [])
	var left: Array = _landed.get(av_id, []) if again else []
	_landed.erase(av_id)
	if left.is_empty() and skills(av_id).has("landing"):
		for pocket: Array in counts:
			left.append(range(pocket.size()).map(func(level: int) -> int: return _BATTLE.landed(int(pocket[level]), level)))
		if not again:
			_landed[av_id] = left
	for track in counts.size():
		if not (counts[track] is Array):
			continue
		var pocket: Array = counts[track]
		for level in pocket.size():
			pocket[level] = mini(int(pocket[level]), int(left[track][level])) if not left.is_empty() else 0
		counts[track] = pocket
	row["counts"] = counts
	store(av_id, row)


## The Know-How skills that Toon can use in a battle.
static func skills(av_id: int) -> Array:
	return _BATTLE.told(recall(av_id).get("skills"))


## One that is used up. That Toon's own game says when it is back.
static func spend_skill(av_id: int, id: String) -> void:
	var row := recall(av_id)
	if row.is_empty():
		return
	row["skills"] = _BATTLE.told(row.get("skills")).filter(func(other: String) -> bool: return other != id)
	store(av_id, row)


## Last Laugh, for a boss whose hits the district takes off. Gives back how much of it is left.
static func last_laugh(av_id: int, damage: int) -> int:
	var hp := int(recall(av_id).get("hp", 1))
	if hp < _BATTLE.LAUGH_FROM or damage < hp or not skills(av_id).has("laugh"):
		return damage
	spend_skill(av_id, "laugh")
	return hp - 1


static func merge_exp(av_id: int, record: Dictionary) -> Dictionary:
	var existing := recall(av_id)
	if existing.is_empty():
		return record
	var left: Array = existing.get("exp", []) if existing.get("exp", []) is Array else []
	var right: Array = record.get("exp", []) if record.get("exp", []) is Array else []
	var merged: Array = []
	for track in ToonLoadout.TRACK_COUNT:
		var kept := int(left[track]) if track < left.size() else 0
		var incoming := int(right[track]) if track < right.size() else 0
		merged.append(maxi(kept, incoming))
	record["exp"] = merged
	record["organic"] = _higher_organic(existing.get("organic", []), record.get("organic", []))
	return record


static func spend_gag(av_id: int, track: int, level: int) -> void:
	var row := recall(av_id)
	if row.is_empty() or track < 0 or level < 0:
		return
	var counts: Array = row.get("counts", [])
	if track >= counts.size() or not (counts[track] is Array):
		return
	var pocket: Array = counts[track]
	if level >= pocket.size() or int(pocket[level]) <= 0:
		return
	pocket[level] = int(pocket[level]) - 1
	counts[track] = pocket
	row["counts"] = counts
	store(av_id, row)


## Puts gags back, as [track, level, how many].
static func give_gags(av_id: int, gifts: Array) -> void:
	var row := recall(av_id)
	if row.is_empty() or gifts.is_empty():
		return
	var counts: Array = row.get("counts", [])
	for gift: Array in gifts:
		var track := int(gift[0])
		var level := int(gift[1])
		if track >= 0 and track < counts.size() and counts[track] is Array and level >= 0 and level < (counts[track] as Array).size():
			counts[track][level] = int(counts[track][level]) + int(gift[2])
	row["counts"] = counts
	store(av_id, row)


static func set_organic(av_id: int, amounts: Array) -> void:
	var row := recall(av_id)
	if row.is_empty():
		return
	row["organic"] = _higher_organic(row.get("organic", []), amounts)
	store(av_id, row)


static func _higher_organic(left: Variant, right: Variant) -> Array:
	var kept: Array = left if left is Array else []
	var incoming: Array = right if right is Array else []
	var levels: Array = []
	for track in ToonLoadout.TRACK_COUNT:
		var older := int(kept[track]) if track < kept.size() else -1
		var newer := int(incoming[track]) if track < incoming.size() else -1
		levels.append(maxi(older, newer))
	return levels


static func set_exp(av_id: int, amounts: Array, force: bool = false) -> void:
	var row := recall(av_id)
	if row.is_empty():
		return
	var previous: Array = row.get("exp", []) if row.get("exp", []) is Array else []
	var experience: Array = []
	for track in ToonLoadout.TRACK_COUNT:
		var amount := int(amounts[track]) if track < amounts.size() else 0
		# A fight total is counted from the bank's last number. If that number
		# is already behind the toon, writing it back would erase the point
		# that just unlocked the next gag. The tutorial reset passes force.
		if not force and track < previous.size():
			amount = maxi(amount, int(previous[track]))
		experience.append(clampi(amount, 0, 10500))
	row["exp"] = experience
	store(av_id, row)


static func capture() -> Dictionary:
	var av_id := ToonRoster.avatar_id()
	var loadout := ToonLoadout.for_selected()
	var tasks := ToonTasks.for_selected()
	var style := ToonRoster.selected_style()
	var active: Array = []
	for entry in tasks.task_entries():
		active.append(entry)
	return {
		"av_id": av_id,
		"name": "" if style == null else style.display_name(),
		"hp": loadout.hp,
		"max_hp": loadout.max_hp,
		"laff_cap": loadout.laff_cap,
		"one_life": loadout.one_life,
		"laff_seq": _laff_seq,
		"max_carry": loadout.max_carry,
		"counts": loadout.pocket_counts(),
		"unlocked": loadout.pocket_unlocked(),
		"exp": loadout.track_experience(),
		"organic": loadout.organic_levels(),
		"pouch": _BEANS.pouch(),
		"bank": _BEANS.bank(),
		"max_money": _BEANS.pouch_limit(),
		"vault": _BEANS.vault(),
		"vault_tier": _BEANS.vault_tier(),
		# Only what is running. The time left stays in this computer's own save.
		"boosts": _BOOSTS.keep_with_toon(),
		"skills": _KNOW.for_district(),
		"has_book": tasks.has_book,
		"met_flippy": tasks.met_flippy,
		"in_playground": tasks.in_playground,
		"last_hood": tasks.last_hood,
		"visited": tasks.visited.duplicate(),
		"teleport": tasks.teleport.duplicate(),
		"reward_tier": tasks.reward_tier,
		"reward_history": tasks.reward_history.duplicate(),
		"quest_carry": tasks.quest_carry,
		"specials": tasks.specials_saved(),
		"line": tasks.line.duplicate(true),
		"clothing_tickets": tasks.clothing_tickets,
		"track_id": tasks.track_id,
		"track_progress": tasks.track_progress,
		"badges": tasks.badges,
		"effect": tasks.effect.duplicate(),
		"active": active,
		"done": tasks.finished_ids(),
		"tracked": tasks.tracked(),
	}


## The district's answer to a claim can take seconds, and the Toon goes on playing meanwhile.
## Whatever changed here since the claim was sent is newer than the answer, so it stays. Where
## the district changed the same thing, its answer counts as before. Jellybeans move between
## the pouch and the bank, and a journal only makes sense whole, so those go together.
static func keep_newer(answer: Dictionary, sent: Dictionary, now: Dictionary) -> bool:
	var groups: Array[Array] = [_MONEY, _JOURNAL]
	for key: String in now:
		if not key in _MONEY and not key in _JOURNAL and not key in ["av_id", "laff_seq", "exp", "organic"]:
			groups.append([key])
	var kept := false
	for group: Array in groups:
		if _same(group, sent, now) or not _same(group, sent, answer):
			continue
		for key: String in group:
			if now.has(key):
				answer[key] = now[key]
		kept = true
	for key: String in ["exp", "organic"]:
		if not _same([key], sent, now):
			kept = true
	# Experience and garden gags only ever go up.
	answer["exp"] = merge_rows(answer.get("exp", []), now.get("exp", []))
	answer["organic"] = _higher_organic(answer.get("organic", []), now.get("organic", []))
	return kept


static func merge_rows(left: Variant, right: Variant) -> Array:
	var older: Array = left if left is Array else []
	var newer: Array = right if right is Array else []
	var most: Array = []
	for track: int in ToonLoadout.TRACK_COUNT:
		most.append(maxi(int(older[track]) if track < older.size() else 0, int(newer[track]) if track < newer.size() else 0))
	return most


## The district's copy has been through a file, which turns whole numbers into floats.
static func _same(keys: Array, left: Dictionary, right: Dictionary) -> bool:
	for key: String in keys:
		if JSON.parse_string(JSON.stringify([left.get(key)])) != JSON.parse_string(JSON.stringify([right.get(key)])):
			return false
	return true


static func apply(record: Dictionary) -> void:
	if record.is_empty():
		return
	note_laff_seq(int(record.get("laff_seq", 0)))
	ToonNet.silence_keep(true)
	var loadout := ToonLoadout.for_selected()
	loadout.apply_dict(record)
	loadout.save()
	var vault_amount := -1
	var vault_level := -1
	if record.has("vault"):
		vault_amount = int(record.get("vault", 0))
	if record.has("vault_tier"):
		vault_level = int(record.get("vault_tier", 0))
	_BEANS.set_saved(int(record.get("pouch", 0)), int(record.get("bank", 0)), int(record.get("max_money", -1)), vault_amount, vault_level)
	var tasks := ToonTasks.for_selected()
	tasks.apply_dict(record)
	tasks.save()
	_offer(record)
	ToonNet.silence_keep(false)


static func _offer(record: Dictionary) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return
	_walk(tree.current_scene, record)


static func _walk(node: Node, record: Dictionary) -> void:
	if node.has_method("adopt_record"):
		node.call("adopt_record", record)
	for child in node.get_children():
		_walk(child, record)


static func _clean(av_id: int, record: Dictionary) -> Dictionary:
	var copy := record.duplicate(true)
	copy["av_id"] = av_id
	copy["hp"] = maxi(int(copy.get("hp", 1)), 0)
	copy["max_hp"] = maxi(int(copy.get("max_hp", copy["hp"])), 1)
	if int(copy["hp"]) > int(copy["max_hp"]):
		copy["hp"] = copy["max_hp"]
	return copy


static func _read() -> Dictionary:
	if not _SAFE.has(_PATH):
		return {"toons": {}}
	var parsed: Variant = JSON.parse_string(_SAFE.read(_PATH))
	if parsed is Dictionary:
		return parsed
	return {"toons": {}}


static func _write(root: Dictionary) -> void:
	_SAFE.write_soon(_PATH, JSON.stringify(root))
