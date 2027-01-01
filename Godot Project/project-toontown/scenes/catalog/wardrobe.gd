extends "res://scenes/gui/bright_screen.gd"

## ClosetGUI. The clothes and accessories the account owns, with a picture of each design and
## a row of its colors. The Toon turns to face the player and wears whatever is clicked.
## Anything one Toon on the account has gotten from Clarabelle's Cattlelog is here for all of
## them. The things a Toon has earned are only for that Toon. A badge on each says which.
## A whole look can be saved as an outfit, which every Toon on the account can put on.

signal shut

const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _TAGS := preload("res://scenes/toons/tag_looks.gd")
const _MODEL := preload("res://scenes/catalog/item_model.gd")
const _BOOTH := preload("res://scenes/interiors/house_pictures.gd")
## MakeAToon.hprDelta is one degree a frame. The Make a Toon screen turns at 1.6 rad/s.
const _SPIN := 1.6
const _DRAG := 0.5
const _LEFT := 104.0
const _ROOM := 320.0
const _TOP := 98.0
const _CELL := Vector2(100.0, 100.0)
const _OUTFIT := Vector2(152.0, 172.0)
const _DOT := 28.0
const _DOTS := 11
const _MOST_OUTFITS := 30
const _BADGES := preload("res://scenes/catalog/bound_badge.gd")
## What the badges mean. The loading screen says this as a tip too.
const _NOTES: Array[String] = [
	"Clothing and accessories from Clarabelle's Cattlelog are account-bound. All of your Toons can wear them.",
	"Character-bound ones are earned. Only the Toon who earned them can wear them.",
]
## Each tab's piece, and what to call it.
const _PAGES := [
	["shirt", "Shirts"], ["bottom", "Bottoms"], ["hat", "Hats"], ["glasses", "Glasses"],
	["backpack", "Backpacks"], ["shoes", "Shoes"], ["gloves", "Gloves"], ["teleport", "Teleports"], ["nametag", "Name Tags"],
	["font", "Fonts"], ["outfits", "Outfits"],
]
## The middle of what the camera looks at and how much it sees, both in Toon heights, then
## how far above that the camera is for each step back.
const _FRAMES := {
	"hat": Vector3(0.92, 1.15, 0.08), "glasses": Vector3(0.78, 0.75, 0.05),
	"backpack": Vector3(0.52, 1.25, 0.2), "shoes": Vector3(0.12, 0.62, 0.16),
	"gloves": Vector3(0.36, 0.85, 0.12), "teleport": Vector3(0.35, 2.3, 0.5),
	"nametag": Vector3(1.02, 1.1, 0.05), "font": Vector3(1.02, 1.1, 0.05),
}
const _WHOLE := Vector3(0.56, 1.75, 0.12)
## Backpacks are looked at from behind and a little to the side.
const _BEHIND := 150.0

var _style: ToonStyle
var _actor: ToonActor
var _tops: Array[Dictionary] = []
var _bottoms: Array[Dictionary] = []
var _top := 0
var _bottom := 0
var _kept := false
## A guest at somebody's estate may look, but nothing is kept.
var trying := false
var _page := "shirt"
## What the Toon has on, by slot, and what they had on when the wardrobe was opened.
var _worn := {}
var _first_worn := {}
var _extras: Dictionary[String, Array] = {}
var _outfits: Array[Dictionary] = []
## The clothes on the open tab, with every color of a design together.
var _designs: Array[Array] = []
var _tabs: Array[Button] = []
var _scroll: ScrollContainer
var _grid: GridContainer
var _cells: Array[Button] = []
var _dots: Array[Button] = []
var _shots: Dictionary[String, Texture2D] = {}
var _booth: SubViewport
var _hole: Node3D
var _shuffle_button: Button
var _save_button: Button
var _done_button: Button
var _cancel_button: Button
var _spinners: Array[Button] = []
var _typed: LineEdit
var _naming := -1
var _ask: Control
var _info: Control
var _bubble: Control
var _ask_buttons: Array[Button] = []
var _asked := -1
var _snap := {}
var _spin := 0.0
var _heading := 0.0
var _first_heading := 0.0
var _front := 0.0
## The Toon is turning to this heading by themselves.
var _turning := false
var _turn_goal := 0.0
var _hold_cam := false
var _frozen_cam: Camera3D
var _frozen_xform := Transform3D.IDENTITY
var _seen_xform := Transform3D.IDENTITY
var _frozen_top := false


func _init() -> void:
	super()
	wide = 440.0
	tall = 692.0
	dim = 0.0


func open(actor: ToonActor, style: ToonStyle, page := "shirt") -> bool:
	_actor = actor
	_style = style
	_snap = _snapshot(style)
	var clothes := _all_clothes()
	_tops = clothes["tops"]
	_bottoms = clothes["bottoms"]
	_top = _place_current(_tops, _snap, "shirt")
	_bottom = _place_current(_bottoms, _snap, "bottom")
	# JSON hands numbers back as floats, and saved outfits are compared with these.
	var worn := _CLOSET.accessory_ids()
	for slot: Variant in worn:
		_worn[String(slot)] = int(worn[slot])
	_first_worn = _worn.duplicate()
	_extras = _all_accessories()
	_outfits = _CLOSET.outfits()
	_remember_camera()
	_hold_cam = true
	_first_heading = _read_heading()
	if _frozen_cam != null:
		var host := _turn_host()
		if host != null:
			_apply_heading(float(host.call("_heading_toward", _frozen_xform.origin - _actor.global_position)))
	_front = _heading
	_turn_page(page)
	await shut
	return _kept


