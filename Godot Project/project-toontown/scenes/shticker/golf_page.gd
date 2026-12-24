extends Control

## GolfPage. Records lists the best score on each course and hole. Trophies
## lists the thirty GolfGlobals trophies and the three cups. A blank score
## is N/A, and a trophy that is not earned yet is ???.

const _RECORDS := preload("res://scenes/golf/golf_records.gd")
const _RULES := preload("res://scenes/golf/minigolf_rules.gd")
const _TAB := preload("res://assets/gui/shticker/fishing/page_tab.png")
const _SCROLL_UP := preload("res://assets/gui/friends/FndsLst_ScrollUp.png")
const _SCROLL_DOWN := preload("res://assets/gui/friends/FndsLst_ScrollDN.png")
const _SCROLL_HOVER := preload("res://assets/gui/friends/FndsLst_ScrollUp_Rllvr.png")

const _TITLES: PackedStringArray = ["Golfing Records", "Golfing Trophies"]
const _TAB_TEXT: PackedStringArray = ["Records", "Trophies"]
const _BROWN := Color(0.2, 0.1, 0.0)
const _COURSE := Color(0.85, 0.64, 0.13)
const _HOLE := Color(0.95, 0.95, 0.0)
const _SELECTED := Color(1.0, 0.98, 0.15)
const _METAL: Array[Color] = [
	Color(0.72, 0.45, 0.2),
	Color(0.78, 0.78, 0.82),
	Color(0.85, 0.64, 0.13),
]
const _VISIBLE := 12

var _mode := 0
var _scroll := 0
var _title: Label
var _detail: Label
var _tabs: Array[TextureButton] = []
var _tab_names: Array[Label] = []
var _rows: Array[Label] = []
var _scores: Array[Label] = []
var _trophies: Array[Button] = []
var _cups: Array[Button] = []
var _up: TextureButton
var _down: TextureButton


func _ready() -> void:
	name = "Golf"
	mouse_filter = MOUSE_FILTER_IGNORE
	_title = Label.new()
	_title.name = "Title"
	_title.text = _TITLES[0]
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_title)
	for index in _TAB_TEXT.size():
		var tab := TextureButton.new()
		tab.texture_normal = _TAB
		tab.ignore_texture_size = true
		tab.stretch_mode = TextureButton.STRETCH_SCALE
		tab.focus_mode = FOCUS_NONE
		tab.pressed.connect(_set_mode.bind(index))
		add_child(tab)
		_tabs.append(tab)
		var caption := Label.new()
		caption.text = _TAB_TEXT[index]
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caption.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(caption)
		_tab_names.append(caption)
	for index in _VISIBLE:
		var name_label := _line(HORIZONTAL_ALIGNMENT_LEFT)
		var score_label := _line(HORIZONTAL_ALIGNMENT_RIGHT)
		_rows.append(name_label)
		_scores.append(score_label)
	_up = _arrow(true)
	_down = _arrow(false)
	for index in 30:
		var button := _chip(index)
		_trophies.append(button)
	for index in 3:
		var cup := _chip(30 + index)
		_cups.append(cup)
	_detail = _line(HORIZONTAL_ALIGNMENT_CENTER)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_set_mode(0)


