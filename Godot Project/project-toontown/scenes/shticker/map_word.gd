extends Control

## A name on the Shticker Book's map, in the middle of its own box. The sign font is a
## picture of its letters and has no outline, so the ink is the same words drawn around it.

const _INK := Color(0.16, 0.11, 0.24)

var _lines := PackedStringArray()
var _face: Font
var _px := 16
var _tint := Color.WHITE


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func write(words: String, face: Font, px: int, tint: Color) -> void:
	_lines = words.split("\n")
	_face = face
	_px = px
	_tint = tint
	var widest := 0.0
	for line: String in _lines:
		widest = maxf(widest, face.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	size = Vector2(widest, _tall() * float(_lines.size())) + Vector2.ONE * _edge() * 2.0
	queue_redraw()


func _tall() -> float:
	return _face.get_height(_px) * 0.94


func _edge() -> float:
	return maxf(float(_px) * 0.11, 1.5)


func _draw() -> void:
	if _face == null:
		return
	var edge := _edge()
	for step: int in 12:
		_put(Vector2.from_angle(TAU * float(step) / 12.0) * edge, _INK)
	_put(Vector2(0.0, edge * 1.7), _INK)
	_put(Vector2.ZERO, _tint)


func _put(off: Vector2, tint: Color) -> void:
	for index: int in _lines.size():
		var at := Vector2(off.x, off.y + _edge() + _tall() * float(index) + _face.get_ascent(_px))
		draw_string(_face, at, _lines[index], HORIZONTAL_ALIGNMENT_CENTER, size.x, _px, tint)
