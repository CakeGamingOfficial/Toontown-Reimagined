extends RefCounted

## What the Developer page has changed in Clarabelle's Catalog. The book itself stays as it
## was, so anything here can be put back. Online, the host's changes are everyone's.
##
## One change is kept under "kind:number" and holds only what differs:
##   off    true when Clarabelle does not sell it any more
##   label  the name in the catalog, price, gender ("" anyone, "m", "f")
##   when   "" as it was, "always", "season:<holiday>" or "months:1,2,12"
##   item   the whole thing, for one the book does not sell or sells at another time

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _GLOVE_BOOK := preload("res://scenes/toons/glove_book.gd")
const _PATH := "user://dev_catalog.json"
## Phrases made up on the Developer page are numbered from here.
const NEW_PHRASES := 90001

static var _edits: Dictionary = {}
static var _ready_yet := false


static func key(item: Dictionary) -> String:
	return "%s:%d" % [String(item.get("kind", "")), int(item.get("id", -1))]


static func table() -> Dictionary:
	if not _ready_yet:
		_ready_yet = true
		if _SAFE.has(_PATH):
			var parsed: Variant = JSON.parse_string(_SAFE.read(_PATH))
			if parsed is Dictionary:
				_edits = parsed
				_move_old_gloves()
	var shared: Variant = ToonNet.latest("dev:catalog").get("edits", null)
	return shared if shared is Dictionary else _edits


## Changes to gloves from when they were accessories.
static func _move_old_gloves() -> void:
	for called: String in _edits.keys():
		if not called.begins_with("accessory:"):
			continue
		var pair: Dictionary = _GLOVE_BOOK.moved({"kind": "accessory", "id": int(called.get_slice(":", 1))})
		if String(pair["kind"]) != _GLOVE_BOOK.KIND:
			continue
		var edit: Variant = _edits[called]
		_edits.erase(called)
		if edit is Dictionary and not _edits.has(key(pair)):
			if (edit as Dictionary).has("item"):
				edit["item"] = pair
			_edits[key(pair)] = edit


static func edit_of(called: String) -> Dictionary:
	var found: Variant = table().get(called, {})
	return found if found is Dictionary else {}


## An empty change puts the item back the way it was.
static func store(called: String, edit: Dictionary) -> void:
	var all := table().duplicate(true)
	if edit.is_empty():
		all.erase(called)
	else:
		all[called] = edit
	_keep(all)


static func restore_all() -> void:
	_keep({})


static func _keep(all: Dictionary) -> void:
	_edits = all
	_SAFE.write(_PATH, JSON.stringify(_edits, "\t"))
	ToonNet.share_dev("catalog", {"edits": _edits})


## The item with its changes on it.
static func applied(item: Dictionary) -> Dictionary:
	var edit := edit_of(key(item))
	if edit.is_empty():
		return item
	var made := item.duplicate(true)
	for part: String in ["label", "price", "gender"]:
		if edit.has(part):
			made[part] = int(edit[part]) if part == "price" else edit[part]
	return made


## True when the book's own page is no longer what decides if this is for sale.
static func taken_over(item: Dictionary) -> bool:
	var edit := edit_of(key(item))
	return bool(edit.get("off", false)) or String(edit.get("when", "")) != ""


## What the changes put on sale today. `running` is the catalog's seasons that are on.
static func extra(running: Array[Dictionary]) -> Array:
	var found: Array = []
	var all := table()
	for called: String in all:
		var edit := edit_of(called)
		var item: Variant = edit.get("item", null)
		if item is Dictionary and not bool(edit.get("off", false)) and _on_now(String(edit.get("when", "")), running):
			found.append(item)
	return found


static func _on_now(when: String, running: Array[Dictionary]) -> bool:
	var rest := when.get_slice(":", 1)
	match when.get_slice(":", 0):
		"always":
			return true
		"months":
			return rest.split(",", false).has(str(int(ToonNet.clock().get("month", 1))))
		"season":
			return running.any(func(entry: Dictionary) -> bool:
				return (entry.get("holidays", []) as Array).any(func(id: Variant) -> bool: return int(id) == int(rest)))
	return false
