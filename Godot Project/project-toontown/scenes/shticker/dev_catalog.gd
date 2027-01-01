extends Control

## The Developer page's Catalog tab: everything Clarabelle sells, and what she could sell.
## The name, price, buyer and time of year of each can be changed, and things can be taken
## out of the catalog or put in it. catalog_edits.gd keeps the changes.

signal said(words: String)

const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _PARTS := preload("res://scenes/shticker/dev_parts.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _EDITS := preload("res://scenes/catalog/catalog_edits.gd")
const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _BOOK := preload("res://scenes/catalog/catalog_book.gd")
const _MODEL := preload("res://scenes/catalog/item_model.gd")
const _PICTURE := preload("res://scenes/catalog/item_picture.gd")
const _BOOTH := preload("res://scenes/interiors/house_pictures.gd")
const _FURNITURE := preload("res://scenes/interiors/house_furniture.gd")
const _SURFACES := "res://assets/catalog/surfaces.json"
const _PAPERS: PackedStringArray = ["wallpaper", "flooring", "moulding", "wainscoting"]
const _GROUPS: PackedStringArray = ["Clothes", "Extras", "Gloves", "Furniture", "Walls", "Chat", "Fun Stuff", "Houses"]
const _KINDS: Array[Array] = [
	["clothing"], ["accessory"], ["gloves"], ["furniture", "window"], ["wallpaper", "flooring", "moulding", "wainscoting"],
	["phrase", "emote", "nametag"], ["pole", "rental", "garden", "trick"], ["house"],
]
const _SHOWN: PackedStringArray = ["All", "On Now", "Changed", "Not Sold"]
const _WHENS: PackedStringArray = ["As It Was", "All Year", "Holiday", "Months"]
const _SEASONS: PackedStringArray = ["Halloween", "Winter", "ValenToon's", "Go Green", "Fireworks", "Silly Meter", "Victory", "Sellbot Storm", "Jellybeans"]
const _SEASON_IDS: Array = [26, 4, 59, 105, 1, 60, 95, 96, 99]
const _MONTHS: PackedStringArray = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]


## The pictures with their prices. Only the ones in view are shown.
class Shelf extends _PARTS.Grid:
	var goods: Array[Dictionary] = []
	var open := ""
	var pick: Callable
	var window: ScrollContainer
	var booth: SubViewport
	var _pictures: Array[Control] = []

	func count() -> int:
		return goods.size()

	func columns() -> int:
		return maxi(int(size.x / maxf(_line * 3.5, 20.0)), 1)

	func deep() -> float:
		return size.x / float(columns()) + px * 1.5

	func press(index: int, _back: bool) -> void:
		pick.call(goods[index])

	func words_for(index: int) -> String:
		var item := _EDITS.applied(goods[index]["item"])
		return "%s: %s, number %d" % [_MODEL.kind_name(String(item["kind"]), item), _MODEL.title(item), int(item["id"])]

	func _face(index: int) -> Rect2:
		var area := box(index).grow(-2.5)
		return Rect2(area.position, Vector2(area.size.x, area.size.y - px * 1.5))

	func _draw() -> void:
		var shown := 0
		for index in count():
			var area := box(index).grow(-2.5)
			if area.end.y < float(window.scroll_vertical) or area.position.y > float(window.scroll_vertical) + window.size.y:
				continue
			var good := goods[index]
			var item := _EDITS.applied(good["item"])
			var edit := _EDITS.edit_of(String(good["key"]))
			var gone := bool(edit.get("off", false)) or (not bool(good["sold"]) and edit.is_empty())
			var on := String(good["key"]) == open
			var face := _FORM.YELLOW.lightened(0.55) if on else (Color(0.86, 0.86, 0.9) if gone else Color.WHITE)
			var rim := _FORM.INK if on else (_FORM.YELLOW if index == _over else tint.lerp(_FORM.GREY, 0.35))
			_ART.shape(self, area, area.size.x * 0.12, face, face.lerp(tint.lightened(0.7), 0.0 if gone else 0.6), rim, 3.0 if on or index == _over else 1.6)
			var foot := Vector2(area.get_center().x, area.end.y - px * 0.95)
			_ART.fit(self, "Not sold" if gone else ("Free" if int(item.get("price", 0)) == 0 else str(int(item["price"]))), foot, int(px * 0.92), area.size.x - 8.0, _FORM.RED.darkened(0.25) if gone else _FORM.INK)
			if not edit.is_empty():
				draw_circle(area.position + Vector2(10.0, 10.0), 4.5, _FORM.INK, true, -1.0, true)
				draw_circle(area.position + Vector2(10.0, 10.0), 3.2, _FORM.GREEN, true, -1.0, true)
			if shown >= _pictures.size():
				var made := _PICTURE.new()
				made.booth = booth
				_pictures.append(made)
				add_child(made)
			var picture := _pictures[shown]
			var spot := _face(index).grow(-area.size.x * 0.08)
			picture.visible = true
			picture.position = spot.position
			picture.size = spot.size
			if picture.get("item") != good["item"]:
				picture.call("show_item", good["item"])
			shown += 1
		for index in range(shown, _pictures.size()):
			_pictures[index].visible = false


