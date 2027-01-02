extends RefCounted

## DistributedTrophyMgrAI. Every building a toon helped take back is worth its floor
## count, for as long as the Cogs stay out of it. The ten best toons of a district
## are the Toon Platoon on the board in every Toon HQ.

const CHANNEL := "toon_platoon"
const LEADERS := 10
## TrophyStarLevels, highest first: the score, the star's color, its size over a name, how far
## over it, and degrees a second.
const STARS: Array[Array] = [
	[100, Color(1.0, 1.0, 0.0), 2.0, 2.0, 15.0],
	[75, Color(1.0, 1.0, 0.0), 2.0, 2.0, 0.0],
	[50, Color(0.8, 0.8, 0.8), 1.5, 1.6, 10.0],
	[30, Color(0.8, 0.8, 0.8), 1.5, 1.6, 0.0],
	[20, Color(0.9, 0.6, 0.2), 1.5, 1.6, 8.0],
	[10, Color(0.9, 0.6, 0.2), 1.5, 1.6, 0.0],
]
const _SAFE := preload("res://scenes/net/safe_file.gd")
const _FILE := "user://toon_platoon.json"

## "district:street:block" to {"floors": 3, "by": [[avatar id, name, look], ...]}. The look
## is for the plaque in the shop.
static var _saved: Dictionary = {}
## How the Toons who just won look, by the name they are kept under.
static var _looks: Dictionary = {}
static var _ready := false
## Who has a star in each district, counted again when a building is won or lost.
static var _starred: Dictionary = {}


## These toons just took a building back. Whoever saved it before no longer counts.
static func note(district: int, slug: String, block: int, floors: int, saviors: Array) -> void:
	if not ToonNet.is_authority() or saviors.is_empty():
		return
	_ensure()
	var by: Array = []
	for item: Variant in saviors:
		var savior: Array = (item as Array).slice(0, 2)
		savior.append(_looks.get(_who(savior), {}))
		_looks.erase(_who(savior))
		by.append(savior)
	_saved["%d:%s:%d" % [district, slug, block]] = {"floors": floors, "by": by}
	_keep()


## Taken when the last Cog falls, since a Toon can leave before the shop is back.
static func look_at_savior(savior: Array, peer: int) -> void:
	var seen := ToonNet.latest("toon:%d" % peer)
	var style: Variant = seen.get("style", {})
	var worn: Variant = seen.get("accessories", {})
	if (not (style is Dictionary) or (style as Dictionary).is_empty()) and peer == ToonNet.peer_id():
		# Playing alone, nobody is told how this Toon looks.
		var mine := ToonRoster.selected_style()
		style = mine.to_dict() if mine != null else {}
		worn = preload("res://scenes/catalog/catalog_closet.gd").accessory_ids()
	_looks[_who(savior)] = {"style": _plain(style), "worn": _plain(worn)}


## Everyone who saved this building, as [avatar id, name, look].
static func rescuers(district: int, slug: String, block: int) -> Array:
	_ensure()
	var entry: Dictionary = _saved.get("%d:%s:%d" % [district, slug, block], {})
	return entry.get("by", [])


static func rescue_channel(district: int, slug: String, block: int) -> String:
	return "rescue:%d:%s:%d" % [district, slug, block]


static func _who(savior: Array) -> String:
	return str(int(savior[0])) if int(savior[0]) > 0 else String(savior[1])


## A changed game could send anything as its look, and this gets saved.
static func _plain(from: Variant) -> Dictionary:
	var kept := {}
	if not (from is Dictionary):
		return kept
	for key: Variant in (from as Dictionary):
		var value: Variant = (from as Dictionary)[key]
		if kept.size() >= 40 or String(key).length() > 24 or String(key) in ["wish_name", "wish_state", "name_seen"]:
			continue
		if value is String and (value as String).length() <= 120:
			kept[String(key)] = value
		elif value is int or value is float or value is bool:
			kept[String(key)] = value
		elif value is Array and (value as Array).size() <= 8:
			if (value as Array).all(func(part: Variant) -> bool: return part is int or part is float):
				kept[String(key)] = (value as Array).duplicate()
	return kept


