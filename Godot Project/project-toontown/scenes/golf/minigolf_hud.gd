extends CanvasLayer

## Everything flat on the MiniGolf screen: GolfScoreBoard with its button, the
## power bar, the instructions, the alarm clock, the other golfers' heads, the
## name of the hole, and the big red words when a hole is over.

signal quit_pressed

const _REWARDS := preload("res://scenes/golf/minigolf_rewards.gd")
const _FACES := preload("res://scenes/friends/friend_faces.gd")
const _DIALOG := preload("res://assets/gui/tutorial/dialog/dialog_box.png")
const _PANEL := preload("res://assets/gui/golf/headPanel.png")
const _CARD_UP := preload("res://assets/gui/golf/score_card_icon.png")
const _CARD_OVER := preload("res://assets/gui/golf/score_card_icon_rollover.png")
const _CLOSE_UP := preload("res://assets/toons/gui/CloseBtn_UP.png")
const _CLOSE_DOWN := preload("res://assets/toons/gui/CloseBtn_DN.png")
const _CLOSE_OVER := preload("res://assets/toons/gui/CloseBtn_Rllvr.png")
const _CLOCK := preload("res://assets/gui/purchase/alarm_clock.png")
const _TEE_HELP := "Press Left or Right to change tee spot.\nPress Control to select."
const _AIM_HELP := "Press Left or Right to aim.\nPress and hold Control to swing."
const _WARNING := "Warning: You must press Control on your next swing."
const _REMINDER := "Hold Down Control Longer to\nHit the Ball Further"
## GolfScoreBoard hides itself this long after a shot.
const _BOARD_TIME := 3.0
const _WARNING_TIME := 10.0
const _WORDS_IN := 0.5
const _WORDS_HOLD := 2.0
## Where the score board sits, and the lines on it.
const _BOARD_Z := 0.375
const _LEFT := -0.465
const _TOP := 0.17
const _COLUMN := 0.125
const _ROW := 0.13
const _GRAY := Color(0.7, 0.7, 0.7)
const _RED := Color(1.0, 0.0, 0.0)
const _NO_LINE := Color(0.0, 0.0, 0.0, 0.0)

var rewards: _REWARDS

var _faces: _FACES
var _gui: Control
var _board: Control
var _dialog: TextureRect
var _title_bar: TextureRect
var _highlight: TextureRect
var _lines: Control
var _title: Label
var _icon: TextureButton
var _close: TextureButton
var _exit: TextureButton
var _exit_words: Label
var _help: Label
var _power: ColorRect
var _fill: ColorRect
var _power_words: Label
var _clock: TextureRect
var _clock_words: Label
var _hole_words: Label
var _result: Label
var _warning: Label
var _reminder: Label
var _cells: Array[Label] = []
var _heads: Array[Control] = []
var _board_on := false
var _board_left := 0.0
var _result_age := -1.0
var _warning_age := -1.0
var _view := Vector2.ZERO


func _ready() -> void:
	layer = 20
	_faces = _FACES.new()
	add_child(_faces)
	_gui = Control.new()
	_gui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gui.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_gui)
	_help = _label(_gui)
	_power = _bar(Color(0.5, 0.5, 0.5, 0.5))
	_fill = _bar(Color(1.0, 0.0, 0.0))
	_power_words = _label(_gui)
	_clock = _picture(_gui, _CLOCK)
	_clock_words = _label(_gui)
	_hole_words = _label(_gui)
	_reminder = _label(_gui)
	_reminder.text = _REMINDER
	_icon = _button(_gui, _CARD_UP, _CARD_OVER, _CARD_OVER)
	_icon.pressed.connect(show_board)
	_board = Control.new()
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gui.add_child(_board)
	_dialog = _picture(_board, _DIALOG)
	_dialog.modulate = Color(1.0, 1.0, 0.75)
	_dialog.mouse_filter = Control.MOUSE_FILTER_STOP
	_title_bar = _picture(_board, _PANEL)
	_title_bar.modulate = Color(0.7, 0.7, 0.7, 0.3)
	_highlight = _picture(_board, _PANEL)
	_lines = Control.new()
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lines.draw.connect(_draw_lines)
	_board.add_child(_lines)
	_title = _label(_board)
	_close = _button(_board, _CLOSE_UP, _CLOSE_DOWN, _CLOSE_OVER)
	_close.pressed.connect(hide_board)
	_exit = _button(_board, _CLOSE_UP, _CLOSE_DOWN, _CLOSE_OVER)
	_exit.pressed.connect(func() -> void: quit_pressed.emit())
	_exit_words = _label(_board)
	_exit_words.text = "Exit Course"
	_result = _label(_gui)
	_warning = _label(_gui)
	_warning.text = _WARNING
	_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for item: Control in [_hole_words, _reminder, _result, _warning, _board, _exit, _exit_words]:
		item.visible = false


