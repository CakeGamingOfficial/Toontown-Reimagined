extends RefCounted

## What the Badge Shop at the Bounty Boards sells. These clothes, accessories and gloves are
## nowhere else, and each one belongs to the Toon who bought it.
##
## They have a file of their own, because the tools that export the original game's clothes and
## accessories write over theirs. Everything that reads those files adds these rows to them. The
## gloves are in the glove book like all the others, so here they only have a place on a shelf.

const _GLOVE_BOOK := preload("res://scenes/toons/glove_book.gd")
const _SPROCKETS := preload("res://scenes/catalog/sprocket_items.gd")
const _PATH := "res://assets/catalog/board_items.json"

static var _file: Dictionary = {}
static var _bound: Dictionary = {}


static func _data() -> Dictionary:
	if _file.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_PATH))
		_file = parsed if parsed is Dictionary else {"accessories": {}, "clothes": [], "shop": []}
		# The Sprocket Shops have clothes like these. No shelf here has them.
		(_file["clothes"] as Array).append_array(_SPROCKETS.clothes())
		var pieces := {}
		for row: Dictionary in _file["clothes"]:
			pieces[int(row["id"])] = true
		var worn := {}
		for number: String in _file["accessories"]:
			worn[int(number)] = true
		var pairs := {}
		for row: Dictionary in _file["shop"]:
			if String(row["kind"]) == _GLOVE_BOOK.KIND:
				pairs[int(row["id"])] = true
		_bound = {"clothes": pieces, "accessories": worn, "gloves": pairs}
	return _file


## The rows for catalog.json's "items", by number as text.
static func accessories() -> Dictionary:
	return _data()["accessories"]


## The rows for issue.json's "clothes".
static func clothes() -> Array:
	return _data()["clothes"]


## Whether one of the "clothes", "accessories" or "gloves" only comes from a Bounty Board or a
## Sprocket Shop.
static func has(key: String, item_id: int) -> bool:
	_data()
	return (_bound.get(key, {}) as Dictionary).has(item_id)


## What is on one shelf: "mini", "mega" or "clothes". Each row can be shown, bought and worn, and
## has its price in "badges". A Toon in a skirt sees the skirts.
static func shelf(name: String, skirts: bool) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for row: Dictionary in _data()["shop"]:
		if String(row["shelf"]) != name:
			continue
		var item := {}
		if String(row["kind"]) == "accessory":
			item = (accessories()[str(int(row["id"]))] as Dictionary).duplicate()
			item["kind"] = "accessory"
			item["id"] = int(row["id"])
		elif String(row["kind"]) == _GLOVE_BOOK.KIND:
			item = _GLOVE_BOOK.item(int(row["id"]))
		else:
			for piece: Dictionary in clothes():
				if int(piece["id"]) == int(row["id"]) and (String(piece["piece"]) == "shirt" or bool(piece["skirt"]) == skirts):
					item = piece.duplicate()
		item["badges"] = int(row["badges"])
		item["boss"] = String(row["boss"])
		found.append(item)
	return found
