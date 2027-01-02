extends RefCounted

## The counting for taskline ToonTasks. A task has one or more parts, and each part keeps its
## own count. Things that happen in the game arrive here as events, and every part that
## wants an event takes a step.
##
## The way a task's parts go together (its mode):
##   all     every part has to be finished, in any order
##   steps   one part at a time, in order
##   either  finishing any one part is enough. Parts with the same group belong together
##   cover   the first part is the whole count, and the others are what it has to include
##
## What a journal entry remembers about its parts (its "more"):
##   counts  one number for each part
##   seen    for a part that wants different ones each time, what it has had already
##   since   when a task with a time limit started counting
##   beat    the ambushes a Toon has won, so none of them comes twice
##   carry   when a Toon was handed something hot
##   lost    what went wrong with something hot or fragile, until there is a new one

const _RULES := preload("res://scenes/buildings/building_rules.gd")
const _LEVELS := preload("res://scenes/cogs/cog_levels.gd")
const ALL := "all"
const STEPS := "steps"
const EITHER := "either"
const COVER := "cover"

## Kinds that a defeated Cog can count for.
const FROM_COGS: Array[String] = ["cog", "skelecog", "revive", "recover", "v3", "laser", "waiter"]
## The kinds of Cog that go by something other than a Skelecog or a second life.
const SORTS: Array[String] = ["v3", "laser", "waiter"]
## Kinds that only need the event to have the same name and the right place.
const _PLAIN: Array[String] = [
	"trolley", "phone", "catch", "race", "golf", "factory", "foreman", "mint", "supervisor",
	"office", "course", "hall", "vp", "cfo", "cj", "ceo", "crd", "miniboss", "megaboss", "rescue", "cogpart", "boat", "reach", "fort", "open",
	"plant", "water", "flower", "trick", "doodle", "mazeflower", "geyser",
]
## Things to do away from the Cogs. Any ToonTask can count these, not only the taskline.
const PLAYS: Array[String] = [
	"trolley", "catch", "race", "golf", "joke", "treat", "boat",
	"plant", "water", "flower", "trick", "doodle", "mazeflower", "geyser",
]
## Everything a part can be. The taskline check refuses a task with any other kind.
const KINDS: Array[String] = [
	"cog", "skelecog", "revive", "v3", "laser", "waiter", "recover", "fish", "hit", "damage", "aim", "win", "heal", "combo",
	"visit", "building", "beans",
	"trolley", "phone", "catch", "race", "golf", "factory", "foreman", "mint", "supervisor",
	"office", "course", "field", "hall", "vp", "cfo", "cj", "ceo", "crd", "miniboss", "megaboss", "rescue", "cogpart",
	"find", "suit", "merits",
	"joke", "treat", "quiz", "follow", "listen", "wanted", "guard", "hold", "escort", "boat", "reach", "fort", "open", "gags", "use", "boss", "exp",
	"plant", "water", "flower", "trick", "doodle", "mazeflower", "geyser",
]
## Things that task_events.gd makes happen: jokes, treats, riddles, and Cogs who come only for
## this ToonTask.
const EVENTS: Array[String] = ["joke", "treat", "quiz", "follow", "listen", "wanted", "guard", "hold", "escort"]
## Parts that end by talking to somebody.
const TALKS: Array[String] = ["visit", "quiz", "gags"]
const _BATTLES: Array[String] = ["wanted", "guard", "hold"]
## Parts that look at the Cog suit a Toon has. Nothing that happens counts for them.
const SUITS: Array[String] = ["suit", "merits"]

## How many Toons are on this trip through a Cog facility, or 0 anywhere else.
static var group := 0
## Whether this Toon has gone sad since the trip began.
static var fell := false


## The lowest level that is tough for a group of this size.
static func tough(part: Dictionary, toons: int) -> int:
	return int((part["tough"] as Array)[clampi(toons, 1, 4) - 1])


static func fresh(info: Dictionary) -> Dictionary:
	var counts: Array = []
	counts.resize((info.get("parts", []) as Array).size())
	counts.fill(0)
	return {"counts": counts}