static var _all: Array[Dictionary] = []

var _group := 0
var _show := 0
var _open: Dictionary = {}
## What the lines on the right say, before it is saved.
var _gender := ""
var _when := ""
var _clean := ""
var _warned := ""
var _live: Dictionary = {}
var _tint := _FORM.YELLOW
var _px := 16
var _line := 26.0
var _groups: _PARTS.Choices
var _filter: _PARTS.Choices
var _find := LineEdit.new()
var _scroll := ScrollContainer.new()
var _shelf := Shelf.new()
var _picture := _PICTURE.new()
var _name := LineEdit.new()
var _price := LineEdit.new()
var _less: _FORM.Push
var _more: _FORM.Push
var _who: _PARTS.Choices
var _times: _PARTS.Choices
var _seasons: _PARTS.Choices
var _months: _PARTS.Choices
var _save: _FORM.Push
var _restore: _FORM.Push
var _drop: _FORM.Push
var _phrase: _FORM.Push
var _reset: _FORM.Push


func _init(color: Color) -> void:
	_tint = color
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_groups = _PARTS.Choices.new(_GROUPS, range(_GROUPS.size()), func() -> int: return _group, func(to: int) -> void:
		_group = to
		_fill()
	)
	_filter = _PARTS.Choices.new(_SHOWN, range(_SHOWN.size()), func() -> int: return _show, func(to: int) -> void:
		_show = to
		_fill()
	)
	_find.placeholder_text = "Find a name or number"
	_find.clear_button_enabled = true
	_find.text_changed.connect(func(_words: String) -> void: _fill())
	var booth := _BOOTH.new()
	add_child(booth)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.get_v_scroll_bar().value_changed.connect(func(_to: float) -> void: _shelf.queue_redraw())
	_shelf.window = _scroll
	_shelf.booth = booth
	_shelf.pick = _pick
	_scroll.add_child(_shelf)
	_picture.spin = true
	_picture.booth = booth
	_name.placeholder_text = "Name"
	_name.tooltip_text = "The name in the catalog. A phrase also says this."
	_price.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_price.tooltip_text = "What it costs in jellybeans."
	for edit: LineEdit in [_name, _price]:
		edit.add_theme_constant_override("minimum_character_width", 1)
		edit.text_changed.connect(func(_words: String) -> void: _touch())
	_less = _button("-", _FORM.YELLOW, _step.bind(-50))
	_more = _button("+", _FORM.YELLOW, _step.bind(50))
	_who = _PARTS.Choices.new(["Anyone", "Boys", "Girls"], ["", "m", "f"], func() -> String: return _gender, func(to: String) -> void:
		_gender = to
		_touch()
	)
	_times = _PARTS.Choices.new(_WHENS, ["", "always", "season", "months"], func() -> String: return _when.get_slice(":", 0), _pick_time)
	_times.tooltip_text = "When Clarabelle sells it."
	_seasons = _PARTS.Choices.new(_SEASONS, _SEASON_IDS, func() -> int: return int(_when.get_slice(":", 1)), func(id: int) -> void:
		_when = "season:%d" % id
		_touch()
	, 3)
	_months = _PARTS.Choices.new(_MONTHS, range(1, 13), _months_on, _flip_month, 6)
	_months.many = true
	_save = _button("Save", _FORM.GREEN, _keep)
	_restore = _button("Restore", _FORM.YELLOW, _put_back)
	_drop = _button("Remove", _FORM.RED, _take_out)
	_phrase = _button("New Phrase", _FORM.BLUE, _new_phrase)
	_reset = _button("Restore All", _FORM.RED, _put_all_back)
	for part: Control in [_groups, _filter, _find, _scroll, _picture, _name, _price, _who, _times, _seasons, _months]:
		add_child(part)


