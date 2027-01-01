extends RefCounted

## What a Toon's own game tells another player who opens their Details: laff, gags,
## ToonTasks, Cog suits and boss rewards. `mine` packs it up. `clean` checks one that came
## from somebody else, since a changed game could send anything.

const _REWARDS := preload("res://scenes/cog_hq/boss_rewards.gd")
const _LAB := preload("res://scenes/battle/prototypes.gd")
const KINDS: PackedStringArray = ["single", "building", "invasion"]
## A task's own words only say what it is about, like "4 Bossbots".
const _VERBS := {"WANTED": "Defeat ", "DEFEAT": "Defeat ", "RECOVER": "Recover ", "VISIT": "Visit ", "DELIVER": "Delivery: ", "TRAINING": "Choose "}
const _BOUNTIES := preload("res://scenes/quests/bounties.gd")
## Nine ToonTasks, three special ones and three Bounties.
const _MOST_TASKS := 15
const _MOST := 9999


static func mine() -> Dictionary:
	var card := ToonLoadout.in_play().detail_card()
	var tasks := ToonTasks.live()
	if tasks._slot != ToonRoster.selected_index():
		tasks = ToonTasks.for_selected()
	var rows: Array = []
	for task: Dictionary in tasks.entries():
		rows.append(_task(task, ""))
	for task: Dictionary in tasks.special_cards():
		rows.append(_task(task, String(task["special"])))
	for slot: String in _BOUNTIES.SLOTS:
		var bounty := tasks.bounty_card(slot)
		if String(bounty["boss"]) != "":
			rows.append(_bounty(bounty))
	card["tasks"] = rows
	card["slots"] = tasks.quest_carry
	card["training"] = [tasks.track_id, _bits(tasks.track_progress)]
	var suits := {}
	var disk := DisguisePage._read_disk()
	for what: String in ["parts", "merits", "types", "levels"]:
		suits[what] = DisguisePage._dept_row(disk.get(what, []))
	card["suits"] = suits
	card["sos"] = _REWARDS.sos_cards().map(func(row: Dictionary) -> Array: return [int(row.get("id", 0)), int(row.get("calls", 0))])
	card["unites"] = _REWARDS.unite_groups().map(func(row: Dictionary) -> Array: return [row["menu"], row["item"], row["charges"]])
	card["summons"] = _REWARDS.summon_rows().map(func(row: Dictionary) -> Array: return [row["dept"], row["type"], KINDS.find(String(row["kind"])), row["charges"]])
	card["pink"] = _REWARDS.pink_slips()
	card["prototypes"] = Array(_REWARDS.prototypes())
	var doodle: Dictionary = load("res://scenes/pets/doodle_kennel.gd").detail_card()
	if not doodle.is_empty():
		card["doodle"] = doodle
	return card


static func _task(task: Dictionary, slot: String) -> Dictionary:
	var ready := bool(task.get("ready", false))
	var place := String(task.get("where", "")).get_slice("\n", 0)
	if slot != "":
		place = ""
	elif ready:
		place = "See " + String(task.get("return_name", "an HQ Officer"))
	var prize := String(task.get("reward_line", "")).trim_prefix("Reward: ")
	if prize == "":
		prize = "%d jellybeans" % int(task.get("prize", task.get("bonus_beans", 0)))
	var words := String(task.get("caption", ""))
	var verb := String(_VERBS.get(String(task.get("headline", "")), ""))
	# A special task's headline is only "Daily Task" or the like.
	if (slot != "" or task.has("extra")) and String(task.get("kind", "")) in ["cog", "building", "field"]:
		verb = "Defeat "
	# "Take Back a Sellbot Building" already says what to do.
	if verb == "Defeat " and words != "" and ToonTasks._WORDS._is_deed(task):
		verb = ""
	for small: String in ["A ", "An ", "The ", "Some "]:
		if verb != "" and words.begins_with(small):
			words = small.to_lower() + words.substr(small.length())
	return {
		"slot": slot, "kind": String(task.get("kind", "")), "dept": String(task.get("dept", "")),
		"words": verb + words, "place": place, "prize": prize,
		"have": int(task.get("progress", 0)), "goal": int(task.get("goal", 1)),
		"ready": ready, "done": bool(task.get("collected", false)),
	}


static func _bounty(card: Dictionary) -> Dictionary:
	var many := int(card["badges"])
	var done := String(card["state"]) == "done"
	return {
		"slot": String(card["slot"]), "kind": "bounty", "dept": "", "boss": String(card["boss"]), "words": String(card["words"]),
		"place": String(card["rule_words"]) if String(card["rule_words"]) != "" else String(card["where"]),
		"prize": "%d jellybeans, %d Badge%s" % [int(card["prize"]), many, "" if many == 1 else "s"],
		"have": 1 if done else int(card["progress"]), "goal": 1, "ready": bool(card["ready"]), "done": done,
	}


