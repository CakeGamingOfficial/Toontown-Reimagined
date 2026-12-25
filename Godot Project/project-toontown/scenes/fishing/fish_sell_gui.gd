extends Control

## FishSellGUI. The cream dialog lists the bucket, the first fish opens in the
## side panel, and Sell All is FishGuiOk. The fisherman's AI closes it after
## 30 seconds.

signal finished(reason: String)

const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _TANK := preload("res://scenes/fishing/fish_tank.gd")
const _PHOTO := preload("res://scenes/fishing/fish_photo.gd")
const _DIALOG := preload("res://assets/gui/tutorial/dialog/dialog_box.png")
const _BUCKET := preload("res://assets/gui/shticker/fishing/bucket.png")
const _OK_UP := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_UP.png")
const _OK_DOWN := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_DN.png")
const _OK_HOVER := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_Rllvr.png")
const _CLOSE_UP := preload("res://assets/toons/gui/CloseBtn_UP.png")
const _CLOSE_DOWN := preload("res://assets/toons/gui/CloseBtn_DN.png")
const _CLOSE_HOVER := preload("res://assets/toons/gui/CloseBtn_Rllvr.png")
const _SCROLL_UP := preload("res://assets/gui/friends/FndsLst_ScrollUp.png")
const _SCROLL_PRESSED := preload("res://assets/gui/friends/FndsLst_ScrollDN.png")
const _SCROLL_HOVER := preload("res://assets/gui/friends/FndsLst_ScrollUp_Rllvr.png")
const _CREAM := Color(1, 1, 0.75, 1)
const _INK := Color(0, 0, 0, 1)
const _HOVER := Color(0.5, 0.9, 1, 1)
const _PRESSED := Color(1, 1, 0, 1)
## A light band behind the fish shown in the side panel. Yellow words cannot be
## read on the cream frame.
const _BAND := Color(1.0, 0.85, 0.3, 0.75)
## FishPicker sits at (-0.59, 0.03) in the dialog, at 0.93.
const _PICKER_AT := Vector2(-0.59, 0.03)
const _PICKER := 0.93
## FishPanel is at (1.05, 0.1) in the picker, at 0.9.
const _PANEL_AT := Vector2(0.3865, 0.123)
const _PANEL := 0.837
## The dialog card with its border and shadow, for a scale of 1. ToonGui.place
## needs the whole card, or the inside of it comes out too small.
const _CARD_SIZE := Vector2(1.1122, 1.1861)
const _CARD_MIDDLE := Vector2(-0.02113, -0.03873)
const _VISIBLE := 10
const _SECONDS := 30.0

var toon_name := "Toon"
var _rows: Array = []
var _first := 0
var _picked := 0
var _left := _SECONDS
var _closed := false
var _title: Label
var _names: Array[Button] = []
var _up: TextureButton
var _down: TextureButton
var _info: Label
var _panel: Control
var _panel_name: Label
var _panel_weight: Label
var _panel_value: Label
var _panel_close: TextureButton
var _photo: SubViewportContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 40
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_rows = _TANK.fish()
	_build()
	var view := get_viewport()
	if not view.size_changed.is_connected(_layout):
		view.size_changed.connect(_layout)
	_layout()
	_show_picked()
	_fill()


func _process(delta: float) -> void:
	if _closed:
		return
	_left -= delta
	if _left <= 0.0:
		_finish("timeout")


func _build() -> void:
	var root := Control.new()
	root.name = "Sheet"
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var frame := TextureRect.new()
	frame.name = "Dialog"
	frame.texture = _DIALOG
	frame.modulate = _CREAM
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(frame)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_title)
	var bucket := TextureRect.new()
	bucket.name = "Bucket"
	bucket.texture = _BUCKET
	bucket.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bucket.stretch_mode = TextureRect.STRETCH_SCALE
	bucket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bucket)
	# The names are listed in a frame on the front of the bucket.
	var list := Panel.new()
	list.name = "List"
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color(1.0, 0.98, 0.84)
	paper.border_color = Color(0.45, 0.33, 0.2)
	paper.set_border_width_all(2)
	list.add_theme_stylebox_override("panel", paper)
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(list)
	for _index in _VISIBLE:
		var row := Button.new()
		row.focus_mode = Control.FOCUS_NONE
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.clip_text = true
		var empty := StyleBoxEmpty.new()
		row.add_theme_stylebox_override("normal", empty)
		row.add_theme_stylebox_override("hover", empty)
		row.add_theme_stylebox_override("pressed", empty)
		row.add_theme_stylebox_override("focus", empty)
		row.pressed.connect(_pick.bind(_names.size()))
		row.mouse_entered.connect(_tint.bind(row, true))
		row.mouse_exited.connect(_tint.bind(row, false))
		root.add_child(row)
		_names.append(row)
	_up = _arrow(false)
	_down = _arrow(true)
	root.add_child(_up)
	root.add_child(_down)
	_info = Label.new()
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_info)
	_panel = _detail(root)
	_text_button(root, "Cancel", _CLOSE_UP, _CLOSE_DOWN, _CLOSE_HOVER, "cancel")
	_text_button(root, "Sell All", _OK_UP, _OK_DOWN, _OK_HOVER, "sold")