func _build() -> void:
	# A late process puts the camera back after the follow camera runs.
	process_priority = 100
	var room := get_child(0) as Control
	room.gui_input.connect(_drag)
	_booth = _BOOTH.new()
	add_child(_booth)
	for index in _PAGES.size():
		var tab := _plain_button(card, _turn_page.bind(String(_PAGES[index][0])))
		tab.draw.connect(_draw_tab.bind(tab, index))
		_tabs.append(tab)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(_scroll)
	_grid = GridContainer.new()
	_scroll.add_child(_grid)
	_shuffle_button = BUTTON.make(card, "", "Surprise Me!", LOOK.PURPLE, _shuffle)
	_save_button = BUTTON.make(card, "heart", "Save Outfit", LOOK.PINK, _save_outfit)
	_done_button = BUTTON.make(card, "yes", "Done", LOOK.GREEN, _done)
	_cancel_button = BUTTON.make(card, "no", "Cancel", LOOK.RED, _cancel)
	_info = Control.new()
	_info.mouse_default_cursor_shape = Control.CURSOR_HELP
	_info.draw.connect(_draw_info)
	card.add_child(_info)
	_bubble = Control.new()
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.visible = false
	_bubble.z_index = 1
	_bubble.draw.connect(_draw_bubble)
	card.add_child(_bubble)
	for over: bool in [true, false]:
		(_info.mouse_entered if over else _info.mouse_exited).connect(func() -> void:
			_bubble.visible = over
			_info.queue_redraw()
		)
	for left: bool in [true, false]:
		var button := BUTTON.make(self, "", "<  Turn" if left else "Turn  >", LOOK.TEAL, func() -> void: _spin = 0.0)
		button.button_down.connect(func() -> void: _spin = _SPIN if left else -_SPIN)
		button.button_up.connect(func() -> void: _spin = 0.0)
		_spinners.append(button)
	_typed = LineEdit.new()
	_typed.max_length = 16
	_typed.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_typed.visible = false
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color.WHITE
	paper.border_color = LOOK.PINK
	paper.set_border_width_all(2)
	paper.set_corner_radius_all(8)
	for state: String in ["normal", "focus"]:
		_typed.add_theme_stylebox_override(state, paper)
	for part: String in ["font_color", "caret_color", "font_selected_color"]:
		_typed.add_theme_color_override(part, LOOK.INK)
	_typed.add_theme_color_override("selection_color", Color(1.0, 0.75, 0.85))
	_typed.text_submitted.connect(func(_text: String) -> void: _end_naming(true))
	_typed.focus_exited.connect(_end_naming.bind(true))
	card.add_child(_typed)
	_ask = Control.new()
	_ask.mouse_filter = Control.MOUSE_FILTER_STOP
	_ask.visible = false
	_ask.draw.connect(_draw_ask)
	card.add_child(_ask)
	_ask_buttons.append(BUTTON.make(_ask, "yes", "Yes", LOOK.GREEN, _throw_away))
	_ask_buttons.append(BUTTON.make(_ask, "no", "No", LOOK.RED, _hide_ask))


## A button that draws itself.
func _plain_button(parent: Node, action: Callable) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	for state: String in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	ToonGui.button_sounds(button)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _home(view: Vector2) -> Vector2:
	return Vector2(14.0 * k, (view.y - card.size.y) * 0.5)


func _seat() -> void:
	for index in _tabs.size():
		_tabs[index].position = Vector2(16.0, 63.0 + 56.0 * index) * k
		_tabs[index].size = Vector2(80.0, 53.0) * k
		_tabs[index].queue_redraw()
	var low := tall - 114.0
	if not _dots.is_empty():
		var lines := ceilf(float(_dots.size()) / float(_DOTS))
		low -= lines * _DOT + 8.0
		for index in _dots.size():
			_dots[index].position = Vector2(_LEFT + 4.0 + _DOT * (index % _DOTS), low + 8.0 + _DOT * floorf(float(index) / float(_DOTS))) * k
			_dots[index].size = Vector2.ONE * _DOT * k
			_dots[index].queue_redraw()
	_scroll.position = Vector2(_LEFT, _TOP) * k
	_scroll.size = Vector2(_ROOM, low - _TOP) * k
	_grid.add_theme_constant_override("h_separation", int(4.0 * k))
	_grid.add_theme_constant_override("v_separation", int(4.0 * k))
	for cell in _cells:
		if _page != "outfits":
			cell.custom_minimum_size = _CELL * k
			continue
		cell.custom_minimum_size = _OUTFIT * k
		var name_plate := cell.get_node("Name") as Button
		name_plate.position = Vector2(6.0, _OUTFIT.y - 34.0) * k
		name_plate.size = Vector2(_OUTFIT.x - 12.0, 28.0) * k
		cell.get_node("Toss").call("seat", _OUTFIT.x - 32.0, 6.0, 26.0, 26.0, k)
	_shuffle_button.call("seat", _LEFT, tall - 104.0, 156.0, 38.0, k)
	_save_button.call("seat", _LEFT + 162.0, tall - 104.0, 156.0, 38.0, k)
	_done_button.call("seat", _LEFT, tall - 58.0, 156.0, 42.0, k)
	_cancel_button.call("seat", _LEFT + 162.0, tall - 58.0, 156.0, 42.0, k)
	_info.position = Vector2(wide - 47.0, 14.0) * k
	_info.size = Vector2.ONE * 30.0 * k
	_info.queue_redraw()
	_bubble.position = Vector2(wide - 314.0, 50.0) * k
	_bubble.size = Vector2(310.0, 206.0) * k
	_bubble.queue_redraw()
	_ask.size = card.size
	_ask_buttons[0].call("seat", wide * 0.5 - 130.0, tall * 0.5 + 16.0, 124.0, 42.0, k)
	_ask_buttons[1].call("seat", wide * 0.5 + 6.0, tall * 0.5 + 16.0, 124.0, 42.0, k)
	_typed.add_theme_font_size_override("font_size", int(16.0 * k))
	_seat_naming()
	# Under the Toon's feet, in what is left of the window.
	var view := get_viewport().get_visible_rect().size / k
	var middle := (wide + 14.0 + view.x) * 0.5
	_spinners[0].call("seat", middle - 122.0, view.y - 60.0, 116.0, 44.0, k)
	_spinners[1].call("seat", middle + 6.0, view.y - 60.0, 116.0, 44.0, k)


