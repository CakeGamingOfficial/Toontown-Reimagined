extends CanvasLayer

## GardenDropGame. One bean falls at a time and leans toward the mouse. Three of
## a color that touch are cleared. The three ringed beans that start on the
## board are the ones that have to go. Most of what falls matches one of them.

signal finished(won: bool)

const _GUI := preload("res://scenes/toons/toon_gui.gd")
const _PANEL := preload("res://scenes/estate/garden_panel.gd")
const _DIALOG := preload("res://assets/gui/tutorial/dialog/dialog_box.png")
const _MIN_X := -0.47
const _MIN_Z := -0.1
const _CELL := 0.085
const _CELL_Z := 0.068
const _COLS := 11
const _ROWS := 11
const _FALL := 0.24
const _STEER := 1.1
const _REST := 0.3
## How often a bean comes in a color that is still needed.
const _HELP := 0.8
const _COLORS: Array[Color] = [Color(0.95, 0.2, 0.2), Color(0.25, 0.45, 1.0), Color(0.25, 0.8, 0.3)]

var _beans: Array[Dictionary] = []
var _grid: Array = []
var _aim := 0.0
var _rest := 0.6
var _next := 0
var _won := false
var _board: Control
var _frame: TextureRect
var _title: Label
var _note: Label
var _quit: TextureButton


func _ready() -> void:
	layer = 40
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	_frame = TextureRect.new()
	_frame.texture = _DIALOG
	_frame.modulate = Color(1, 1, 0.75)
	_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_frame.stretch_mode = TextureRect.STRETCH_SCALE
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_title = _label("Bean Game")
	_board = Control.new()
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_board)
	_board.draw.connect(_paint)
	_note = _label("Steer each bean with the mouse. Three of a color that touch are cleared.\nClear the three ringed beans to water your plant!")
	_quit = _PANEL.pill("Exit")
	_quit.pressed.connect(func() -> void: _exit(_won))
	add_child(_quit)
	for _col in _COLS:
		var row: Array = []
		row.resize(_ROWS)
		_grid.append(row)
	# Spread along the bottom, so each one can be reached from both sides.
	var colors := [0, 1, 2]
	colors.shuffle()
	for index in 3:
		var bean := _make(colors[index], true)
		_seat(bean, Vector2i(2 + index * 3 + randi() % 2, 0))
		_beans.append(bean)
	_next = _pick_color()
	get_viewport().size_changed.connect(_layout)
	_layout()


func _label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	if view.y < 1.0:
		return
	var px := maxi(int(round(0.024 * view.y)), 11)
	_GUI.place(_frame, view, 0.0, 0.0, 1.9, 1.86)
	_GUI.style_label(_title, Color.BLACK, int(px * 1.4), Color(0, 0, 0, 0), 0)
	_GUI.place(_title, view, 0.0, 0.79, 1.4, 0.12)
	_GUI.place(_board, view, 0.0, 0.17, 1.27, 1.08)
	_GUI.style_label(_note, Color.BLACK, px, Color(0, 0, 0, 0), 0)
	_GUI.place(_note, view, 0.0, -0.5, 1.6, 0.2)
	_GUI.place(_quit, view, 0.0, -0.72, 0.5, 0.13)
	_GUI.style_label(_quit.get_node("Caption") as Label, Color.BLACK, px, Color(0, 0, 0, 0), 0)
	_GUI.pill_fit(_quit)
	_board.queue_redraw()


## Where the mouse is asking the bean to go.
func _wanted() -> float:
	return _unproject(_board.get_local_mouse_position()).x


func _process(delta: float) -> void:
	if _won:
		return
	delta = minf(delta, 0.05)
	_aim = clampf(_wanted(), _MIN_X, _max_x())
	var falling := _falling()
	if falling.is_empty():
		_rest -= delta
		if _rest <= 0.0:
			_drop()
	else:
		falling["x"] = move_toward(float(falling["x"]), _aim, _STEER * delta)
		falling["z"] = float(falling["z"]) - _FALL * delta
		if float(falling["z"]) <= _MIN_Z or _touches(falling):
			_land(falling)
	_board.queue_redraw()


func _falling() -> Dictionary:
	for bean in _beans:
		if bool(bean["active"]):
			return bean
	return {}


func _drop() -> void:
	var bean := _make(_next, false)
	bean["x"] = _aim
	bean["z"] = _max_z()
	bean["active"] = true
	_beans.append(bean)
	_next = _pick_color()


func _pick_color() -> int:
	var needed: Array[int] = []
	for bean in _beans:
		if bool(bean["foundation"]) and not int(bean["color"]) in needed:
			needed.append(int(bean["color"]))
	if needed.is_empty() or randf() > _HELP:
		return randi() % _COLORS.size()
	return needed[randi() % needed.size()]


func _make(color: int, foundation: bool) -> Dictionary:
	return {"x": 0.0, "z": 0.0, "color": color, "active": false, "foundation": foundation, "col": -1, "row": -1}


func _touches(bean: Dictionary) -> bool:
	var at := Vector2(float(bean["x"]), float(bean["z"]))
	for other in _beans:
		if other != bean and not bool(other["active"]) and at.distance_to(Vector2(float(other["x"]), float(other["z"]))) < _CELL * 0.95:
			return true
	return false


func _land(bean: Dictionary) -> void:
	var spot := _closest_cell(float(bean["x"]), float(bean["z"]))
	_rest = _REST
	if spot.x < 0 or spot.y >= _ROWS - 1:
		# The pile has reached the top. Sweep the loose beans away and go on.
		_beans.erase(bean)
		for other: Dictionary in _beans.duplicate():
			if not bool(other["foundation"]):
				_remove(other)
		_settle()
		return
	_seat(bean, spot)
	_clear_run(spot)


