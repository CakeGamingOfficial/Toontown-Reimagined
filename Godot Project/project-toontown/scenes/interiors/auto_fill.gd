extends RefCounted

## Fills a toon's pouch with one press. It shares the room between the gag tracks
## the toon has, and buys each track's strongest gags first. The toon can change
## what comes first and how big each track's share is. Nothing is ever thrown away.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _PATH := "user://gag_auto_fill.json"
const STRONGEST := 0
const WEAKEST := 1
const MIX := 2
const ORDER_NAMES: PackedStringArray = ["Strongest Gags", "Weakest Gags", "A Bit of Each"]
const SHARE_NAMES: PackedStringArray = ["None", "A Little", "Even", "A Lot"]
const _SHARES: Array[float] = [0.0, 0.5, 1.0, 2.0]
const EVEN := 2


static func usual() -> Dictionary:
	var shares: Array[int] = []
	shares.resize(ToonLoadout.TRACK_COUNT)
	shares.fill(EVEN)
	return {"order": STRONGEST, "shares": shares}


## How this toon likes its pouch filled.
static func rules() -> Dictionary:
	var kept := usual()
	var raw: Variant = _read().get(str(ToonRoster.selected_index()), {})
	# A new toon in this slot does not inherit the last one's choices.
	if not (raw is Dictionary) or int(raw.get("toon", -1)) != ToonRoster.avatar_id():
		return kept
	kept["order"] = clampi(int(raw.get("order", STRONGEST)), 0, ORDER_NAMES.size() - 1)
	var shares: Variant = raw.get("shares", [])
	if shares is Array:
		for track in mini((shares as Array).size(), ToonLoadout.TRACK_COUNT):
			kept["shares"][track] = clampi(int(shares[track]), 0, SHARE_NAMES.size() - 1)
	return kept


static func keep(chosen: Dictionary) -> void:
	var slot := ToonRoster.selected_index()
	if slot < 0:
		return
	var book := _read()
	book[str(slot)] = {"toon": ToonRoster.avatar_id(), "order": chosen["order"], "shares": chosen["shares"]}
	_SAFE.write(_PATH, JSON.stringify(book))


static func _read() -> Dictionary:
	if not _SAFE.has(_PATH):
		return {}
	var parsed: Variant = JSON.parse_string(_SAFE.read(_PATH))
	return parsed if parsed is Dictionary else {}


## What a fill would buy: how many of each gag, by track and then level. Gags the
## toon already has count toward a track's share, so the pouch ends up balanced.
static func plan(loadout: ToonLoadout, beans: int, chosen: Dictionary) -> Array:
	var counts: Array = []
	var limits: Array = []
	var buys: Array = []
	var held: Array[int] = []
	for track in ToonLoadout.TRACK_COUNT:
		var have: Array[int] = []
		var most: Array[int] = []
		var none: Array[int] = []
		var the_total := 0
		for level in ToonLoadout.LAST_REGULAR + 1:
			have.append(loadout.count_of(track, level))
			most.append(loadout.carry_limit(track, level) if loadout.gag_usable(track, level) else 0)
			none.append(0)
			the_total += have[level]
		counts.append(have)
		limits.append(most)
		buys.append(none)
		held.append(the_total)
	var left := mini(loadout.max_carry - loadout.gag_count(), beans)
	while left > 0:
		var best := Vector2i(-1, -1)
		var least := INF
		for track in ToonLoadout.TRACK_COUNT:
			var share: float = _SHARES[int(chosen["shares"][track])]
			if share <= 0.0:
				continue
			var level := _next_level(counts[track], limits[track], int(chosen["order"]))
			if level < 0:
				continue
			# The track furthest behind its share goes next, and a tie goes to the stronger gag.
			var filled := float(held[track] + 1) / share
			if filled < least - 0.0001 or (absf(filled - least) <= 0.0001 and level > best.y):
				least = filled
				best = Vector2i(track, level)
		if best.x < 0:
			break
		counts[best.x][best.y] += 1
		buys[best.x][best.y] += 1
		held[best.x] += 1
		left -= 1
	return buys


static func _next_level(have: Array[int], most: Array[int], order: int) -> int:
	var pick := -1
	var least := INF
	for level in have.size():
		if have[level] >= most[level]:
			continue
		if order == WEAKEST:
			return level
		if order == STRONGEST:
			pick = level
			continue
		var full := float(have[level]) / float(most[level])
		if full <= least:
			least = full
			pick = level
	return pick


static func total(buys: Array) -> int:
	var sum := 0
	for row: Array[int] in buys:
		for amount in row:
			sum += amount
	return sum


## Buys the plan, one pouch bean for each gag, and returns what to tell the toon.
static func fill(loadout: ToonLoadout) -> String:
	var chosen := rules()
	var beans := int(_BEANS.pouch())
	var buys := plan(loadout, beans, chosen)
	var amount := total(buys)
	if amount == 0:
		return _why_not(loadout, beans)
	if not _BEANS.take_beans(amount, false):
		return "Sorry, you are all out of jellybeans!"
	for track in buys.size():
		for level in (buys[track] as Array).size():
			if buys[track][level] > 0:
				loadout.set_gag(track, level, loadout.count_of(track, level) + int(buys[track][level]), true)
	loadout.save()
	var words := "Bought 1 gag" if amount == 1 else "Bought %d gags" % amount
	if loadout.pouch_full():
		return words + ". Your pouch is full!"
	if amount == beans:
		return words + ". You are out of jellybeans."
	return words + "!"


static func _why_not(loadout: ToonLoadout, beans: int) -> String:
	if loadout.pouch_full():
		return "Your pouch is already full!"
	if beans <= 0:
		return "Sorry, you are all out of jellybeans!"
	if total(plan(loadout, beans, usual())) > 0:
		return "The tracks you chose have no more room"
	return "You have all the gags you can carry"
