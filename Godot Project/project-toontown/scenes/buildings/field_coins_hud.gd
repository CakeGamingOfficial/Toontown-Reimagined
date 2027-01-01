extends CanvasLayer
## What Inflation puts on the screen: the message, the stopwatch, the Jokes, four coins that
## fill up with the Money Bags, and a map of the vault. Everything is set up once. A word is
## only written again when it changes, and nothing moves unless the window or the game does.

const _RULES := preload("res://scenes/buildings/field_coins_rules.gd")
const _PLACE := preload("res://scenes/buildings/field_coins_place.gd")
const _CLOCK := preload("res://assets/gui/purchase/alarm_clock.png")
const _MEMO_ART := "res://assets/buildings/field_office/field_memo_card_0.png"
const _MAP_FRAME := "res://assets/buildings/field_office/minimap_frame.png"
const _HEADS: Dictionary[String, Texture2D] = {
	"d": preload("res://assets/gui/tutorial/laff/doghead.png"),
	"c": preload("res://assets/gui/tutorial/laff/cathead.png"),
	"h": preload("res://assets/gui/tutorial/laff/horsehead.png"),
	"m": preload("res://assets/gui/tutorial/laff/mousehead.png"),
	"r": preload("res://assets/gui/tutorial/laff/bunnyhead.png"),
	"f": preload("res://assets/gui/tutorial/laff/duckhead.png"),
	"p": preload("res://assets/gui/tutorial/laff/monkeyhead.png"),
	"b": preload("res://assets/gui/tutorial/laff/bearhead.png"),
	"s": preload("res://assets/gui/tutorial/laff/pighead.png"),
	"w": preload("res://assets/gui/tutorial/laff/sheephead.png"),
	"g": preload("res://assets/gui/tutorial/laff/froghead.png"),
}
const _MAP_SCALE := 0.225
const _GOLD := Color(1.0, 0.8, 0.12)
const _GREEN := Color(0.3, 0.85, 0.3)
const _RED := Color(0.9, 0.2, 0.15)
const _PINK := Color(1.0, 0.55, 0.75)
const _INK := Color(0.12, 0.2, 0.12)
const _RIM := Color(0.45, 0.3, 0.02)

## A Money Bags on the row of coins: still eating, a ball, or in a slot.
const EATING := 0
const ROUND := 1
const DONE := 2

var _message: Label
var _left := 0.0
var _clock: TextureRect
var _clock_num: Label
var _seconds := -1
var _digits := 0
var _urgent := false
var _memo_icon: TextureRect
var _memo_num: Label
var _row: Control
var _row_title: Label
var _row_part: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _row_state: Array[int] = [EATING, EATING, EATING, EATING]
var _map: Control
var _room: Control
var _marks: Control
var _faces: Array[TextureRect] = []
## The room, for the map. Set it before this goes into the scene.
var place: _PLACE
var _slots_done: Array[bool] = [false, false, false, false]
var _opened := false
var _view := Vector2.ZERO
var _pie := PackedVector2Array()
## The map's moving marks. Their places are set ten times a second by whoever owns this.
var bag_at := PackedVector2Array()
var bag_ink := PackedColorArray()
var thief_at := PackedVector2Array()
var pig_left: Array[bool] = [true, true, true, true]


func _init() -> void:
	layer = 22
	visible = false


func _ready() -> void:
	bag_at.resize(_RULES.BAGS)
	bag_ink.resize(_RULES.BAGS)
	_build_map()
	_row = _blank()
	_row.draw.connect(_draw_row)
	_row_title = _words()
	_row_title.text = "MONEY BAGS:"
	_memo_icon = TextureRect.new()
	_memo_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_memo_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var sheet := load(_MEMO_ART) as Texture2D
	if sheet != null:
		var part := AtlasTexture.new()
		part.atlas = sheet
		part.region = Rect2(Vector2(0.508, 0.016) * sheet.get_size(), Vector2(0.359, 0.718) * sheet.get_size())
		_memo_icon.texture = part
	_memo_icon.visible = false
	add_child(_memo_icon)
	_memo_num = _words()
	_memo_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_memo_num.visible = false
	_message = _words()
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_clock = TextureRect.new()
	_clock.texture = _CLOCK
	_clock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_clock)
	_clock_num = _words()


static func files() -> PackedStringArray:
	return PackedStringArray([_MEMO_ART, _MAP_FRAME])


## A line with no time stays until the next one.
func say(line: String, seconds: float = 0.0) -> void:
	_left = seconds
	if _message.text != line:
		_message.text = line


