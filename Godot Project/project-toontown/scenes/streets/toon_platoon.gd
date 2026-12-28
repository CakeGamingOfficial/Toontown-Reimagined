extends RefCounted

## DistributedTrophyMgrAI. Every building a toon helped take back is worth its floor
## count, for as long as the Cogs stay out of it. The ten best toons of a district
## are the Toon Platoon on the board in every Toon HQ.

const CHANNEL := "toon_platoon"
const LEADERS := 10
const _SAFE := preload("res://scenes/net/safe_file.gd")
const _FILE := "user://toon_platoon.json"

## "district:street:block" to {"floors": 3, "by": [[avatar id, name], ...]}.
static var _saved: Dictionary = {}
static var _ready := false


## These toons just took a building back. Whoever saved it before no longer counts.
static func note(district: int, slug: String, block: int, floors: int, saviors: Array) -> void:
	if not ToonNet.is_authority() or saviors.is_empty():
		return
	_ensure()
	_saved["%d:%s:%d" % [district, slug, block]] = {"floors": floors, "by": saviors.duplicate(true)}
	_keep()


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
			var who := str(int(savior[0])) if int(savior[0]) > 0 else String(savior[1])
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