## What a save or the server hands back, made safe to count on.
static func kept(info: Dictionary, raw: Variant) -> Dictionary:
	var more := fresh(info)
	if not (raw is Dictionary):
		return more
	var old: Dictionary = raw
	var counts: Array = more["counts"]
	var had: Array = old.get("counts", []) if old.get("counts", []) is Array else []
	for index in mini(counts.size(), had.size()):
		counts[index] = clampf(float(had[index]), 0.0, float(goal_of(info, index)))
	if old.get("seen") is Dictionary:
		more["seen"] = (old["seen"] as Dictionary).duplicate(true)
	if int(old.get("since", 0)) > 0:
		more["since"] = int(old["since"])
	for key: String in ["beat", "carry", "lost"]:
		if old.get(key) is Dictionary and not (old[key] as Dictionary).is_empty():
			more[key] = (old[key] as Dictionary).duplicate()
	return more


static func goal_of(info: Dictionary, index: int) -> int:
	return maxi(int(((info["parts"] as Array)[index] as Dictionary).get("goal", 1)), 1)


static func count_of(more: Dictionary, index: int) -> int:
	return floori(float((more["counts"] as Array)[index]) + 0.0001)


static func part_done(info: Dictionary, more: Dictionary, index: int) -> bool:
	return count_of(more, index) >= goal_of(info, index)


## The number the whole task counts to.
static func goal(info: Dictionary) -> int:
	var mode := String(info.get("mode", ALL))
	if mode == EITHER:
		return 1
	if mode == COVER:
		return goal_of(info, 0)
	var sum := 0
	for index in (info["parts"] as Array).size():
		sum += goal_of(info, index)
	return sum


static func progress(info: Dictionary, more: Dictionary) -> int:
	var mode := String(info.get("mode", ALL))
	var parts: Array = info["parts"]
	if mode == EITHER:
		for index in parts.size():
			if part_done(info, more, index) and _group_done(info, more, int((parts[index] as Dictionary).get("group", 0))):
				return 1
		return 0
	if mode == COVER:
		var missing := 0
		for index in range(1, parts.size()):
			missing += goal_of(info, index) - count_of(more, index)
		return goal_of(info, 0) - maxi(goal_of(info, 0) - count_of(more, 0), missing)
	var sum := 0
	for index in parts.size():
		sum += count_of(more, index)
	return sum


## Whether every part of one of two choices is finished. Group 0 is a part on its own.
static func _group_done(info: Dictionary, more: Dictionary, group: int) -> bool:
	if group == 0:
		return true
	for index in (info["parts"] as Array).size():
		if int(((info["parts"] as Array)[index] as Dictionary).get("group", 0)) == group and not part_done(info, more, index):
			return false
	return true


static func fill(info: Dictionary, more: Dictionary) -> void:
	var counts: Array = more["counts"]
	for index in counts.size():
		counts[index] = goal_of(info, index)


## Whether a part is waiting for anything right now.
static func is_open(info: Dictionary, more: Dictionary, index: int) -> bool:
	if part_done(info, more, index):
		return false
	if String(info.get("mode", ALL)) == STEPS:
		for earlier in index:
			if not part_done(info, more, earlier):
				return false
	return true


## One thing that happened. The answer says whether anything changed, and names the items
## that were found or missed. how can hold scale, instant and sure (the magic words) and now.
static func apply(info: Dictionary, more: Dictionary, event: Dictionary, how: Dictionary = {}) -> Dictionary:
	var told := {"changed": false, "found": [], "missed": []}
	if progress(info, more) >= goal(info):
		return told
	var broke := String(event.get("breaks", ""))
	if broke != "":
		told["changed"] = _break(info, more, broke)
	var open: Array[int] = []
	for index in (info["parts"] as Array).size():
		if is_open(info, more, index):
			open.append(index)
	var ran_out := _out_of_time(info, more, how)
	for index in open:
		var part: Dictionary = info["parts"][index]
		if String(event.get("kind", "")) == "task_win" and String(event.get("key", "")) == String(part.get("key", "-")) and not String(part["kind"]) in _BATTLES:
			_keep(more, "beat", "%d:%d" % [index, int(event.get("spot", 0))], true)
			told["changed"] = true
			continue
		if lost(more, index) != "" and String(part["kind"]) in TALKS:
			continue
		var gain := steps(part, event)
		if gain <= 0:
			continue
		if part.has("different") and _seen_before(more, index, String(event.get(String(part["different"]), ""))):
			continue
		if part.has("chance") and not _lucky(more, index, int(part["chance"]), bool(how.get("sure", false))):
			(told["missed"] as Array).append(String(part.get("item", "item")))
			told["changed"] = true
			continue
		if part.has("item"):
			(told["found"] as Array).append(String(part["item"]))
		if ran_out:
			ran_out = false
			(more["counts"] as Array).fill(0)
			more.erase("seen")
			more["since"] = int(how.get("now", 0))
		elif info.has("within") and int(more.get("since", 0)) == 0:
			more["since"] = int(how.get("now", 0))
		if part.has("different"):
			_remember(more, index, String(event.get(String(part["different"]), "")))
		told["changed"] = true
		if bool(how.get("instant", false)):
			fill(info, more)
			return told
		var counts: Array = more["counts"]
		if bool(event.get("twice", false)) and String(part["kind"]) in FROM_COGS and not (part["kind"] == "recover" or part.has("item") or part.has("chance") or part.has("different")) and goal_of(info, index) - float(counts[index]) > 1.0:
			gain *= 2
			event["doubled"] = true
		counts[index] = minf(float(counts[index]) + float(gain) * float(how.get("scale", 1.0)), float(goal_of(info, index)))
		if String(info.get("mode", ALL)) == STEPS:
			break
	return told