func _paint() -> void:
	SHEET.frame(card, Rect2(Vector2.ZERO, card.size), "Try On" if trying else "Wardrobe", LOOK.PINK, k)
	LOOK.ART.fit(card, _heading_words(), Vector2(_LEFT + _ROOM * 0.5, 80.0) * k, int(21.0 * k), (_ROOM - 10.0) * k, _tint(_page).darkened(0.4))
	var hint := ""
	if _page == "outfits" and _outfits.is_empty():
		hint = "No outfits yet! Dress your Toon, then press Save Outfit. All of your Toons can wear it."
	elif _designs.size() in [1, 2, 3]:
		hint = "Want more to wear? Order some from Clarabelle's Cattlelog! What one of your Toons gets, they can all wear."
	elif _extras.has(_page) and _rows().size() == 1:
		hint = "Nothing here yet! Clarabelle sells these in her Cattlelog. What one of your Toons gets, they can all wear."
	if hint != "":
		SHEET.wrap(card, hint, Rect2(Vector2(_LEFT + 20.0, 270.0) * k, Vector2(_ROOM - 40.0, 130.0) * k), int(20.0 * k), LOOK.INK)


## The name of what the Toon has on from the open tab.
func _heading_words() -> String:
	if _page == "outfits":
		var on := _outfit_on()
		return String(_outfits[on].get("name", "")) if on >= 0 else "Outfits"
	var item := _on_item(_page)
	if item.is_empty() and _page == "teleport":
		return "Portable Hole"
	if item.is_empty() and page_is_name(_page):
		return "Classic Name Tag" if _page == "nametag" else "Classic Name Font"
	if item.is_empty():
		return "No %s" % String(_PAGES[_page_index(_page)][1])
	if int(item.get("id", -1)) < 0:
		return "Starter Shirt" if _page == "shirt" else "Starter Bottoms"
	return _MODEL.title(item)


## Every Toon has the plain hole, so there is always one.
static func _bare_word(page: String) -> String:
	return "Classic" if page == "teleport" or page_is_name(page) else "None"


static func page_is_name(page: String) -> bool:
	return _TAGS.drawn(page)


static func _page_index(page: String) -> int:
	return _PAGES.find_custom(func(row: Array) -> bool: return String(row[0]) == page)


static func _tint(page: String) -> Color:
	var tints: Array[Color] = [LOOK.BLUE, LOOK.ORANGE, LOOK.RED, LOOK.TEAL, LOOK.PURPLE, LOOK.GREEN, LOOK.YELLOW.darkened(0.15), LOOK.BLUE.lerp(LOOK.PURPLE, 0.5), LOOK.ORANGE.lerp(LOOK.RED, 0.5), LOOK.TEAL.darkened(0.2), LOOK.PINK]
	return tints[_page_index(page)]


## What the Toon has on in one place, or nothing.
func _on_item(page: String) -> Dictionary:
	if page == "shirt":
		return _tops[_top] if _top >= 0 and _top < _tops.size() else {}
	if page == "bottom":
		return _bottoms[_bottom] if _bottom >= 0 and _bottom < _bottoms.size() else {}
	return {"kind": "accessory", "id": int(_worn[page]), "slot": page} if _worn.has(page) else {}


## What is on an accessory's tab. The first one is wearing nothing there.
func _rows() -> Array[Dictionary]:
	if _page == "shirt":
		return _tops
	if _page == "bottom":
		return _bottoms
	var rows: Array[Dictionary] = []
	rows.assign(_extras.get(_page, []))
	return rows


## The cell on the open tab that the Toon has on.
func _on_now() -> int:
	if _page == "outfits":
		return _outfit_on()
	if _page == "shirt" or _page == "bottom":
		var at := _top if _page == "shirt" else _bottom
		return _designs.find_custom(func(design: Array) -> bool: return design.has(at))
	var item_id := int(_worn.get(_page, -1))
	return _rows().find_custom(func(item: Dictionary) -> bool: return int(item["id"]) == item_id)


func _turn_page(page: String) -> void:
	_end_naming(true)
	if (page == "backpack") != (_page == "backpack"):
		_turning = true
		_turn_goal = _front + (_BEHIND if page == "backpack" else 0.0)
	_page = page
	_lay_hole()
	_fill()
	_show_worn.call_deferred()


func _fill() -> void:
	for old in _cells:
		_grid.remove_child(old)
		old.queue_free()
	_cells.clear()
	_designs.clear()
	_grid.columns = 2 if _page == "outfits" else 3
	if _page == "outfits":
		for index in _outfits.size():
			_cells.append(_make_outfit(index))
	elif _extras.has(_page):
		for index in _rows().size():
			_cells.append(_make_cell(index))
	else:
		_sort_designs()
		for index in _designs.size():
			_cells.append(_make_cell(index))
	_fill_dots()
	_refresh()


## Every color of a design has the same number. Clothes from outside the catalog have none.
func _sort_designs() -> void:
	var rows := _rows()
	var places: Dictionary[int, int] = {}
	for index in rows.size():
		var item_id := int(rows[index].get("id", -1))
		if item_id >= 0 and places.has(item_id):
			_designs[places[item_id]].append(index)
			continue
		places[item_id] = _designs.size()
		_designs.append([index])


## One dot for each color the shirt or the bottoms come in.
func _fill_dots() -> void:
	for old in _dots:
		card.remove_child(old)
		old.queue_free()
	_dots.clear()
	var on := _on_now()
	if on >= 0 and on < _designs.size() and _designs[on].size() > 1:
		for index: int in _designs[on]:
			var dot := _plain_button(card, _choose.bind(index))
			dot.draw.connect(_draw_dot.bind(dot, index))
			_dots.append(dot)
		card.move_child(_typed, -1)
		card.move_child(_ask, -1)
	fit()


func _refresh() -> void:
	for button: Button in _cells + _tabs + _dots:
		button.queue_redraw()
	var saved := _outfit_on() >= 0
	var full := _outfits.size() >= _MOST_OUTFITS
	_save_button.call("change", "heart", "Saved" if saved else ("Outfits Full" if full else "Save Outfit"), LOOK.PINK, saved or full)
	card.queue_redraw()


func _make_cell(index: int) -> Button:
	var cell := _plain_button(_grid, _pick.bind(index))
	cell.draw.connect(_draw_cell.bind(cell, index))
	return cell


## The piece a cell shows. A design is shown in the color the Toon has on.
func _cell_item(index: int) -> Dictionary:
	var rows := _rows()
	if _extras.has(_page):
		return rows[index]
	var at := _top if _page == "shirt" else _bottom
	return rows[at if _designs[index].has(at) else int(_designs[index][0])]


