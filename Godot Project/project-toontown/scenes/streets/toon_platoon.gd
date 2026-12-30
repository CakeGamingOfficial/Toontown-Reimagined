extends RefCounted

## DistributedTrophyMgrAI. Every building a toon helped take back is worth its floor
## count, for as long as the Cogs stay out of it. The ten best toons of a district
## are the Toon Platoon on the board in every Toon HQ.

const CHANNEL := "toon_platoon"
const LEADERS := 10
const _SAFE := preload("res://scenes/net/safe_file.gd")
const _FILE := "user://toon_platoon.json"

## "district:street:block" to {"floors": 3, "by": [[avatar id, name, look], ...]}. The look
## is for the plaque in the shop.
static var _saved: Dictionary = {}
## How the Toons who just won look, by the name they are kept under.
static var _looks: Dictionary = {}
static var _ready := false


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


## Players who join later read the boards from here.
static func share() -> void:
	_ensure()
	var rows := {}
	for key: String in _saved:
		var district := key.get_slice(":", 0)
		if not rows.has(district):
			rows[district] = _count(int(district))
	ToonNet.publish(CHANNEL, {"rows": rows})


static func _count(district: int) -> Array:
	var scores := {}
	var names := {}
	for key: String in _saved:
		if int(key.get_slice(":", 0)) != district:
			continue
		var entry: Dictionary = _saved[key]
		for item: Variant in entry.get("by", []):
			var savior: Array = item
			var who := _who(savior)
			scores[who] = int(scores.get(who, 0)) + int(entry.get("floors", 1))
			names[who] = String(savior[1])
	var rows: Array = []
	for who: String in scores:
		rows.append([names[who], scores[who]])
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
	# District 0's buildings are not saved either.
	var lasting := {}
	for key: String in _saved:
		if not key.begins_with("0:"):
			lasting[key] = _saved[key]
	_SAFE.write(_FILE, JSON.stringify(lasting))
	share()