## Seconds left on a task with a time limit, or -1 when the clock is not running.
static func time_left(info: Dictionary, more: Dictionary, now: int) -> int:
	var since := int(more.get("since", 0))
	if not info.has("within") or since == 0 or progress(info, more) >= goal(info):
		return -1
	var left := int(info["within"]) - (now - since)
	return left if left > 0 else -1


## Starts a task over when its time is up.
static func expire(info: Dictionary, more: Dictionary, now: int) -> void:
	if progress(info, more) < goal(info) and _out_of_time(info, more, {"now": now}):
		(more["counts"] as Array).fill(0)
		more.erase("seen")
		more.erase("since")


static func _out_of_time(info: Dictionary, more: Dictionary, how: Dictionary) -> bool:
	var since := int(more.get("since", 0))
	return info.has("within") and since > 0 and int(how.get("now", 0)) - since > int(info["within"])



## Whether this ambush has been won already.
static func beaten(more: Dictionary, index: int, spot: int = 0) -> bool:
	return (more.get("beat", {}) as Dictionary).has("%d:%d" % [index, spot])


## What went wrong with something a Toon is carrying: "hot", "fragile", or nothing.
static func lost(more: Dictionary, index: int) -> String:
	return String((more.get("lost", {}) as Dictionary).get(str(index), ""))


## Starts the clock on anything hot, and spoils it when its time is up. The parts that were
## just spoiled.
static func carry(info: Dictionary, more: Dictionary, now: int) -> Dictionary:
	var told := {"changed": false, "lost": []}
	for index in (info["parts"] as Array).size():
		var part: Dictionary = info["parts"][index]
		if not part.has("hot") or not is_open(info, more, index) or lost(more, index) != "":
			continue
		var since := int((more.get("carry", {}) as Dictionary).get(str(index), 0))
		if since == 0:
			_keep(more, "carry", str(index), now)
			told["changed"] = true
		elif now - since > int(part["hot"]) or now < since:
			_keep(more, "lost", str(index), "hot")
			(told["lost"] as Array).append(index)
			told["changed"] = true
	return told


static func hot_left(info: Dictionary, more: Dictionary, index: int, now: int) -> int:
	var part: Dictionary = info["parts"][index]
	var since := int((more.get("carry", {}) as Dictionary).get(str(index), now))
	return clampi(int(part.get("hot", 0)) - (now - since), 0, int(part.get("hot", 0)))


## A Cog battle breaks anything fragile. The parts that just broke.
static func shatter(info: Dictionary, more: Dictionary) -> Array[int]:
	var broke: Array[int] = []
	for index in (info["parts"] as Array).size():
		var part: Dictionary = info["parts"][index]
		if bool(part.get("fragile", false)) and is_open(info, more, index) and lost(more, index) == "":
			_keep(more, "lost", str(index), "fragile")
			broke.append(index)
	return broke


## A new one from whoever gave it out.
static func renew(more: Dictionary, index: int) -> void:
	for key: String in ["lost", "carry"]:
		if more.has(key):
			(more[key] as Dictionary).erase(str(index))
			if (more[key] as Dictionary).is_empty():
				more.erase(key)


static func _keep(more: Dictionary, key: String, what: String, value: Variant) -> void:
	var had: Dictionary = more.get(key, {})
	had[what] = value
	more[key] = had