func _button(words: String, tint: Color, the_call: Callable) -> _FORM.Push:
	var made := _FORM.Push.new(words, tint)
	made.pressed.connect(the_call)
	add_child(made)
	return made


func open() -> void:
	_fill()
	if _open.is_empty() and _shelf.count() > 0:
		_show_good(_shelf.goods[0])


func paint() -> void:
	for part: Control in [_groups, _filter, _shelf, _who, _times, _seasons, _months]:
		part.queue_redraw()
	queue_redraw()


func put(area: Rect2, letters: int, line: float) -> void:
	position = area.position
	size = area.size
	_px = letters
	_line = line
	var side := area.size.x * 0.37
	var wide := area.size.x - side - 10.0
	_seat(_groups, Rect2(0.0, 0.0, area.size.x, line), letters)
	var top := line + 4.0
	_find.position = Vector2(0.0, top)
	_find.size = Vector2(wide * 0.36, line)
	_seat(_filter, Rect2(wide * 0.36 + 4.0, top, wide * 0.64 - 4.0, line), letters)
	var foot := area.size.y - line
	_scroll.position = Vector2(0.0, top + line + 4.0)
	_scroll.size = Vector2(wide, foot - top - line - 9.0)
	_shelf.fit_line(letters, line, _tint)
	_phrase.put(Rect2(0.0, foot, wide * 0.5 - 2.0, line), letters)
	_reset.put(Rect2(wide * 0.5 + 2.0, foot, wide * 0.5 - 2.0, line), letters)
	# The open one: a picture beside its name and price, then who and when.
	var x := area.size.x - side + 8.0
	var room := side - 16.0
	var small := line * 0.86
	var gap := 4.0
	var under := small * 5.0 + gap * 3.0
	var tall := foot - 4.0 - top - 6.0 - under - gap * 2.0
	var shot := minf(tall, room * 0.42)
	_picture.position = Vector2(x, top + 6.0 + (tall - shot) * 0.5)
	_picture.size = Vector2.ONE * shot
	var right := x + shot + 6.0
	var rest := room - shot - 6.0
	var y := top + 6.0 + tall - small * 2.0 - gap
	_name.position = Vector2(right, y)
	_name.size = Vector2(rest, small)
	y += small + gap
	_less.put(Rect2(right, y, small * 1.2, small), letters)
	_price.position = Vector2(right + small * 1.2 + gap, y)
	_price.size = Vector2(rest - small * 2.4 - gap * 2.0, small)
	_more.put(Rect2(right + rest - small * 1.2, y, small * 1.2, small), letters)
	y += small + gap
	_seat(_who, Rect2(x, y, room, small), letters, small)
	y += small + gap
	_seat(_times, Rect2(x, y, room, small), letters, small)
	y += small + gap
	_seat(_seasons, Rect2(x, y, room, small * 3.0), letters, small)
	_seat(_months, Rect2(x, y, room, small * 2.0), letters, small)
	var third := (room - 8.0) / 3.0
	for index in 3:
		([_save, _restore, _drop] as Array[_FORM.Push])[index].put(Rect2(x + float(index) * (third + 4.0), foot - 4.0, third, line), letters)
	queue_redraw()


func _seat(part: _PARTS.Grid, area: Rect2, letters: int, tall := 0.0) -> void:
	part.position = area.position
	part.size = area.size
	part.fit_line(letters, tall if tall > 0.0 else area.size.y, _tint)