func _pieces_in(cell: Button) -> Array[Dictionary]:
	var index := _cells.find(cell)
	if index < 0:
		return []
	return _outfit_pieces(_outfits[index]) if _page == "outfits" else [_cell_item(index)] as Array[Dictionary]


static func _outfit_pieces(outfit: Dictionary) -> Array[Dictionary]:
	var pieces: Array[Dictionary] = [outfit["shirt"], outfit["bottom"]]
	var worn: Dictionary = outfit["worn"]
	for page: Array in _PAGES.slice(2, -1):
		if worn.has(page[0]):
			pieces.append({"kind": "accessory", "id": int(worn[page[0]]), "slot": page[0]})
	return pieces


func _shot_of(item: Dictionary) -> Texture2D:
	return _shots.get(_MODEL.key(item)) as Texture2D if not item.is_empty() else null


func _draw_tab(tab: Button, index: int) -> void:
	var page := String(_PAGES[index][0])
	var tint := _tint(page)
	var the_open := page == _page
	var area := Rect2(Vector2.ZERO, tab.size)
	var rim := tint if the_open or tab.is_hovered() else tint.lerp(Color(0.86, 0.84, 0.78), 0.6)
	LOOK.ART.blob(tab, area, 13.0 * k, rim.darkened(0.3), rim.darkened(0.3))
	LOOK.ART.blob(tab, area.grow(-2.0 * k), 11.0 * k, rim.lightened(0.15), rim)
	LOOK.ART.blob(tab, Rect2(Vector2(6.0, 6.0) * k, Vector2(68.0, 27.0) * k), 9.0 * k, Color.WHITE, Color(0.97, 0.91, 0.77))
	var hub := Vector2(40.0, 19.5) * k
	if page == "outfits":
		LOOK.icon(tab, "heart", hub, 13.0 * k, tint)
	elif _MODEL.is_drawn(_on_item(page)):
		_TAGS.picture(tab, int(_on_item(page)["id"]), hub, 29.0 * k)
	else:
		var shot := _shot_of(_on_item(page))
		if shot != null:
			tab.draw_texture_rect(shot, Rect2(hub - Vector2.ONE * 15.0 * k, Vector2.ONE * 30.0 * k), false)
		elif _on_item(page).is_empty():
			LOOK.ART.write(tab, _bare_word(page), hub, int(14.0 * k), 60.0 * k, LOOK.GREY)
	LOOK.ART.write(tab, String(_PAGES[index][1]), Vector2(40.0, 42.5) * k, int(13.0 * k), 72.0 * k, Color.WHITE, rim.darkened(0.6), int(4.0 * k))


func _draw_cell(cell: Button, index: int) -> void:
	_draw_slot(cell, index == _on_now())
	var item := _cell_item(index)
	var shot := _shot_of(item)
	if shot != null:
		cell.draw_texture_rect(shot, Rect2(Vector2.ZERO, cell.size).grow(-9.0 * k), false)
	elif _MODEL.is_drawn(item):
		_TAGS.picture(cell, int(item["id"]), cell.size * Vector2(0.5, 0.46), cell.size.x * 0.46)
	elif _bare(item):
		LOOK.ART.write(cell, _bare_word(_page), cell.size * 0.5, int(22.0 * k), cell.size.x - 16.0 * k, LOOK.INK)
	if not _extras.has(_page) and _designs[index].size() > 1:
		# There are more colors of this one.
		for spot in 3:
			var paint := ([LOOK.RED, LOOK.YELLOW, LOOK.BLUE] as Array[Color])[spot]
			cell.draw_circle(Vector2(14.0 + 9.0 * spot, 88.0) * k, 5.0 * k, paint, true, -1.0, true)
	if index == _on_now():
		_draw_check(cell, Vector2(cell.size.x - 16.0 * k, 16.0 * k))
	if not _bare(item):
		_BADGES.draw(cell, item, cell.size - Vector2.ONE * 16.0 * k, 26.0 * k)


func _draw_slot(cell: Button, on: bool) -> void:
	SHEET.slot(cell, Rect2(Vector2.ZERO, cell.size), LOOK.GREEN if on else (LOOK.ORANGE if cell.is_hovered() else Color(0.82, 0.68, 0.45)), k)


func _draw_check(cell: Button, hub: Vector2) -> void:
	cell.draw_circle(hub, 11.0 * k, LOOK.GREEN.darkened(0.3), true, -1.0, true)
	LOOK.icon(cell, "yes", hub, 8.0 * k)


func _draw_dot(dot: Button, index: int) -> void:
	var on := index == (_top if _page == "shirt" else _bottom)
	var hub := dot.size * 0.5
	if on or dot.is_hovered():
		dot.draw_circle(hub, 13.5 * k, LOOK.GREEN if on else LOOK.ORANGE, true, -1.0, true)
		dot.draw_circle(hub, 11.0 * k, Color.WHITE, true, -1.0, true)
	var paint := ToonStyle.clothes_color(int(_rows()[index].get("color", 0)))
	dot.draw_circle(hub, 9.5 * k, paint.darkened(0.4), true, -1.0, true)
	dot.draw_circle(hub, 8.0 * k, paint, true, -1.0, true)


func _make_outfit(index: int) -> Button:
	var cell := _plain_button(_grid, _pick.bind(index))
	cell.draw.connect(_draw_outfit.bind(cell, index))
	if not _can_wear(_outfits[index]):
		cell.tooltip_text = "Another Toon earned part of this outfit, so only they can wear it."
		cell.mouse_default_cursor_shape = Control.CURSOR_ARROW
	var plate := _plain_button(cell, _start_naming.bind(index))
	plate.name = "Name"
	plate.tooltip_text = "Rename"
	plate.draw.connect(_draw_plate.bind(plate, index))
	var toss := BUTTON.make(cell, "no", "", LOOK.RED, _ask_toss.bind(index), "Throw away")
	toss.name = "Toss"
	toss.mouse_filter = Control.MOUSE_FILTER_PASS
	return cell