## Something that ends a run of good luck, such as a miss. A part that was finished stays so.
static func _break(info: Dictionary, more: Dictionary, what: String) -> bool:
	var changed := false
	for index in (info["parts"] as Array).size():
		var part: Dictionary = info["parts"][index]
		if String(part.get("breaks", "")) != what or part_done(info, more, index) or count_of(more, index) == 0:
			continue
		(more["counts"] as Array)[index] = 0
		changed = true
	return changed


static func _seen_before(more: Dictionary, index: int, what: String) -> bool:
	return ((more.get("seen", {}) as Dictionary).get(str(index), []) as Array).has(what)


static func _remember(more: Dictionary, index: int, what: String) -> void:
	var seen: Dictionary = more.get("seen", {})
	var had: Array = seen.get(str(index), [])
	had.append(what)
	seen[str(index)] = had
	more["seen"] = seen


## RecoverItemQuest.testRecover. A long dry streak raises the chance to 100.
static func _lucky(more: Dictionary, index: int, chance: int, sure: bool) -> bool:
	var seen: Dictionary = more.get("seen", {})
	var key := "miss%d" % index
	var misses := int(seen.get(key, 0))
	var average := 100.0 / maxf(float(chance), 1.0)
	var roll := float(chance)
	if float(misses) >= average * 1.5:
		roll = 100.0
	elif float(misses) > average * 0.5:
		roll *= 1.0 + (float(misses) - average * 0.5) / (average * 0.5)
	var lucky := sure or randf() * 100.0 <= roll
	if lucky:
		seen.erase(key)
	else:
		seen[key] = misses + 1
	more["seen"] = seen
	return lucky


## How many steps this event is worth to a part. 0 when it is not what the part wants.
static func steps(part: Dictionary, event: Dictionary) -> int:
	var kind := String(part.get("kind", ""))
	var what := String(event.get("kind", ""))
	# A walk home starts on a street and ends in the playground next to it.
	if kind == "escort":
		return 1 if what == "escort" and hood_of(int(part.get("zone", 0))) == int(event.get("place", 0)) else 0
	if not counts_in(part, int(event.get("place", 0))):
		return 0
	if int(event.get("party", 1)) < int(part.get("party", 1)):
		return 0
	if what == "cog" and kind in FROM_COGS:
		return 1 if cog_ok(part, event) and _way_ok(part, event) else 0
	if what == "task_win":
		return 1 if kind in _BATTLES and String(event.get("key", "")) == String(part.get("key", "-")) else 0
	if kind != what:
		return 0
	if bool(part.get("upright", false)) and fell:
		return 0
	# A Cog who came for this ToonTask is the only one it wants.
	if bool(part.get("comes", false)) and String(event.get("key", "")) != String(part.get("key", "-")):
		return 0
	# One certain kind of fish, as [genus, species].
	if part.has("fish") and (int(part["fish"][0]) != int(event.get("genus", -1)) or int(part["fish"][1]) != int(event.get("species", -1))):
		return 0
	if kind in _PLAIN:
		return 1
	match kind:
		"find":
			return 1 if String(event.get("key", "")) == String(part.get("key", "-")) else 0
		"fish":
			return 1
		"joke", "treat":
			return 1
		"follow":
			return int(event.get("amount", 1)) if cog_ok(part, event) else 0
		"listen":
			return 1 if cog_ok(part, event) else 0
		"visit", "quiz", "gags":
			return 1 if int(part.get("npc", 0)) == int(event.get("npc", -1)) else 0
		"building":
			if not building_ok(part, String(event.get("dept", ""))):
				return 0
			return 1 if int(event.get("floors", 1)) >= int(part.get("floors", 1)) else 0
		"field":
			return 1 if field_ok(part, event) else 0
		"boss":
			return 1 if String(event.get("boss", "")) == String(part.get("boss", "-")) else 0
		"exp":
			return int(event.get("amount", 0)) if _gag_ok(part, event) else 0
		"beans", "heal":
			return int(event.get("amount", 0))
		"damage":
			return int(event.get("damage", 0)) if _gag_ok(part, event) else 0
		"hit":
			if not _gag_ok(part, event) or int(event.get("damage", 0)) < int(part.get("damage", 0)):
				return 0
			if part.has("then") and not (event.get("before", []) as Array).has(int(part["then"])):
				return 0
			# A gag that hits every Cog is still one gag.
			if not part.has("then") and not part.has("damage") and not _names_cog(part) and not bool(event.get("first", true)):
				return 0
			return 1 if cog_ok(part, event) else 0
		"aim", "combo", "use":
			return 1 if _gag_ok(part, event) and (not bool(part.get("newest", false)) or bool(event.get("newest", false))) else 0
		"win":
			return 1 if _win_ok(part, event) else 0
	return 0