func _draw() -> void:
	var x := _who.position.x - 8.0
	var top := _find.position.y
	_ART.shape(self, Rect2(x, top, size.x - x, size.y - top), 12.0, Color.WHITE, _tint.lightened(0.82), _tint.darkened(0.2), 2.0)
	if _open.is_empty():
		_ART.fit(self, "Pick something to change it.", Vector2((x + size.x) * 0.5, size.y * 0.5), _px, size.x - x - 20.0, _FORM.INK)
		return
	var item: Dictionary = _open["item"]
	var when := String(_open["when"]) if bool(_open["sold"]) else "Not sold"
	if not _selling():
		when = "Not sold"
	elif String(_edit().get("when", "")) != "":
		when = "Changed" if bool(_open["sold"]) else "Added"
	var room := _name.position.y - top - 8.0
	for row: Array in [["%s %d" % [_MODEL.kind_name(String(item["kind"]), item), int(item["id"])], 0.3], [when, 0.72]]:
		_ART.fit(self, String(row[0]), Vector2(_name.position.x + _name.size.x * 0.5, top + 6.0 + room * float(row[1])), mini(int(_px * 0.9), int(room * 0.42)), _name.size.x, _FORM.INK)


# ---- What there is ----

## Everything that is or could be sold. One has its key, the item as it came, whether the
## catalog sells it, and when.
static func everything() -> Array[Dictionary]:
	if _all.is_empty():
		_all = _gather()
	var found := _all.duplicate()
	var have := {}
	for good in found:
		have[good["key"]] = true
	# Phrases somebody made up here.
	var edits := _EDITS.table()
	for called: String in edits:
		var item: Variant = _EDITS.edit_of(called).get("item", null)
		if item is Dictionary and not have.has(called):
			found.append({"key": called, "item": item, "sold": false, "when": ""})
	return found


static func _gather() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var at := {}
	var weeks := {}
	var add := func(item: Dictionary, sold: bool, when: String) -> void:
		var called := _EDITS.key(item)
		# Clarabelle never sells what belongs to one Toon.
		if at.has(called) or bool(item.get("bounty", false)):
			return
		if String(item["kind"]) == "furniture" and (not _FURNITURE.known(str(int(item["id"]))) or _FURNITURE.is_trunk(str(int(item["id"])))):
			return
		at[called] = found.size()
		found.append({"key": called, "item": item, "sold": sold, "when": when})
	var issue := _CLOSET.issue()
	for page: Array in issue.get("weeks", []):
		for item: Dictionary in page:
			var called := _EDITS.key(item)
			weeks[called] = int(weeks.get(called, 0)) + 1
	var many := (issue.get("weeks", []) as Array).size()
	for page: Array in issue.get("weeks", []):
		for item: Dictionary in page:
			if int(item["id"]) >= 0:
				add.call(item, true, "%d in %d weeks" % [int(weeks[_EDITS.key(item)]), many])
	for entry: Dictionary in issue.get("months", []):
		var start: Array = entry["start"]
		var ending: Array = entry["end"]
		var when := "%s %d to %s %d" % [_MONTHS[int(start[0]) - 1], int(start[1]), _MONTHS[int(ending[0]) - 1], int(ending[1])]
		for item: Dictionary in entry.get("items", []):
			add.call(item, true, when)
		for the_draw: Dictionary in entry.get("draws", []):
			for item: Dictionary in the_draw["items"]:
				add.call(item, true, when)
	for item in _BOOK.standing():
		add.call(item, true, "Always sold")
	for rod in range(1, _BOOK.RODS.size()):
		add.call(_BOOK.rod_item(rod), true, "The next rod up")
	# The rest has never been for sale.
	for row: Dictionary in issue.get("clothes", []):
		add.call(row, false, "")
	var extras := _CLOSET.every_accessory()
	for number: int in extras:
		var record: Dictionary = extras[number]
		add.call({"kind": "accessory", "id": number, "name": String(record.get("code", "")), "price": 500, "gender": "", "slot": String(record["slot"]), "bounty": record.get("bounty", false)}, false, "")
	add.call({"kind": "trick", "id": 6, "name": "Speak", "price": 500, "gender": ""}, false, "")
	var papers: Variant = JSON.parse_string(FileAccess.get_file_as_string(_SURFACES))
	if papers is Dictionary:
		for kind in _PAPERS:
			for number: String in (papers as Dictionary).get(kind, {}):
				if number.is_valid_int():
					add.call({"kind": kind, "id": int(number), "name": "%s %s" % [_MODEL.kind_name(kind), number], "price": 150, "gender": ""}, false, "")
	return found


