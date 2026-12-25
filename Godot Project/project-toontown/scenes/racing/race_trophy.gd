extends RefCounted

## RacingTrophy.setLevel, drawn by hand. Thirty of the prizes are a small kart
## on a column that gets taller from bronze to silver to gold. The tenth of each
## row is a silver bowl, and the last three are the big golden cups.

const _BRONZE := Color(0.80, 0.50, 0.25)
const _SILVER := Color(0.76, 0.79, 0.88)
const _GOLD := Color(1.0, 0.80, 0.18)
const _FOOT := Color(0.93, 0.90, 0.76)
const _COLUMNS: Array[Color] = [Color(0.42, 0.80, 0.68), Color(0.80, 0.58, 0.80), Color(0.50, 0.63, 0.94)]


static func paint(canvas: CanvasItem, area: Rect2, index: int) -> void:
	# Everything below is measured on a square one unit wide.
	var unit := minf(area.size.x, area.size.y)
	if unit < 4.0 or index < 0:
		return
	canvas.draw_set_transform(area.position + (area.size - Vector2(unit, unit)) * 0.5, 0.0, Vector2(unit, unit))
	canvas.draw_rect(Rect2(0.2, 0.9, 0.6, 0.08), _FOOT.darkened(0.12))
	canvas.draw_rect(Rect2(0.25, 0.84, 0.5, 0.07), _FOOT)
	if index >= 30:
		_cup(canvas, _GOLD, 0.34 + float(index - 30) * 0.03)
	elif index % 10 == 9:
		_cup(canvas, _SILVER, 0.36)
	else:
		_column(canvas, index % 10 % 3, _COLUMNS[clampi(int(float(index) / 10.0), 0, 2)])
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _column(canvas: CanvasItem, step: int, color: Color) -> void:
	var metals: Array[Color] = [_BRONZE, _SILVER, _GOLD]
	var top := 0.66 - float(step) * 0.13
	canvas.draw_rect(Rect2(0.38, top, 0.24, 0.84 - top), color)
	canvas.draw_rect(Rect2(0.38, top, 0.07, 0.84 - top), color.lightened(0.35))
	canvas.draw_rect(Rect2(0.55, top, 0.07, 0.84 - top), color.darkened(0.18))
	canvas.draw_rect(Rect2(0.28, top - 0.05, 0.44, 0.06), _FOOT)
	_kart(canvas, Vector2(0.5, top - 0.05), metals[clampi(step, 0, 2)])


static func _kart(canvas: CanvasItem, at: Vector2, metal: Color) -> void:
	var dark := metal.darkened(0.45)
	var body := PackedVector2Array([
		at + Vector2(-0.34, -0.08), at + Vector2(-0.34, -0.2), at + Vector2(-0.1, -0.22), at + Vector2(-0.03, -0.14),
		at + Vector2(0.16, -0.15), at + Vector2(0.36, -0.08),
	])
	_disc(canvas, at + Vector2(-0.08, -0.3), 0.085, metal.lightened(0.3))
	canvas.draw_colored_polygon(body, metal)
	canvas.draw_line(at + Vector2(0.08, -0.14), at + Vector2(0.02, -0.25), dark, 0.03)
	for x: float in [-0.21, 0.19]:
		_disc(canvas, at + Vector2(x, -0.085), 0.085, dark)
		_disc(canvas, at + Vector2(x, -0.085), 0.038, metal.lightened(0.5))


## draw_circle picks its corners from the radius before the scale, which leaves
## a circle this small as nothing at all.
static func _disc(canvas: CanvasItem, middle: Vector2, radius: float, color: Color) -> void:
	var rim := PackedVector2Array()
	for step in 20:
		rim.append(middle + Vector2.from_angle(TAU * float(step) / 20.0) * radius)
	canvas.draw_colored_polygon(rim, color)


static func _cup(canvas: CanvasItem, metal: Color, wide: float) -> void:
	var dark := metal.darkened(0.3)
	for side: float in [-1.0, 1.0]:
		canvas.draw_arc(Vector2(0.5 + side * wide, 0.33), 0.1, 0.0, TAU, 24, dark, 0.045, true)
	var bowl := PackedVector2Array()
	for step in 17:
		var turn := PI * float(step) / 16.0
		bowl.append(Vector2(0.5 + wide * cos(turn), 0.2 + 0.44 * sin(turn)))
	canvas.draw_colored_polygon(bowl, metal)
	canvas.draw_rect(Rect2(0.44, 0.62, 0.12, 0.23), dark)
	canvas.draw_rect(Rect2(0.5 - wide - 0.02, 0.16, wide * 2.0 + 0.04, 0.06), metal.lightened(0.45))
	canvas.draw_line(Vector2(0.5 - wide * 0.6, 0.27), Vector2(0.5 - wide * 0.42, 0.45), metal.lightened(0.6), 0.045)
