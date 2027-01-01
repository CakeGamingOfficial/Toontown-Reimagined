extends "res://scenes/friends/friend_button.gd"

## A round button on the slot machine: a bet chip, or the big Spin button.

var chip := false
var chosen := false
## A second, smaller line on the Spin button.
var more := ""


func _has_point(at: Vector2) -> bool:
	return at.distance_to(size * 0.5) <= size.x * 0.5


func _draw() -> void:
	if size.x < 12.0:
		return
	var fill := tint
	if disabled:
		fill = tint.lerp(Color(0.45, 0.42, 0.5), 0.75)
	elif is_hovered():
		fill = tint.lightened(0.15)
	var down := get_draw_mode() == DRAW_PRESSED or get_draw_mode() == DRAW_HOVER_PRESSED or disabled and not chip
	var hub := size * 0.5
	var r := size.x * 0.5 - 3.0 * k
	if chip:
		_draw_chip(hub - Vector2(0.0, 0.0 if down else 2.0 * k), r, fill)
		return
	# The gold ring stays still and the top goes down into it.
	draw_circle(hub + Vector2(0.0, 4.0 * k), r, Color(0.0, 0.0, 0.0, 0.35), true, -1.0, true)
	draw_circle(hub, r, Color(0.78, 0.46, 0.1), true, -1.0, true)
	draw_circle(hub - Vector2(0.0, 2.0 * k), r - 2.0 * k, Color(1.0, 0.84, 0.4), true, -1.0, true)
	draw_circle(hub, r - 9.0 * k, Color(0.16, 0.05, 0.2), true, -1.0, true)
	var top := hub + Vector2(0.0, 3.0 if down else -5.0) * k
	draw_circle(hub + Vector2(0.0, 3.0 * k), r - 12.0 * k, fill.darkened(0.45), true, -1.0, true)
	draw_circle(top, r - 12.0 * k, fill, true, -1.0, true)
	draw_circle(top - Vector2(0.0, 3.0 * k), r - 19.0 * k, fill.lightened(0.16), true, -1.0, true)
	if not disabled:
		_LOOK.ART.blob(self, Rect2(top + Vector2(-r * 0.46, -r * 0.72), Vector2(r * 0.92, r * 0.3)), r * 0.15, Color(1.0, 1.0, 1.0, 0.55), Color(1.0, 1.0, 1.0, 0.1))
	var ink := Color(1.0, 1.0, 1.0, 0.65 if disabled else 1.0)
	var edge := Color(fill.darkened(0.65), ink.a)
	_LOOK.ART.write(self, words, top - Vector2(0.0, 12.0 * k if more != "" else 0.0), int(letters * k), r * 1.5, ink, edge, int(8.0 * k))
	if more != "":
		_LOOK.ART.write(self, more, top + Vector2(0.0, 24.0 * k), int(19.0 * k), r * 1.4, Color(1.0, 0.92, 0.45, ink.a), edge, int(5.0 * k))


func _draw_chip(hub: Vector2, r: float, fill: Color) -> void:
	if chosen:
		draw_circle(hub, r + 3.0 * k, Color(1.0, 0.95, 0.6), true, -1.0, true)
	draw_circle(hub + Vector2(0.0, 4.0 * k), r - 1.0 * k, fill.darkened(0.6), true, -1.0, true)
	draw_circle(hub, r - 1.0 * k, fill, true, -1.0, true)
	# The white marks around the edge of a poker chip.
	for mark in 8:
		var turn := TAU * (float(mark) + 0.5) / 8.0
		var side := Vector2.from_angle(turn + PI * 0.5) * r * 0.13
		var near := hub + Vector2.from_angle(turn) * r * 0.74
		var far := hub + Vector2.from_angle(turn) * (r - 1.5 * k)
		draw_colored_polygon(PackedVector2Array([near - side, near + side, far + side, far - side]), Color(1.0, 1.0, 1.0, 0.45 if disabled else 0.95))
	draw_circle(hub, r * 0.7, fill.darkened(0.25), true, -1.0, true)
	draw_circle(hub, r * 0.64, fill.lightened(0.12), true, -1.0, true)
	_LOOK.ART.write(self, words, hub, int(letters * k), r * 1.15, Color(1.0, 1.0, 1.0, 0.6 if disabled else 1.0), Color(fill.darkened(0.6), 0.6 if disabled else 1.0), int(5.0 * k))