func _detail(root: Control) -> Control:
	var panel := Control.new()
	panel.name = "FishPanel"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)
	var card := TextureRect.new()
	card.texture = _DIALOG
	card.modulate = _CREAM
	card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.stretch_mode = TextureRect.STRETCH_SCALE
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(card)
	_photo = _PHOTO.new() as SubViewportContainer
	_photo.name = "FishPhoto"
	panel.add_child(_photo)
	_panel_name = _panel_label(panel)
	_panel_weight = _panel_label(panel)
	_panel_value = _panel_label(panel)
	var close := TextureButton.new()
	close.texture_normal = _CLOSE_UP
	close.texture_pressed = _CLOSE_DOWN
	close.texture_hover = _CLOSE_HOVER
	close.ignore_texture_size = true
	close.stretch_mode = TextureButton.STRETCH_SCALE
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(_hide_panel)
	ToonGui.button_sounds(close)
	panel.add_child(close)
	_panel_close = close
	return panel


func _panel_label(panel: Control) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	return label


func _arrow(down: bool) -> TextureButton:
	var button := TextureButton.new()
	button.texture_normal = _SCROLL_UP
	button.texture_hover = _SCROLL_HOVER
	button.texture_pressed = _SCROLL_PRESSED
	button.flip_v = down
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(_scroll.bind(1 if down else -1))
	ToonGui.button_sounds(button)
	return button


func _text_button(root: Control, caption: String, up: Texture2D, down: Texture2D, hover: Texture2D, reason: String) -> void:
	var button := TextureButton.new()
	button.name = caption
	button.texture_normal = up
	button.texture_pressed = down
	button.texture_hover = hover
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(_finish.bind(reason))
	ToonGui.button_sounds(button)
	root.add_child(button)
	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(label)
	label.set_meta("for", caption)


func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	if view.y < 1.0:
		return
	var unit := view.y * 0.5
	var scale_to := Vector2(2.0, 1.5)
	var card := _CARD_SIZE * scale_to
	var middle := _CARD_MIDDLE * scale_to
	var low := middle - card * 0.5
	var high := middle + card * 0.5
	_UI.grow_screen(self, view, _UI.aspect_area(view, low.x, low.y, high.x, high.y))
	var root := get_node("Sheet") as Control
	ToonGui.place(root.get_node("Dialog"), view, middle.x, middle.y, card.x, card.y)
	_title.text = "Hi, %s! You have %d fish in your bucket worth a total of %d jellybeans. Do you want to sell them all?" % [toon_name, _rows.size(), _TANK.value()]
	ToonGui.style_label(_title, _INK, _px(0.06, unit), Color(0, 0, 0, 0), 0)
	ToonGui.place(_title, view, 0.0, 0.61, 1.85, 0.2)
	# The picture is the bucket and the sign under it, squeezed into a square.
	_put(root.get_node("Bucket"), view, Vector2(0.1692, -0.1139), Vector2(1.0731, 1.4919))
	_put(root.get_node("List"), view, Vector2(0.168, -0.192), Vector2(0.476, 0.513))
	var row_h := 0.0478
	for index in _names.size():
		_put(_names[index], view, Vector2(0.168, 0.034 - float(index) * row_h), Vector2(0.45, row_h))
		_names[index].add_theme_font_override("font", ToonGui.font())
	_put(_up, view, Vector2(0.16, 0.09), Vector2(0.2792, 0.0458) * 1.6)
	_put(_down, view, Vector2(0.16, -0.475), Vector2(0.2792, 0.0458) * 1.6)
	_info.text = "Bucket: %d / %d\nValue: %d jellybeans" % [_rows.size(), _TANK.max_count(), _TANK.value()]
	ToonGui.style_label(_info, _INK, _px(0.055 * _PICKER, unit), Color(0, 0, 0, 0), 0)
	_put(_info, view, Vector2(0.186, -0.684), Vector2(0.62, 0.22))
	_place_panel(view)
	ToonGui.place(root.get_node("Cancel"), view, 0.3, -0.58, 0.1125, 0.1125)
	ToonGui.place(root.get_node("Sell All"), view, 0.6, -0.58, 0.1125, 0.1125)
	for child in root.get_children():
		if child is Label and child.has_meta("for"):
			var x := 0.3 if String(child.get_meta("for")) == "Cancel" else 0.6
			ToonGui.style_label(child, _INK, _px(0.06, unit), Color(0, 0, 0, 0), 0)
			ToonGui.place(child, view, x, -0.665, 0.29, 0.08)
	_fill()


