extends Control

## The track-choice card quest 400 puts up. Toon-up is track 0 and Sound is
## track 3. Cancel, Escape, or the 20 second timer leaves the task in place.

signal chosen(track: int)

const _ART := preload("res://scenes/shticker/card_art.gd")
const _BOX := preload("res://scenes/chat/toon_box.gd")
const _CLOCK := preload("res://assets/gui/purchase/alarm_clock.png")
const _TIMEOUT := 20.0

var _dialog: Control
var _clock: TextureRect
var _toonup: Button
var _sound: Button
var _cancel: TextureButton
var _cancel_caption: Label
var _timer: Label
var _left := _TIMEOUT
var _sent := false
var _side: Array[int] = [0, 3]
const _TRACK_NAME: PackedStringArray = ["Toon-up", "Trap", "Lure", "Sound", "Throw", "Squirt", "Drop"]


func _init() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	z_index = 30
	_dialog = Control.new()
	_dialog.mouse_filter = MOUSE_FILTER_IGNORE
	_dialog.draw.connect(_draw_dialog)
	add_child(_dialog)
	_toonup = _track_button(0)
	_sound = _track_button(1)
	_clock = TextureRect.new()
	_clock.texture = _CLOCK
	_clock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_clock.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_clock)
	_cancel = _pill()
	_cancel.pressed.connect(_pick.bind(-1))
	_cancel_caption = _ink("Cancel")
	_timer = Label.new()
	_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_timer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_timer)


func _ready() -> void:
	var view := get_viewport()
	if view != null and not view.size_changed.is_connected(_layout):
		view.size_changed.connect(_layout)
	_layout()


func _process(delta: float) -> void:
	_left = maxf(_left - delta, 0.0)
	_timer.text = str(int(ceil(_left)))
	if _left <= 0.0:
		_pick(-1)


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.keycode != KEY_ESCAPE and key.physical_keycode != KEY_ESCAPE:
		return
	get_viewport().set_input_as_handled()
	_pick(-1)


func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	if view.y < 2.0:
		return
	position = Vector2.ZERO
	size = view
	ToonGui.place(_dialog, view, -0.85, 0.05, 0.9, 1.06)
	_dialog.queue_redraw()
	var px := int(view.y * 0.042)
	for index: int in 2:
		var button: Button = [_toonup, _sound][index]
		ToonGui.place(button, view, -0.85, 0.265 - index * 0.27, 0.74, 0.24)
		_BOX.dress(button, ToonLoadout.TRACK_COLORS[_side[index]], Color.WHITE, px, Vector2(view.y * 0.03, view.y * 0.008), view.y * 0.028)
		button.add_theme_color_override("font_outline_color", _ART.INK)
		button.add_theme_constant_override("outline_size", int(px * 0.3))
		button.add_theme_constant_override("icon_max_width", int(view.y * 0.085))
		button.add_theme_constant_override("h_separation", int(view.y * 0.025))
	ToonGui.place(_cancel, view, -0.7, -0.33, 0.32, 0.105)
	ToonGui.pill_fit(_cancel)
	_place_ink(_cancel_caption, view, -0.7, -0.33, 0.06)
	ToonGui.place(_clock, view, -1.05, -0.33, 0.193, 0.19)
	_place_ink(_timer, view, -1.05, -0.33, 0.07)
	ToonGui.clock_number(_timer, _clock.get_rect())
	_timer.text = str(int(ceil(_left)))


func _track_button(index: int) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.expand_icon = true
	button.pressed.connect(_pick_side.bind(index))
	add_child(button)
	_name_side(button, _side[index])
	return button


func _name_side(button: Button, track: int) -> void:
	button.text = _TRACK_NAME[track]
	button.icon = BattleMenu.icon_for(track, 0)


func _draw_dialog() -> void:
	var unit := _dialog.size.x
	_ART.card(_dialog, Rect2(Vector2.ZERO, _dialog.size), unit * 0.08, Color(0.2, 0.55, 0.95), unit * 0.022)
	var band := Rect2(unit * 0.09, unit * 0.045, unit * 0.82, unit * 0.115)
	_ART.blob(_dialog, band.grow(unit * 0.006), unit * 0.05, _ART.INK, _ART.INK)
	_ART.blob(_dialog, band, unit * 0.045, _ART.GOLD.lightened(0.3), Color(1.0, 0.6, 0.12))
	_ART.write(_dialog, "Choose a Gag Track!", band.get_center(), int(unit * 0.072), band.size.x * 0.92, Color.WHITE, _ART.INK, int(unit * 0.022), 0.5, ToonGui.sign_font())


func _pill() -> TextureButton:
	var button := TextureButton.new()
	ToonGui.pill_art(button)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_child(button)
	return button


func _ink(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _place_ink(label: Label, view: Vector2, x: float, z: float, text_scale: float) -> void:
	var px := maxi(int(round(text_scale * view.y * 0.5)), 10)
	ToonGui.style_label(label, Color(0, 0, 0), px, Color(0, 0, 0, 0), 0)
	ToonGui.place(label, view, x, z, text_scale * 8.0, text_scale * 1.6)


func set_tracks(left: int, right: int) -> void:
	if left >= 0 and left < _TRACK_NAME.size():
		_side[0] = left
		_name_side(_toonup, left)
	if right >= 0 and right < _TRACK_NAME.size():
		_side[1] = right
		_name_side(_sound, right)
	if is_inside_tree():
		_layout()


func _pick_side(index: int) -> void:
	_pick(_side[index])


func _pick(track: int) -> void:
	if _sent:
		return
	_sent = true
	set_process(false)
	chosen.emit(track)