func _seat(bean: Dictionary, spot: Vector2i) -> void:
	_grid[spot.x][spot.y] = bean
	bean["active"] = false
	bean["col"] = spot.x
	bean["row"] = spot.y
	var at := _cell_pos(spot.x, spot.y)
	bean["x"] = at.x
	bean["z"] = at.y


func _remove(bean: Dictionary) -> void:
	_grid[int(bean["col"])][int(bean["row"])] = null
	_beans.erase(bean)


## The nearest open cell that rests on the floor or against another bean.
func _closest_cell(x: float, z: float) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_d := INF
	for col in _COLS:
		for row in _ROWS:
			var cell := Vector2i(col, row)
			if not _cell(cell).is_empty() or (row > 0 and _around(cell).is_empty()):
				continue
			var dist := Vector2(x, z).distance_squared_to(_cell_pos(col, row))
			if dist < best_d:
				best_d = dist
				best = cell
	return best


func _around(cell: Vector2i) -> Array[Vector2i]:
	var side := 1 if cell.y % 2 == 0 else -1
	var found: Array[Vector2i] = []
	for shift: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(side, 1), Vector2i(0, -1), Vector2i(side, -1)]:
		var next := cell + shift
		if not _cell(next).is_empty():
			found.append(next)
	return found


func _cell(cell: Vector2i) -> Dictionary:
	if cell.x < 0 or cell.y < 0 or cell.x >= _COLS or cell.y >= _ROWS:
		return {}
	var value: Variant = _grid[cell.x][cell.y]
	return value if value is Dictionary else {}


func _clear_run(from: Vector2i) -> void:
	var color := int(_cell(from)["color"])
	var matched: Array[Vector2i] = []
	var pending: Array[Vector2i] = [from]
	while not pending.is_empty():
		var cell: Vector2i = pending.pop_back()
		if cell in matched or int(_cell(cell)["color"]) != color:
			continue
		matched.append(cell)
		pending.append_array(_around(cell))
	if matched.size() < 3:
		return
	for cell in matched:
		_remove(_cell(cell))
	_settle()
	for bean in _beans:
		if bool(bean["foundation"]):
			return
	_won = true
	_note.text = "Congratulations, you watered the plant!"
	(_quit.get_node("Caption") as Label).text = "Done"
	_board.queue_redraw()


## Loose beans with nothing holding them up are cleared along with the rest.
func _settle() -> void:
	var held: Array[Vector2i] = []
	var pending: Array[Vector2i] = []
	for bean in _beans:
		if not bool(bean["active"]) and (int(bean["row"]) == 0 or bool(bean["foundation"])):
			pending.append(Vector2i(int(bean["col"]), int(bean["row"])))
	while not pending.is_empty():
		var cell: Vector2i = pending.pop_back()
		if cell in held:
			continue
		held.append(cell)
		pending.append_array(_around(cell))
	for bean: Dictionary in _beans.duplicate():
		if not bool(bean["active"]) and not Vector2i(int(bean["col"]), int(bean["row"])) in held:
			_remove(bean)


func _paint() -> void:
	var area := _board.size
	_board.draw_rect(Rect2(Vector2.ZERO, area), Color(0.93, 0.95, 0.82))
	_board.draw_rect(Rect2(Vector2.ZERO, area), Color(0.45, 0.28, 0.12), false, 4.0)
	var round := _CELL * 0.48 / _wide() * area.x
	var guide := _project(_aim, 0.0).x
	if not _won:
		_board.draw_dashed_line(Vector2(guide, 4.0), Vector2(guide, area.y - 4.0), Color(0.45, 0.28, 0.12, 0.35), 2.0, 10.0)
		_bean(Vector2(area.x - round * 1.6, round * 1.6), round * 0.7, _next, false)
	for bean in _beans:
		_bean(_project(float(bean["x"]), float(bean["z"])), round, int(bean["color"]), bool(bean["foundation"]))


func _bean(at: Vector2, round: float, color: int, ringed: bool) -> void:
	var ink := _COLORS[color]
	if ringed:
		_board.draw_circle(at, round * 1.18, Color(1.0, 0.85, 0.15), true, -1.0, true)
	_board.draw_circle(at, round, ink.darkened(0.35), true, -1.0, true)
	_board.draw_circle(at, round * 0.88, ink, true, -1.0, true)
	_board.draw_circle(at - Vector2(round, round) * 0.32, round * 0.24, Color(1, 1, 1, 0.75), true, -1.0, true)


## The board shows half a bean past the outer cells, so none is cut off.
func _wide() -> float:
	return _max_x() - _MIN_X + _CELL


func _high() -> float:
	return _max_z() - _MIN_Z + _CELL


func _project(x: float, z: float) -> Vector2:
	return Vector2((x - _MIN_X + _CELL * 0.5) / _wide() * _board.size.x, (1.0 - (z - _MIN_Z + _CELL * 0.5) / _high()) * _board.size.y)


func _unproject(at: Vector2) -> Vector2:
	if _board.size.x < 1.0 or _board.size.y < 1.0:
		return Vector2.ZERO
	return Vector2(at.x / _board.size.x * _wide() + _MIN_X - _CELL * 0.5, (1.0 - at.y / _board.size.y) * _high() + _MIN_Z - _CELL * 0.5)


func _cell_pos(col: int, row: int) -> Vector2:
	return Vector2(col * _CELL + _MIN_X + (_CELL * 0.5 if row % 2 == 0 else 0.0), row * _CELL_Z + _MIN_Z)


func _max_x() -> float:
	return _MIN_X + (float(_COLS) - 0.5) * _CELL


func _max_z() -> float:
	return _MIN_Z + float(_ROWS) * _CELL_Z


func _exit(won: bool) -> void:
	finished.emit(won)
	queue_free()
