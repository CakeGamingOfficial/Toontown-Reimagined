extends Control

## The bright card the garden, the wheelbarrow and the parties share. Whoever opens it
## fills it with a title, a few lines and buttons. The garden adds a picture, bars for how
## a plant is doing, gags to pick from, and a row of colored beans.

signal closed

const _HELP := preload("res://scenes/gui/color_help.gd")
const _GUI := preload("res://scenes/toons/toon_gui.gd")
const _SHEET := preload("res://scenes/gui/bright_card.gd")
const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _BUTTON := preload("res://scenes/friends/friend_button.gd")
const _WIDE := 620.0
const _QUIET: PackedStringArray = ["Close", "Cancel", "Back", "Keep It", "Exit"]
const _LOUD: PackedStringArray = ["Dig Up", "Dig It Up", "Clear"]
const _GOOD: PackedStringArray = ["Pick", "Plant", "Sell All", "Place Statue", "Yes"]

var _title := ""
var _text := ""
var _art := Callable()
var _k := 1.0
var _tall := 300.0
var _text_at := Rect2()
var _meters: Array[Dictionary] = []
var _choices: Array[Control] = []
var _beans: Array[Control] = []
var _boxes: Array[Control] = []
var _tiles: Array[Control] = []
var _card: Control


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_card = Control.new()
	_card.name = "Card"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.draw.connect(_paint)
	add_child(_card)
	get_viewport().size_changed.connect(_layout)
	_layout()


func say(title: String, text: String) -> void:
	_title = title
	_text = text
	_layout()


func wipe() -> void:
	for row: Array in [_choices, _beans, _boxes, _tiles]:
		for item: Control in row:
			_card.remove_child(item)
			item.queue_free()
		row.clear()
	_meters.clear()
	_art = Callable()


func choice(caption: String, the_call: Callable) -> void:
	var tint := _LOOK.BLUE
	if _QUIET.has(caption):
		tint = _LOOK.GREY.darkened(0.12)
	elif _LOUD.has(caption):
		tint = _LOOK.RED
	elif _GOOD.has(caption):
		tint = _LOOK.GREEN
	var button := _BUTTON.make(_card, "", caption, tint, the_call)
	button.name = caption.validate_node_name()
	_choices.append(button)
	_layout()


## A picture beside the words. `paint` is called with what to draw on, the middle, and
## half the width.
func picture(paint: Callable) -> void:
	_art = paint
	_layout()


## A bar with its name over it and words on the right, such as how thirsty a plant is.
func meter(label: String, words: String, full: float, tint: Color) -> void:
	_meters.append({"label": label, "words": words, "full": full, "tint": tint})
	_layout()


## A picture to pick, four to a row.
func tile(caption: String, shown: Texture2D, tint: Color, the_call: Callable, off := false) -> void:
	var cell := Button.new()
	cell.name = caption.validate_node_name()
	cell.focus_mode = Control.FOCUS_NONE
	cell.disabled = off
	cell.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		cell.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_GUI.button_sounds(cell)
	cell.pressed.connect(the_call)
	cell.draw.connect(func() -> void:
		var rim := _LOOK.GREY if off else (_LOOK.YELLOW.darkened(0.1) if cell.is_hovered() else tint.darkened(0.3))
		var area := Rect2(Vector2.ZERO, cell.size)
		_LOOK.ART.blob(cell, area, 12.0 * _k, rim, rim)
		var fill := Color(0.86, 0.85, 0.82) if off else tint
		_LOOK.ART.blob(cell, area.grow(-3.0 * _k), 10.0 * _k, fill.lightened(0.45), fill)
		var side := 58.0 * _k
		cell.draw_texture_rect(shown, Rect2(Vector2((cell.size.x - side) * 0.5, 5.0 * _k), Vector2.ONE * side), false, Color(1, 1, 1, 0.35) if off else Color.WHITE)
		_LOOK.ART.write(cell, caption, Vector2(cell.size.x * 0.5, 74.0 * _k), int(16.0 * _k), cell.size.x - 10.0 * _k, Color.WHITE, _LOOK.INK if not off else Color(0.4, 0.4, 0.4), int(4.0 * _k)))
	_card.add_child(cell)
	_tiles.append(cell)
	_layout()


static func pill(caption: String) -> TextureButton:
	var button := TextureButton.new()
	button.name = caption.validate_node_name()
	button.focus_mode = Control.FOCUS_NONE
	_GUI.pill_art(button)
	_GUI.button_sounds(button)
	var label := Label.new()
	label.name = "Caption"
	label.text = caption
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.use_parent_material = false
	button.add_child(label)
	return button


func bean(color: Color, tip: String, the_call: Callable) -> void:
	var button := Button.new()
	button.name = tip.validate_node_name()
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = tip
	for state: String in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.pressed.connect(the_call)
	_GUI.button_sounds(button)
	button.draw.connect(func() -> void:
		jelly(button, button.size * 0.5, button.size.x * (0.46 if button.is_hovered() else 0.4), color)
		_HELP.draw_mark(button, tip.left(1), button.size * 0.5, int(button.size.x * 0.5)))
	_card.add_child(button)
	_beans.append(button)
	_layout()


## One hole the recipe can take, empty or with its bean.
func box(color: Variant, tip := "") -> void:
	var hole := Control.new()
	hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hole.draw.connect(func() -> void:
		_LOOK.ART.blob(hole, Rect2(Vector2.ZERO, hole.size), hole.size.x * 0.3, Color(0.42, 0.26, 0.12), Color(0.55, 0.36, 0.18))
		if color is Color:
			jelly(hole, hole.size * 0.5, hole.size.x * 0.38, color as Color)
			_HELP.draw_mark(hole, tip.left(1), hole.size * 0.5, int(hole.size.x * 0.5)))
	_card.add_child(hole)
	_boxes.append(hole)
	_layout()