func layout(page_size: Vector2) -> void:
	var body_px := maxi(int(page_size.y * 0.034), 12)
	var tab_top := page_size.y * 0.1
	var tab_size := Vector2(page_size.x * 0.28, page_size.y * 0.075)
	for index in _tabs.size():
		var origin := Vector2(page_size.x * (0.08 + float(index) * 0.36), tab_top)
		_tabs[index].position = origin
		_tabs[index].size = tab_size
		_tab_names[index].position = origin
		_tab_names[index].size = tab_size
		ToonGui.style_label(_tab_names[index], _BROWN, body_px, Color(0, 0, 0, 0), 0)
	var top := tab_top + tab_size.y + page_size.y * 0.03
	var row_h := page_size.y * 0.055
	for index in _rows.size():
		var y := top + row_h * float(index)
		_rows[index].position = Vector2(page_size.x * 0.06, y)
		_rows[index].size = Vector2(page_size.x * 0.68, row_h)
		_scores[index].position = Vector2(page_size.x * 0.7, y)
		_scores[index].size = Vector2(page_size.x * 0.18, row_h)
		ToonGui.style_label(_rows[index], _HOLE, body_px, Color(0, 0, 0, 1), 1)
		ToonGui.style_label(_scores[index], Color(0, 0, 0), body_px, Color(0, 0, 0, 0), 0)
	var arrow := Vector2(page_size.x * 0.06, page_size.y * 0.06)
	_up.position = Vector2(page_size.x * 0.9, top)
	_down.position = Vector2(page_size.x * 0.9, top + row_h * float(_VISIBLE - 1))
	_up.size = arrow
	_down.size = arrow
	var cell := Vector2(page_size.x * 0.16, page_size.y * 0.09)
	for index in _trophies.size():
		var column := index % 5
		var row := int(float(index) / 5.0)
		var button := _trophies[index]
		button.position = Vector2(page_size.x * (0.06 + float(column) * 0.18), top + float(row) * cell.y)
		button.size = cell * Vector2(0.95, 0.85)
	for index in _cups.size():
		var button := _cups[index]
		button.position = Vector2(page_size.x * (0.17 + float(index) * 0.24), top + cell.y * 6.15)
		button.size = cell * Vector2(1.2, 1.35)
	_detail.position = Vector2(page_size.x * 0.06, page_size.y * 0.9)
	_detail.size = Vector2(page_size.x * 0.88, page_size.y * 0.08)
	ToonGui.style_label(_detail, Color(0, 0, 0.7), body_px, Color(0, 0, 0, 0), 0)
	_fill()


func refresh() -> void:
	_fill()


func _set_mode(mode: int) -> void:
	_mode = mode
	_title.text = _TITLES[mode]
	_scroll = 0
	_detail.text = ""
	for index in _tabs.size():
		_tabs[index].modulate = _SELECTED if index == mode else Color.WHITE
	var records := mode == 0
	for label in _rows:
		label.visible = records
	for label in _scores:
		label.visible = records
	_up.visible = records
	_down.visible = records
	for button in _trophies:
		button.visible = not records
	for button in _cups:
		button.visible = not records
	_fill()


func _fill() -> void:
	if _mode == 0:
		_fill_records()
	else:
		_fill_trophies()


func _fill_records() -> void:
	var courses := _RECORDS.course_best()
	var holes := _RECORDS.hole_best()
	var total := _RULES.COURSE_TITLES.size() + _RULES.HOLE_TITLES.size()
	_scroll = clampi(_scroll, 0, maxi(total - _VISIBLE, 0))
	for index in _VISIBLE:
		var which := _scroll + index
		if which >= total:
			_rows[index].text = ""
			_scores[index].text = ""
			continue
		if which < _RULES.COURSE_TITLES.size():
			_rows[index].text = _RULES.COURSE_TITLES[which]
			_rows[index].add_theme_color_override("font_color", _COURSE)
			_scores[index].text = str(courses[which]) if courses[which] != 0 else "N/A"
		else:
			var hole := which - _RULES.COURSE_TITLES.size()
			_rows[index].text = _RULES.HOLE_TITLES[hole]
			_rows[index].add_theme_color_override("font_color", _HOLE)
			_scores[index].text = str(holes[hole]) if holes[hole] != 0 else "N/A"


func _fill_trophies() -> void:
	var won := _RECORDS.trophies()
	for index in _trophies.size():
		var button := _trophies[index]
		var earned := index < won.size() and won[index] == 1
		button.set_meta("won", earned)
		button.queue_redraw()
	var owned := _RECORDS.cups()
	for index in _cups.size():
		var earned := index < owned.size() and owned[index] == 1
		_cups[index].set_meta("won", earned)
		_cups[index].queue_redraw()


func _show_trophy(index: int) -> void:
	var won := _RECORDS.trophies()
	if index < won.size() and won[index] == 1:
		_detail.text = _RECORDS.trophy_text(index)
	else:
		_detail.text = "???"


func _show_cup(index: int) -> void:
	var owned := _RECORDS.cups()
	var names: PackedStringArray = ["Bronze Cup", "Silver Cup", "Gold Cup"]
	if index < owned.size() and owned[index] == 1:
		_detail.text = names[index]
	else:
		_detail.text = "???"