## Called every frame. mine is true on this golfer's own turn, and power is
## the bar from 0 to 100, or -1 while they are not holding anything.
func show_game(game: Dictionary, slot: int, mine: bool, power: int, time_left: float, delta: float) -> void:
	_view = get_viewport().get_visible_rect().size
	_board.position = Vector2.ZERO
	_board.size = _view
	var phase := String(game["phase"])
	var final := phase == "card"
	if _board_left > 0.0 and not final:
		_board_left -= delta
		if _board_left <= 0.0:
			_board_on = false
	_board.visible = _board_on or final
	_icon.visible = not _board.visible and phase != "fly" and phase != "load"
	_close.visible = not final
	_exit.visible = final
	_exit_words.visible = final
	if _board.visible:
		_fill_board(game, final)
	else:
		ToonGui.place(_icon, _view, 1.2, -0.85, 0.2, 0.2)
	_show_turn(phase, mine, power, time_left)
	_show_heads(game, slot, not final)
	_hole_words.visible = phase == "fly"
	if _hole_words.visible:
		var hole_id := int(game["hole"])
		_write(_hole_words, "%s :\n%s\nPar : %d" % [MiniGolfRules.course_title(int(game["course"])), MiniGolfRules.hole_title(hole_id), int(MiniGolfRules.hole(hole_id)["par"])], 0.0, 0.74, 2.4, 0.12, Color(1.0, 0.8, 0.4), true)
	if _reminder.visible:
		_write(_reminder, _REMINDER, 0.0, 0.74, 2.4, 0.12, Color(1.0, 1.0, 0.0))
		_shade(_reminder)
	_animate_words(delta)


func show_board() -> void:
	_board_on = true
	_board_left = 0.0


func hide_board() -> void:
	_board_on = false
	_board_left = 0.0


func flash_board() -> void:
	_board_on = true
	_board_left = _BOARD_TIME


func remind(on: bool) -> void:
	_reminder.visible = on


func warn() -> void:
	_warning_age = 0.0


func show_result(words: String) -> void:
	_result.text = words
	_result_age = 0.0


func show_rewards(game: Dictionary, slot: int, prize: Dictionary) -> void:
	rewards = _REWARDS.new()
	rewards.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gui.add_child(rewards)
	get_viewport().size_changed.connect(rewards.layout)
	rewards.start(game, slot, prize)


func _animate_words(delta: float) -> void:
	_result.visible = _result_age >= 0.0
	if _result.visible:
		_result_age += delta
		var size := 0.3
		var shown := 1.0
		var leaving := (_result_age - _WORDS_IN - _WORDS_HOLD) / _WORDS_IN
		if _result_age < _WORDS_IN:
			shown = _result_age / _WORDS_IN
			size *= shown
		elif leaving > 0.0:
			var along := minf(leaving, 1.0)
			size = lerpf(0.3, 1.0, along)
			shown = 1.0 - along * along
			if leaving >= 1.0:
				_result_age = -1.0
		_write(_result, _result.text, 0.0, 0.0, 3.4, 0.3, Color(1.0, 0.1, 0.1), true)
		_result.scale = Vector2.ONE * maxf(size / 0.3, 0.01)
		_result.modulate.a = shown
	_warning.visible = _warning_age >= 0.0
	if _warning.visible:
		_warning_age += delta
		var along := _warning_age / _WARNING_TIME
		_write(_warning, _WARNING, 0.0, 0.0, 2.2, 0.12, Color(1.0, 0.1, 0.1), true)
		ToonGui.place(_warning, _view, 0.0, 0.0, 2.2, 0.5)
		_warning.modulate.a = maxf(1.0 - along * along, 0.0)
		if along >= 1.0:
			_warning_age = -1.0