static func _bits(row: int) -> int:
	var found := 0
	for bit: int in 16:
		found += (row >> bit) & 1
	return found


## Everything has its right kind and size here. A part an older game did not send stays out.
static func clean(raw: Dictionary) -> Dictionary:
	var card := {
		"hp": _int(raw.get("hp"), 0, _MOST), "max": _int(raw.get("max"), 0, _MOST),
		"exp": _ints(raw.get("exp"), 7, ToonLoadout.max_skill()),
		"open": _ints(raw.get("open"), 7, 1),
		"counts": _ints(raw.get("counts"), 49, _MOST),
	}
	if raw.get("tasks") is Array:
		var tasks: Array[Dictionary] = []
		for item: Variant in (raw["tasks"] as Array).slice(0, _MOST_TASKS):
			if item is Dictionary:
				tasks.append(_clean_task(item))
		card["tasks"] = tasks
		card["slots"] = _int(raw.get("slots"), 0, ToonTasks.SLOT_MAX)
		var training := _ints(raw.get("training"), 2, 16, -1)
		card["training"] = Vector2i(mini(training[0], 6), training[1])
	if raw.get("suits") is Dictionary:
		var suits := {}
		for what: String in ["parts", "merits", "types", "levels"]:
			var most := 131071 if what == "parts" else (7 if what == "types" else (49 if what == "levels" else 999999))
			suits[what] = _ints((raw["suits"] as Dictionary).get(what), 5, most)
		card["suits"] = suits
	if raw.get("sos") is Array:
		card["sos"] = _rows(raw["sos"], [999999, _MOST], _REWARDS.MAX_SOS)
		card["unites"] = _rows(raw.get("unites"), [2, 7, _MOST], 20)
		card["summons"] = _rows(raw.get("summons"), [3, 7, 2, _MOST], 96)
		card["pink"] = _int(raw.get("pink"), 0, _MOST)
		card["prototypes"] = _ints(raw.get("prototypes"), _LAB.COUNT, _REWARDS.CAP)
	var doodle: Variant = raw.get("doodle")
	if doodle is Dictionary and (doodle as Dictionary).get("dna") is Array and ((doodle as Dictionary)["dna"] as Array).size() >= 9:
		var traits: Array[String] = []
		if (doodle as Dictionary).get("traits") is Array:
			for line: Variant in ((doodle as Dictionary)["traits"] as Array).slice(0, 4):
				traits.append(_words(line, 30))
		card["doodle"] = {
			"name": _words((doodle as Dictionary).get("name"), 30),
			"dna": _ints((doodle as Dictionary)["dna"], 9, 60, -1),
			"tricks": _ints((doodle as Dictionary).get("tricks"), 7, 100),
			"mood": _words((doodle as Dictionary).get("mood"), 16),
			"traits": traits,
		}
	return card


static func _clean_task(raw: Dictionary) -> Dictionary:
	var slot := _words(raw.get("slot"), 8)
	var boss := _words(raw.get("boss"), 16)
	return {
		"slot": slot if ToonTasks._SPECIAL.NAMES.has(slot) or _BOUNTIES.NAMES.has(slot) else "",
		"boss": boss if _BOUNTIES.MINI.has(boss) or _BOUNTIES.MEGAS.has(boss) else "",
		"kind": _words(raw.get("kind"), 20), "dept": _words(raw.get("dept"), 2),
		"words": _words(raw.get("words"), 90), "place": _words(raw.get("place"), 60), "prize": _words(raw.get("prize"), 60),
		"have": _int(raw.get("have"), 0, 999999), "goal": _int(raw.get("goal"), 1, 999999),
		"ready": raw.get("ready") is bool and raw["ready"], "done": raw.get("done") is bool and raw["done"],
	}


static func _words(raw: Variant, most: int) -> String:
	return (raw as String).replace("\n", " ").left(most) if raw is String else ""


static func _int(raw: Variant, low: int, high: int) -> int:
	return clampi(int(raw), low, high) if raw is int or raw is float else low


static func _ints(raw: Variant, count: int, high: int, low := 0) -> Array[int]:
	var out: Array[int] = []
	for at: int in count:
		out.append(_int((raw as Array)[at], low, high) if raw is Array and at < (raw as Array).size() else low)
	return out


## Rows of small numbers. `most` is the highest each number may be.
static func _rows(raw: Variant, most: Array, longest: int) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	if raw is Array:
		for item: Variant in (raw as Array).slice(0, longest):
			if item is Array and (item as Array).size() >= most.size():
				var row := PackedInt32Array()
				for at: int in most.size():
					row.append(_int((item as Array)[at], 0, int(most[at])))
				out.append(row)
	return out