func _draw_outfit(cell: Button, index: int) -> void:
	var on := index == _on_now()
	_draw_slot(cell, on)
	var pieces := _outfit_pieces(_outfits[index])
	var extra := 0
	for at in pieces.size():
		var area := Rect2(8.0, 8.0, 78.0, 78.0)
		if at == 1:
			area = Rect2(12.0, 68.0, 70.0, 70.0)
		elif at > 1:
			area = Rect2(82.0 + 33.0 * (extra % 2), 46.0 + 40.0 * floorf(extra / 2.0), 32.0, 32.0)
			extra += 1
		var shot := _shot_of(pieces[at])
		if _MODEL.is_drawn(pieces[at]):
			_TAGS.picture(cell, int(pieces[at]["id"]), area.get_center() * k, 16.0 * k)
		elif shot != null:
			var side := maxf(area.size.x, area.size.y)
			var hub := area.get_center()
			cell.draw_texture_rect(shot, Rect2((hub - Vector2.ONE * side * 0.5) * k, Vector2.ONE * side * k), false)
	if on:
		_draw_check(cell, Vector2(18.0, 18.0) * k)
	# A whole look is only as shared as the least shared piece in it.
	var own := pieces.find_custom(_CLOSET.toon_bound)
	_BADGES.draw(cell, pieces[maxi(own, 0)], Vector2(cell.size.x - 19.0 * k, cell.size.y - 50.0 * k), 28.0 * k)
	if not _can_wear(_outfits[index]):
		var shade := Color(0.98, 0.94, 0.84, 0.62)
		LOOK.ART.blob(cell, Rect2(Vector2.ZERO, cell.size).grow(-4.0 * k), 10.0 * k, shade, shade)
		_BADGES.draw(cell, pieces[maxi(own, 0)], cell.size * Vector2(0.5, 0.4), 60.0 * k)


## Another Toon on the account may have saved a look with something only they can wear.
static func _can_wear(outfit: Dictionary) -> bool:
	return _outfit_pieces(outfit).all(_CLOSET.may_wear)


func _draw_plate(plate: Button, index: int) -> void:
	var tint := LOOK.PINK.lightened(0.2) if plate.is_hovered() else LOOK.PINK
	LOOK.ART.blob(plate, Rect2(Vector2.ZERO, plate.size), 9.0 * k, tint.lightened(0.15), tint)
	var room := plate.size.x - 34.0 * k
	LOOK.ART.fit(plate, String(_outfits[index].get("name", "")), Vector2(8.0 * k + room * 0.5, plate.size.y * 0.5), int(16.0 * k), room, Color.WHITE, 0.5, tint.darkened(0.6), int(4.0 * k))
	# A pencil.
	var tip := Vector2(plate.size.x - 21.0 * k, plate.size.y * 0.5 + 6.0 * k)
	plate.draw_line(tip + Vector2(3.0, -3.0) * k, tip + Vector2(11.0, -11.0) * k, Color.WHITE, 5.0 * k, true)
	plate.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(1.2, -4.8) * k, tip + Vector2(4.8, -1.2) * k]), LOOK.YELLOW)


func _start_naming(index: int) -> void:
	_end_naming(true)
	_naming = index
	_typed.text = String(_outfits[index].get("name", ""))
	_typed.visible = true
	_seat_naming()
	_typed.grab_focus()
	_typed.select_all()


## The box follows its outfit when the list is scrolled.
func _seat_naming() -> void:
	if _naming < 0 or _naming >= _cells.size():
		return
	var plate := _cells[_naming].get_node("Name") as Button
	_typed.position = card.get_global_transform().affine_inverse() * plate.global_position
	_typed.size = plate.size


func _end_naming(keep: bool) -> void:
	if _naming < 0:
		return
	var index := _naming
	_naming = -1
	_typed.visible = false
	var words := _typed.text.strip_edges()
	if keep and words != "" and index < _outfits.size():
		_outfits[index]["name"] = words
		_CLOSET.keep_outfits(_outfits)
	_refresh()
	if _page == "outfits" and index < _cells.size():
		(_cells[index].get_node("Name") as Button).queue_redraw()


func _save_outfit() -> void:
	_end_naming(true)
	if _outfit_on() >= 0 or _outfits.size() >= _MOST_OUTFITS:
		return
	var number := 1
	while _outfits.any(func(outfit: Dictionary) -> bool: return String(outfit.get("name", "")) == "Outfit %d" % number):
		number += 1
	_outfits.append({
		"name": "Outfit %d" % number,
		"shirt": _on_item("shirt").duplicate(),
		"bottom": _on_item("bottom").duplicate(),
		"worn": _worn.duplicate(),
	})
	_CLOSET.keep_outfits(_outfits)
	_turn_page("outfits")


func _wear_outfit(outfit: Dictionary) -> void:
	_top = _find_or_add(_tops, outfit["shirt"])
	_bottom = _find_or_add(_bottoms, outfit["bottom"])
	_worn = (outfit["worn"] as Dictionary).duplicate()
	_show_choice()
	if _actor != null and is_instance_valid(_actor):
		_actor.wear_accessories(_worn)


static func _find_or_add(rows: Array[Dictionary], item: Dictionary) -> int:
	var found := rows.find_custom(_same.bind(item))
	if found >= 0:
		return found
	rows.append(item.duplicate())
	return rows.size() - 1


static func _same(one: Dictionary, other: Dictionary) -> bool:
	for key: String in ["tex", "color"]:
		if int(one.get(key, -1)) != int(other.get(key, -1)):
			return false
	return String(one.get("map", "")) == String(other.get("map", "")) and (String(one.get("piece", "")) == "shirt" or bool(one.get("skirt", false)) == bool(other.get("skirt", false)))


## The saved outfit the Toon has on, if it is one.
func _outfit_on() -> int:
	var shirt := _on_item("shirt")
	var bottom := _on_item("bottom")
	return _outfits.find_custom(func(outfit: Dictionary) -> bool:
		return outfit["worn"] == _worn and _same(outfit["shirt"], shirt) and _same(outfit["bottom"], bottom))


func _ask_toss(index: int) -> void:
	_end_naming(true)
	_asked = index
	_ask.visible = true
	_ask.queue_redraw()