func _show_turn(phase: String, mine: bool, power: int, time_left: float) -> void:
	var tee := mine and phase == "tee"
	var aim := mine and phase == "aim"
	_help.visible = tee or aim
	if _help.visible:
		_write(_help, _TEE_HELP if tee else _AIM_HELP, 0.0, -0.85, 2.4, 0.1, Color.WHITE)
		_shade(_help)
	for item: CanvasItem in [_power, _fill, _power_words]:
		item.visible = aim
	if aim:
		ToonGui.place(_power, _view, 0.0, -0.65, 1.0, 0.1)
		var edge := _power.size.y * 0.05
		_fill.position = _power.position + Vector2(edge, edge)
		_fill.size = Vector2((_power.size.x - edge * 2.0) * float(maxi(power, 0)) / 100.0, _power.size.y - edge * 2.0)
		_write(_power_words, "%d%%" % power if power >= 0 else "", 0.0, -0.65, 1.0, 0.065, Color.WHITE)
	_clock.visible = tee or aim
	_clock_words.visible = _clock.visible
	if not _clock.visible:
		return
	# ToontownTimer.posInTopRightCorner. The white face is not in the middle.
	var wide := 0.7417 * 0.45
	var tall := 0.7292 * 0.45
	ToonGui.place(_clock, _view, 1.16, 0.83, wide, tall)
	var whole := maxi(ceili(time_left), 0)
	_write(_clock_words, str(whole), 1.16 + (28.5 / 61.0 - 0.5) * wide, 0.83 - (33.5 / 61.0 - 0.5) * tall, 0.26, 0.1215 if whole > 9 else 0.153, _RED if whole <= 5 else Color.BLACK)


## ToonHeadFrame, down the left side for everyone but this golfer.
func _show_heads(game: Dictionary, slot: int, on: bool) -> void:
	var names: Array = game["names"]
	while _heads.size() < names.size():
		_heads.append(_head_card(_heads.size()))
	var row := 0
	for index: int in _heads.size():
		var card := _heads[index]
		card.visible = on and index < names.size() and index != slot
		if not card.visible:
			continue
		var z := 0.3 - 0.45 * float(row) + 0.175
		row += 1
		ToonGui.place(card, _view, -1.17, z, 0.3, 0.35)
		var left := bool((game["gone"] as Array)[index])
		var face := card.get_node("Face") as TextureRect
		var words := card.get_node("Name") as Label
		face.visible = not left
		words.text = "%s has left the golf course." % names[index] if left else String(names[index])
		ToonGui.style_label(words, Color.BLACK, maxi(roundi(0.0175 * _view.y), 8), _NO_LINE, 0)
		words.anchor_bottom = 1.0 if left else 0.34
		if face.texture == null and not left:
			var style: Variant = ToonNet.latest("toon:%d" % int((game["peers"] as Array)[index])).get("style", {})
			if style is Dictionary:
				# The friends list keeps its own pictures by number, so these stay clear of them.
				face.texture = _faces.face(1500000000 + index, style, {})


func _head_card(index: int) -> Control:
	var card := _picture(_gui, _PANEL)
	card.self_modulate = MiniGolfRules.PLAYER_COLORS[index % MiniGolfRules.PLAYER_COLORS.size()]
	var face := _picture(card, null)
	face.name = "Face"
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.anchor_right = 1.0
	face.anchor_top = 0.24
	face.anchor_bottom = 1.0
	var words := _label(card)
	words.name = "Name"
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.anchor_left = 0.05
	words.anchor_right = 0.95
	_gui.move_child(card, 0)
	return card


func _fill_board(game: Dictionary, final: bool) -> void:
	ToonGui.place(_dialog, _view, -0.02113 * 1.9, _BOARD_Z - 0.03873 * 1.05, 1.1122 * 1.9, 1.1861 * 1.05)
	# headPanel hangs from its bottom edge.
	ToonGui.place(_title_bar, _view, -0.003, _BOARD_Z + 0.166 + 0.0975, 1.82, 0.195)
	ToonGui.place(_close, _view, 0.0, _BOARD_Z + _TOP - 0.59, 0.1125, 0.1125)
	ToonGui.place(_exit, _view, 0.0, _BOARD_Z + _TOP - 0.59, 0.1125, 0.1125)
	_write(_exit_words, "Exit Course", 0.19, _BOARD_Z + _TOP - 0.59, 0.4, 0.04, Color.BLACK)
	_lines.queue_redraw()
	var holes: Array = game["holes"]
	var names: Array = game["names"]
	var scores: Array = game["scores"]
	var gone: Array = game["gone"]
	var now := int(game["hole_i"])
	var turn := int(game["turn"])
	_write(_title, "%s - %s" % [MiniGolfRules.course_title(int(game["course"])), MiniGolfRules.hole_title(int(game["hole"]))], 0.0, _BOARD_Z + 0.42, 1.8, 0.07, Color(0.0, 0.5, 0.125), true)
	_highlight.visible = not final and turn >= 0
	if _highlight.visible:
		_highlight.modulate = Color(MiniGolfRules.PLAYER_COLORS[turn % MiniGolfRules.PLAYER_COLORS.size()], 0.4)
		ToonGui.place(_highlight, _view, -0.003, _BOARD_Z + 0.038 - _ROW * float(turn) + 0.0675, 1.82, 0.135)
	for cell: Label in _cells:
		cell.visible = false
	var total_x := _LEFT + 0.1 + 0.12 * 9.5
	var next := _cell(0, _LEFT - 0.23, 0.315, "Hole", Color.BLACK)
	next = _cell(next, _LEFT - 0.23, 0.215, "Par", Color.BLACK)
	next = _cell(next, total_x, 0.315, "Total", _RED if final else Color.BLACK)
	var pars := 0
	for index: int in holes.size():
		var par := int(MiniGolfRules.hole(int(holes[index]))["par"])
		var color := _RED if index == now and not final else Color.BLACK
		pars += par
		next = _cell(next, _hole_x(index), 0.315, str(index + 1), color)
		next = _cell(next, _hole_x(index), 0.215, str(par), color)
	next = _cell(next, total_x, 0.215, str(pars), _RED if final else Color.BLACK)
	for player: int in names.size():
		var z := 0.107 - _ROW * float(player)
		var row: Array = scores[player]
		var left := bool(gone[player])
		var ink := _GRAY if left else Color.BLACK
		next = _cell(next, _LEFT - 0.225, z, String(names[player]), ink, 0.43)
		var total := 0
		for index: int in holes.size():
			var played := index < row.size() and not (left and index >= now and int(row[index]) == 0)
			var strokes := int(row[index]) if played else 0
			total += strokes
			next = _cell(next, _hole_x(index), z, str(strokes) if played else "-", _RED if index == now and not final and not left else ink)
		next = _cell(next, total_x, z, str(total), _RED if final and not left else ink)


