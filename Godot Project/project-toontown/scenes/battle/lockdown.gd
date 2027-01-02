extends RefCounted

## The Lockout's moves. The server runs the rules on the fight itself, the way dust_up.gd does, so
## everyone sees the same numbers.
##
## Lockdown: at the end of a round he puts a padlock on one gag track, for every Toon, and it stays
## there. Every padlock shows the gag track that opens it. One gag of that track that lands on him
## opens one padlock.
##
## Under Lock and Key: he goes on until three tracks are locked, and never locks more than that.
##
## Where Are My Keys: when the last padlock comes off, he can't find his keys and misses his turn.
## He doesn't lock anything in that round either.
##
## Dead Bolt: at half health he starts to close two at a time.
##
## It always stays fair. Toon-Up is never locked, and Throw and Squirt are never locked together. The
## track that opens a padlock is never locked itself, and somebody always has gags for it. Every Toon
## who has gags to attack with can still use some of them. Once that is no longer so, mend() helps.
##
## The fight keeps "locks", with a [track, key] for each padlock. His own row keeps "bolted" (true
## from half health on) and, for this round only, "searching". A beat with "locks" has them as they
## are after it, and "unlocked" is the track that it opened.

const _OUTFITS := preload("res://scenes/cogs/cog_outfits.gd")
const _SCENES := preload("res://scenes/battle/boss_scenes.gd")
const MOST := 3
## The tracks that can open a padlock. All of them hurt him.
const KEYS: Array[int] = [3, 4, 5, 6]
## The names that come up at the top of the screen, like those of his other attacks.
const LOCK_NAME := "Lockdown!"
const FULL_NAME := "Under Lock and Key!"
const LOST_NAME := "Where Are My KEYS?"
const BOLT_NAME := "Dead Bolt!"
const LOCK_SECONDS := 4.0
const LOST_SECONDS := 5.6
const BOLT_SECONDS := 6.8
const LOCKS_AT := 1.5
const FINDS_AT := 3.7
const BOLTS_AT := 2.5
const KINDS: Array[String] = ["lock_up", "under_lock", "lost_keys", "dead_bolt"]
const BRASS := Color(0.88, 0.66, 0.24)
const ALARM := Color(0.94, 0.35, 0.16)
const FREE := Color(0.45, 0.82, 0.4)


static func is_lockout(cog: Dictionary) -> bool:
	return bool(cog.get("boss", false)) and String(cog.get("outfit", "")) == _OUTFITS.LOCKOUT


static func keeper(fight: Dictionary) -> Dictionary:
	for cog: Dictionary in fight.get("cogs", []):
		if is_lockout(cog) and int(cog.get("hp", 0)) > 0:
			return cog
	return {}


## Every locked track, with the track that opens it.
static func locks(fight: Dictionary) -> Dictionary[int, int]:
	var found: Dictionary[int, int] = {}
	if keeper(fight).is_empty():
		return found
	for row: Array in fight.get("locks", []):
		found[int(row[0])] = int(row[1])
	return found


static func locked(fight: Dictionary, track: int) -> bool:
	return locks(fight).has(track)


# The gags

## One gag has done all it does. hit says whether it landed on him, and beats.back() is the last
## thing the Toons see of it.
static func gag(fight: Dictionary, track: int, hit: bool, beats: Array) -> void:
	var boss := keeper(fight)
	var rows: Array = fight.get("locks", [])
	if not hit or boss.is_empty() or beats.is_empty():
		return
	for index: int in rows.size():
		if int(rows[index][1]) != track:
			continue
		var beat: Dictionary = beats.back()
		beat["unlocked"] = int(rows[index][0])
		rows = rows.duplicate(true)
		rows.remove_at(index)
		fight["locks"] = rows
		beat["locks"] = rows.duplicate(true)
		if rows.is_empty():
			boss["searching"] = true
		return


# His turn

static func _held(boss: Dictionary) -> bool:
	return bool(boss.get("lured", false)) or int(boss.get("frozen", 0)) > 0


static func searches(cog: Dictionary) -> bool:
	return is_lockout(cog) and bool(cog.get("searching", false))


static func lost_keys(boss: Dictionary) -> Dictionary:
	var beat := _beat(boss, "lost_keys", LOST_NAME, "%s can't find his keys! He misses his turn." % _name(boss), "loses")
	beat["banner"] = "Everything is open! He misses his turn!"
	return beat


## bags has what each Toon still carries, by track and then level.
static func end_round(fight: Dictionary, beats: Array, bags: Array) -> void:
	var boss := keeper(fight)
	if boss.is_empty():
		fight.erase("locks")
		return
	var busy := bool(boss.get("searching", false))
	boss.erase("searching")
	mend(fight, bags)
	if bags.is_empty() or _held(boss):
		return
	var bolts := not bool(boss.get("bolted", false)) and int(boss["hp"]) * 2 <= int(boss.get("max_hp", 1))
	if bolts:
		boss["bolted"] = true
	elif busy:
		return
	var closed: Array[int] = []
	for _index: int in at_once(boss):
		var row := pick(fight, bags)
		if row.is_empty():
			break
		var rows: Array = (fight.get("locks", []) as Array).duplicate(true)
		rows.append(row)
		fight["locks"] = rows
		closed.append(row[0])
	var count := (fight.get("locks", []) as Array).size()
	var beat: Dictionary
	if bolts:
		beat = _beat(boss, "dead_bolt", BOLT_NAME, "%s bolted the door!" % _name(boss), "bolts")
		beat["banner"] = "He closes %d padlocks at a time now!" % at_once(boss)
	elif closed.is_empty():
		return
	elif count >= MOST:
		beat = _beat(boss, "under_lock", FULL_NAME, "", "fulls")
	else:
		beat = _beat(boss, "lock_up", LOCK_NAME, "", "locks")
	if not closed.is_empty():
		var names := " and ".join(closed.map(func(track: int) -> String: return ToonLoadout.TRACK_NAMES[track]))
		beat["text"] = "%s locked %s." % [_name(boss), names]
		if not bolts:
			beat["banner"] = "%s locked!" % (names + (" is" if closed.size() == 1 else " are"))
	beat["locks"] = (fight.get("locks", []) as Array).duplicate(true)
	beat["closed"] = closed
	beats.append(beat)