## The Cogs hold these buildings now, so nobody has them saved.
static func lose(district: int, slug: String, rows: Array) -> void:
	if not ToonNet.is_authority():
		return
	_ensure()
	var lost := false
	for item: Variant in rows:
		if not (item is Dictionary) or String((item as Dictionary).get("state", "")) == "liberating":
			continue
		if _saved.erase("%d:%s:%d" % [district, slug, int((item as Dictionary).get("block", 0))]):
			lost = true
	if lost:
		_keep()


## The district's best toons as [name, score], highest first.
static func leaders(district: int) -> Array:
	if ToonNet.is_authority():
		_ensure()
		return _count(district)
	var shared: Dictionary = ToonNet.latest(CHANNEL).get("rows", {})
	return shared.get(str(district), [])


## DistributedToon.setTrophyScore. Which of STARS this Toon wears over its name, or -1.
static func star_of(district: int, avatar: int, called: String) -> int:
	var found := {}
	if ToonNet.is_authority():
		_ensure()
		if not _starred.has(district):
			_starred[district] = _stars_in(district)
		found = _starred[district]
	else:
		var shared: Variant = ToonNet.latest(CHANNEL).get("stars", {})
		if shared is Dictionary:
			found = (shared as Dictionary).get(str(district), {})
	var score := int(found.get(str(avatar), 0)) if avatar > 0 else 0
	# Playing alone, a Toon is kept under its name.
	if score == 0 and ToonNet.is_authority():
		score = int(found.get(called, 0))
	for index: int in STARS.size():
		if score >= int(STARS[index][0]):
			return index
	return -1


static func _stars_in(district: int) -> Dictionary:
	var found := {}
	var totals := _totals(district)
	for who: String in totals:
		if int(totals[who][1]) >= int(STARS.back()[0]):
			found[who] = int(totals[who][1])
	return found


## Players who join later read the boards from here.
static func share() -> void:
	_ensure()
	var rows := {}
	var stars := {}
	for key: String in _saved:
		var district := key.get_slice(":", 0)
		if not rows.has(district):
			rows[district] = _count(int(district))
			stars[district] = _stars_in(int(district))
	ToonNet.publish(CHANNEL, {"rows": rows, "stars": stars})


## Everybody who saved a building here, as [name, score].
static func _totals(district: int) -> Dictionary:
	var totals := {}
	for key: String in _saved:
		if int(key.get_slice(":", 0)) != district:
			continue
		var entry: Dictionary = _saved[key]
		for item: Variant in entry.get("by", []):
			var savior: Array = item
			var who := _who(savior)
			var before: Array = totals.get(who, ["", 0])
			totals[who] = [String(savior[1]), int(before[1]) + int(entry.get("floors", 1))]
	return totals


static func _count(district: int) -> Array:
	var rows: Array = _totals(district).values()
	rows.sort_custom(func(a: Array, b: Array) -> bool:
		if int(a[1]) != int(b[1]):
			return int(a[1]) > int(b[1])
		return String(a[0]) < String(b[0]))
	return rows.slice(0, LEADERS)


static func _ensure() -> void:
	if _ready:
		return
	_ready = true
	if not _SAFE.has(_FILE):
		return
	var parsed: Variant = JSON.parse_string(_SAFE.read(_FILE))
	if parsed is Dictionary:
		_saved = parsed


static func _keep() -> void:
	_starred.clear()
	# District 0's buildings are not saved either.
	var lasting := {}
	for key: String in _saved:
		if not key.begins_with("0:"):
			lasting[key] = _saved[key]
	_SAFE.write(_FILE, JSON.stringify(lasting))
	share()
