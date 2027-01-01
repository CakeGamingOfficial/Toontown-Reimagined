extends Control

## The Developer page's Outfits tab: every shirt, bottom, hat, pair of glasses, backpack, pair of
## shoes, teleport and pair of gloves there is, with the ones Clarabelle never sells. Clicking one puts it on
## the toon being played, and into the account's wardrobe.

signal said(words: String)

const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _PARTS := preload("res://scenes/shticker/dev_parts.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _MODEL := preload("res://scenes/catalog/item_model.gd")
const _GLOVE_BOOK := preload("res://scenes/toons/glove_book.gd")
const _BOOTH := preload("res://scenes/interiors/house_pictures.gd")
const _KINDS: PackedStringArray = ["shirt", "bottom", "hat", "glasses", "backpack", "shoes", "teleport", _GLOVE_BOOK.KIND]
const _NAMES: PackedStringArray = ["Shirts", "Bottoms", "Hats", "Glasses", "Backpacks", "Shoes", "Teleports", "Gloves"]
## Where the gloves are in both lists. The ones between the bottoms and these are accessories.
const _GLOVES := 7
const _SHOWN: PackedStringArray = ["All", "Sold", "Not Sold"]


## The pictures. Only the ones in view are drawn and photographed.
class Shelf extends _PARTS.Grid:
	var designs: Array[Dictionary] = []
	var shots: Callable
	var worn: Callable
	var pick: Callable
	var window: ScrollContainer

	func count() -> int:
		return designs.size()

	func columns() -> int:
		return maxi(int(size.x / maxf(_line * 3.0, 20.0)), 1)

	func deep() -> float:
		return size.x / float(columns())

	func press(index: int, _back: bool) -> void:
		pick.call(designs[index])

	func words_for(index: int) -> String:
		var design := designs[index]
		return "%s, number %d%s" % [String(design["name"]), int(design["id"]), "" if bool(design["sold"]) else ". Never sold"]

	func in_view(index: int) -> bool:
		var area := box(index)
		return area.end.y > float(window.scroll_vertical) and area.position.y < float(window.scroll_vertical) + window.size.y

	func _draw() -> void:
		for index in count():
			if not in_view(index):
				continue
			var design := designs[index]
			var area := box(index).grow(-2.5)
			var on := bool(worn.call(design))
			var face := _FORM.YELLOW.lightened(0.55) if on else Color.WHITE
			var rim := _FORM.INK if on else (_FORM.YELLOW if index == _over else tint.lerp(_FORM.GREY, 0.35))
			_ART.shape(self, area, area.size.y * 0.13, face, face.lerp(tint.lightened(0.7), 0.6), rim, 3.0 if on or index == _over else 1.6)
			var shot := shots.call(design) as Texture2D
			if shot != null:
				draw_texture_rect(shot, area.grow(-area.size.x * 0.07), false)
			if (design["rows"] as Array).size() > 1:
				for spot in 3:
					draw_circle(area.position + Vector2(9.0 + 8.0 * spot, 9.0), 3.6, ([_FORM.RED, _FORM.YELLOW, _FORM.BLUE] as Array[Color])[spot], true, -1.0, true)
			if not bool(design["sold"]):
				var tag := Rect2(area.position.x + 3.0, area.end.y - px * 1.1 - 3.0, area.size.x - 6.0, px * 1.1)
				_ART.blob(self, tag, tag.size.y * 0.4, _FORM.RED.lightened(0.55), _FORM.RED.lightened(0.4))
				_ART.fit(self, "Not Sold", tag.get_center(), int(px * 0.8), tag.size.x - 6.0, _FORM.INK)


static var _all: Dictionary[String, Array] = {}

var _kind := 0
var _show := 0
var _find := LineEdit.new()
var _scroll := ScrollContainer.new()
var _shelf := Shelf.new()
var _kinds: _PARTS.Choices
var _filter: _PARTS.Choices
var _dots: _PARTS.Dots
## The second color of a pair of gloves, and what each row of dots is for.
var _trims: _PARTS.Dots
var _dot_words: Array[Label] = []
var _dot_area := Rect2()
var _mirror := _PARTS.Mirror.new()
var _bare: _FORM.Push
var _back: _FORM.Push
var _booth: SubViewport
var _shots: Dictionary[String, Texture2D] = {}
## What the toon had on when the tab was opened, for Put Back.
var _before := {}
var _tint := _FORM.BLUE


func _init(color: Color) -> void:
	_tint = color
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kinds = _PARTS.Choices.new(_NAMES, range(_NAMES.size()), func() -> int: return _kind, _turn_to)
	_filter = _PARTS.Choices.new(_SHOWN, [0, 1, 2], func() -> int: return _show, func(to: int) -> void:
		_show = to
		_fill()
	)
	_dots = _PARTS.Dots.new([] as Array[Color], _color_on, _pick_color)
	_trims = _PARTS.Dots.new(ToonStyle.FUR, _glove_color_on.bind("trim"), _pick_glove_color.bind("trim"))
	for word: String in ["Main", "Trim"]:
		var label := Label.new()
		label.text = word
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color", _FORM.INK)
		_dot_words.append(label)
		add_child(label)
	_find.placeholder_text = "Find a name or number"
	_find.clear_button_enabled = true
	_find.text_changed.connect(func(_words: String) -> void: _fill())
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.get_v_scroll_bar().value_changed.connect(func(_to: float) -> void: _shelf.queue_redraw())
	_shelf.window = _scroll
	_shelf.shots = _shot_of
	_shelf.worn = _wearing
	_shelf.pick = _pick
	_scroll.add_child(_shelf)
	_bare = _FORM.Push.new("No Accessories", _FORM.YELLOW)
	_bare.pressed.connect(_take_off)
	_back = _FORM.Push.new("Put Back", _FORM.BLUE)
	_back.pressed.connect(_put_back)
	for part: Control in [_kinds, _filter, _find, _scroll, _dots, _trims, _mirror, _bare, _back]:
		add_child(part)
	_booth = _BOOTH.new()
	add_child(_booth)


## Called each time the tab is opened.
func open() -> void:
	var style := ToonRoster.selected_style()
	_before = {}
	if style != null:
		_before = {"shirt": _on("shirt", style), "bottom": _on("bottom", style), "worn": _CLOSET.accessory_ids(), "gloves": _CLOSET.gloves()}
	_fill()
	paint()


func paint() -> void:
	var style := ToonRoster.selected_style()
	_mirror.show_toon(style)
	if style != null:
		_mirror.wear(_CLOSET.accessory_ids())
	_fill_dots()
	for part: Control in [_kinds, _filter, _shelf]:
		part.queue_redraw()


func put(area: Rect2, letters: int, line: float) -> void:
	position = area.position
	size = area.size
	var side := area.size.x * 0.26
	var wide := area.size.x - side - 8.0
	_seat(_kinds, Rect2(0.0, 0.0, wide, line), letters, line)
	_find.position = Vector2(0.0, line + 4.0)
	_find.size = Vector2(wide * 0.45, line)
	_seat(_filter, Rect2(wide * 0.45 + 4.0, line + 4.0, wide * 0.55 - 4.0, line), letters, line)
	# Two rows of dots fit the shirt with the most colors.
	var paints := line * 1.5
	_dot_area = Rect2(0.0, area.size.y - paints, wide, paints)
	for label: Label in _dot_words:
		label.add_theme_font_size_override("font_size", letters)
	_shelf.fit_line(letters, line, _tint)
	_seat_dots()
	_scroll.position = Vector2(0.0, line * 2.0 + 10.0)
	_scroll.size = Vector2(wide, area.size.y - paints - line * 2.0 - 14.0)
	_mirror.put(Rect2(area.size.x - side, 0.0, side, area.size.y - line * 2.0 - 10.0), letters, _tint)
	_bare.put(Rect2(area.size.x - side, area.size.y - line * 2.0 - 5.0, side, line), letters)
	_back.put(Rect2(area.size.x - side, area.size.y - line, side, line), letters)


## Gloves have two colors, with a row of dots each.
func _seat_dots() -> void:
	var gloves := _kind == _GLOVES
	var letters := _shelf.px
	var side := letters * 2.8 if gloves else 0.0
	var deep := _dot_area.size.y * (0.5 if gloves else 1.0)
	_trims.visible = gloves
	for index: int in 2:
		_dot_words[index].visible = gloves
		_dot_words[index].position = _dot_area.position + Vector2(0.0, deep * index)
		_dot_words[index].size = Vector2(side, deep)
	# Small enough that all 27 fit in one row.
	var line := minf(_shelf._line, (_dot_area.size.x - side) / (ToonStyle.FUR.size() + 0.5) / 0.74) if gloves else _shelf._line
	_seat(_dots, Rect2(_dot_area.position + Vector2(side, 0.0), Vector2(_dot_area.size.x - side, deep)), letters, line)
	_seat(_trims, Rect2(_dot_area.position + Vector2(side, deep), Vector2(_dot_area.size.x - side, deep)), letters, line)


func _seat(part: _PARTS.Grid, area: Rect2, letters: int, line: float) -> void:
	part.position = area.position
	part.size = area.size
	part.fit_line(letters, line, _tint)


# ---- What there is ----

## Every design by kind. One has a name, number, whether Clarabelle sells it, and a row for
## each color it comes in.
static func everything() -> Dictionary[String, Array]:
	if not _all.is_empty():
		return _all
	for kind in _KINDS:
		_all[kind] = [] as Array[Dictionary]
	var issue := _CLOSET.issue()
	var sold := {}
	var pages: Array = issue.get("weeks", []).duplicate()
	for month: Dictionary in issue.get("months", []):
		pages.append(month.get("items", []))
	for page: Array in pages:
		for item: Dictionary in page:
			sold["%s %d" % [String(item.get("kind", "")), int(item.get("id", -1))]] = true
	var found := {}
	for row: Dictionary in issue.get("clothes", []):
		var number := int(row["id"])
		if not found.has(number):
			found[number] = {
				"id": number, "name": String(row["name"]), "sold": sold.has("clothing %d" % number),
				"also": String(row["map"]).get_file().get_basename(), "rows": [] as Array[Dictionary],
			}
			_all[String(row["piece"])].append(found[number])
		found[number]["rows"].append(row)
	var extras := _CLOSET.every_accessory()
	for number: int in extras:
		var record: Dictionary = extras[number]
		# Gloves have their own list below. Teleports, name tags and fonts are on the Catalog tab.
		if not _all.has(String(record["slot"])):
			continue
		var item := {"kind": "accessory", "id": number, "slot": String(record["slot"])}
		_all[String(record["slot"])].append({
			"id": number, "name": _MODEL.title(item), "sold": sold.has("accessory %d" % number),
			"also": String(record.get("code", "")), "rows": [item] as Array[Dictionary],
		})
	for row: Dictionary in _GLOVE_BOOK.all():
		_all[_GLOVE_BOOK.KIND].append({
			"id": int(row["id"]), "name": String(row["name"]), "sold": String(row["from"]) in ["catalog", "weekly"],
			"also": String(row["design"]).replace("_", " "), "rows": [_GLOVE_BOOK.item(int(row["id"]))] as Array[Dictionary],
		})
	return _all


func _fill() -> void:
	var wanted := _find.text.strip_edges().to_lower()
	var rows: Array[Dictionary] = []
	for design: Dictionary in everything()[_KINDS[_kind]]:
		if _show > 0 and bool(design["sold"]) != (_show == 1):
			continue
		if wanted != "" and not ("%s %d %s" % [String(design["name"]), int(design["id"]), String(design["also"])]).to_lower().contains(wanted):
			continue
		rows.append(design)
	_shelf.designs = rows
	_scroll.scroll_vertical = 0
	_filter.queue_redraw()
	_shelf.call("_settle")
	var every: Array = everything()[_KINDS[_kind]]
	said.emit("%d of %d %s. Click one to put it on your toon." % [rows.size(), every.size(), _NAMES[_kind].to_lower()])


func _turn_to(kind: int) -> void:
	_kind = kind
	_seat_dots()
	_fill()
	paint()


# ---- Pictures ----

func _shot_of(design: Dictionary) -> Texture2D:
	return _shots.get(_MODEL.key(_face_row(design))) as Texture2D


## A design is shown in the color the toon has on.
func _face_row(design: Dictionary) -> Dictionary:
	for row: Dictionary in design["rows"]:
		if _row_on(row):
			return row
	return design["rows"][0]


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	for index in _shelf.count():
		if not _shelf.in_view(index):
			continue
		var item := _face_row(_shelf.designs[index])
		var called := _MODEL.key(item)
		if _shots.has(called):
			continue
		var shot := _booth.call("shot", called, _MODEL.make.bind(item), _MODEL.angle(item)) as Texture2D
		if shot != null:
			_shots[called] = shot
			_shelf.queue_redraw()


# ---- What the toon has on ----

## The shirt or bottoms the toon has on, as something the closet can put back.
func _on(piece: String, style: ToonStyle) -> Dictionary:
	var kept := _CLOSET.piece_on(piece)
	if not kept.is_empty():
		return kept
	var shirt := piece == "shirt"
	return {
		"kind": "clothing", "id": -1, "name": "Starter Shirt" if shirt else "Starter Bottoms", "piece": piece,
		"tex": style.top_tex if shirt else style.bot_tex, "color": style.top_color if shirt else style.bot_color,
		"map": style.top_map if shirt else style.bottom_map, "sleeve": style.sleeve_map if shirt else "",
		"skirt": not shirt and style.wears_skirt(),
	}


func _row_on(row: Dictionary) -> bool:
	if String(row.get("kind", "")) == "accessory":
		return int(_CLOSET.accessory_ids().get(String(row["slot"]), -1)) == int(row["id"])
	if String(row.get("kind", "")) == _GLOVE_BOOK.KIND:
		return int(_CLOSET.gloves()["id"]) == int(row["id"])
	var style := ToonRoster.selected_style()
	if style == null:
		return false
	if String(row["piece"]) == "shirt":
		return style.top_map == String(row["map"]) and style.top_color == int(row["color"])
	return style.bottom_map == String(row["map"]) and style.bot_color == int(row["color"]) and style.wears_skirt() == bool(row["skirt"])


func _wearing(design: Dictionary) -> bool:
	return (design["rows"] as Array).any(_row_on)


func _pick(design: Dictionary) -> void:
	var row := _face_row(design)
	if not _row_on(row):
		# The new design comes in the color the toon already has on, when it can.
		var style := ToonRoster.selected_style()
		if style != null and _kind < 2:
			var color := style.top_color if _kind == 0 else style.bot_color
			for other: Dictionary in design["rows"]:
				if int(other["color"]) == color:
					row = other
					break
	elif _kind == _GLOVES:
		_wear_gloves(ToonStyle.fresh_gloves(0))
		_changed("Took off %s." % String(design["name"]))
		return
	elif _kind >= 2:
		_CLOSET.set_accessory(_KINDS[_kind], -1)
		_changed("Took off %s." % String(design["name"]))
		return
	_put_on(row, design)


func _put_on(row: Dictionary, design: Dictionary) -> void:
	var style := ToonRoster.selected_style()
	if style == null:
		said.emit("Pick a toon first.")
		return
	if _kind == _GLOVES:
		_wear_gloves(ToonStyle.fresh_gloves(int(row["id"])))
	elif _kind >= 2:
		_CLOSET.set_accessory(_KINDS[_kind], int(row["id"]))
	else:
		_CLOSET.wear_outfit(style, row if _kind == 0 else {}, row if _kind == 1 else {})
	var named: Array = [String(design["name"]), int(design["id"])]
	if _CLOSET.toon_bound(row) and not _CLOSET.may_wear(row):
		# Trying it on does not give it to anybody.
		_changed("Put on %s, number %d. Only the Toon who earns it can keep it." % named)
		return
	_changed("Put on %s, number %d. %s It's in the wardrobe now." % (named + ["Sold." if bool(design["sold"]) else "Never sold."]))


func _take_off() -> void:
	_CLOSET.wear_accessories({})
	_changed("Took off every accessory.")


func _put_back() -> void:
	var style := ToonRoster.selected_style()
	if style == null or _before.is_empty():
		return
	_CLOSET.wear_outfit(style, _before["shirt"], _before["bottom"])
	_CLOSET.wear_accessories(_before["worn"])
	_wear_gloves(_before["gloves"])
	_changed("Put back what your toon had on.")


## Any pair in any colors. MagicWords does the same for ~gloves.
func _wear_gloves(worn: Dictionary) -> void:
	MagicWords.put_on_gloves(ToonRoster.avatar_id(), worn)


## Shows the change on the page and on the toon in the world.
func _changed(words: String) -> void:
	var style := ToonRoster.selected_style()
	if style != null:
		_CLOSET.dress(style)
	var scene := get_tree().current_scene
	var toon := scene.get_node_or_null("PlaygroundToon") if scene != null else null
	if toon != null and toon.has_method("refresh_clothes"):
		toon.call("refresh_clothes")
	paint()
	said.emit(words)


# ---- Colors ----

## The colors of the design the toon has on.
func _colors() -> Array:
	if _kind >= 2:
		return []
	for design: Dictionary in everything()[_KINDS[_kind]]:
		if _wearing(design):
			return design["rows"]
	return []


func _fill_dots() -> void:
	_trims.queue_redraw()
	if _kind == _GLOVES:
		_dots.colors = ToonStyle.FUR
		_dots.queue_redraw()
		return
	var paints: Array[Color] = []
	var rows := _colors()
	if rows.size() > 1:
		for row: Dictionary in rows:
			paints.append(ToonStyle.clothes_color(int(row["color"])))
	_dots.colors = paints
	_dots.queue_redraw()


## The lit color of the gloves, or none when it is not one of these.
func _glove_color_on(part: String) -> int:
	var worn := _CLOSET.gloves()
	if String(worn[part + "_hex"]) != "" or (part == "trim" and int(worn["id"]) == 0) or _GLOVE_BOOK.is_fixed(int(worn["id"])):
		return -1
	return int(worn[part])


func _pick_glove_color(index: int, part: String) -> void:
	var worn := _CLOSET.gloves()
	if part == "trim" and int(worn["id"]) == 0:
		said.emit("Classic gloves have no trim.")
		return
	if _GLOVE_BOOK.is_fixed(int(worn["id"])):
		said.emit("This pair only comes in its own colors.")
		return
	worn[part] = index
	worn[part + "_hex"] = ""
	_wear_gloves(worn)
	_changed("The %s color of the gloves is %d." % [part, index])


func _color_on() -> int:
	if _kind == _GLOVES:
		return _glove_color_on("main")
	return _colors().find_custom(_row_on)


func _pick_color(index: int) -> void:
	if _kind == _GLOVES:
		_pick_glove_color(index, "main")
		return
	for design: Dictionary in everything()[_KINDS[_kind]]:
		if _wearing(design):
			_put_on(design["rows"][index], design)
			return