## How many padlocks he closes in one go.
static func at_once(boss: Dictionary) -> int:
	return 2 if bool(boss.get("bolted", false)) else 1


static func _holds(bag: Array, track: int) -> bool:
	if track >= bag.size() or not (bag[track] is Array):
		return false
	return (bag[track] as Array).any(func(count: Variant) -> bool: return int(count) > 0)


static func _somebody(bags: Array, track: int) -> bool:
	return bags.any(func(bag: Array) -> bool: return _holds(bag, track))


## Whether every Toon with gags to attack with can still use some of them.
static func _fair(shut: Array, bags: Array) -> bool:
	if shut.has(ToonLoadout.TOON_UP) or (shut.has(ToonLoadout.THROW) and shut.has(ToonLoadout.SQUIRT)):
		return false
	return bags.all(func(bag: Array) -> bool:
		var mine := KEYS.filter(func(track: int) -> bool: return _holds(bag, track))
		return mine.is_empty() or mine.any(func(track: int) -> bool: return not shut.has(track)))


## What he can lock next: [track, key], or nothing at all.
static func pick(fight: Dictionary, bags: Array) -> Array:
	var rows: Array = fight.get("locks", [])
	if rows.size() >= MOST:
		return []
	var shut: Array = rows.map(func(row: Array) -> int: return int(row[0]))
	var used: Array = rows.map(func(row: Array) -> int: return int(row[1]))
	var open: Array = []
	for track: int in range(1, ToonLoadout.TRACK_COUNT):
		if shut.has(track) or used.has(track) or not _somebody(bags, track) or not _fair(shut + [track], bags):
			continue
		var keys := KEYS.filter(func(key: int) -> bool: return key != track and not shut.has(key) and _somebody(bags, key))
		if keys.is_empty():
			continue
		# A different key for every padlock, while there is one.
		var fresh := keys.filter(func(key: int) -> bool: return not used.has(key))
		open.append([track, (fresh if not fresh.is_empty() else keys).pick_random()])
	return open.pick_random() if not open.is_empty() else []


## Gags run out and Toons come and go. A padlock nobody could open gets another key, or comes off.
static func mend(fight: Dictionary, bags: Array) -> void:
	var rows: Array = (fight.get("locks", []) as Array).duplicate(true)
	if rows.is_empty():
		return
	while not rows.is_empty() and not _fair(rows.map(func(row: Array) -> int: return int(row[0])), bags):
		rows.pop_back()
	var shut: Array = rows.map(func(row: Array) -> int: return int(row[0]))
	for row: Array in rows:
		if _somebody(bags, int(row[1])):
			continue
		var keys := KEYS.filter(func(key: int) -> bool: return not shut.has(key) and _somebody(bags, key))
		row[1] = keys.pick_random() if not keys.is_empty() else -1
	fight["locks"] = rows.filter(func(row: Array) -> bool: return int(row[1]) >= 0)


static func _name(boss: Dictionary) -> String:
	return String(boss.get("name", "The Lockout"))


static func _beat(boss: Dictionary, kind: String, move: String, text: String, said: String) -> Dictionary:
	return {
		"text": text, "attack": move, "kind": kind, "cog": int(boss.get("id", 0)), "toon": 0,
		"hit": true, "damage": 0, "said": _SCENES.any_line(boss, said),
	}


# The words

static func notice(fight: Dictionary) -> String:
	var found := locks(fight)
	if keeper(fight).is_empty():
		return ""
	if found.is_empty():
		return "Every gag track is open. Hit him while you can!"
	var words: PackedStringArray = []
	for track: int in found:
		words.append("%s opens %s" % [ToonLoadout.TRACK_NAMES[found[track]], ToonLoadout.TRACK_NAMES[track]])
	if found.size() == 1:
		return "Hit him! %s, and he misses his turn!" % words[0]
	return "Hit him! %s!" % ", ".join(words)


static func notice_look(fight: Dictionary) -> Dictionary:
	return {"kind": "under_lock" if locks(fight).size() >= MOST else "lock_up"}


## What he says as a round starts.
static func line(fight: Dictionary, cog: Dictionary) -> String:
	if int(cog.get("hp", 0)) <= 0 or _held(cog):
		return ""
	var round_number := int(fight.get("round", 1))
	var full := locks(fight).size() >= MOST
	if not full and round_number % 2 == 0:
		return ""
	var lines: Array = _SCENES.of(cog)["ready" if full else "waits"]
	return String(lines[(round_number + int(cog.get("id", 0))) % lines.size()])
