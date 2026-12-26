extends Control

## The small drawn marks on the Boarding Group list. No pictures are used.
## star leads the group, battle is fighting Cogs, ready is on board.

var _kind := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func show_kind(kind: String) -> void:
	if kind == _kind:
		return
	_kind = kind
	queue_redraw()


func _draw() -> void:
	var middle := size * 0.5
	var reach := minf(size.x, size.y) * 0.5
	if _kind == "star":
		draw_colored_polygon(_burst(middle, reach, reach * 0.52, 5), Color(0.75, 0.38, 0.0))
		draw_colored_polygon(_burst(middle, reach * 0.74, reach * 0.38, 5), Color(1.0, 0.88, 0.15))
	elif _kind == "battle":
		draw_colored_polygon(_burst(middle, reach, reach * 0.68, 9), Color(0.6, 0.05, 0.0))
		draw_colored_polygon(_burst(middle, reach * 0.8, reach * 0.56, 9), Color(1.0, 0.35, 0.15))
		draw_line(middle - Vector2(0.0, reach * 0.42), middle + Vector2(0.0, reach * 0.12), Color.WHITE, reach * 0.24, true)
		draw_circle(middle + Vector2(0.0, reach * 0.4), reach * 0.14, Color.WHITE, true, -1.0, true)
	elif _kind == "ready":
		draw_circle(middle, reach * 0.95, Color(0.08, 0.42, 0.08), true, -1.0, true)
		draw_circle(middle, reach * 0.78, Color(0.3, 0.82, 0.28), true, -1.0, true)
		draw_polyline(PackedVector2Array([middle + Vector2(-0.4, 0.02) * reach, middle + Vector2(-0.1, 0.34) * reach, middle + Vector2(0.42, -0.34) * reach]), Color.WHITE, reach * 0.26, true)
	elif _kind == "left" or _kind == "right":
		var way := -1.0 if _kind == "left" else 1.0
		var tip := reach * 0.5
		draw_colored_polygon(PackedVector2Array([middle + Vector2(tip * way, -1.0), middle + Vector2(-tip * 0.7 * way, -tip - 1.0), middle + Vector2(-tip * 0.7 * way, tip - 1.0)]), Color(0.5, 0.25, 0.0))


func _burst(middle: Vector2, far: float, near: float, points: int) -> PackedVector2Array:
	var shape := PackedVector2Array()
	for index in points * 2:
		var turn := -PI * 0.5 + PI * float(index) / float(points)
		shape.append(middle + Vector2(cos(turn), sin(turn)) * (far if index % 2 == 0 else near))
	return shape