## Whether a Cog building has a department this part wants. A shared one has several, and
## any of them will do. A part with mixed goes by the number of departments alone, so it
## counts every combination and never looks at dept.
static func building_ok(part: Dictionary, depts: String) -> bool:
	var fewest := least_depts(part)
	return depts.length() >= fewest if fewest > 1 else _has_dept(part, depts)


## Whether a beaten Field Office is from the right department and has enough stars.
static func field_ok(part: Dictionary, office: Dictionary) -> bool:
	return _has_dept(part, String(office.get("dept", ""))) and int(office.get("stars", 0)) >= least_stars(part)


static func _has_dept(part: Dictionary, depts: String) -> bool:
	var wanted := String(part.get("dept", ""))
	for letter in wanted:
		if depts.contains(letter):
			return true
	return wanted == ""


## The fewest departments a building may have, or 0 when it doesn't matter.
static func least_depts(part: Dictionary) -> int:
	return clampi(int(part.get("mixed", 0)), 0, _RULES.MAX_DEPTS)


## The fewest stars a Field Office may have, or 0 when it doesn't matter.
static func least_stars(part: Dictionary) -> int:
	return clampi(int(part.get("stars", 0)), 0, _RULES.MAX_STARS)


## A task without parts about a building or a Field Office, written as the part it would be.
static func simple_part(info: Dictionary) -> Dictionary:
	var kind := String(info.get("kind", ""))
	if info.has("parts") or not kind in ["building", "field"]:
		return {}
	var zone := int(info.get("zone", 0))
	var part := {"kind": kind, "goal": int(info.get("goal", 1)), "zone": zone if zone != 0 else int(info.get("hood", 0))}
	# Buildings call their department a track, and "any" is every one of them.
	var dept := String(info.get("track", "any") if kind == "building" else info.get("dept", ""))
	if dept != "" and dept != "any":
		part["dept"] = dept
	for key: String in ["floors", "mixed", "stars"]:
		if int(info.get(key, 0)) > 0:
			part[key] = int(info[key])
	return part


## How many times the work of an ordinary one it is to find and beat this building or Field
## Office. More departments and more stars are rarer, longer and tougher.
static func toughness(part: Dictionary) -> float:
	if String(part.get("kind", "")) == "field":
		return 1.0 + 0.25 * float(maxi(least_stars(part) - 1, 0))
	return 1.0 + 0.5 * float(maxi(least_depts(part) - 1, 0))


## Nothing goes higher than these, so "Level 20+" is just "Level 20".
static func at_the_top(words: String) -> String:
	for most: Array in [["Level %d", _LEVELS.HIGH_TOP, ""], ["%d", _RULES.MAX_STARS, " Stars"], ["%d", _RULES.MAX_DEPTS, " Departments"]]:
		var number := String(most[0]) % int(most[1])
		words = words.replace(number + "+" + String(most[2]), number + String(most[2]))
	return words


## Whether a Cog is the v3.0, laser Skelecog or waiter a task wants, came with an invasion if
## it has to, and was beaten in the right sort of building. Cogs beaten in a Field Office can
## need one with enough stars, and all the Cogs in one are from its department.
static func sort_ok(part: Dictionary, cog: Dictionary) -> bool:
	if bool(part.get("invasion", false)) and not bool(cog.get("invasion", false)):
		return false
	var inside := String(part.get("inside", ""))
	if inside != "" and not (cog.get("inside", []) as Array).has(inside):
		return false
	if inside == "field" and int(cog.get("office_stars", 0)) < least_stars(part):
		return false
	match String(part.get("kind", "")):
		"v3":
			return int(cog.get("version", 0)) >= 3
		"laser":
			return bool(cog.get("light", false))
		"waiter":
			return bool(cog.get("serves", false))
	return true


