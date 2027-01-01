extends RefCounted

## Where this toon's catalog furniture sits. Anything owned and not placed,
## and not in the trash, is in the attic. houseDesign keeps the same three piles.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _PATH := "user://house_layout.json"
const _VISIT := preload("res://scenes/estate/estate_visit.gd")
const _LIFE := 7 * 24 * 60 * 60
const _EXTRA := 5
const _SURFACES: Array[String] = ["wallpaper", "flooring", "moulding", "wainscoting"]

static var _loaded := false
static var _book: Dictionary = {}
## Somebody else's house, a friend's or another Toon of this player's. It is
## looked at and never saved.
static var _guest: Dictionary = {}


static func known() -> bool:
	_ensure()
	return _shelf().has(_key())


## What guests are shown. The trash is nobody's business.
static func shared(owner: int) -> Dictionary:
	_ensure()
	var kept: Variant = _book.get(str(owner), {})
	var record: Dictionary = (kept as Dictionary).duplicate(true) if kept is Dictionary else {}
	record.erase("trash")
	return record


static func fresh_guest() -> void:
	_guest.clear()


static func _shelf() -> Dictionary:
	if _VISIT.own_room():
		return _book
	var key := _key()
	if not _guest.has(key):
		_guest.clear()
		var layout: Variant = _VISIT.resident(_VISIT.house_seat()).get("layout", {}) if _VISIT.visiting() else _book.get(key, {})
		if layout is Dictionary and (layout as Dictionary).has("starters"):
			_guest[key] = (layout as Dictionary).duplicate(true)
	return _guest


static func seed(rows: Array) -> void:
	_ensure()
	_shelf()[_key()] = {"placed": rows, "trash": []}
	_write()


## The furniture a house comes with is remembered like anything bought, once,
## where the house had it.
static func seed_starters(rows: Array) -> void:
	_ensure()
	var record := _record()
	if bool(record.get("starters", false)):
		return
	var placed: Array = record.get("placed", [])
	placed.append_array(rows)
	record["placed"] = placed
	record["starters"] = true
	_shelf()[_key()] = record
	_write()


## House furniture is not in the catalog's list, so what is thrown out for good
## is written down here.
static func discard(token: String) -> void:
	var record := _record()
	var gone: Array = record.get("gone", [])
	if not gone.has(token):
		gone.append(token)
	record["gone"] = gone
	_shelf()[_key()] = record
	_write()


static func is_gone(token: String) -> bool:
	return (_record().get("gone", []) as Array).has(token)


static func spot(token: String) -> Dictionary:
	for row in _placed():
		if String(row.get("token", "")) == token:
			return row
	return {}


static func remember(token: String, at: Vector3, heading: float, roll: float = 0.0) -> void:
	_ensure()
	var record := _record()
	var placed: Array = record.get("placed", [])
	var kept: Array = []
	var wrote := false
	var row_data := {"token": token, "x": at.x, "y": at.y, "z": at.z, "h": heading, "r": roll}
	for row in placed:
		if String(row.get("token", "")) == token:
			kept.append(row_data)
			wrote = true
		else:
			kept.append(row)
	if not wrote:
		kept.append(row_data)
	record["placed"] = kept
	record["trash"] = _drop_row(_trash_rows(record), token)
	_shelf()[_key()] = record
	_write()


static func forget(token: String) -> void:
	_ensure()
	var record := _record()
	var kept: Array = []
	for row in record.get("placed", []):
		if String(row.get("token", "")) != token:
			kept.append(row)
	record["placed"] = kept
	_release(record, token)
	_shelf()[_key()] = record
	_write()


static func trash(token: String) -> void:
	forget(token)
	var record := _record()
	var rows := _trash_rows(record)
	if not _trash_of(record).has(token):
		rows.append({"token": token, "at": int(Time.get_unix_time_from_system())})
	record["trash"] = rows
	_shelf()[_key()] = record
	_write()


static func restore(token: String) -> void:
	_ensure()
	var record := _record()
	record["trash"] = _drop_row(_trash_rows(record), token)
	_shelf()[_key()] = record
	_write()


