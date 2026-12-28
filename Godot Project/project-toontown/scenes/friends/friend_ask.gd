extends Control

## The questions and notes of the friends list and the Toon card. The words set how big
## the card is, so nothing runs out of it.

const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _BUTTON := preload("res://scenes/friends/friend_button.gd")
const _BOX := preload("res://scenes/chat/toon_box.gd")
const _TOP := 34.0
const _EDGE := 26.0

var typed: LineEdit

var _shade: ColorRect
var _card: Control
var _words: Label
var _buttons: Array[Button] = []
var _title := ""
var _code := ""
var _aside := false
var _leaving := false
var _wide := 430.0
var _laid := Vector3.ZERO


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 45
	visible = false
	_shade = ColorRect.new()
	_shade.color = Color(0.0, 0.0, 0.0, 0.35)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)
	_card = Control.new()
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.draw.connect(_draw_card)
	add_child(_card)
	_words = Label.new()
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.add_child(_words)
	typed = LineEdit.new()
	typed.max_length = 16
	typed.alignment = HORIZONTAL_ALIGNMENT_CENTER
	typed.visible = false
	_card.add_child(typed)


func _process(_delta: float) -> void:
	if visible and _measure() != _laid:
		_layout()


func open() -> bool:
	return visible


## `more` may hold "title", "aside" to leave the screen free for clicking, "code" for
## something to copy down, and "type" for the hint in a typing line.
func ask(text: String, captions: Array, actions: Array, more: Dictionary = {}) -> void:
	_clear()
	_leaving = false
	_title = String(more.get("title", "Friends"))
	_aside = bool(more.get("aside", false))
	_code = String(more.get("code", ""))
	_words.text = text
	_words.set_meta("text", text)
	_wide = 520.0 if text.length() > 170 else 430.0
	_shade.visible = not _aside
	typed.visible = more.has("type")
	typed.text = ""
	typed.placeholder_text = String(more.get("type", ""))
	for index: int in captions.size():
		var said := String(captions[index])
		var picture := ""
		var color := _LOOK.BLUE
		if said in ["OK", "Yes"]:
			picture = "yes"
			color = _LOOK.GREEN
		elif said in ["No", "Cancel"]:
			picture = "no"
			color = _LOOK.RED
		_buttons.append(_BUTTON.make(_card, picture, said, color, actions[index] as Callable))
	visible = true
	if typed.visible:
		typed.grab_focus()
	_layout()


## The click that closes a question must not land on what is behind it.
func dismiss() -> void:
	_leaving = true
	_hide.call_deferred()


func _hide() -> void:
	# Another question may have been asked since.
	if not _leaving:
		return
	_leaving = false
	visible = false
	if typed.has_focus():
		typed.release_focus()
	_clear()


func _clear() -> void:
	for button: Button in _buttons:
		button.visible = false
		button.queue_free()
	_buttons.clear()


func _measure() -> Vector3:
	var view := get_viewport().get_visible_rect().size
	return Vector3(view.x, view.y, _LOOK.step(view, 560.0))


func _layout() -> void:
	_laid = _measure()
	var k := _laid.z
	var room := _wide - _EDGE * 2.0
	var px := int(18.0 * k)
	var said := ""
	for part: String in String(_words.get_meta("text", "")).split("\n"):
		said += ("\n" if said != "" else "") + (ToonGui.wrap_words(ToonGui.font(), part, px, room * k) if part.strip_edges() != "" else " ")
	_words.text = said
	ToonGui.style_label(_words, _LOOK.INK, px, Color.TRANSPARENT, 0)
	var tall := ToonGui.font().get_multiline_string_size(said, HORIZONTAL_ALIGNMENT_CENTER, -1, px).y / k + 3.0 * said.count("\n")
	var y := _TOP
	_words.position = Vector2(_EDGE, y) * k
	_words.size = Vector2(room, tall) * k
	y += tall + 14.0
	if _code != "":
		y += 58.0
	if typed.visible:
		typed.position = Vector2(_EDGE + 30.0, y) * k
		typed.size = Vector2(room - 60.0, 38.0) * k
		for state: String in ["normal", "focus"]:
			typed.add_theme_stylebox_override(state, _BOX.make(Color.WHITE, Color.WHITE, _LOOK.ORANGE, 3.0 * k, 14.0 * k, Vector2(10.0, 2.0) * k, false))
		typed.add_theme_font_override("font", ToonGui.font())
		typed.add_theme_font_size_override("font_size", int(20.0 * k))
		typed.add_theme_color_override("font_color", _LOOK.INK)
		typed.add_theme_color_override("caret_color", _LOOK.INK)
		typed.add_theme_color_override("font_placeholder_color", Color(_LOOK.INK, 0.45))
		y += 52.0
	var count := _buttons.size()
	if count > 0:
		var each := minf((room - 10.0 * (count - 1)) / count, 170.0)
		var x := (_wide - each * count - 10.0 * (count - 1)) * 0.5
		for button: Button in _buttons:
			button.call("seat", x, y, each, 42.0, k)
			x += each + 10.0
		y += 42.0
	y += 18.0
	_card.size = Vector2(_wide, y) * k
	_card.position = Vector2((_laid.x - _card.size.x) * 0.5, 44.0 * k if _aside else (_laid.y - _card.size.y) * 0.45).round()
	_card.queue_redraw()


func _draw_card() -> void:
	var k := _laid.z
	_LOOK.ART.card(_card, Rect2(Vector2.ZERO, _card.size), 22.0 * k, _LOOK.BLUE, 5.0 * k)
	var wide := minf(ToonGui.font().get_string_size(_title, HORIZONTAL_ALIGNMENT_LEFT, -1, int(21.0 * k)).x + 60.0 * k, _card.size.x - 20.0 * k)
	_LOOK.banner(_card, _title, Rect2((_card.size.x - wide) * 0.5, -17.0 * k, wide, 38.0 * k), _LOOK.RED, k)
	if _code != "":
		var area := Rect2(_card.size.x * 0.5 - 135.0 * k, _words.position.y + _words.size.y + 8.0 * k, 270.0 * k, 48.0 * k)
		_LOOK.ART.shape(_card, area, 14.0 * k, Color.WHITE, Color(1.0, 0.96, 0.7), _LOOK.ORANGE, 3.0 * k)
		_LOOK.ART.write(_card, _code, area.get_center(), int(27.0 * k), area.size.x - 20.0 * k, _LOOK.BLUE.darkened(0.25))
