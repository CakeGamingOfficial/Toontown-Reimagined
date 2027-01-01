extends Control

## The Toon Menu: a few big buttons that come up beside the Laff Meter when it is clicked, or
## with the Toon Menu key. Each one opens something that can be used from anywhere.

const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _BUTTON := preload("res://scenes/friends/friend_button.gd")
const _KEYS := preload("res://scenes/shticker/keybinds.gd")
const _WIDE := 188.0
const _HIGH := 42.0
const _GAP := 6.0

## playground_toon.gd
var toon: Node
var _spot: Button
var _panel: Control
var _choices: Array[Button] = []
var _open := false
var _laid := Vector3.ZERO


func _ready() -> void:
	name = "ToonMenu"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_spot = Button.new()
	_spot.focus_mode = Control.FOCUS_NONE
	_spot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: String in ["normal", "hover", "pressed", "focus"]:
		_spot.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_spot.pressed.connect(toggle)
	_spot.draw.connect(_draw_spot)
	ToonGui.button_sounds(_spot)
	add_child(_spot)
	_panel = Control.new()
	_panel.name = "ToonMenuPanel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.visible = false
	_panel.draw.connect(_draw_panel)
	# Over the speed readouts, which have a layer of their own.
	var above := CanvasLayer.new()
	above.name = "ToonMenuLayer"
	above.layer = 101
	add_child(above)
	above.add_child(_panel)
	for row: Array in [
		["pair", "Group Finder", _LOOK.BLUE, "open_groups"], ["heart", "Outfits", _LOOK.PINK, "open_outfits"],
		["details", "Photo Mode", _LOOK.PURPLE, "open_photo"], ["friend", "Daily Gift", _LOOK.ORANGE, "open_gift"],
		["look", "Camera View", _LOOK.TEAL, "next_camera_view"],
	]:
		if toon.has_method(row[3]):
			_choices.append(_BUTTON.make(_panel, row[0], row[1], row[2], _choose.bind(row[3])))


func is_open() -> bool:
	return _open


func toggle() -> void:
	_open = not _open and _may()
	_panel.visible = _open
	_laid = Vector3.ZERO


func _may() -> bool:
	return toon != null and bool(toon.call("may_open_screen"))


func _choose(what: String) -> void:
	toggle()
	if _may():
		toon.call(what)


func _process(_delta: float) -> void:
	var meter := get_parent().get_node_or_null("LaffMeter") as Control
	if meter == null:
		return
	var area: Rect2 = meter.call("screen_rect")
	_spot.visible = area.size.x > 1.0 and _may()
	if _open and not _spot.visible:
		toggle()
	var view := get_viewport().get_visible_rect().size
	var k := _LOOK.step(view, 330.0)
	var now := Vector3(area.position.x, area.position.y, k)
	if now == _laid:
		return
	_laid = now
	_spot.position = area.position
	_spot.size = area.size
	_spot.queue_redraw()
	var size_now := Vector2(_WIDE + 20.0, _choices.size() * (_HIGH + _GAP) + 14.0) * k
	_panel.size = size_now
	# Beside the meter, because the speed readouts can be over it.
	var beside := area.end.x + 8.0 * k
	if beside + size_now.x > view.x:
		beside = area.position.x - size_now.x - 8.0 * k
	_panel.position = Vector2(beside, area.end.y - size_now.y).clamp(Vector2.ONE * 4.0, view - size_now - Vector2.ONE * 4.0)
	for index: int in _choices.size():
		_choices[index].call("seat", 10.0, 10.0 + index * (_HIGH + _GAP), _WIDE, _HIGH, k)
	_panel.queue_redraw()


func _draw_spot() -> void:
	if not _spot.is_hovered() or _open:
		return
	var px := int(maxf(_spot.size.y * 0.15, 11.0))
	var key := _KEYS.hint("menu")
	_LOOK.ART.write(_spot, "Toon Menu" + (" (%s)" % key if key != "None" else ""), Vector2(_spot.size.x * 0.5, -px * 0.5), px, _spot.size.x * 1.8, Color.WHITE, _LOOK.ART.INK, int(px * 0.35))


func _draw_panel() -> void:
	var k := _laid.z
	_LOOK.ART.blob(_panel, Rect2(Vector2.ZERO, _panel.size), 18.0 * k, _LOOK.BLUE.darkened(0.3), _LOOK.BLUE.darkened(0.3))
	_LOOK.ART.blob(_panel, Rect2(Vector2.ZERO, _panel.size).grow(-3.0 * k), 15.0 * k, Color(1.0, 0.98, 0.91), Color(0.98, 0.93, 0.8))


func _unhandled_input(event: InputEvent) -> void:
	if _open and _KEYS.event_is_cancel(event):
		toggle()
		get_viewport().set_input_as_handled()
	elif _KEYS.event_is(event, "menu") and (_open or _may()):
		toggle()
		get_viewport().set_input_as_handled()