func _hide_ask() -> void:
	_asked = -1
	_ask.visible = false


func _throw_away() -> void:
	if _asked >= 0 and _asked < _outfits.size():
		_outfits.remove_at(_asked)
		_CLOSET.keep_outfits(_outfits)
	_hide_ask()
	_fill()


## The round "i" in the corner. The bubble under it opens while the mouse is over it.
func _draw_info() -> void:
	var hub := _info.size * 0.5
	var tint := LOOK.YELLOW if _bubble.visible else LOOK.BLUE
	_info.draw_circle(hub, 15.0 * k, tint.darkened(0.5), true, -1.0, true)
	_info.draw_circle(hub, 13.0 * k, tint, true, -1.0, true)
	LOOK.ART.write(_info, "i", hub, int(20.0 * k), 24.0 * k, Color.WHITE, tint.darkened(0.6), int(5.0 * k))


func _draw_bubble() -> void:
	var area := Rect2(Vector2(0.0, 10.0 * k), _bubble.size - Vector2(0.0, 10.0 * k))
	var tip := _info.position.x + _info.size.x * 0.5 - _bubble.position.x
	var rim := LOOK.BLUE.darkened(0.3)
	LOOK.ART.blob(_bubble, area, 13.0 * k, rim, rim)
	_bubble.draw_colored_polygon(PackedVector2Array([Vector2(tip - 11.0 * k, 12.0 * k), Vector2(tip, -1.0 * k), Vector2(tip + 11.0 * k, 12.0 * k)]), rim)
	LOOK.ART.blob(_bubble, area.grow(-3.0 * k), 10.0 * k, Color.WHITE, Color(0.9, 0.96, 1.0))
	for index in _NOTES.size():
		var line := Rect2(area.position + Vector2(8.0, 8.0 + 92.0 * index) * k, Vector2(area.size.x - 16.0 * k, 86.0 * k))
		_BADGES.stamp(_bubble, index == 1, Vector2(line.position.x + 25.0 * k, line.get_center().y), 48.0 * k)
		SHEET.wrap(_bubble, _NOTES[index], Rect2(line.position + Vector2(56.0, 0.0) * k, line.size - Vector2(62.0, 0.0) * k), int(16.0 * k), LOOK.INK)


func _draw_ask() -> void:
	if _asked < 0 or _asked >= _outfits.size():
		return
	var shade := Color(0.2, 0.1, 0.0, 0.45)
	LOOK.ART.blob(_ask, Rect2(Vector2.ZERO, _ask.size), 20.0 * k, shade, shade)
	var area := Rect2(Vector2(wide * 0.5 - 160.0, tall * 0.5 - 80.0) * k, Vector2(320.0, 154.0) * k)
	SHEET.slot(_ask, area, LOOK.PINK, k)
	var words := "Throw away %s?\nYou keep the clothes." % String(_outfits[_asked].get("name", ""))
	SHEET.wrap(_ask, words, Rect2(area.position + Vector2(14.0, 14.0) * k, Vector2(292.0, 70.0) * k), int(20.0 * k), LOOK.INK)


