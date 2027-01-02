extends RefCounted

## Which Cogs walk on which street, and how often. The taskline reads this before it names a
## street, so a ToonTask never asks for a Cog that is not there or takes forever to find.
## It is worked out the same way street_suits.gd picks a Cog: a level first, then one of the
## Cogs that can have that level, then the department.

const _SUITS := preload("res://scenes/streets/street_suits.gd")
const _COG_LEVELS := preload("res://scenes/cogs/cog_levels.gd")
const _HENCHMEN := preload("res://scenes/cogs/henchmen.gd")
const _CATALOG := "res://assets/cogs/catalog.json"
## A street's list of shares is Bossbot, Lawbot, Cashbot, Sellbot, Protobot.
const _ORDER: Array[String] = ["c", "l", "m", "s", "p"]

static var _streets: Dictionary = {}
static var _cogs: Dictionary = {}


## The road from Donald's Dock to Acorn Acres is not one of the Dock's own three streets.
const _ROADS: Array[int] = [1400]


## Every street of a playground, lowest number first.
static func streets(hood: int) -> Array[int]:
	var found: Array[int] = []
	for zone: int in _SUITS.ZONE_SLUG:
		if zone - posmod(zone, 1000) == hood and not zone in _ROADS:
			found.append(zone)
	found.sort()
	return found


## Out of every hundred Cogs on this street, how many are from this department.
static func share(zone: int, dept: String) -> float:
	var row := _row(zone)
	if row.is_empty():
		return 0.0
	var at := _ORDER.find(dept)
	var shares: Array = row["tracks"]
	return float(shares[at]) if at >= 0 and at < shares.size() else 0.0


static func levels(zone: int) -> Array[int]:
	var found: Array[int] = []
	for level: Variant in _row(zone).get("levels", []):
		found.append(int(level))
	return found


## Out of every hundred Cogs on this street, how many a part of a ToonTask would count.
static func odds(zone: int, part: Dictionary) -> float:
	var row := _row(zone)
	if row.is_empty():
		return 0.0
	var least := int(part.get("level", 0))
	var most := int(part.get("top", 99))
	var depts := String(part.get("dept", ""))
	var codes := codes_of(part)
	var spread := levels(zone)
	var found := 0.0
	for level in spread:
		if level < least or level > most:
			continue
		var chances := _HENCHMEN.odds(level) if _HENCHMEN.at_home(zone) else _COG_LEVELS.odds(level, int(row["max_type"]))
		for type: int in chances:
			for dept: String in ["c", "l", "m", "s", "p"]:
				if depts != "" and not depts.contains(dept):
					continue
				if not codes.is_empty() and not codes.has(String(cog_at(dept, type).get("code", ""))):
					continue
				found += share(zone, dept) * float(chances[type])
	return found / maxf(float(spread.size()), 1.0)


## The best chance of finding it on any street of the playground.
static func best_odds(hood: int, part: Dictionary) -> float:
	var best := 0.0
	for zone in streets(hood):
		best = maxf(best, odds(zone, part))
	return best


## The Cogs a part names. Empty when any Cog will do.
static func codes_of(part: Dictionary) -> Array:
	var raw: Variant = part.get("cog", "")
	if raw is Array:
		return raw
	return [] if String(raw) == "" or String(raw) == "any" else [String(raw)]


static func cog_name(code: String) -> String:
	_read_cogs()
	return String((_cogs.get(code, {}) as Dictionary).get("name", "Cog"))


## Which of a department's eight Cogs to send for a level. The biggest ones go on past eight.
static func type_for(level: int, dice: RandomNumberGenerator) -> int:
	if level <= 8:
		return dice.randi_range(maxi(level - 1, 1), maxi(level, 1))
	return dice.randi_range(clampi(level - 4, 6, 8), 8)


static func cog_at(dept: String, type: int) -> Dictionary:
	_read_cogs()
	return _cogs.get("%s%d" % [dept, type], {})


static func _read_cogs() -> void:
	if not _cogs.is_empty():
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_CATALOG))
	var rows: Array = parsed if parsed is Array else (parsed as Dictionary).get("cogs", [])
	for item: Variant in rows:
		var row: Dictionary = item
		_cogs[String(row["code"])] = row
		# The first Cog of a rank is the one that walks the streets.
		var spot := "%s%d" % [row["dept"], int(row["type"])]
		if not _cogs.has(spot):
			_cogs[spot] = row


static func _row(zone: int) -> Dictionary:
	if _streets.has(zone):
		return _streets[zone]
	var path := String(_SUITS.STREETS.get(String(_SUITS.ZONE_SLUG.get(zone, "")), ""))
	var found: Dictionary = {}
	if path != "":
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			found = {
				"tracks": _SUITS.shares_of(String(_SUITS.ZONE_SLUG[zone]), (parsed as Dictionary).get("tracks", [])),
				"levels": (parsed as Dictionary).get("levels", []),
				"max_type": int((parsed as Dictionary).get("max_type", 6)),
			}
	_streets[zone] = found
	return found
