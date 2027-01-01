extends RefCounted

## A little red ribbon bow, for anything that is a gift.

const _RED := Color(0.93, 0.2, 0.28)
const _RIM := Color(0.5, 0.06, 0.12)


static func draw(on: CanvasItem, hub: Vector2, r: float) -> void:
	for way: float in [-1.0, 1.0]:
		var tail := PackedVector2Array([hub, hub + Vector2(way * 0.75, 1.0) * r, hub + Vector2(way * 0.3, 1.05) * r])
		on.draw_colored_polygon(tail, _RED.darkened(0.2))
		var loop := PackedVector2Array()
		for step: int in 13:
			var turn := TAU * step / 12.0
			loop.append(hub + Vector2(way * (0.62 + cos(turn) * 0.6), sin(turn) * (0.34 + way * cos(turn) * way * 0.2) - 0.12) * r)
		on.draw_colored_polygon(loop.slice(0, 12), _RED)
		on.draw_polyline(loop, _RIM, maxf(r * 0.12, 1.0), true)
	on.draw_circle(hub, r * 0.34, _RIM, true, -1.0, true)
	on.draw_circle(hub, r * 0.24, _RED.lightened(0.2), true, -1.0, true)