## Oldest trash goes first: after a week, or once more than five are waiting.
static func sweep() -> PackedStringArray:
	if not known():
		return PackedStringArray()
	var record := _record()
	var now := int(Time.get_unix_time_from_system())
	var kept: Array = []
	var gone := PackedStringArray()
	for row in _trash_rows(record):
		var token := String(row.get("token", ""))
		if now - int(row.get("at", now)) >= _LIFE:
			gone.append(token)
			_release(record, token)
		else:
			kept.append(row)
	kept.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("at", 0)) < int(b.get("at", 0)))
	while kept.size() > _EXTRA:
		var oldest := String((kept[0] as Dictionary).get("token", ""))
		gone.append(oldest)
		_release(record, oldest)
		kept.pop_front()
	if gone.is_empty():
		return gone
	record["trash"] = kept
	_shelf()[_key()] = record
	_write()
	return gone


static func surface(kind: String) -> String:
	return String(_record().get(kind, ""))


static func choose_surface(kind: String, token: String) -> void:
	var record := _record()
	record[kind] = token
	_shelf()[_key()] = record
	_write()


## The stairs were added after many houses were already furnished. What stood in their way
## goes to the attic, once.
static func made_way() -> bool:
	return bool(_record().get("stairs", false))


static func make_way(tokens: PackedStringArray) -> void:
	for token in tokens:
		forget(token)
	var record := _record()
	record["stairs"] = true
	_shelf()[_key()] = record
	_write()


static func has_windows() -> bool:
	return _record().has("windows")


static func windows() -> PackedStringArray:
	var out := PackedStringArray()
	for item in _record().get("windows", []):
		out.append(String(item))
	return out


static func set_windows(tokens: PackedStringArray) -> void:
	var record := _record()
	var rows: Array = []
	for token in tokens:
		rows.append(token)
	record["windows"] = rows
	_shelf()[_key()] = record
	_write()


static func in_trash(owned: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for token in _trash_of(_record()):
		var name := String(token)
		if owned.has(name):
			out.append(name)
	return out


static func in_attic(owned: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	var gone := _trash_of(_record())
	for token in owned:
		if spot(token).is_empty() and not gone.has(token):
			out.append(token)
	return out


static func _placed() -> Array:
	return _record().get("placed", [])


static func _record() -> Dictionary:
	_ensure()
	var row: Variant = _shelf().get(_key(), {})
	if row is Dictionary:
		return (row as Dictionary).duplicate(true)
	return {"placed": [], "trash": []}


static func _trash_of(record: Dictionary) -> Array:
	var pile: Array = []
	for row in _trash_rows(record):
		pile.append(String(row.get("token", "")))
	return pile


static func _trash_rows(record: Dictionary) -> Array:
	var now := int(Time.get_unix_time_from_system())
	var rows: Array = []
	for item in record.get("trash", []):
		if item is String and not String(item).is_empty():
			rows.append({"token": String(item), "at": now})
		elif item is Dictionary and not String(item.get("token", "")).is_empty():
			rows.append({
				"token": String(item.get("token", "")),
				"at": int(item.get("at", now)),
			})
	return rows


static func _drop_row(rows: Array, token: String) -> Array:
	var kept: Array = []
	for row in rows:
		if row is Dictionary and String(row.get("token", "")) != token:
			kept.append(row)
	return kept


static func _release(record: Dictionary, token: String) -> void:
	if record.has("windows"):
		var slots: Array = []
		for item in record.get("windows", []):
			slots.append("" if String(item) == token else String(item))
		record["windows"] = slots
	var kind := token.split(":")[0]
	for choice: String in [kind, "up_" + kind]:
		if kind in _SURFACES and String(record.get(choice, "")) == token:
			record.erase(choice)


static func _key() -> String:
	return str(_VISIT.resident_id())


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	if not _SAFE.has(_PATH):
		return
	var parsed: Variant = JSON.parse_string(_SAFE.read(_PATH))
	if parsed is Dictionary:
		_book = parsed


static func _write() -> void:
	if not _VISIT.own_room():
		return
	_SAFE.write(_PATH, JSON.stringify(_book))
