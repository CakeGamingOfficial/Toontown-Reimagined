extends Control

## A card for picking any color at all, for a screen that is drawn on a bright card. The screen
## hears every color while it is being tried, and then which one was kept, or that none was.

signal changed(color: Color)
signal kept(color: Color)
signal dropped()

const _SHEET := preload("res://scenes/gui/bright_card.gd")
const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _BUTTON := preload("res://scenes/friends/friend_button.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
## The parts of Godot's picker that have a size of their own, for a window 720 pixels tall.
const _SIZES: Dictionary[String, int] = {"sv_width": 200, "sv_height": 200, "h_width": 30, "label_width": 14}
const _EDGE := 14.0

var _words := ""
## Shown in place of the title when there was nothing to paste, until the color changes.
var _note := ""
var _k := 1.0
var _area := Rect2()
var _picker: ColorPicker
var _paste: Button
var _keep: Button
var _drop: Button


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_picker = ColorPicker.new()
	_picker.edit_alpha = false
	_picker.edit_intensity = false
	_picker.sampler_visible = false
	_picker.presets_visible = false
	_picker.color_modes_visible = false
	_picker.color_mode = ColorPicker.MODE_RGB
	_picker.color_changed.connect(_tell)
	_picker.minimum_size_changed.connect(_settle)
	add_child(_picker)
	_drop = _BUTTON.make(self, "no", "Cancel", _LOOK.RED, drop)
	_paste = _BUTTON.make(self, "", "Paste", _LOOK.PURPLE, _paste_color, "Use a color copied from somewhere else, like ff8800.")
	_keep = _BUTTON.make(self, "yes", "Use It", _LOOK.GREEN, _use)


## Opens the card with a color already on it.
func open(words: String, color: Color) -> void:
	_words = words
	_note = ""
	_picker.color = color
	visible = true
	_settle()


## Closes it without keeping anything.
func drop() -> void:
	visible = false
	dropped.emit()


func _tell(color: Color) -> void:
	if _note != "":
		_note = ""
		queue_redraw()
	changed.emit(color)


func _use() -> void:
	# The buttons never take the keyboard, so a code that was typed in without Enter is still waiting.
	var box := get_viewport().gui_get_focus_owner() as LineEdit
	if box != null and _picker.is_ancestor_of(box):
		box.text_submitted.emit(box.text)
	visible = false
	kept.emit(_picker.color)


## How big the screen under it is, and how many pixels one step is.
func seat(over: Vector2, k: float) -> void:
	size = over
	if not is_equal_approx(_k, k) or _picker.theme == null:
		_k = k
		_picker.theme = _FORM.dress(_FORM.BLUE, int(16.0 * k))
		for part in _SIZES:
			_picker.add_theme_constant_override(part, int(_SIZES[part] * k))
	_settle()


func _settle() -> void:
	if not visible or _picker.theme == null:
		return
	var wide := size.x - _EDGE * 2.0 * _k
	var inner := wide - _EDGE * 2.0 * _k
	var need := _picker.get_combined_minimum_size()
	var tall := need.y + 104.0 * _k
	_area = Rect2(Vector2(_EDGE * _k, maxf((size.y - tall) * 0.5, 4.0 * _k)), Vector2(wide, tall))
	_picker.position = _area.position + Vector2(_EDGE, 46.0) * _k
	_picker.size = Vector2(inner, need.y)
	var line := (_area.end.y / _k) - 50.0
	var left := _area.position.x / _k + _EDGE
	var each := (inner / _k - 12.0) / 3.0
	var buttons: Array[Button] = [_drop, _paste, _keep]
	for index in buttons.size():
		buttons[index].call("seat", left + (each + 6.0) * index, line, each, 38.0, _k)
	queue_redraw()


func _draw() -> void:
	var shade := Color(0.2, 0.1, 0.0, 0.45)
	_LOOK.ART.blob(self, Rect2(Vector2.ZERO, size), 20.0 * _k, shade, shade)
	_SHEET.slot(self, _area, _LOOK.BLUE, _k)
	_LOOK.ART.fit(self, _note if _note != "" else _words, Vector2(_area.get_center().x, _area.position.y + 25.0 * _k), int(21.0 * _k), _area.size.x - 30.0 * _k, _LOOK.BLUE.darkened(0.4))


func _paste_color() -> void:
	var words := DisplayServer.clipboard_get().strip_edges().trim_prefix("#")
	if not Color.html_is_valid(words):
		_note = "Copy a color code first, like ff8800"
		queue_redraw()
		return
	_picker.color = Color(Color.html(words), 1.0)
	_tell(_picker.color)
