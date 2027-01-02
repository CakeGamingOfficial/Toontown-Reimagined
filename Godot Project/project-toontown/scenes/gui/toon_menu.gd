extends Control

## The Toon Menu: a few big buttons that come up beside the Laff Meter when it is clicked, or
## with the Toon Menu key. Each one opens something that can be used from anywhere.

const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _BUTTON := preload("res://scenes/friends/friend_button.gd")
const _KEYS := preload("res://scenes/shticker/keybinds.gd")
const _WIDE := 188.0
const _HIGH := 42.0
const _GAP := 6.0
## The sign that pops up over the Laff Meter while the mouse is on it.
const _TITLE := "Toon Menu"
const _ABOUT := "Groups, outfits, photos and more"
const _TITLE_PX := 21.0
const _ABOUT_PX := 13.0
const _SIGN_HIGH := 58.0
const _POINT := 11.0

## playground_toon.gd
var toon: Node
var _spot: Button
var _panel: Control
var _choices: Array[Button] = []
var _open := false
var _laid := Vector3.ZERO
var _sign: Control
var _sign_up := false
## The key that opens the menu, or "" when it has none.
var _sign_key := ""
## Where along the sign its point is, and whether it points down at the meter.
var _point_at := 0.0
var _point_down := true
var _pop: Tween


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
	_sign = Control.new()
	_sign.name = "ToonMenuSign"
	_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sign.visible = false
	_sign.draw.connect(_draw_sign)
	above.add_child(_sign)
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
	_show_sign(_spot.visible and _spot.is_hovered() and not _open, area, view, k)
	var now := Vector3(area.position.x, area.position.y, k)
	if now == _laid:
		return
	_laid = now
	_spot.position = area.position
	_spot.size = area.size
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


func _show_sign(wanted: bool, area: Rect2, view: Vector2, k: float) -> void:
	if wanted == _sign_up:
		return
	_sign_up = wanted
	if _pop != null:
		_pop.kill()
	_pop = create_tween()
	if not wanted:
		_pop.tween_property(_sign, "scale", Vector2.ZERO, 0.09)
		_pop.tween_callback(_sign.hide)
		return
	var key := _KEYS.hint("menu")
	_sign_key = "" if key == "None" else key
	var title := _wide(_TITLE, _TITLE_PX * k) + (_cap_wide(k) + 9.0 * k if _sign_key != "" else 0.0)
	_sign.size = Vector2(maxf(title, _wide(_ABOUT, _ABOUT_PX * k)) + 30.0 * k, _SIGN_HIGH * k)
	# The meter sits in a corner, so the sign slides in from the edge and only its point stays
	# over the meter. At the top of the screen it hangs under the meter.
	var gap := (_POINT + 3.0) * k
	_point_down = area.position.y - gap - _sign.size.y > 4.0
	var at := Vector2(area.get_center().x - _sign.size.x * 0.5, area.position.y - gap - _sign.size.y if _point_down else area.end.y + gap)
	_sign.position = Vector2(clampf(at.x, 6.0, maxf(view.x - _sign.size.x - 6.0, 6.0)), at.y)
	_point_at = clampf(area.get_center().x - _sign.position.x, 26.0 * k, _sign.size.x - 26.0 * k)
	_sign.pivot_offset = Vector2(_point_at, _sign.size.y if _point_down else 0.0)
	_sign.set_meta("k", k)
	_sign.scale = Vector2.ONE * 0.3
	_sign.show()
	_sign.queue_redraw()
	_pop.tween_property(_sign, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _wide(words: String, px: float) -> float:
	return ToonGui.font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px)).x


func _cap_wide(k: float) -> float:
	return maxf(_wide(_sign_key, 14.0 * k) + 14.0 * k, 23.0 * k)


func _draw_sign() -> void:
	var k := float(_sign.get_meta("k", 1.0))
	var all := Rect2(Vector2.ZERO, _sign.size)
	var rim := _LOOK.BLUE.darkened(0.3)
	var shade := Color(0.0, 0.0, 0.0, 0.25)
	var from := all.size.y - 4.0 * k if _point_down else 4.0 * k
	var tip := all.size.y + _POINT * k if _point_down else -_POINT * k
	_LOOK.ART.blob(_sign, Rect2(Vector2(2.0, 4.0) * k, all.size), 17.0 * k, shade, shade)
	_sign.draw_colored_polygon(PackedVector2Array([Vector2(_point_at - 13.0 * k, from), Vector2(_point_at + 13.0 * k, from), Vector2(_point_at, tip)]), rim)
	_LOOK.ART.blob(_sign, all, 17.0 * k, rim, rim)
	_LOOK.ART.blob(_sign, all.grow(-3.0 * k), 14.0 * k, Color(1.0, 0.98, 0.91), Color(0.98, 0.93, 0.8))
	# The title with its key beside it, and the two together in the middle.
	var words := _wide(_TITLE, _TITLE_PX * k)
	var cap := _cap_wide(k) if _sign_key != "" else 0.0
	var x := (all.size.x - words - (cap + 9.0 * k if cap > 0.0 else 0.0)) * 0.5
	_LOOK.ART.write(_sign, _TITLE, Vector2(x, 20.0 * k), int(_TITLE_PX * k), all.size.x, Color.WHITE, rim, int(7.0 * k), 0.0)
	if cap > 0.0:
		var key := Rect2(x + words + 9.0 * k, 9.0 * k, cap, 22.0 * k)
		_LOOK.ART.blob(_sign, Rect2(key.position + Vector2(0.0, 2.5 * k), key.size), 6.0 * k, _LOOK.ART.INK, _LOOK.ART.INK)
		_LOOK.ART.blob(_sign, key, 6.0 * k, _LOOK.ART.INK, _LOOK.ART.INK)
		_LOOK.ART.blob(_sign, key.grow(-1.5 * k), 5.0 * k, Color.WHITE, Color(0.87, 0.89, 0.96))
		_LOOK.ART.write(_sign, _sign_key, key.get_center(), int(14.0 * k), cap - 6.0 * k, _LOOK.ART.INK)
	_LOOK.ART.write(_sign, _ABOUT, Vector2(all.size.x * 0.5, 42.0 * k), int(_ABOUT_PX * k), all.size.x - 20.0 * k, _LOOK.ART.INK)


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
