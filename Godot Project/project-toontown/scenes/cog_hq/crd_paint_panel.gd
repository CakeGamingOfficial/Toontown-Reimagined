extends Control

## The card in Peer Review that compares the C.R.D.'s shield with the Toon's flask.
## The shield wears its paint and gets a crack for each good hit. The flask fills up
## with what the Toon put in. The badge between them says whether they match.

const _TOON_BOX := preload("res://scenes/chat/toon_box.gd")
## The card is drawn on a grid this big, and scaled to the window.
const GRID := Vector2(236.0, 100.0)
const _DARK := Color(0.23, 0.13, 0.08)
const _GLASS := Color(0.86, 0.95, 1.0)
const _GREEN := Color(0.2, 0.72, 0.28)
const _RED := Color(0.86, 0.2, 0.16)
const _ORANGE := Color(1.0, 0.62, 0.1)
const _SHIELD_AT := Vector2(66.0, 46.0)
const _FLASK_AT := Vector2(178.0, 46.0)
const _BADGE_AT := Vector2(122.0, 47.0)
const _SHAPE: Array[Vector2] = [
	Vector2(0, -25), Vector2(9, -21), Vector2(21, -20), Vector2(21, -2), Vector2(18, 9), Vector2(11, 18), Vector2(0, 25),
	Vector2(-11, 18), Vector2(-18, 9), Vector2(-21, -2), Vector2(-21, -20), Vector2(-9, -21),
]
const _FLASK: Array[Vector2] = [
	Vector2(-7, -25), Vector2(7, -25), Vector2(7, -9), Vector2(21, 17), Vector2(20, 23), Vector2(15, 25),
	Vector2(-15, 25), Vector2(-20, 23), Vector2(-21, 17), Vector2(-7, -9),
]
## Each hit adds the next of these to the shield.
const _CRACKS: Array[Array] = [
	[Vector2(21, -14), Vector2(12, -11), Vector2(14, -5), Vector2(5, -2)],
	[Vector2(-20, -8), Vector2(-13, -5), Vector2(-14, 2), Vector2(-5, 5)],
	[Vector2(2, 24), Vector2(4, 16), Vector2(-2, 13), Vector2(3, 7)],
	[Vector2(-10, -21), Vector2(-7, -14), Vector2(-11, -10), Vector2(-4, -6)],
	[Vector2(17, 10), Vector2(11, 8), Vector2(9, 13), Vector2(4, 9)],
]

var colors: Array[Color] = []
var words: PackedStringArray = []
var inks: Array[Color] = []

var _up := true
var _shield := 0
var _flask := 0
var _cracks := 0
var _need := 1
var _full := 0.0
var _paint := Color.WHITE
var _age := 0.0
var _shake := 0.0
var _pop := 0.0
var _unit := 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_state(up: bool, shield: int, cracks: int, need: int, flask: int) -> void:
	if cracks > _cracks or (_up and not up):
		_shake = 1.0
	if flask != _flask:
		_pop = 1.0
	if flask != 0:
		_paint = colors[flask]
	_up = up
	_shield = shield
	_cracks = cracks
	_need = maxi(need, 1)
	_flask = flask


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	_shake = move_toward(_shake, 0.0, delta * 2.2)
	_pop = move_toward(_pop, 0.0, delta * 3.0)
	var level: float = [0.0, 0.52, 0.78, 0.94][_bits(_flask).size()]
	_full = lerpf(_full, level, 1.0 - exp(-delta * 9.0))
	queue_redraw()


func _draw() -> void:
	if colors.is_empty():
		return
	_unit = size.y / GRID.y
	draw_style_box(_TOON_BOX.make(Color(1.0, 0.99, 0.93), Color(1.0, 0.92, 0.74), Color(1.0, 0.6, 0.15), 2.6 * _unit, 11.0 * _unit, Vector2.ZERO), Rect2(Vector2.ZERO, size))
	_write("Shield", Vector2(_SHIELD_AT.x, 15.5), 13.5, _DARK)
	_write("Your flask", Vector2(_FLASK_AT.x, 15.5), 13.5, _DARK)
	_draw_shield()
	_draw_flask()
	_draw_badge()
	var names := [words[_shield] if _up else "DOWN", words[_flask] if _flask != 0 else "EMPTY"]
	var tints := [colors[_shield] if _up else Color(0.6, 0.62, 0.66), colors[_flask]]
	for index: int in 2:
		_write(String(names[index]), Vector2(_SHIELD_AT.x if index == 0 else _FLASK_AT.x, 92.0), 18.0, (tints[index] as Color).darkened(0.32))