func _drag(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and motion.button_mask & MOUSE_BUTTON_MASK_LEFT != 0:
		_turning = false
		_apply_heading(_heading + motion.relative.x * _DRAG)
	elif event is InputEventMouseButton:
		_typed.release_focus()


## The cell that takes an accessory off.
static func _bare(item: Dictionary) -> bool:
	return String(item.get("kind", "")) == "accessory" and int(item.get("id", -1)) < 0


## Scrolls to what the Toon has on.
func _show_worn() -> void:
	await get_tree().process_frame
	var index := _on_now()
	if index >= 0 and index < _cells.size():
		_scroll.scroll_vertical = int(_cells[index].position.y - _scroll.size.y * 0.5 + _cells[index].size.y * 0.5)


func _pick(index: int) -> void:
	_end_naming(true)
	if _page == "outfits":
		if _can_wear(_outfits[index]):
			_wear_outfit(_outfits[index])
	elif _extras.has(_page):
		_put_on(_rows()[index])
	else:
		_choose(_in_color(_designs[index]))


## On the teleport tab, the one that is picked lies open under the Toon.
func _lay_hole() -> void:
	if _hole != null and is_instance_valid(_hole):
		_hole.queue_free()
	_hole = null
	if _page != "teleport" or _actor == null or not is_instance_valid(_actor) or not _worn.has("teleport"):
		return
	_hole = _MODEL.make({"kind": "accessory", "id": int(_worn["teleport"])})
	if _hole == null:
		return
	_actor.get_parent().add_child(_hole)
	var row := _MODEL.record({"id": int(_worn["teleport"])})
	_hole.global_position = _actor.global_position + Vector3.UP * 0.05
	_hole.scale = Vector3.ONE * (0.55 if row.has("act") else 1.5)
	# A show's prop is as big as the Toon, so it stands at their side.
	var eye := _actor.get_viewport().get_camera_3d()
	if row.has("act") and eye != null:
		var beside := eye.global_basis.x
		beside.y = 0.0
		_hole.global_position += beside.normalized() * 2.7


## The color the Toon already has on, when the new design comes in it.
func _in_color(design: Array) -> int:
	var rows := _rows()
	var color := int(_on_item(_page).get("color", -1))
	for index: int in design:
		if int(rows[index].get("color", -2)) == color:
			return index
	return int(design[0])


func _choose(index: int) -> void:
	var before := _on_now()
	if _page == "shirt":
		_top = index
	else:
		_bottom = index
	if _on_now() != before:
		_fill_dots()
	_show_choice()


func _put_on(item: Dictionary) -> void:
	if _bare(item):
		_worn.erase(_page)
	else:
		_worn[_page] = int(item["id"])
	if _actor != null and is_instance_valid(_actor):
		_actor.wear_accessories(_worn)
	_lay_hole()
	_refresh()


func _process(delta: float) -> void:
	if _spin != 0.0:
		_turning = false
	if _turning:
		var goal := rad_to_deg(lerp_angle(deg_to_rad(_heading), deg_to_rad(_turn_goal), 1.0 - exp(-7.0 * delta)))
		_apply_heading(goal)
		_turning = absf(angle_difference(deg_to_rad(_heading), deg_to_rad(_turn_goal))) > 0.005
	if _spin != 0.0 and _actor != null and is_instance_valid(_actor):
		_heading += rad_to_deg(_spin * delta)
		_apply_heading(_heading)
	# Deferred so this runs after the follow camera's _process. Otherwise that
	# camera turns to stay behind the toon and the front never comes around.
	if _hold_cam:
		_seen_xform = _seen_xform.interpolate_with(_aim(), 1.0 - exp(-7.0 * delta))
		_pin_camera.call_deferred()
	if _naming >= 0:
		_seat_naming()
	_take_pictures()


## Only the clothes in view need a picture.
func _take_pictures() -> void:
	var window := _scroll.get_global_rect()
	for cell in _cells:
		if window.intersects(cell.get_global_rect()):
			for item in _pieces_in(cell):
				if _take_picture(item):
					cell.queue_redraw()
	for index in _PAGES.size() - 1:
		if _take_picture(_on_item(String(_PAGES[index][0]))):
			_tabs[index].queue_redraw()


## True when the picture has just come in.
func _take_picture(item: Dictionary) -> bool:
	if item.is_empty() or _bare(item) or not _MODEL.has_model(item):
		return false
	var called := _MODEL.key(item)
	if _shots.has(called):
		return false
	var shot := _booth.call("shot", called, _MODEL.make.bind(item), _MODEL.angle(item)) as Texture2D
	if shot == null:
		return false
	_shots[called] = shot
	# The same thing can be in a cell and on a tab.
	_refresh()
	return true


func _remember_camera() -> void:
	var camera := _find_camera()
	if camera == null:
		return
	_frozen_cam = camera
	_frozen_xform = camera.global_transform
	_seen_xform = _frozen_xform
	_frozen_top = camera.top_level


func _find_camera() -> Camera3D:
	if _actor == null or not is_instance_valid(_actor):
		return null
	var body := _actor.get_parent()
	var scene := body.get_parent() if body != null else null
	if scene == null:
		return null
	return scene.get_node_or_null("ToonCamera") as Camera3D


## In front of the Toon, close to what is being picked, in the part of the window that the
## card leaves free.
func _aim() -> Transform3D:
	if _actor == null or not is_instance_valid(_actor) or _frozen_cam == null or not is_instance_valid(_frozen_cam):
		return _frozen_xform
	var feet := _actor.global_position
	var back := _frozen_xform.origin - feet
	back.y = 0.0
	if back.length() < 0.5:
		return _frozen_xform
	back = back.normalized()
	var height := _actor.clamped_height()
	var part: Vector3 = _FRAMES.get(_page, _WHOLE)
	# How far the picture reaches up and to the side, one step in front of the camera.
	var lens := _frozen_cam.get_camera_projection()
	var slope := 1.0 / lens.y.y
	var far := height * part.y * 0.5 / slope
	var middle := feet + Vector3.UP * height * part.x
	var view := get_viewport().get_visible_rect().size
	var beside := (wide + 14.0) * k / view.x / lens.x.x
	var way := back + Vector3.UP * part.z
	var seen := Transform3D(Basis.IDENTITY, middle + way).looking_at(middle)
	way -= seen.basis.x * beside * way.length()
	seen.origin = middle + way * _clear(middle, way, far)
	return seen


## How far back the camera can go before it is in a wall or the furniture.
func _clear(from: Vector3, way: Vector3, far: float) -> float:
	var query := PhysicsRayQueryParameters3D.create(from, from + way * (far + 0.6))
	var body := _actor.get_parent() as CollisionObject3D
	if body != null:
		query.exclude = [body.get_rid()]
	var hit := _actor.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return far
	return maxf(from.distance_to(hit["position"]) / way.length() - 0.6, 2.0)


func _pin_camera() -> void:
	if not _hold_cam or _frozen_cam == null or not is_instance_valid(_frozen_cam):
		return
	# top_level keeps a parent rotation from dragging the camera after this write.
	_frozen_cam.top_level = true
	_frozen_cam.global_transform = _seen_xform


func _release_camera() -> void:
	_hold_cam = false
	if _frozen_cam == null or not is_instance_valid(_frozen_cam):
		return
	_frozen_cam.top_level = _frozen_top
	_frozen_cam = null


func _shuffle() -> void:
	_end_naming(true)
	if _page == "outfits":
		if not _outfits.is_empty():
			_wear_outfit(_outfits.pick_random() as Dictionary)
	elif _extras.has(_page):
		_put_on(_rows().pick_random() as Dictionary)
	else:
		if _tops.size() > 0:
			_top = randi() % _tops.size()
		if _bottoms.size() > 0:
			_bottom = randi() % _bottoms.size()
		_fill_dots()
		_show_choice()
	_show_worn()


func _show_choice() -> void:
	if _style == null:
		return
	if _top >= 0 and _top < _tops.size():
		_wear(_tops[_top])
	if _bottom >= 0 and _bottom < _bottoms.size():
		_wear(_bottoms[_bottom])
	_refresh()


func _wear(item: Dictionary) -> void:
	var skirt_before := _style.wears_skirt()
	if String(item.get("piece", "")) == "shirt":
		_style.top_tex = int(item.get("tex", _style.top_tex))
		_style.top_color = int(item.get("color", _style.top_color))
		_style.top_map = String(item.get("map", ""))
		_style.sleeve_map = String(item.get("sleeve", ""))
	else:
		_style.bot_tex = int(item.get("tex", _style.bot_tex))
		_style.bot_color = int(item.get("color", _style.bot_color))
		_style.bottom_map = String(item.get("map", ""))
		if _style.torso.length() > 1:
			_style.torso = _style.torso.substr(0, 1) + ("d" if bool(item.get("skirt", false)) else "s")
	if _actor == null or not is_instance_valid(_actor):
		return
	var heading := _read_heading()
	if _style.wears_skirt() != skirt_before:
		_actor.show_style(_style)
		_actor.wear_accessories(_worn)
		_apply_heading(heading)
	else:
		_actor.recolor(_style)


func _done() -> void:
	_end_naming(true)
	if trying:
		_cancel()
		return
	var shirt: Dictionary = _tops[_top] if _top >= 0 and _top < _tops.size() else {}
	var bottom: Dictionary = _bottoms[_bottom] if _bottom >= 0 and _bottom < _bottoms.size() else {}
	_CLOSET.wear_outfit(_style, shirt, bottom)
	_CLOSET.wear_accessories(_worn)
	_kept = true
	_close()


func _cancel() -> void:
	_end_naming(true)
	_restore()
	_kept = false
	_close()


func _escape() -> void:
	if _naming >= 0:
		_end_naming(false)
	elif _ask.visible:
		_hide_ask()
	else:
		_cancel()


func _close() -> void:
	_spin = 0.0
	_apply_heading(_first_heading)
	if _hole != null and is_instance_valid(_hole):
		_hole.queue_free()
	_release_camera()
	shut.emit()
	queue_free()


func _restore() -> void:
	if _style == null:
		return
	var skirt_before := _style.wears_skirt()
	_style.top_tex = int(_snap.get("top_tex", _style.top_tex))
	_style.top_color = int(_snap.get("top_color", _style.top_color))
	_style.top_map = String(_snap.get("top_map", ""))
	_style.sleeve_map = String(_snap.get("sleeve_map", ""))
	_style.bot_tex = int(_snap.get("bot_tex", _style.bot_tex))
	_style.bot_color = int(_snap.get("bot_color", _style.bot_color))
	_style.bottom_map = String(_snap.get("bottom_map", ""))
	_style.torso = String(_snap.get("torso", _style.torso))
	var changed := _worn != _first_worn
	_worn = _first_worn.duplicate()
	if _actor == null or not is_instance_valid(_actor):
		return
	var heading := _read_heading()
	if _style.wears_skirt() != skirt_before:
		_actor.show_style(_style)
		_actor.wear_accessories(_worn)
		_apply_heading(heading)
	else:
		_actor.recolor(_style)
		if changed:
			_actor.wear_accessories(_worn)


func _read_heading() -> float:
	if _actor == null or not is_instance_valid(_actor):
		return _heading
	var forward := _actor.transform.basis.orthonormalized().y
	return rad_to_deg(atan2(forward.x, -forward.z))


func _apply_heading(heading: float) -> void:
	_heading = heading
	var host := _turn_host()
	if host != null:
		host.turn_toon(heading)


func _turn_host() -> Node:
	if _actor == null or not is_instance_valid(_actor):
		return null
	var body := _actor.get_parent()
	var scene := body.get_parent() if body != null else null
	if scene == null:
		return null
	for child in scene.get_children():
		if child.has_method("turn_toon"):
			return child
	return null


func _snapshot(style: ToonStyle) -> Dictionary:
	if style == null:
		return {}
	return {
		"top_tex": style.top_tex,
		"top_color": style.top_color,
		"top_map": style.top_map,
		"sleeve_map": style.sleeve_map,
		"bot_tex": style.bot_tex,
		"bot_color": style.bot_color,
		"bottom_map": style.bottom_map,
		"torso": style.torso,
		"piece_shirt": "shirt",
		"piece_bottom": "bottom",
	}


func _place_current(rows: Array[Dictionary], snap: Dictionary, piece: String) -> int:
	var found := _index_of(rows, snap, piece)
	if found >= 0:
		return found
	var shirt := piece == "shirt"
	rows.insert(0, {
		"kind": "clothing",
		"id": -1,
		"name": "Current",
		"piece": piece,
		"tex": int(snap.get("top_tex" if shirt else "bot_tex", 0)),
		"color": int(snap.get("top_color" if shirt else "bot_color", 0)),
		"map": String(snap.get("top_map" if shirt else "bottom_map", "")),
		"sleeve": String(snap.get("sleeve_map", "")) if shirt else "",
		"skirt": String(snap.get("torso", "")).ends_with("d"),
	})
	return 0


func _index_of(rows: Array[Dictionary], snap: Dictionary, piece: String) -> int:
	var tex := int(snap.get("top_tex" if piece == "shirt" else "bot_tex", -1))
	var color := int(snap.get("top_color" if piece == "shirt" else "bot_color", -1))
	var path := String(snap.get("top_map" if piece == "shirt" else "bottom_map", ""))
	for index in rows.size():
		var item := rows[index]
		if piece == "bottom" and bool(item.get("skirt", false)) != String(snap.get("torso", "")).ends_with("d"):
			continue
		if int(item.get("tex", -2)) == tex and int(item.get("color", -2)) == color and String(item.get("map", "")) == path:
			return index
	return -1


## Every accessory the account owns, by slot, after the one that takes it off.
static func _all_accessories() -> Dictionary[String, Array]:
	var pages: Dictionary[String, Array] = {}
	for page: Array in _PAGES.slice(2, -1):
		pages[String(page[0])] = []
	for item_id in _CLOSET.wearable_ids("accessories"):
		var item := {"kind": "accessory", "id": item_id}
		var slot := String(_MODEL.record(item).get("slot", ""))
		if pages.has(slot):
			item["slot"] = slot
			pages[slot].append(item)
	for slot: String in pages:
		pages[slot].sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _MODEL.title(a) < _MODEL.title(b))
		pages[slot].push_front({"kind": "accessory", "id": -1, "name": "None", "slot": slot})
	return pages


## The clothes this Toon can wear. A design bought from Clarabelle comes in all of its colors.
static func _all_clothes() -> Dictionary:
	var owned := _CLOSET.wearable_ids("clothes")
	var rows: Array[Dictionary] = []
	for item: Dictionary in _CLOSET.issue().get("clothes", []):
		if owned.has(int(item.get("id", -1))):
			rows.append(item)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a.get("name", "")) < String(b.get("name", "")))
	var pages := {}
	for piece: String in ["shirt", "bottom"]:
		var bought := rows.filter(func(item: Dictionary) -> bool: return String(item.get("piece", "")) == piece)
		# What the Toons were made in goes first.
		var page: Array[Dictionary] = []
		for item in _CLOSET.starters(piece):
			if not bought.any(_same.bind(item)):
				page.append(item)
		page.append_array(bought)
		pages[piece] = page
	return {"tops": pages["shirt"], "bottoms": pages["bottom"]}
