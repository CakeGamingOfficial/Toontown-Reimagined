extends Control

## The side panel a Toon decorates from: a tab for the attic, the room, the walls and
## floor, and the trash, with a picture of everything in it.

const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _BUTTON := preload("res://scenes/friends/friend_button.gd")
const _PICTURES := preload("res://scenes/interiors/house_pictures.gd")
const WIDE := 340.0
const TALL := 692.0
const TABS: Array[String] = ["Attic", "In Room", "Walls", "Trash"]
const _TINTS: Array[Color] = [_LOOK.ORANGE, _LOOK.BLUE, _LOOK.PINK, _LOOK.GREY]
const _HINTS: Array[String] = [
	"Click a piece to bring it into the room.",
	"Click a piece to pick it up, or drag it around the room.",
	"Click one to put it up. The house's own is always free.",
	"Click to take it back. Holds five things for a week.",
]
const _PAPER := Color(1.0, 0.98, 0.91)
const _RIM := Color(0.55, 0.32, 0.12)
const _CELL := Vector2(146.0, 128.0)

var tab := 0
## Everything clicked is thrown away instead.
var tossing := false
var k := 1.0
## Called with a token when its picture is clicked.
var picked := Callable()
var turned := Callable()

var _tabs: Array[Button] = []
var _toss: Button
var _scroll: ScrollContainer
var _list: VBoxContainer
var _pictures: SubViewport
var _cells: Array[Button] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	for index in TABS.size():
		_tabs.append(_BUTTON.make(self, "", TABS[index], _TINTS[index], _turn.bind(index)))
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	_toss = _BUTTON.make(self, "", "Throw Away...", _LOOK.RED, _toggle_toss)
	_pictures = _PICTURES.new()
	add_child(_pictures)


func fit(by: float) -> void:
	k = by
	position = Vector2(14.0, 14.0) * k
	size = Vector2(WIDE, TALL) * k
	for index in _tabs.size():
		_tabs[index].call("seat", 13.0 + 79.5 * index, 56.0, 76.0, 34.0, k)
		_tabs[index].set("letters", 15.0)
	_scroll.position = Vector2(14.0, 128.0) * k
	_scroll.size = Vector2(WIDE - 26.0, TALL - 188.0) * k
	_list.add_theme_constant_override("separation", int(6.0 * k))
	_toss.call("seat", WIDE * 0.5 - 85.0, TALL - 50.0, 170.0, 36.0, k)
	for cell in _cells:
		cell.custom_minimum_size = _CELL * k
	queue_redraw()


## groups: [heading or "", [{token, name, note, on}]]
func fill(groups: Array[Dictionary], counts: Array[int]) -> void:
	for old in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	_cells.clear()
	for index in _tabs.size():
		var words := TABS[index]
		if counts[index] > 0:
			words += " %d" % counts[index]
		_tabs[index].set("faded", index != tab)
		_tabs[index].call("change", "", words, _TINTS[index], false)
		_tabs[index].queue_redraw()
	_toss.visible = tab == 0 or tab == 2
	_toss.call("change", "", "Done Throwing Away" if tossing else "Throw Away...", _LOOK.GREEN if tossing else _LOOK.RED, false)
	for group in groups:
		if String(group["title"]) != "":
			_list.add_child(_heading(String(group["title"])))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", int(8.0 * k))
		grid.add_theme_constant_override("v_separation", int(8.0 * k))
		_list.add_child(grid)
		for row: Dictionary in group["rows"]:
			grid.add_child(_cell(row))
	queue_redraw()


func _heading(words: String) -> Control:
	var strip := Control.new()
	strip.custom_minimum_size = Vector2(0.0, 26.0 * k)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.draw.connect(func() -> void:
		_LOOK.ART.write(strip, words, Vector2((WIDE - 40.0) * 0.5 * k, strip.size.y * 0.55), int(17.0 * k), strip.size.x, _RIM, Color(1, 1, 1, 0), 0))
	return strip


func _cell(row: Dictionary) -> Button:
	var cell := Button.new()
	cell.focus_mode = Control.FOCUS_NONE
	cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cell.mouse_filter = Control.MOUSE_FILTER_PASS
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		cell.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	ToonGui.button_sounds(cell)
	cell.custom_minimum_size = _CELL * k
	cell.set_meta("row", row)
	cell.pressed.connect(func() -> void: picked.call(String(row["token"])))
	cell.draw.connect(_draw_cell.bind(cell, row))
	_cells.append(cell)
	return cell