func _draw_shield() -> void:
	var at := _SHIELD_AT + Vector2(sin(_age * 60.0) * 2.4 * _shake, 0.0)
	if not _up:
		# Two halves that fell away from each other.
		for side: float in [-1.0, 1.0]:
			var half: Array[Vector2] = []
			for point: Vector2 in _SHAPE:
				if point.x * side >= 0.0:
					half.append(point)
			half.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
			half.append_array([Vector2(side * 3.0, 11.0), Vector2(side * -2.0, 2.0), Vector2(side * 4.0, -8.0)] as Array[Vector2])
			var piece := PackedVector2Array()
			for point: Vector2 in half:
				piece.append(at + point.rotated(side * 0.2) + Vector2(side * 5.0, 2.0))
			_shape(piece, Color(0.66, 0.69, 0.74), _DARK, 2.0)
		return
	var tint := colors[_shield]
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for point: Vector2 in _SHAPE:
		outer.append(at + point)
		inner.append(at + point * 0.82)
	_shape(outer, tint.darkened(0.25), _DARK, 2.4)
	_shape(inner, tint, tint.lightened(0.45), 1.0)
	_symbols(_bits(_shield), at + Vector2(0, -2), 1.0)
	for index: int in mini(_cracks, _CRACKS.size()):
		var line := PackedVector2Array()
		for point: Vector2 in _CRACKS[index] as Array:
			line.append((at + point) * _unit)
		_stroke(line, _DARK, 2.8)
		_stroke(line, Color.WHITE, 1.2)
	# One light for each hit it takes to break.
	var gap := minf(11.0, 46.0 / float(_need))
	for index: int in _need:
		var dot := Vector2(26.0, _SHIELD_AT.y + (float(index) - float(_need - 1) * 0.5) * gap)
		var wide := minf(4.2, gap * 0.42)
		_disc(dot, wide, _DARK)
		_disc(dot, wide * 0.7, Color(0.4, 0.95, 0.35) if index < _cracks else Color(0.82, 0.76, 0.66))


func _draw_flask() -> void:
	var grow := 1.0 + 0.16 * sin(_pop * PI)
	var glass := PackedVector2Array()
	for point: Vector2 in _FLASK:
		glass.append(_FLASK_AT + point * grow)
	_shape(glass, _GLASS, _DARK, 2.4)
	if _full > 0.03:
		var top := lerpf(23.0, -20.0, _full)
		var paint := PackedVector2Array()
		var waves := 8
		for index: int in waves + 1:
			var across := lerpf(-1.0, 1.0, float(index) / float(waves))
			paint.append(_FLASK_AT + Vector2(across * _flask_half(top), top + sin(_age * 4.0 + across * 4.0) * 0.9) * grow)
		if top < -9.0:
			paint.append(_FLASK_AT + Vector2(_flask_half(-9.0), -9.0) * grow)
		paint.append_array([_FLASK_AT + Vector2(_flask_half(17.0), 17.0) * grow, _FLASK_AT + Vector2(14.0, 22.6) * grow, _FLASK_AT + Vector2(-14.0, 22.6) * grow, _FLASK_AT + Vector2(-_flask_half(17.0), 17.0) * grow])
		if top < -9.0:
			paint.append(_FLASK_AT + Vector2(-_flask_half(-9.0), -9.0) * grow)
		_shape(paint, _paint, _paint.lightened(0.4), 0.8)
		for index: int in 3:
			var rise := fposmod(_age * 0.45 + float(index) * 0.37, 1.0)
			var height := lerpf(20.0, top + 3.0, rise)
			_disc(_FLASK_AT + Vector2((float(index) - 1.0) * _flask_half(height) * 0.55, height) * grow, 1.3, Color(1, 1, 1, 0.55 * (1.0 - rise)))
	# The lip, and a shine down the glass.
	var lip := StyleBoxFlat.new()
	lip.bg_color = _GLASS
	lip.border_color = _DARK
	lip.set_border_width_all(maxi(int(1.6 * _unit), 1))
	lip.set_corner_radius_all(int(2.4 * _unit))
	draw_style_box(lip, Rect2((_FLASK_AT + Vector2(-10.0, -28.0) * grow) * _unit, Vector2(20.0, 6.0) * grow * _unit))
	draw_line((_FLASK_AT + Vector2(-6.5, -4.0) * grow) * _unit, (_FLASK_AT + Vector2(-14.5, 13.0) * grow) * _unit, Color(1, 1, 1, 0.75), 2.0 * _unit, true)
	_symbols(_bits(_flask), _FLASK_AT + Vector2(0, 11), 0.86 * grow)


