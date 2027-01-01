extends CanvasLayer

## What is on the screen in an estate cannon: the scoreboard at the top, and the arrows
## and the Fire button at the bottom, which can be clicked instead of using the keys.

signal fired

const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _SHEET := preload("res://scenes/gui/bright_card.gd")
const _WIDE := 430.0
const _TALL := 118.0
const _PAD := 190.0
const _ARROWS: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]

var _score := Control.new()
var _pad := Control.new()
var _held := Vector2.ZERO
var _over := -1
var _down := -1
var _k := 1.0
var _high := 0
var _holder := ""
var _best := 0
var _hits := 0
var _mult := 1


func _init() -> void:
	layer = 24
	_score.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_score.draw.connect(_draw_score)
	add_child(_score)
	_pad.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_pad.draw.connect(_draw_pad)
	_pad.gui_input.connect(_touch)
	_pad.mouse_exited.connect(func() -> void:
		_over = -1
		_pad.queue_redraw()
	)
	add_child(_pad)
	visible = false


func _ready() -> void:
	get_viewport().size_changed.connect(_seat)
	_seat()


func _seat() -> void:
	var view := get_viewport().get_visible_rect().size
	_k = _LOOK.step(view, 720.0)
	_score.size = Vector2(_WIDE, _TALL) * _k
	_score.position = _UI.moved("cannon_score", Vector2((view.x - _score.size.x) * 0.5, 10.0 * _k), _score.size, view)
	_pad.size = Vector2.ONE * _PAD * _k
	_pad.position = _UI.moved("cannon_pad", Vector2((view.x - _pad.size.x) * 0.5, view.y - _pad.size.y - 14.0 * _k), _pad.size, view)
	_score.queue_redraw()
	_pad.queue_redraw()


## The arrow under the mouse button. Right and up count up.
func held() -> Vector2:
	return _held


func open() -> void:
	visible = true
	aiming(true)
	_seat()


## The pad is only of use before the shot.
func aiming(on: bool) -> void:
	_pad.visible = on
	_held = Vector2.ZERO
	_down = -1


func show_scores(high: int, holder: String, best: int, hits: int, mult: int) -> void:
	_high = high
	_holder = holder if holder.length() <= 12 else holder.left(12) + "..."
	_best = best
	_hits = hits
	_mult = mult
	_score.queue_redraw()


func _draw_score() -> void:
	var k := _k
	_LOOK.ART.blob(_score, Rect2(Vector2.ZERO, _score.size), 16.0 * k, _SHEET.RIM, _SHEET.RIM)
	_LOOK.ART.blob(_score, Rect2(Vector2.ZERO, _score.size).grow(-3.0 * k), 13.0 * k, Color(1.0, 0.8, 0.36), Color(0.96, 0.6, 0.2))
	_SHEET.sheet(_score, Rect2(8.0 * k, 8.0 * k, _score.size.x - 16.0 * k, _score.size.y - 16.0 * k), k)
	var middle := _score.size.x * 0.5
	var high := "High Score: %s" % _comma(_high)
	if _holder != "":
		high += "  %s" % _holder
	_LOOK.ART.fit(_score, high, Vector2(middle, 25.0 * k), int(18.0 * k), 390.0 * k, _LOOK.INK)
	_LOOK.ART.fit(_score, "Your Best Score: %s" % _comma(_best), Vector2(middle, 47.0 * k), int(18.0 * k), 390.0 * k, _LOOK.INK)
	_LOOK.ART.write(_score, "Score: %s x %d = %s" % [_comma(_hits), _mult, _comma(_hits * _mult)], Vector2(middle, 82.0 * k), int(27.0 * k), 390.0 * k, _LOOK.YELLOW, _LOOK.RED.darkened(0.6), int(7.0 * k))


static func _comma(number: int) -> String:
	var text := str(number)
	var at := text.length() - 3
	while at > 0:
		text = text.insert(at, ",")
		at -= 3
	return text


## The first four are the arrows and the last is Fire.
func _hub(index: int) -> Vector2:
	var middle := _pad.size * 0.5
	return middle if index == 4 else middle + _ARROWS[index] * 66.0 * _k


func _at(spot: Vector2) -> int:
	for index in 5:
		if spot.distance_to(_hub(index)) < (34.0 if index == 4 else 27.0) * _k:
			return index
	return -1


func _touch(event: InputEvent) -> void:
	var move := event as InputEventMouseMotion
	if move != null:
		_over = _at(move.position)
		_pad.queue_redraw()
		return
	var click := event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT:
		return
	_pad.accept_event()
	_down = _at(click.position) if click.pressed else -1
	_held = Vector2.ZERO
	if _down == 4:
		fired.emit()
	elif _down >= 0:
		# Down the screen is down for the barrel.
		_held = _ARROWS[_down] * Vector2(1.0, -1.0)
	_pad.queue_redraw()


func _draw_pad() -> void:
	var k := _k
	for index in 5:
		var hub := _hub(index)
		var fire := index == 4
		var r := (34.0 if fire else 27.0) * k
		var tint := _LOOK.RED if fire else _LOOK.BLUE
		if index == _down:
			tint = tint.darkened(0.25)
		elif index == _over:
			tint = tint.lightened(0.2)
		_pad.draw_circle(hub + Vector2(0.0, 3.0 * k), r, Color(0.0, 0.0, 0.0, 0.3), true, -1.0, true)
		_pad.draw_circle(hub, r, tint.darkened(0.45), true, -1.0, true)
		_pad.draw_circle(hub, r - 3.0 * k, tint, true, -1.0, true)
		if fire:
			_LOOK.ART.write(_pad, "Fire!", hub, int(21.0 * k), 60.0 * k, Color.WHITE, tint.darkened(0.6), int(5.0 * k))
			continue
		var way := _ARROWS[index]
		var side := way.orthogonal()
		_pad.draw_colored_polygon(PackedVector2Array([hub + way * 14.0 * k, hub - way * 8.0 * k + side * 13.0 * k, hub - way * 8.0 * k - side * 13.0 * k]), Color.WHITE)