func _hole_x(index: int) -> float:
	return _LEFT + 0.0625 + _COLUMN * float(index)


func _cell(index: int, x: float, z: float, text: String, color: Color, width := 0.12) -> int:
	while _cells.size() <= index:
		_cells.append(_label(_board))
	var cell := _cells[index]
	cell.visible = true
	_write(cell, text, x, _BOARD_Z + z, width, 0.05, color)
	if width > 0.2:
		ToonGui.fit_width(cell, maxi(roundi(0.025 * _view.y), 8), width * _view.y * 0.5)
	return index + 1


## LineSegs from GolfScoreBoard.setup, two pixels wide.
func _draw_lines() -> void:
	var right := _LEFT + 11.0 * _COLUMN
	var low := _TOP - 4.0 * _ROW
	for z: float in [_TOP + 0.19, _TOP + 0.09, _TOP, _TOP - _ROW, _TOP - _ROW * 2.0, _TOP - _ROW * 3.0, low]:
		_line(Vector2(_LEFT - 0.45, z), Vector2(right, z))
	for x: float in [_LEFT - 0.45, right]:
		_line(Vector2(x, _TOP + 0.19), Vector2(x, low))
	for column: int in 10:
		var x := _LEFT + _COLUMN * float(column)
		_line(Vector2(x, _TOP + 0.19), Vector2(x, low))


func _line(from: Vector2, to: Vector2) -> void:
	_lines.draw_line(_screen(from), _screen(to), Color.BLACK, maxf(_view.y / 450.0, 1.0))


func _screen(at: Vector2) -> Vector2:
	return _view * 0.5 + Vector2(at.x, -at.y - _BOARD_Z) * _view.y * 0.5


func _write(label: Label, text: String, x: float, z: float, width: float, size: float, color: Color, the_sign := false) -> void:
	label.text = text
	var px := maxi(roundi(size * _view.y * 0.5), 8)
	if the_sign:
		ToonGui.style_sign(label, color, px, _NO_LINE, 0)
	else:
		ToonGui.style_label(label, color, px, _NO_LINE, 0)
	ToonGui.place(label, _view, x, z, width, size * 1.3 * float(text.count("\n") + 1))


func _shade(label: Label) -> void:
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	var far := maxi(roundi(_view.y / 450.0), 1)
	label.add_theme_constant_override("shadow_offset_x", far)
	label.add_theme_constant_override("shadow_offset_y", far)


func _label(parent: Node) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _bar(color: Color) -> ColorRect:
	var bar := ColorRect.new()
	bar.color = color
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gui.add_child(bar)
	return bar


func _picture(parent: Node, texture: Texture2D) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_SCALE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(picture)
	return picture


func _button(parent: Node, up: Texture2D, down: Texture2D, over: Texture2D) -> TextureButton:
	var button := TextureButton.new()
	button.texture_normal = up
	button.texture_pressed = down
	button.texture_hover = over
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	ToonGui.button_sounds(button)
	parent.add_child(button)
	return button
