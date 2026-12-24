extends Control

## The cream dialog the garden and the wheelbarrow share. The garden fills it
## with a title, a few lines, and yellow buttons; planting adds a row of
## colored beans.

signal closed

const _GUI := preload("res://scenes/toons/toon_gui.gd")
const _DIALOG := preload("res://assets/gui/tutorial/dialog/dialog_box.png")
const _CREAM := Color(1, 1, 0.75, 1)
const _INK := Color(0, 0, 0, 1)

var _title: Label
var _text: Label
var _frame: TextureRect
var _choices: Array[Control] = []
var _beans: Array[Control] = []
var _boxes: Array[Control] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_frame = TextureRect.new()
	_frame.texture = _DIALOG
	_frame.modulate = _CREAM
	_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_frame.stretch_mode = TextureRect.STRETCH_SCALE
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_title = _label()
	_text = _label()
	get_viewport().size_changed.connect(_layout)
	_layout()


func _label() -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func say(title: String, text: String) -> void:
	_title.text = title
	_text.text = text
	_layout()


func wipe() -> void:
	for row: Array in [_choices, _beans, _boxes]:
		for item: Control in row:
			remove_child(item)
			item.queue_free()
		row.clear()


func choice(caption: String, call: Callable) -> void:
	var button := pill(caption)
	button.pressed.connect(call)
	add_child(button)
	_choices.append(button)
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


func bean(color: Color, tip: String, call: Callable) -> void:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = tip
	button.set_meta("bean", color)
	button.add_theme_stylebox_override("normal", _round(color, 3))
	button.add_theme_stylebox_override("hover", _round(color.lightened(0.3), 5))
	button.add_theme_stylebox_override("pressed", _round(color.darkened(0.2), 5))
	button.pressed.connect(call)
	_GUI.button_sounds(button)
	add_child(button)
	_beans.append(button)
	_layout()


## One hole the recipe can take, empty or with its bean.
func box(color: Variant) -> void:
	var hole := Panel.new()
	hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hole.add_theme_stylebox_override("panel", _round(color if color is Color else Color(0.72, 0.62, 0.42, 0.6), 3))
	add_child(hole)
	_boxes.append(hole)
	_layout()


static func _round(color: Color, rim: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(0.25, 0.16, 0.05)
	style.set_border_width_all(rim)
	style.set_corner_radius_all(200)
	style.anti_aliasing = true
	return style


func _layout() -> void:
	if not is_inside_tree() or _title == null:
		return
	var view := get_viewport().get_visible_rect().size
	if view.y < 1.0:
		return
	var px := maxi(int(round(0.05 * view.y * 0.5)), 12)
	var rows := int(ceil(float(_choices.size()) / 2.0))
	var planting := not _beans.is_empty()
	var tall := 0.62 + float(rows) * 0.15 + (0.34 if planting else 0.0)
	var top := tall * 0.5
	_GUI.place(_frame, view, 0.0, 0.0, 1.55, tall)
	_GUI.style_label(_title, _INK, int(px * 1.3), Color(0, 0, 0, 0), 0)
	_GUI.place(_title, view, 0.0, top - 0.13, 1.35, 0.12)
	_GUI.style_label(_text, _INK, px, Color(0, 0, 0, 0), 0)
	_GUI.place(_text, view, 0.0, top - 0.32, 1.3, 0.24)
	var line := top - 0.52
	if planting:
		_row(_boxes, view, line, 0.1, 0.12)
		_row(_beans, view, line - 0.16, 0.12, 0.14)
		line -= 0.34
	for index in _choices.size():
		var button := _choices[index]
		var alone := index == _choices.size() - 1 and _choices.size() % 2 == 1
		var x := 0.0 if alone else (-0.335 if index % 2 == 0 else 0.335)
		_GUI.place(button, view, x, line - float(index / 2) * 0.15, 0.62, 0.12)
		_GUI.style_label(button.get_node("Caption") as Label, _INK, px, Color(0, 0, 0, 0), 0)
		_GUI.pill_fit(button)


func _row(items: Array[Control], view: Vector2, z: float, size: float, step: float) -> void:
	for index in items.size():
		var x := (float(index) - float(items.size() - 1) * 0.5) * step
		_GUI.place(items[index], view, x, z, size, size)


func shut() -> void:
	closed.emit()
	queue_free()