func _px(text_scale: float, unit: float) -> int:
	return maxi(int(round(text_scale * unit)), 10)


## A box in FishPicker's own units.
func _put(control: Control, view: Vector2, at: Vector2, box: Vector2) -> void:
	var spot := _PICKER_AT + at * _PICKER
	ToonGui.place(control, view, spot.x, spot.y, box.x * _PICKER, box.y * _PICKER)


## FishPanel: the name, the fish swimming, then its weight and value.
func _place_panel(view: Vector2) -> void:
	var unit := view.y * 0.5
	var scale_to := Vector2(0.65, 0.85) * _PANEL
	var middle := _PANEL_AT + _CARD_MIDDLE * scale_to
	var card := _CARD_SIZE * scale_to
	ToonGui.place(_panel, view, middle.x, middle.y, card.x, card.y)
	_put_panel(_photo, view, Vector2(0.0, 0.0075), Vector2(0.6, 0.485))
	for row: Array in [[_panel_name, 0.37, 0.06], [_panel_weight, -0.265, 0.05], [_panel_value, -0.335, 0.05]]:
		var label := row[0] as Label
		var tall := float(row[2])
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		ToonGui.style_label(label, _INK, _fit(label.text, _px(tall * _PANEL, unit), 0.6 * _PANEL * unit), Color(0, 0, 0, 0), 0)
		_put_panel(label, view, Vector2(0.0, float(row[1])), Vector2(0.62, tall * 1.5))
	_put_panel(_panel_close, view, Vector2(0.275, -0.375), Vector2(0.0675, 0.0675) * 1.3)


## A box in FishPanel's own units, inside the panel.
func _put_panel(control: Control, view: Vector2, at: Vector2, box: Vector2) -> void:
	var spot := _PANEL_AT + at * _PANEL
	ToonGui.place(control, view, spot.x, spot.y, box.x * _PANEL, box.y * _PANEL)
	control.position -= _panel.position


## The largest size, up to `px`, that keeps the words on one line in `room` pixels.
func _fit(words: String, px: int, room: float) -> int:
	var wide := ToonGui.font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return px if wide <= room else maxi(int(float(px) * room / wide), 8)


func _fill() -> void:
	var last := maxi(_rows.size() - _VISIBLE, 0)
	_first = clampi(_first, 0, last)
	for index in _names.size():
		var row := _names[index]
		var source := _first + index
		row.visible = source < _rows.size()
		if source < _rows.size():
			row.text = String((_rows[source] as Dictionary).get("name", ""))
			var px := _px(0.0365, get_viewport().get_visible_rect().size.y * 0.5)
			row.add_theme_font_size_override("font_size", _fit(row.text, px, row.size.x - 2.0))
		_tint(row, false)
	var idle := Color(0.7, 0.7, 0.7, 0.75)
	_up.modulate = idle if _first == 0 else Color.WHITE
	_up.disabled = _first == 0
	_down.modulate = idle if _first >= last else Color.WHITE
	_down.disabled = _first >= last


func _scroll(step: int) -> void:
	_first += step
	_fill()


func _pick(shown: int) -> void:
	var source := _first + shown
	if source < 0 or source >= _rows.size():
		return
	_picked = source
	_panel.visible = true
	_show_picked()
	_fill()


func _tint(row: Button, over: bool) -> void:
	var shown := _names.find(row)
	var source := _first + shown
	var chosen := source == _picked and source < _rows.size() and _panel.visible
	var band: StyleBox = StyleBoxEmpty.new()
	if chosen:
		var flat := StyleBoxFlat.new()
		flat.bg_color = _BAND
		band = flat
	for state: String in ["normal", "hover", "pressed"]:
		row.add_theme_stylebox_override(state, band)
	row.add_theme_color_override("font_color", _HOVER if over and not chosen else _INK)
	row.add_theme_color_override("font_hover_color", _INK if chosen else _HOVER)
	row.add_theme_color_override("font_pressed_color", _INK if chosen else _PRESSED)


func _hide_panel() -> void:
	_panel.visible = false
	_fill()


func _show_picked() -> void:
	if _rows.is_empty() or _picked < 0 or _picked >= _rows.size():
		_panel.visible = false
		return
	var row: Dictionary = _rows[_picked]
	_panel.visible = true
	_panel_name.text = String(row.get("name", ""))
	_panel_weight.text = _TANK.weight_line(int(row.get("weight", 0)))
	_panel_value.text = _TANK.value_line(int(row.get("value", 0)))
	_place_panel(get_viewport().get_visible_rect().size)
	_photo.call("show_genus", int(row.get("genus", 0)))


func _finish(reason: String) -> void:
	if _closed:
		return
	_closed = true
	finished.emit(reason)
	queue_free()