## Half the width of the inside of the flask at one height.
func _flask_half(height: float) -> float:
	return (5.6 if height < -9.0 else remap(height, -9.0, 17.0, 5.6, 19.4)) if height < 17.0 else 19.4


## A tick when the flask will work, a cross when it is the wrong paint, and a plus
## while it still needs some.
func _draw_badge() -> void:
	var ready_now := _flask != 0 and (not _up or _flask == _shield)
	var wrong := _up and (_flask | _shield) != _shield
	var tint := _GREEN if ready_now else (_RED if wrong else _ORANGE)
	var wide := 12.0 * (1.0 + (0.09 * sin(_age * 7.0) if ready_now else 0.0))
	_disc(_BADGE_AT, wide + 1.8, _DARK)
	_disc(_BADGE_AT, wide, tint.darkened(0.12))
	_disc(_BADGE_AT + Vector2(0, -1.0), wide * 0.86, tint)
	var strokes: Array[PackedVector2Array] = []
	if ready_now:
		strokes = [PackedVector2Array([Vector2(-6, 0), Vector2(-1.8, 4.6), Vector2(6.2, -4.8)])]
	elif wrong:
		strokes = [PackedVector2Array([Vector2(-4.6, -4.6), Vector2(4.6, 4.6)]), PackedVector2Array([Vector2(4.6, -4.6), Vector2(-4.6, 4.6)])]
	else:
		strokes = [PackedVector2Array([Vector2(-6, 0), Vector2(6, 0)]), PackedVector2Array([Vector2(0, -6), Vector2(0, 6)])]
	for stroke: PackedVector2Array in strokes:
		var line := PackedVector2Array()
		for point: Vector2 in stroke:
			line.append((_BADGE_AT + point) * _unit)
		_stroke(line, Color.WHITE, 3.4)
	var says := "Match!" if ready_now and _up else ("Throw!" if ready_now else ("Wrong" if wrong else ("Any" if not _up else "Fill")))
	_write(says, Vector2(_BADGE_AT.x, 77.0), 13.0, tint.darkened(0.3))


## The same shapes the paint taps wear, so color is never the only clue.
func _symbols(bits: Array[int], at: Vector2, grow: float) -> void:
	for index: int in bits.size():
		var spot := at + Vector2((float(index) - float(bits.size() - 1) * 0.5) * 15.5 * grow, 0.0)
		var wide := 7.4 * grow
		_disc(spot, wide + 1.0, _DARK)
		_disc(spot, wide, Color.WHITE)
		var ink := inks[bits[index]]
		match bits[index]:
			0:
				_shape(PackedVector2Array([spot + Vector2(0, -0.66) * wide, spot + Vector2(0.62, 0.42) * wide, spot + Vector2(-0.62, 0.42) * wide]), ink, ink, 0.6)
			1:
				_disc(spot, wide * 0.55, ink)
			2:
				draw_rect(Rect2((spot - Vector2.ONE * wide * 0.48) * _unit, Vector2.ONE * wide * 0.96 * _unit), ink)


func _bits(color: int) -> Array[int]:
	var found: Array[int] = []
	for index: int in 3:
		if color & (1 << index):
			found.append(index)
	return found


func _disc(at: Vector2, wide: float, ink: Color) -> void:
	draw_circle(at * _unit, wide * _unit, ink, true, -1.0, true)


func _shape(points: PackedVector2Array, ink: Color, edge: Color, edge_wide: float) -> void:
	var line := PackedVector2Array()
	for point: Vector2 in points:
		line.append(point * _unit)
	draw_colored_polygon(line, ink)
	line.append(line[0])
	draw_polyline(line, edge, edge_wide * _unit, true)


## A line with round corners.
func _stroke(line: PackedVector2Array, ink: Color, wide: float) -> void:
	for index: int in line.size():
		if index > 0:
			draw_line(line[index - 1], line[index], ink, wide * _unit, true)
		draw_circle(line[index], wide * 0.5 * _unit, ink, true, -1.0, true)


## Words with their middle at x, and their bottom line at y.
func _write(text: String, at: Vector2, tall: float, ink: Color) -> void:
	var font := ToonGui.font()
	var px := maxi(int(tall * _unit), 6)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var spot := at * _unit - Vector2(wide * 0.5, 0.0)
	draw_string(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, ink)
