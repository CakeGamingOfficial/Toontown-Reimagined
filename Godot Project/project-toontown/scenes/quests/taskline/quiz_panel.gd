extends Control

## A shopkeeper has lost a punchline. The joke is at the top, with three ways it could end.
## chosen says whether the Toon picked the right one.

signal chosen(right: bool)

const _ART := preload("res://scenes/shticker/card_art.gd")
const _BLUE := Color(0.24, 0.5, 0.95)
const _CARD := Vector2(620.0, 340.0)
const _ROW := Vector2(520.0, 54.0)

var _joke := ""
var _answers: Array[String] = []
var _right := 0
var _over := -1
var _done := false


func ask(joke: Array) -> void:
	_joke = String(joke[0])
	_answers = [String(joke[1]), String(joke[2]), String(joke[3])]
	var best := _answers[0]
	_answers.shuffle()
	_right = _answers.find(best)
	name = "PunchlineQuiz"
	z_index = 60
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	queue_redraw()


func answers() -> Array[String]:
	return _answers


func pick(index: int) -> void:
	if _done:
		return
	_done = true
	chosen.emit(index == _right)


func _big() -> float:
	return clampf(size.y / 720.0, 0.5, 4.0)


func _home() -> Vector2:
	return (size - _CARD * _big()) * 0.5


func _row(index: int) -> Rect2:
	return Rect2(Vector2((_CARD.x - _ROW.x) * 0.5, 128.0 + index * 64.0), _ROW)


func _at(where: Vector2) -> int:
	var spot := (where - _home()) / _big()
	for index in _answers.size():
		if _row(index).has_point(spot):
			return index
	return -1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var now := _at((event as InputEventMouseMotion).position)
		if now != _over:
			_over = now
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if now >= 0 else Control.CURSOR_ARROW
			queue_redraw()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var hit := _at((event as InputEventMouseButton).position)
		if hit >= 0:
			pick(hit)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, 0.4))
	draw_set_transform(_home(), 0.0, Vector2.ONE * _big())
	_ART.card(self, Rect2(Vector2.ZERO, _CARD), 28.0, _BLUE, 6.0)
	var top := Rect2(40.0, 18.0, _CARD.x - 80.0, 34.0)
	_ART.blob(self, top, 15.0, _BLUE.lightened(0.12), _BLUE.darkened(0.15))
	_ART.write(self, "Pick the right punchline!", top.get_center(), 23, top.size.x, Color.WHITE, _BLUE.darkened(0.65), 6)
	_ART.write(self, _joke, Vector2(_CARD.x * 0.5, 90.0), 24, _CARD.x - 60.0, _ART.INK)
	for index in _answers.size():
		var row := _row(index)
		var warm := Color(1.0, 0.86, 0.36) if index == _over else Color(1.0, 0.95, 0.72)
		_ART.blob(self, row, 18.0, warm.lightened(0.2), warm)
		_ART.write(self, _answers[index], row.get_center(), 21, row.size.x - 24.0, _ART.INK)
	draw_set_transform(Vector2.ZERO)
