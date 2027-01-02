extends Control

## A chain and a padlock over a gag track that The Lockout has locked. The gag on the padlock is
## from the track that opens it. See lockdown.gd.

const _GOLD := Color(0.96, 0.76, 0.3)
const _DEEP := Color(0.66, 0.42, 0.14)
const _LINK := Color(0.93, 0.74, 0.36)
const _INK := Color(0.11, 0.08, 0.08)

var _key: Texture2D
var _tint := Color.WHITE


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	z_index = 7


func show_on(area: Rect2, key: Texture2D, tint: Color) -> void:
	visible = true
	position = area.position
	size = area.size
	_key = key
	_tint = tint
	queue_redraw()


func _draw() -> void:
	var middle := size * 0.5
	var unit := clampf(size.y * 0.5, 10.0, 34.0)
	var link := unit * 0.36
	# The chain only goes as far as the track does.
	var steps := maxi(int(size.x / (link * 1.5)), 3)
	for index: int in steps + 1:
		var at := Vector2(size.x * index / float(steps), middle.y + sin(PI * index / steps) * unit * 0.14)
		if absf(at.x - middle.x) > unit * 0.9:
			_link(at, link, index % 2 == 0)
	var bow := middle + Vector2(0.0, -unit * 0.42)
	draw_arc(bow, unit * 0.48, PI, TAU, 16, _INK, unit * 0.34, true)
	draw_arc(bow, unit * 0.48, PI, TAU, 16, Color(0.82, 0.86, 0.93), unit * 0.17, true)
	var body := Rect2(middle + Vector2(-unit * 0.86, -unit * 0.46), Vector2(unit * 1.72, unit * 1.34))
	_box(body.grow(unit * 0.09), _INK, unit * 0.28)
	_box(body, _DEEP, unit * 0.22)
	_box(Rect2(body.position, body.size - Vector2(0.0, unit * 0.16)), _GOLD, unit * 0.22)
	var window := body.get_center() - Vector2(0.0, unit * 0.06)
	draw_circle(window, unit * 0.58, _INK, true, -1.0, true)
	draw_circle(window, unit * 0.52, _tint.lightened(0.55), true, -1.0, true)
	if _key != null:
		draw_texture_rect(_key, Rect2(window - Vector2.ONE * unit * 0.5, Vector2.ONE * unit), false)


func _link(at: Vector2, half: float, flat: bool) -> void:
	var wide := Vector2(half, half * (0.62 if flat else 0.3))
	_ring(at, wide + Vector2.ONE * 1.5, _INK)
	_ring(at, wide, _LINK)
	if flat:
		_ring(at, wide * 0.45, _INK)


func _ring(at: Vector2, half: Vector2, color: Color) -> void:
	var points: PackedVector2Array = []
	for index: int in 12:
		points.append(at + Vector2(cos(index * TAU / 12.0) * half.x, sin(index * TAU / 12.0) * half.y))
	draw_colored_polygon(points, color)


func _box(area: Rect2, color: Color, bend: float) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(int(bend))
	draw_style_box(style, area)