## Whether a Cog is the sort this part asks for.
static func cog_ok(part: Dictionary, cog: Dictionary) -> bool:
	var kind := String(part.get("kind", ""))
	if kind == "skelecog" and not bool(cog.get("skeleton", false)):
		return false
	if kind == "revive" and int(cog.get("revives", 0)) <= 0:
		return false
	if not sort_ok(part, cog):
		return false
	var dept := String(part.get("dept", ""))
	var from := String(cog.get("dept", ""))
	if dept != "" and (from == "" or not dept.contains(from)):
		return false
	var wanted: Variant = part.get("cog", "")
	var code := String(cog.get("code", ""))
	if wanted is Array:
		if not (wanted as Array).has(code):
			return false
	elif String(wanted) != "" and String(wanted) != "any" and String(wanted) != code:
		return false
	var level := int(cog.get("level", -1))
	if part.has("tough") and level < tough(part, group if group > 0 else int(cog.get("party", 1))):
		return false
	return (not part.has("level") or level >= int(part["level"])) and (not part.has("top") or level <= int(part["top"]))


## Whether a part cares how a Cog falls, so nobody can say ahead of time that it will count.
static func picky(part: Dictionary) -> bool:
	return part.has("clean") or part.has("rounds") or part.has("finish") or part.has("only") or part.has("chance") or part.has("party") or part.has("different")


## How the Cog was beaten: without a hit on you, early enough, and with the right gag.
static func _way_ok(part: Dictionary, event: Dictionary) -> bool:
	if part.has("clean") and not bool(event.get("clean", false)):
		return false
	if part.has("rounds") and (int(event.get("round", 0)) < 1 or int(event["round"]) > int(part["rounds"])):
		return false
	if part.has("finish") and not (part["finish"] as Array).has(int(event.get("track", -1))):
		return false
	return not part.has("only") or _used_only(part, event)


static func _gag_ok(part: Dictionary, event: Dictionary) -> bool:
	if part.has("tracks") and not (part["tracks"] as Array).has(int(event.get("track", -1))):
		return false
	return not bool(part.get("mine", false)) or bool(event.get("mine", false))


static func _names_cog(part: Dictionary) -> bool:
	return part.has("cog") or part.has("dept") or part.has("level") or part.has("top")


static func _used_only(part: Dictionary, event: Dictionary) -> bool:
	var used: Array = event.get("used", [])
	return used.size() == 1 and int(used[0]) == int(part["only"])


static func _win_ok(part: Dictionary, event: Dictionary) -> bool:
	if part.has("rounds") and int(event.get("round", 99)) > int(part["rounds"]):
		return false
	if part.has("only") and not _used_only(part, event):
		return false
	if bool(part.get("single", false)) and (event.get("used", []) as Array).size() != 1:
		return false
	if (event.get("used", []) as Array).size() < int(part.get("variety", 0)):
		return false
	if part.has("with") and not (event.get("from", []) as Array).has(String(part["with"])):
		return false
	for track: Variant in part.get("uses", []):
		if not (event.get("used", []) as Array).has(int(track)):
			return false
	if part.has("lose") and int(event.get("lost", 0)) > int(part["lose"]):
		return false
	if bool(part.get("beside", false)) and not bool(event.get("beside", false)):
		return false
	return int(event.get("cogs", 1)) >= int(part.get("cogs", 1)) and int(event.get("depts", 1)) >= int(part.get("depts", 1))


## Whether a part counts in this place. One that leaves the choice to the Toon has zones: every
## Cog facility that will do, from the easiest to the hardest.
static func counts_in(part: Dictionary, place: int) -> bool:
	if not part.has("zones"):
		return place_ok(int(part.get("zone", 0)), place)
	for zone: int in part["zones"]:
		if place_ok(zone, place):
			return true
	return false


## Quests.LocationBasedQuest.isLocationMatch. Nowhere in particular is stored as 0. A
## playground or a Cog HQ courtyard counts for everything in it, and a street, factory or
## mint only for itself. The rooms of a street belong to that street.
static func place_ok(want: int, zone: int) -> bool:
	if want == 0:
		return true
	if is_playground(want):
		return want == hood_of(zone)
	return want == branch_of(zone) or want == zone


## ZoneUtil.isPlayground. Courtyards are 10000, 11000, 12000, and 13000.
## A mint (12500) or factory interior (11500) is not a playground.
static func is_playground(zone: int) -> bool:
	if posmod(zone, 1000) == 0 and zone < 61000:
		return true
	return zone >= 10000 and zone < 15000 and posmod(zone, 1000) < 100


static func hood_of(zone: int) -> int:
	return zone - posmod(zone, 1000)


## ZoneUtil.getBranchZone. Building interiors sit 500 above their street.
static func branch_of(zone: int) -> int:
	var branch := zone - posmod(zone, 100)
	if (zone < 10000 or zone >= 15000) and posmod(zone, 1000) >= 500:
		branch -= 500
	return branch