## The keys of everything Clarabelle sells today.
static func _on_now() -> Dictionary:
	var book := _BOOK.new()
	var found := {}
	for item: Dictionary in book.call("_issue", null):
		found[_EDITS.key(item)] = true
	book.free()
	return found


func _fill() -> void:
	var wanted := _find.text.strip_edges().to_lower()
	var kinds: Array = _KINDS[_group]
	if _show == 1:
		_live = _on_now()
	var rows: Array[Dictionary] = []
	var every := 0
	for good in everything():
		var item: Dictionary = good["item"]
		if not kinds.has(String(item["kind"])):
			continue
		every += 1
		var edit := _EDITS.edit_of(String(good["key"]))
		var sells := not bool(edit.get("off", false)) and (bool(good["sold"]) or not edit.is_empty())
		if (_show == 1 and not _live.has(good["key"])) or (_show == 2 and edit.is_empty()) or (_show == 3 and sells):
			continue
		if wanted != "" and not ("%s %s %d" % [_MODEL.title(_EDITS.applied(item)), _MODEL.kind_name(String(item["kind"]), item), int(item["id"])]).to_lower().contains(wanted):
			continue
		rows.append(good)
	_shelf.goods = rows
	_scroll.scroll_vertical = 0
	_shelf.call("_settle")
	paint()
	said.emit("%d of %d shown. Click one to change it." % [rows.size(), every])


# ---- The open one ----

func _pick(good: Dictionary) -> void:
	if may_leave(String(good["key"])):
		_show_good(good)
		said.emit("%s: %s" % [_MODEL.title(_EDITS.applied(good["item"])), "change it, then press Save." if bool(good["sold"]) or not _edit().is_empty() else "press Add to sell it."])


func _show_good(good: Dictionary) -> void:
	_open = good
	_shelf.open = String(good["key"])
	var item := _EDITS.applied(good["item"])
	_name.text = _MODEL.title(item)
	_price.text = str(int(item.get("price", 0)))
	_gender = String(item.get("gender", ""))
	_when = String(_edit().get("when", ""))
	if _when == "" and not bool(good["sold"]):
		_when = "always"
	_picture.show_item(good["item"])
	_clean = _signature()
	_warned = ""
	_touch()


func _edit() -> Dictionary:
	return _EDITS.edit_of(String(_open["key"])) if not _open.is_empty() else {}


## On sale, at some time of the year at least.
func _selling() -> bool:
	var edit := _edit()
	return not bool(edit.get("off", false)) and (bool(_open["sold"]) or not edit.is_empty())


func _signature() -> String:
	return "|".join([_name.text, _price.text, _gender, _when])


func dirty() -> bool:
	return not _open.is_empty() and _signature() != _clean


func may_leave(for_what: String) -> bool:
	if not dirty() or _warned == for_what:
		return true
	_warned = for_what
	said.emit("Press that again to leave without saving your changes.")
	return false


func _touch() -> void:
	var mode := _when.get_slice(":", 0)
	_seasons.visible = mode == "season"
	_months.visible = mode == "months"
	if _open.is_empty():
		return
	var selling := _selling()
	_save.say("Save" if selling else "Add")
	_save.recolor(_FORM.GREEN if dirty() or not selling else _FORM.GREY)
	_restore.disabled = _edit().is_empty()
	_drop.disabled = not selling
	_restore.queue_redraw()
	_drop.queue_redraw()
	paint()


func _step(by: int) -> void:
	_price.text = str(clampi(int(_price.text) + by, 0, 99999))
	_touch()