func _draw_cell(cell: Button, row: Dictionary) -> void:
	var on := bool(row.get("on", false))
	var rim := _LOOK.GREEN if on else Color(0.82, 0.68, 0.45)
	if cell.is_hovered():
		rim = _LOOK.RED if tossing else _LOOK.ORANGE
	var area := Rect2(Vector2.ZERO, cell.size)
	_LOOK.ART.blob(cell, area, 12.0 * k, rim, rim)
	var top := Color(1.0, 1.0, 1.0) if not cell.is_hovered() else Color(1.0, 0.97, 0.82)
	_LOOK.ART.blob(cell, area.grow(-3.0 * k), 10.0 * k, top, Color(0.97, 0.91, 0.77))
	var side := 78.0 * k
	var spot := Rect2(Vector2((cell.size.x - side) * 0.5, 7.0 * k), Vector2(side, side))
	var paper := row.get("paper", {}) as Dictionary
	if not paper.is_empty():
		var tile := paper.get("texture") as Texture2D
		var wide := Rect2(Vector2(11.0 * k, 10.0 * k), Vector2(cell.size.x - 22.0 * k, 74.0 * k))
		cell.draw_rect(wide.grow(2.0 * k), _RIM)
		cell.draw_rect(wide, paper["color"] as Color)
		if tile != null:
			var ratio := wide.size.x / wide.size.y
			var bit := Rect2(Vector2.ZERO, Vector2(tile.get_width(), tile.get_width() / ratio))
			if bit.size.y > tile.get_height():
				bit.size = Vector2(tile.get_height() * ratio, tile.get_height())
			cell.draw_texture_rect_region(tile, wide, bit, paper["color"] as Color)
	else:
		var shot := _pictures.call("of", String(row["token"])) as Texture2D
		if shot != null:
			cell.draw_texture_rect(shot, spot, false)
		else:
			cell.set_meta("empty", true)
	_LOOK.ART.write(cell, String(row["name"]), Vector2(cell.size.x * 0.5, (98.0 if String(row.get("note", "")) != "" else 105.0) * k), int(14.0 * k), cell.size.x - 12.0 * k, _LOOK.INK, Color(1, 1, 1, 0), 0)
	if String(row.get("note", "")) != "":
		_LOOK.ART.write(cell, String(row["note"]), Vector2(cell.size.x * 0.5, 115.0 * k), int(12.0 * k), cell.size.x - 12.0 * k, _LOOK.GREEN.darkened(0.35) if on else _RIM, Color(1, 1, 1, 0), 0)
	if on:
		var hub := Vector2(cell.size.x - 17.0 * k, 17.0 * k)
		cell.draw_circle(hub, 12.0 * k, _LOOK.GREEN.darkened(0.3), true, -1.0, true)
		_LOOK.icon(cell, "yes", hub, 9.0 * k)


func _process(_delta: float) -> void:
	for cell in _cells:
		if cell.has_meta("empty"):
			var row := cell.get_meta("row") as Dictionary
			if _pictures.call("of", String(row["token"])) != null:
				cell.remove_meta("empty")
				cell.queue_redraw()


func _turn(index: int) -> void:
	tab = index
	tossing = false
	_scroll.scroll_vertical = 0
	turned.call()


func _toggle_toss() -> void:
	tossing = not tossing
	turned.call()


func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	_LOOK.ART.blob(self, Rect2(Vector2(0.0, 4.0 * k), size), 20.0 * k, Color(0, 0, 0, 0.3), Color(0, 0, 0, 0.3))
	_LOOK.ART.blob(self, area, 20.0 * k, _RIM, _RIM)
	_LOOK.ART.blob(self, area.grow(-3.0 * k), 17.0 * k, Color(1.0, 0.8, 0.36), Color(0.96, 0.6, 0.2))
	_LOOK.ART.blob(self, Rect2(Vector2(9.0, 88.0) * k, Vector2(WIDE - 18.0, TALL - 97.0) * k), 13.0 * k, _PAPER, Color(0.98, 0.93, 0.8))
	_LOOK.banner(self, "Throw what away?" if tossing else "Decorate", Rect2(Vector2(40.0, 11.0) * k, Vector2(WIDE - 80.0, 38.0) * k), _LOOK.RED if tossing else _LOOK.BLUE, k)
	_LOOK.ART.write(self, "Click anything you want to throw away." if tossing else _HINTS[tab], Vector2(WIDE * 0.5, 109.0) * k, int(13.0 * k), (WIDE - 34.0) * k, _RIM, Color(1, 1, 1, 0), 0)
	if _cells.is_empty():
		_LOOK.ART.write(self, "Nothing here.", Vector2(WIDE * 0.5, 260.0) * k, int(18.0 * k), (WIDE - 60.0) * k, _RIM, Color(1, 1, 1, 0), 0)
