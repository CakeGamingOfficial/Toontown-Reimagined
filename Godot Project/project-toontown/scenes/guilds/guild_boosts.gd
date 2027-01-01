extends RefCounted

## The boosters Patty Perks sells to guilds. Everyone in the guild gets the time, and each Toon's
## own time only goes down while they are playing. Buying the same one again adds more time, as
## often as you like, and different ones can be on together. They are paid for with guild coins.
##
## To change the prices or how long boosters last, edit LENGTHS. Lines can be added or removed.
const LENGTHS: Array[Dictionary] = [
	{"words": "30 minutes", "minutes": 30, "coins": 20},
	{"words": "1 hour", "minutes": 60, "coins": 35},
	{"words": "3 hours", "minutes": 180, "coins": 90},
	{"words": "1 day", "minutes": 1440, "coins": 400},
]
const BEANS := "beans"
const PROMOTION := "promotion"
const GAGS := "gags"
const KINDS: Array[Dictionary] = [
	{"id": BEANS, "title": "Double Jellybeans", "short": "2x Beans"},
	{"id": PROMOTION, "title": "Double Cog Promotion XP", "short": "2x Promotion"},
	{"id": GAGS, "title": "Double Gag XP", "short": "2x Gag XP"},
]

## When each of this Toon's boosters ends if they keep playing, on this computer's own clock.
static var _ends: Dictionary[String, int] = {}
## Seconds left of the boosters a Toon got for themselves, such as from a daily gift. These wait
## while the guild's booster of the same kind is on. daily_gift.gd keeps them.
static var _own: Dictionary[String, float] = {}


static func title(id: String) -> String:
	for kind: Dictionary in KINDS:
		if String(kind["id"]) == id:
			return String(kind["title"])
	return ""


## The district sends how many seconds are left, so the two clocks don't have to agree.
static func set_left(left: Dictionary) -> void:
	_ends.clear()
	for id: String in left:
		_ends[id] = Time.get_ticks_msec() + int(left[id]) * 1000


static func seconds(id: String) -> int:
	return _guild_seconds(id) + own_seconds(id)


static func _guild_seconds(id: String) -> int:
	return maxi(ceili((int(_ends.get(id, 0)) - Time.get_ticks_msec()) / 1000.0), 0)


static func own_seconds(id: String) -> int:
	return ceili(float(_own.get(id, 0.0)))


static func own() -> Dictionary:
	return _own.duplicate()


static func set_own(left: Dictionary) -> void:
	_own.clear()
	for id: String in left:
		if title(id) != "" and float(left[id]) > 0.0:
			_own[id] = float(left[id])


static func add_own(id: String, more: int) -> void:
	_own[id] = float(_own.get(id, 0.0)) + more


## False when there was nothing to run down.
static func run_own(delta: float) -> bool:
	var ran := false
	for id: String in _own.keys():
		if _guild_seconds(id) > 0:
			continue
		ran = true
		_own[id] -= delta
		if _own[id] <= 0.0:
			_own.erase(id)
	return ran


## What this Toon's pay is multiplied by.
static func times(id: String) -> int:
	return 2 if seconds(id) > 0 else 1


## The boosters that are on, such as "2x Beans 42m".
static func words() -> String:
	var said: PackedStringArray = []
	for kind: Dictionary in KINDS:
		var left := seconds(String(kind["id"]))
		if left > 0:
			said.append("%s %s" % [kind["short"], _short(left)])
	return ", ".join(said)


## The time a booster has left, in full.
static func time_left(id: String) -> String:
	var left := seconds(id)
	if left < 60:
		return "%d second%s" % [left, "" if left == 1 else "s"]
	var minutes := ceili(left / 60.0)
	var said: PackedStringArray = []
	for part: Array in [[minutes / 1440, "day"], [minutes % 1440 / 60, "hour"], [minutes % 60, "minute"]]:
		if int(part[0]) > 0:
			said.append("%d %s%s" % [part[0], part[1], "" if int(part[0]) == 1 else "s"])
	return " ".join(said)


static func _short(left: int) -> String:
	var minutes := ceili(left / 60.0)
	if minutes < 60:
		return "%dm" % minutes
	if minutes < 24 * 60:
		return "%dh %dm" % [minutes / 60, minutes % 60] if minutes % 60 > 0 else "%dh" % (minutes / 60)
	return "%dd %dh" % [minutes / 1440, minutes % 1440 / 60]