## A shiny jellybean lying on its side.
static func jelly(on: CanvasItem, hub: Vector2, r: float, color: Color) -> void:
	var points := PackedVector2Array()
	for step in 33:
		var turn := TAU * step / 32.0
		var at := Vector2(cos(turn), sin(turn) * 0.72)
		at.y += 0.2 * at.x * at.x - 0.08
		points.append(hub + at.rotated(-0.5) * r)
	on.draw_colored_polygon(points.slice(0, 32), color)
	on.draw_polyline(points, color.darkened(0.45), maxf(r * 0.12, 1.5), true)
	on.draw_circle(hub + Vector2(-0.35, -0.12).rotated(-0.5) * r, r * 0.16, Color(1, 1, 1, 0.8), true, -1.0, true)


func _layout() -> void:
	if not is_inside_tree() or _card == null:
		return
	var view := get_viewport().get_visible_rect().size
	if view.y < 1.0:
		return
	# Everything is stacked from the top, and the card is as tall as that needs.
	var left := 158.0 if _art.is_valid() else 30.0
	var wide := _WIDE - left - 30.0
	var words := ToonGui.font().get_multiline_string_size(_text, HORIZONTAL_ALIGNMENT_CENTER, wide, 19)
	var y := 70.0
	_text_at = Rect2(left, y, wide, maxf(words.y + 6.0, 34.0))
	var under := y + _text_at.size.y + 8.0
	for row in _meters:
		row["at"] = Rect2(left + 6.0, under, wide - 12.0, 38.0)
		under += 44.0
	y = maxf(under, 194.0) if _art.is_valid() else under
	y += 6.0
	var seats: Array[Array] = []
	y = _row(seats, _boxes, y, 46.0, 54.0, 10.0)
	y = _row(seats, _beans, y, 54.0, 60.0, 14.0)
	for index in _tiles.size():
		var line := index / 4
		var held := mini(_tiles.size() - line * 4, 4)
		var x := _WIDE * 0.5 + (float(index % 4) - float(held - 1) * 0.5) * 138.0 - 65.0
		seats.append([_tiles[index], Rect2(x, y + line * 98.0, 130.0, 90.0)])
	y += ceilf(_tiles.size() / 4.0) * 98.0
	var columns := 3 if _choices.size() == 3 or _choices.size() > 4 else 2
	var step := (_WIDE - 56.0) / columns
	for index in _choices.size():
		var line := index / columns
		var held := mini(_choices.size() - line * columns, columns)
		var x := _WIDE * 0.5 + (float(index % columns) - float(held - 1) * 0.5) * step
		seats.append([_choices[index], Rect2(x - step * 0.5 + 5.0, y + line * 50.0, step - 10.0, 42.0)])
	y += ceilf(_choices.size() / float(columns)) * 50.0
	_tall = y + 14.0
	_k = minf(_LOOK.step(view, _tall + 12.0), view.x * 0.97 / _WIDE)
	_card.size = Vector2(_WIDE, _tall) * _k
	_card.position = (view - _card.size) * 0.5
	for seat in seats:
		var piece := seat[0] as Control
		var at := seat[1] as Rect2
		if piece.has_method("seat"):
			piece.call("seat", at.position.x, at.position.y, at.size.x, at.size.y, _k)
			continue
		piece.position = at.position * _k
		piece.size = at.size * _k
		piece.queue_redraw()
	_card.queue_redraw()


func _row(seats: Array[Array], items: Array[Control], y: float, side: float, step: float, gap: float) -> float:
	if items.is_empty():
		return y
	for index in items.size():
		var x := _WIDE * 0.5 + (float(index) - float(items.size() - 1) * 0.5) * step
		seats.append([items[index], Rect2(x - side * 0.5, y, side, side)])
	return y + side + gap


func _paint() -> void:
	_SHEET.frame(_card, Rect2(Vector2.ZERO, _card.size), _title, _LOOK.GREEN, _k)
	_SHEET.wrap(_card, _text, Rect2(_text_at.position * _k, _text_at.size * _k), int(19.0 * _k), _LOOK.INK)
	if _art.is_valid():
		var spot := Rect2(Vector2(26.0, 72.0) * _k, Vector2(120.0, 120.0) * _k)
		_SHEET.slot(_card, spot, Color(0.82, 0.68, 0.45), _k)
		_art.call(_card, spot.get_center(), spot.size.x * 0.42)
	for row in _meters:
		var at := row["at"] as Rect2
		_LOOK.ART.write(_card, String(row["label"]), (at.position + Vector2(0.0, 8.0)) * _k, int(15.0 * _k), at.size.x * 0.4 * _k, _SHEET.RIM, Color.TRANSPARENT, 0, 0.0)
		_LOOK.ART.write(_card, String(row["words"]), (at.position + Vector2(at.size.x, 8.0)) * _k, int(15.0 * _k), at.size.x * 0.6 * _k, _LOOK.INK, Color.TRANSPARENT, 0, 1.0)
		_LOOK.ART.bar(_card, Rect2((at.position + Vector2(3.0, 21.0)) * _k, Vector2(at.size.x - 6.0, 11.0) * _k), float(row["full"]), 0.0, row["tint"] as Color)


func shut() -> void:
	closed.emit()
	queue_free()
