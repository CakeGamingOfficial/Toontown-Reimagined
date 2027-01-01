extends CanvasLayer

## A keyboard on the screen for typing with a controller. toon_cursor.gd brings it up when a
## place to type is chosen with the controller, and it types into that.

const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _CURSOR := preload("res://scenes/gui/toon_cursor.gd")
const _ROWS: Array[Array] = [
	["1234567890", "qwertyuiop", "asdfghjkl'", "zxcvbnm,.?"],
	["1234567890", "QWERTYUIOP", "ASDFGHJKL'", "ZXCVBNM,.!"],
	["!@#$%^&*()", "-_=+[]{}\\|", ";:'\"<>/`~!", "~@.,?!-:()"],
]
const _LAST: PackedStringArray = ["Shift", "#+=", "Space", "Erase", "Enter"]
const _AGAIN := 0.13

var _page := 0
var _at := Vector2i(4, 1)
var _wait := 0.0
var _pushed := Vector2i.ZERO
var _board := Control.new()


func _init() -> void:
	layer = 125


func _ready() -> void:
	name = "PadKeyboard"
	_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.draw.connect(_paint)
	add_child(_board)


func _input(event: InputEvent) -> void:
	var button := event as InputEventJoypadButton
	if button == null and not (event is InputEventJoypadMotion):
		return
	# Nothing else hears the controller while someone is typing.
	get_viewport().set_input_as_handled()
	if button == null or not button.pressed:
		return
	match button.button_index:
		JOY_BUTTON_A: _choose()
		JOY_BUTTON_B: _leave()
		JOY_BUTTON_X: _tap(KEY_BACKSPACE, 0)
		JOY_BUTTON_Y: _tap(KEY_SPACE, 32)
		JOY_BUTTON_LEFT_SHOULDER: _turn(0 if _page == 1 else 1)
		JOY_BUTTON_RIGHT_SHOULDER: _turn(0 if _page == 2 else 2)
		JOY_BUTTON_START: _tap(KEY_ENTER, 0)


func _process(delta: float) -> void:
	var push := Vector2i.ZERO
	var stick := Vector2(Keybinds._axis(JOY_AXIS_LEFT_X), Keybinds._axis(JOY_AXIS_LEFT_Y))
	for row: Array in [[JOY_BUTTON_DPAD_LEFT, Vector2i.LEFT], [JOY_BUTTON_DPAD_RIGHT, Vector2i.RIGHT], [JOY_BUTTON_DPAD_UP, Vector2i.UP], [JOY_BUTTON_DPAD_DOWN, Vector2i.DOWN]]:
		if Keybinds._pad_down(row[0]):
			push = row[1]
	if push == Vector2i.ZERO and stick.length() > 0.5:
		push = Vector2i(int(signf(stick.x)), 0) if absf(stick.x) > absf(stick.y) else Vector2i(0, int(signf(stick.y)))
	_wait -= delta
	if push != _pushed:
		_pushed = push
		_wait = 0.32
		_move(push)
	elif push != Vector2i.ZERO and _wait <= 0.0:
		_wait = _AGAIN
		_move(push)


func _move(by: Vector2i) -> void:
	if by == Vector2i.ZERO:
		return
	if by.y != 0:
		var before := _at.y
		_at.y = posmod(_at.y + by.y, 5)
		if _at.y == 4:
			_at.x = _at.x / 2
		elif before == 4:
			_at.x = _at.x * 2
	else:
		_at.x = posmod(_at.x + by.x, 5 if _at.y == 4 else 10)
	_board.queue_redraw()


func _turn(page: int) -> void:
	_page = page
	_board.queue_redraw()


func _choose() -> void:
	if _at.y < 4:
		var letter := String(_ROWS[_page][_at.y]).unicode_at(_at.x)
		_tap(OS.find_keycode_from_string(char(letter).to_upper()), letter)
		if _page == 1:
			_turn(0)
		return
	match _at.x:
		0: _turn(0 if _page == 1 else 1)
		1: _turn(0 if _page == 2 else 2)
		2: _tap(KEY_SPACE, 32)
		3: _tap(KEY_BACKSPACE, 0)
		4: _tap(KEY_ENTER, 0)


## Goes to the place to type just as a real key would.
func _tap(keycode: Key, letter: int) -> void:
	_CURSOR.tap(keycode, letter)


func _leave() -> void:
	var typed := get_viewport().gui_get_focus_owner()
	if typed != null:
		typed.release_focus()


func _paint() -> void:
	var view := _board.size
	var k := minf(view.y / 720.0, view.x / 700.0)
	var wide := 640.0 * k
	var tall := 262.0 * k
	# On the other half of the window from the words being typed.
	var typed := get_viewport().gui_get_focus_owner()
	var low := typed == null or typed.get_global_rect().get_center().y < view.y * 0.55
	var from := Vector2((view.x - wide) * 0.5, view.y - tall - 12.0 * k if low else 12.0 * k)
	var area := Rect2(from, Vector2(wide, tall))
	_LOOK.ART.blob(_board, area, 18.0 * k, _LOOK.BLUE.darkened(0.35), _LOOK.BLUE.darkened(0.35))
	_LOOK.ART.blob(_board, area.grow(-3.0 * k), 15.0 * k, Color(1.0, 0.98, 0.91), Color(0.98, 0.93, 0.8))
	for y: int in 5:
		var count := 5 if y == 4 else 10
		var each := (wide - 20.0 * k) / count
		for x: int in count:
			var on := _at == Vector2i(x, y)
			var lit := y == 4 and ((x == 0 and _page == 1) or (x == 1 and _page == 2))
			var spot := Rect2(from + Vector2(10.0 * k + x * each, (10.0 + y * 44.0) * k), Vector2(each, 44.0 * k)).grow(-2.5 * k)
			var tint := _LOOK.ORANGE if on else _LOOK.GREEN if lit else Color.WHITE
			_LOOK.ART.shape(_board, spot, 8.0 * k, tint.lightened(0.15) if on else tint, tint, _LOOK.BLUE.darkened(0.3) if on else _LOOK.BLUE, (3.0 if on else 1.5) * k)
			var words := _LAST[x] if y == 4 else String(_ROWS[_page][y])[x]
			_LOOK.ART.write(_board, words, spot.get_center(), int((17.0 if y == 4 else 22.0) * k), each, Color.WHITE if on or lit else _LOOK.INK)
	_LOOK.ART.write(_board, "A types.  X erases.  Y is a space.  LB is Shift.  Start is Enter.  B is done.", Vector2(view.x * 0.5, area.end.y - 18.0 * k), int(14.0 * k), wide * 0.95, _LOOK.INK)
