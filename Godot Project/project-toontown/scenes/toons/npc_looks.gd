extends RefCounted

## What every Toon who lives in Toontown wears: shopkeepers, HQ Officers, fishermen, the Resistance
## and the rest. Every place that shows one of them asks here, so a Toon looks the same in a shop, on a
## task poster and on an SOS card.
##
## A key is the NPC's number as text. Someone with no number has a name, such as "fisherman.funny_farm",
## "street_clerk.elm_street", "guild.quill", "juror.3" or "story.bumpy". A key that isn't on the
## list changes nothing.
##
## The list is assets/toons/npc_looks.json. Don't edit it by hand: tools/npc_looks/build.py
## writes it from docs/npc-redress, where a new NPC is one new line.
##
## The order is always the same: dress the style, add the actor, show_style, wear_accessories, and only
## then hide parts of the body or put something in a hand.

const _GLOVES := preload("res://scenes/toons/glove_book.gd")
const _LIST := "res://assets/toons/npc_looks.json"
const _FLIPPY := "2001"
## The number of the first of the four officers in each Toon HQ. The newer HQs have no numbers.
const _FIRST_OFFICER: Dictionary[int, int] = {
	1507: 1003, 1629: 1108, 1729: 1205, 1835: 1305,
	2520: 2007, 2671: 2104, 2742: 2203, 2832: 2304,
	3508: 3002, 3654: 3115, 3739: 3213, 3801: 3313,
	4504: 4002, 4659: 4104, 4739: 4204, 4873: 4304,
	5502: 5001, 5627: 5109, 5728: 5209, 5802: 5301,
	9505: 9004, 9652: 9132, 9756: 9233,
}

static var _book: Dictionary = {}


## Puts this NPC's clothes and gloves on the style. The body stays as it is. Do this last, after the
## style has any clothes of its own.
static func dress(style: ToonStyle, key: String) -> void:
	if style == null:
		return
	if key == _FLIPPY and style.top_map == "" and style.sleeve_map == "" and style.bottom_map == "":
		style.dress_as_flippy()
	var look := _look(key)
	if look.is_empty():
		return
	var top: Array = look.get("top", [])
	var shirt := _clothes(top)
	if not shirt.is_empty():
		style.top_tex = int(shirt["tex"])
		style.top_color = int(top[1])
		style.top_map = String(shirt["map"])
		style.sleeve_map = String(shirt["sleeve"])
	var bottom: Array = look.get("bottom", [])
	var piece := _clothes(bottom)
	if not piece.is_empty():
		style.bot_tex = int(piece["tex"])
		style.bot_color = int(bottom[1])
		style.bottom_map = String(piece["map"])
	# No gloves on the list means plain white ones.
	var glove: Array = look.get("glove", ["classic", 0, 0])
	var pair := _GLOVES.by_design(String(glove[0]))
	style.put_on_gloves({
		"id": int(pair.get("id", 0)), "main": int(glove[1]), "main_hex": "", "trim": int(glove[2]), "trim_hex": "",
	})


## The hat, glasses, backpack and shoes that go with it, for wear_accessories. or_else is for an NPC who
## isn't on the list. This is a copy, so the caller can change it.
static func worn(key: String, or_else: Dictionary = {}) -> Dictionary:
	var look := _look(key)
	if look.is_empty():
		return or_else.duplicate()
	var found := {}
	var listed: Dictionary = look.get("worn", {})
	for slot: String in listed:
		found[slot] = int(listed[slot])
	return found


## The whole outfit, on an actor that is already in the scene.
static func show(actor: ToonActor, style: ToonStyle, key: String, or_else: Dictionary = {}) -> void:
	if actor == null or style == null:
		return
	dress(style, key)
	actor.show_style(style)
	# Even with nothing to wear: an actor who was somebody else before still has their hat.
	actor.wear_accessories(worn(key, or_else))


## An HQ Officer's key. zone is the one whose officers really stand there, and index is their place in the
## row, from 0.
static func officer_key(zone: int, index: int) -> String:
	if _FIRST_OFFICER.has(zone):
		return str(_FIRST_OFFICER[zone] + index)
	return "hq.%d.%d" % [zone, index]


## Al E. Bye is "resistance.al_e_bye".
static func resistance_key(called: String) -> String:
	return "resistance." + called.to_lower().replace(".", "").replace(" ", "_")


## Every picture and model this NPC's outfit needs, to load ahead of time. Only hold on to them until the
## actor is there: all of them together would fill the graphics card.
static func files(key: String) -> PackedStringArray:
	var look := _look(key)
	if look.is_empty():
		return PackedStringArray()
	var found: Array[String] = []
	for field: String in ["top", "bottom"]:
		var piece := _clothes(look.get(field, []))
		found.append(String(piece.get("map", "")))
		found.append(String(piece.get("sleeve", "")))
	if key == _FLIPPY:
		var own := ToonStyle.new()
		own.dress_as_flippy()
		for path: String in [own.top_map, own.sleeve_map, own.bottom_map]:
			found.append(path)
	var listed: Dictionary = look.get("worn", {})
	var table: Dictionary = _read()["accessories"]
	for slot: String in listed:
		var paths: Array = table.get(str(int(listed[slot])), [])
		if slot == "shoes" and paths.size() > 1:
			# Tall legs have a picture of their own for high boots.
			paths = [paths[1 if look.has("long") else 0]]
		for path: String in paths:
			found.append(path)
	var glove: Array = look.get("glove", [])
	if not glove.is_empty():
		for path: String in _GLOVES.files(String(glove[0])):
			found.append(path)
	var needed := PackedStringArray()
	for path: String in found:
		if path != "" and not needed.has(path):
			needed.append(path)
	return needed


static func _look(key: String) -> Dictionary:
	return (_read()["npcs"] as Dictionary).get(key, {})


## The pictures of one [number, color]. Empty for clothes that stay as they are.
static func _clothes(worn_piece: Array) -> Dictionary:
	if worn_piece.is_empty():
		return {}
	return (_read()["clothes"] as Dictionary).get(str(int(worn_piece[0])), {})


static func _read() -> Dictionary:
	if _book.is_empty():
		_book = {"clothes": {}, "accessories": {}, "npcs": {}}
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_LIST))
		if parsed is Dictionary:
			_book.merge(parsed as Dictionary, true)
		else:
			push_error("The list of NPC outfits is missing")
	return _book