func tick(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			_message.text = ""
	var view := get_viewport().get_visible_rect().size
	if view != _view and view.y >= 1.0:
		_view = view
		_lay_out()


func set_clock(seconds: float) -> void:
	var shown := ceili(maxf(seconds, 0.0))
	if shown == _seconds:
		return
	_seconds = shown
	_clock_num.text = str(shown)
	var digits := 3 if shown > 99 else (2 if shown > 9 else 1)
	if digits != _digits or (shown <= 5) != _urgent:
		_digits = digits
		_urgent = shown <= 5
		_style_clock()


func set_memos(count: int) -> void:
	_memo_icon.visible = count > 0
	_memo_num.visible = count > 0
	_memo_num.text = str(count)


func set_bag(index: int, part: float, state: int) -> void:
	if is_equal_approx(_row_part[index], part) and _row_state[index] == state:
		return
	_row_part[index] = part
	_row_state[index] = state
	_row.queue_redraw()


func set_slot(slot: int) -> void:
	_slots_done[slot] = true
	_room.queue_redraw()


func open_vault() -> void:
	_opened = true
	_room.queue_redraw()


## A Toon's face on the map. Face 0 is always this player's own.
func dress_face(index: int, species: String, ink: Color) -> void:
	_faces[index].texture = _HEADS[species if _HEADS.has(species) else "d"]
	_faces[index].modulate = ink


func place_face(index: int, at: Vector2, shown: bool) -> void:
	var face := _faces[index]
	face.visible = shown
	if shown:
		face.position = _spot(at) - face.size * 0.5


func move_marks() -> void:
	_marks.queue_redraw()


func _blank() -> Control:
	var made := Control.new()
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(made)
	return made


func _words() -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(label)
	return label


func _build_map() -> void:
	_map = _blank()
	var frame := TextureRect.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.texture = load(_MAP_FRAME) as Texture2D
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map.add_child(frame)
	_room = Control.new()
	_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_room.draw.connect(_draw_room)
	_map.add_child(_room)
	_marks = Control.new()
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.draw.connect(_draw_marks)
	_map.add_child(_marks)
	for index: int in 4:
		var face := TextureRect.new()
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		face.visible = false
		_marks.add_child(face)
		_faces.append(face)
	# This player's own face stays on top.
	_marks.move_child(_faces[0], -1)


func _px(height: float) -> int:
	return maxi(int(round(height * _view.y * 0.5)), 8)


func _style_clock() -> void:
	var size := 0.45 * (0.2 if _digits > 2 else (0.27 if _digits == 2 else 0.34))
	ToonGui.style_label(_clock_num, Color(1, 0, 0) if _urgent else Color.BLACK, _px(size), Color(0, 0, 0, 0), 0)
	ToonGui.clock_number(_clock_num, _clock.get_rect())


## The same places as the Office Maze: 1 is half the screen's height.
func _lay_out() -> void:
	var unit := _view.y * 0.5
	var edge := _view.x / _view.y
	ToonGui.style_label(_message, Color(1.0, 1.0, 0.0), _px(0.09), Color(0, 0, 0, 0), 0)
	_message.add_theme_font_override("font", ToonGui.sign_font())
	_message.add_theme_color_override("font_shadow_color", Color(0.3, 0.3, 0.3))
	_message.add_theme_constant_override("shadow_offset_x", maxi(int(0.0054 * unit), 1))
	_message.add_theme_constant_override("shadow_offset_y", maxi(int(0.0054 * unit), 1))
	# A squarer window has the map closer in, so there the words stand a little higher.
	ToonGui.place(_message, _view, 0.0, -0.42 if edge > 1.6 else -0.35, minf(2.9, edge * 1.92), 0.3)
	ToonGui.place(_row, _view, 0.0, -0.83, 0.86, 0.26)
	ToonGui.style_label(_row_title, Color.WHITE, _px(0.05), Color(0.0, 0.2, 0.05), 4)
	_row_title.add_theme_font_override("font", ToonGui.suit_font())
	ToonGui.place(_row_title, _view, 0.0, -0.735, 0.8, 0.06)
	var left := -edge + 0.42
	ToonGui.place(_memo_icon, _view, left, -0.875, 0.2, 0.2)
	ToonGui.style_label(_memo_num, Color(1.0, 1.0, 0.0), _px(0.11), Color(0.2, 0.2, 0.2), 3)
	ToonGui.place(_memo_num, _view, left + 0.24, -0.875, 0.3, 0.14)
	# The friends button has the corner, so the stopwatch hangs under it.
	ToonGui.place(_clock, _view, edge - 0.17, 0.5, 0.334, 0.328)
	_style_clock()
	var wide := 2.5 * _MAP_SCALE * unit
	_map.size = Vector2.ONE * wide
	_map.position = Vector2(_view.x - 0.283 * unit - wide * 0.5, unit + 0.71 * unit - wide * 0.5)
	_room.size = Vector2.ONE * 2.0 * _MAP_SCALE * unit
	_room.position = (_map.size - _room.size) * 0.5
	_marks.size = _room.size
	_marks.position = _room.position
	for face: TextureRect in _faces:
		face.size = _room.size * 0.13
	_row.queue_redraw()
	_room.queue_redraw()
	_marks.queue_redraw()


## A place in the vault, 100 across, on the map.
func _spot(at: Vector2) -> Vector2:
	return (at / 100.0 + Vector2(0.5, 0.5)) * _marks.size


func _block(at: Vector2, size: Vector2, ink: Color) -> void:
	_room.draw_rect(Rect2(_spot(at - size * 0.5), size / 100.0 * _room.size), ink)


func _draw_room() -> void:
	_block(Vector2.ZERO, Vector2(100.0, 100.0), _INK)
	_block(Vector2.ZERO, Vector2(94.0, 94.0), Color(0.62, 0.78, 0.6))
	# The walls darkest, then the machines and whatever else stands about.
	for index: int in range(place.at.size() - 1, -1, -1):
		var way := place.turn[index]
		var half := place.half[index] + Vector2.ONE * maxf(place.rounded[index], 0.5)
		_room.draw_set_transform(_spot(place.at[index]), atan2(-way.y, way.x), _room.size / 100.0)
		_room.draw_rect(Rect2(-half, half * 2.0), Color(0.16, 0.27, 0.18) if index < place.walls else Color(0.42, 0.56, 0.42))
	_room.draw_set_transform(Vector2.ZERO)
	for slot: int in _RULES.SLOTS:
		_block(place.slots[slot] * Vector2(0.98, 1.0), Vector2(5.0, 13.0), _GREEN if _slots_done[slot] else _GOLD)
	_block(Vector2(0.0, -48.5), Vector2(17.0, 5.0), _GREEN if _opened else _RED)


func _draw_marks() -> void:
	var one := _marks.size.x / 100.0
	for index: int in place.pigs.size():
		if pig_left[index]:
			_dot(place.pigs[index], 2.8 * one, _PINK)
	for at: Vector2 in thief_at:
		_dot(at, 2.4 * one, _RED)
	for index: int in bag_at.size():
		if bag_ink[index].a > 0.0:
			_dot(bag_at[index], 4.6 * one, bag_ink[index])


func _dot(at: Vector2, reach: float, ink: Color) -> void:
	_marks.draw_circle(_spot(at), reach + 1.0, Color(0.1, 0.1, 0.1))
	_marks.draw_circle(_spot(at), reach, ink)


## Four coins. A gray one fills up with gold like a pie as its Money Bags eats, turns green
## when he is a ball, and gets a check when he is in a slot.
func _draw_row() -> void:
	var tall := _row.size.y
	var reach := tall * 0.3
	for index: int in _RULES.BAGS:
		var at := Vector2(_row.size.x * 0.5 + (float(index) - 1.5) * reach * 2.5, tall * 0.6)
		_row.draw_circle(at, reach * 1.14, _RIM)
		_row.draw_circle(at, reach, Color(0.5, 0.52, 0.5))
		if _row_state[index] != EATING:
			_row.draw_circle(at, reach, _GREEN)
		elif _row_part[index] > 0.001:
			_pie.clear()
			_pie.append(at)
			for point: int in 25:
				_pie.append(at + Vector2.from_angle(-PI * 0.5 + TAU * _row_part[index] * float(point) / 24.0) * reach)
			_row.draw_colored_polygon(_pie, _GOLD)
		if _row_state[index] == DONE:
			_row.draw_line(at + Vector2(-0.45, 0.02) * reach, at + Vector2(-0.1, 0.4) * reach, Color.WHITE, reach * 0.22, true)
			_row.draw_line(at + Vector2(-0.12, 0.4) * reach, at + Vector2(0.5, -0.38) * reach, Color.WHITE, reach * 0.22, true)
		else:
			_row.draw_arc(at, reach * 0.74, 0.0, TAU, 28, Color(_RIM, 0.45), reach * 0.09, true)