func _scroll_by(step: int) -> void:
	_scroll += step
	_fill_records()


func _line(align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _chip(index: int) -> Button:
	var button := Button.new()
	button.focus_mode = FOCUS_NONE
	button.flat = true
	for part in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		button.add_theme_stylebox_override(part, StyleBoxEmpty.new())
	button.pressed.connect(_pick_chip.bind(index))
	button.mouse_entered.connect(_pick_chip.bind(index))
	button.draw.connect(_draw_prize.bind(button, index))
	add_child(button)
	return button


## The thirty trophies are a golf ball on a stand, and the three prizes are big
## cups. One that is not won yet is a faint shape.
func _draw_prize(button: Button, index: int) -> void:
	var side := minf(button.size.x, button.size.y)
	if side < 4.0:
		return
	var won := bool(button.get_meta("won", false))
	var metal: Color = _METAL[index % 3] if won else Color(0.35, 0.28, 0.2, 0.22)
	var dark := metal.darkened(0.3) if won else metal
	var corner := (button.size - Vector2(side, side)) * 0.5
	var at := func(x: float, y: float) -> Vector2: return corner + Vector2(x, y) * side
	if index < 30:
		button.draw_colored_polygon(PackedVector2Array([at.call(0.42, 0.52), at.call(0.58, 0.52), at.call(0.62, 0.78), at.call(0.38, 0.78)]), dark)
		button.draw_colored_polygon(PackedVector2Array([at.call(0.26, 0.78), at.call(0.74, 0.78), at.call(0.8, 0.98), at.call(0.2, 0.98)]), metal)
		button.draw_circle(at.call(0.5, 0.3), side * 0.28, metal, true, -1.0, true)
		if won:
			button.draw_circle(at.call(0.5, 0.3), side * 0.23, Color(1, 1, 1), true, -1.0, true)
			for spot in [Vector2(0.42, 0.22), Vector2(0.54, 0.19), Vector2(0.62, 0.29), Vector2(0.48, 0.32), Vector2(0.38, 0.35), Vector2(0.56, 0.41)]:
				button.draw_circle(at.call(spot.x, spot.y), side * 0.025, Color(0.75, 0.77, 0.82), true, -1.0, true)
		return
	if won:
		button.draw_arc(at.call(0.19, 0.27), side * 0.13, 0.0, TAU, 28, dark, side * 0.055, true)
		button.draw_arc(at.call(0.81, 0.27), side * 0.13, 0.0, TAU, 28, dark, side * 0.055, true)
	var bowl := PackedVector2Array([at.call(0.2, 0.06), at.call(0.8, 0.06)])
	for step in 9:
		var turn := float(step) / 8.0
		bowl.append(at.call(0.5 + 0.28 * cos(turn * PI), 0.32 + 0.26 * sin(turn * PI)))
	button.draw_colored_polygon(bowl, metal)
	button.draw_colored_polygon(PackedVector2Array([at.call(0.45, 0.57), at.call(0.55, 0.57), at.call(0.6, 0.82), at.call(0.4, 0.82)]), dark)
	button.draw_colored_polygon(PackedVector2Array([at.call(0.3, 0.82), at.call(0.7, 0.82), at.call(0.76, 1.0), at.call(0.24, 1.0)]), metal)
	if won:
		button.draw_colored_polygon(PackedVector2Array([at.call(0.2, 0.06), at.call(0.8, 0.06), at.call(0.79, 0.12), at.call(0.21, 0.12)]), metal.lightened(0.45))


func _pick_chip(index: int) -> void:
	if index < 30:
		_show_trophy(index)
	else:
		_show_cup(index - 30)


func _arrow(up: bool) -> TextureButton:
	var button := TextureButton.new()
	button.texture_normal = _SCROLL_UP if up else _SCROLL_DOWN
	button.texture_hover = _SCROLL_HOVER
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.flip_v = not up
	button.focus_mode = FOCUS_NONE
	button.pressed.connect(_scroll_by.bind(-1 if up else 1))
	add_child(button)
	return button