func _pick_time(to: String) -> void:
	if to == "" and not bool(_open.get("sold", false)):
		said.emit("The catalog never sold this one, so it needs a time.")
		return
	match to:
		"season":
			_when = "season:%d" % int(_SEASON_IDS[0])
		"months":
			_when = "months:%d" % int(ToonNet.clock().get("month", 1))
		_:
			_when = to
	_touch()


func _months_on() -> Array:
	return Array(_when.get_slice(":", 1).split(",", false)).map(func(part: String) -> int: return int(part)) if _when.begins_with("months") else []


func _flip_month(month: int) -> void:
	var now := _months_on()
	if now.has(month):
		if now.size() == 1:
			said.emit("It needs at least one month. Remove takes it out of the catalog.")
			return
		now.erase(month)
	else:
		now.append(month)
	now.sort()
	_when = "months:" + ",".join(now.map(func(at: int) -> String: return str(at)))
	_touch()


func _keep() -> void:
	if _open.is_empty():
		return
	var words := _name.text.strip_edges()
	if words == "":
		said.emit("It needs a name.")
		return
	if not _price.text.strip_edges().is_valid_int() or int(_price.text) < 0:
		said.emit("The price has to be a whole number of jellybeans.")
		return
	var item: Dictionary = _open["item"]
	var sold := bool(_open["sold"])
	var added := not _selling()
	var edit := {}
	if words != _MODEL.title(item):
		edit["label"] = words
	if int(_price.text) != int(item.get("price", 0)):
		edit["price"] = int(_price.text)
	if _gender != String(item.get("gender", "")):
		edit["gender"] = _gender
	if _when != "":
		edit["when"] = _when
	if _when != "" or not sold:
		edit["item"] = item
	_EDITS.store(String(_open["key"]), edit)
	_after("%s: %s" % ["Put back" if added and sold else ("Saved, and now for sale" if added else "Saved"), words])


func _put_back() -> void:
	if _open.is_empty() or _edit().is_empty():
		return
	var made_up := _made_up()
	_EDITS.store(String(_open["key"]), {})
	if made_up:
		_open = {}
	_after("Removed that phrase." if made_up else "Restored it to how it was.")


func _made_up() -> bool:
	return String((_open["item"] as Dictionary)["kind"]) == "phrase" and int((_open["item"] as Dictionary)["id"]) >= _EDITS.NEW_PHRASES


func _take_out() -> void:
	if _open.is_empty() or not _selling():
		return
	if not bool(_open["sold"]):
		_put_back()
		if not _open.is_empty():
			said.emit("Removed it from the catalog.")
		return
	var edit := _edit().duplicate(true)
	edit["off"] = true
	_EDITS.store(String(_open["key"]), edit)
	_after("Removed %s from the catalog. Restore brings it back." % _MODEL.title(_open["item"]))


## A line for SpeedChat that the game did not come with.
func _new_phrase() -> void:
	if not may_leave("new"):
		return
	var number := _EDITS.NEW_PHRASES
	while not _EDITS.edit_of("phrase:%d" % number).is_empty():
		number += 1
	_group = 4
	_find.text = ""
	_show = 0
	_fill()
	_show_good({"key": "phrase:%d" % number, "item": {"kind": "phrase", "id": number, "name": "New phrase", "price": 100, "gender": ""}, "sold": false, "when": ""})
	_name.select_all()
	_name.grab_focus()
	said.emit("Type what it says, then press Add.")


func _put_all_back() -> void:
	var many := _EDITS.table().size()
	if many == 0:
		said.emit("Nothing in the catalog has been changed.")
		return
	if _warned != "all":
		_warned = "all"
		said.emit("Press Restore All again to undo all %d changes to the catalog." % many)
		return
	_EDITS.restore_all()
	_open = {}
	_after("Restored the whole catalog.")


func _after(words: String) -> void:
	var down := _scroll.scroll_vertical
	var called := String(_open.get("key", ""))
	_open = {}
	_fill()
	_scroll.set_deferred("scroll_vertical", down)
	for good in everything():
		if String(good["key"]) == called:
			_show_good(good)
			break
	if _open.is_empty() and _shelf.count() > 0:
		_show_good(_shelf.goods[0])
	said.emit(words)
