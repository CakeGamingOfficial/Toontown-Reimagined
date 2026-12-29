extends StyleBox

## The box a character's words sit in. A Toon's and an NPC's is a soft glossy bubble with a
## colored rim. A Cog's is a cut-cornered memo with a steel rim and four rivets. The tail
## hangs below the box and points at whoever is talking.

const _INK := Color(0.12, 0.1, 0.22)
const _STEEL := Color(0.55, 0.58, 0.64)
const NPC_RIM := Color(1.0, 0.55, 0.15)
const TOON_RIM := Color(0.2, 0.62, 0.95)

var paper := Color.WHITE
var rim := NPC_RIM
var cog := false
var px := 18.0
var tail := true
## Where along the box the tail hangs, from 0 to 1.
var tail_at := 0.36
## A point for the tail to reach, in the same space as the box. INF hangs it straight down.
var tip := Vector2.INF


static func make(edge: Color, size: float, sides: Vector2, is_cog := false) -> StyleBox:
	var box := (load("res://scenes/chat/speech_box.gd") as GDScript).new() as StyleBox
	box.set("rim", _STEEL if is_cog else edge)
	box.set("cog", is_cog)
	box.set("px", size)
	box.call("pad", sides)
	return box


## The room around the words. A Cog's box keeps them clear of its rivets.
func pad(sides: Vector2) -> void:
	var room := sides.max(Vector2(px * 1.05, px * 0.62)) if cog else sides
	content_margin_left = room.x
	content_margin_right = room.x
	content_margin_top = room.y
	content_margin_bottom = room.y


## Follows a changed text size, window size or SpeedChat color.
func tune(face: Color, edge: Color, size: float) -> void:
	var trim := _STEEL if cog else edge
	if paper == face and rim == trim and px == size:
		return
	paper = face
	rim = trim
	px = size
	if cog:
		pad(Vector2.ZERO)
	emit_changed()


func _draw(canvas: RID, area: Rect2) -> void:
	var edge := clampf(px * 0.17, 2.0, 6.0)
	var line := maxf(edge * 0.45, 1.0)
	var bend := minf(px * (0.4 if cog else 0.85), area.size.y * 0.42)
	var low := paper.lerp(Color(0.8, 0.84, 0.9) if cog else rim.lightened(0.5), 0.4)
	low.a = paper.a
	var drop := px * 0.85
	var foot := area.position + Vector2(clampf(area.size.x * tail_at, bend + px * 0.3, maxf(area.size.x - bend - px, bend)), area.size.y)
	var point := foot + Vector2(-px * 0.2, drop) if tip == Vector2.INF else tip
	var wide := minf(px * 0.95, area.size.x * 0.3)
	# The rim and the ink line go around the box and the tail together.
	var shade := Color(0.0, 0.0, 0.0, 0.25)
	_body(canvas, Rect2(area.position + Vector2(edge * 0.4, edge * 1.1), area.size), bend, shade, shade)
	_body(canvas, area.grow(line), bend + line, _INK, _INK)
	if tail:
		_spike(canvas, foot, wide, point, line * 2.2, _INK)
	_body(canvas, area, bend, rim.lightened(0.3), rim.darkened(0.08))
	if tail:
		_spike(canvas, foot, wide, point, 0.0, rim.darkened(0.08))
	var face := area.grow(-edge)
	_body(canvas, face, bend - edge * 0.5, paper, low)
	if tail:
		var reach := foot.distance_to(point)
		_spike(canvas, foot + Vector2(edge * 0.9, -edge * 1.1), wide - edge * 1.9, point.move_toward(foot, reach * 0.36), 0.0, low)
	if cog:
		for corner: Vector2 in [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(1.0, 1.0)]:
			var hub := face.position + face.size * corner + (Vector2.ONE * 0.5 - corner) * edge * 2.5
			RenderingServer.canvas_item_add_circle(canvas, hub, edge * 0.6, rim.darkened(0.35), true)
			RenderingServer.canvas_item_add_circle(canvas, hub - Vector2.ONE * edge * 0.15, edge * 0.34, rim.lightened(0.45), true)


func _spike(canvas: RID, foot: Vector2, wide: float, point: Vector2, more: float, color: Color) -> void:
	if wide < 1.0:
		return
	var beyond := point + (point - foot - Vector2(wide * 0.5, 0.0)).normalized() * more
	var shape := PackedVector2Array([foot + Vector2(-more * 0.55, -1.5), foot + Vector2(wide + more * 0.55, -1.5), beyond])
	RenderingServer.canvas_item_add_polygon(canvas, shape, PackedColorArray([color]))
	RenderingServer.canvas_item_add_polyline(canvas, PackedVector2Array([shape[0], beyond, shape[1]]), PackedColorArray([color]), 1.0, true)


func _body(canvas: RID, area: Rect2, the_round: float, high: Color, low: Color) -> void:
	if area.size.x < 3.0 or area.size.y < 3.0:
		return
	var by := clampf(the_round, 0.5, minf(area.size.x, area.size.y) * 0.49)
	var hubs: Array[Vector2] = [area.position + Vector2(by, by), Vector2(area.end.x - by, area.position.y + by), area.end - Vector2(by, by), Vector2(area.position.x + by, area.end.y - by)]
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var steps := 1 if cog else 8
	for corner: int in 4:
		for step: int in steps + 1:
			var spot := hubs[corner] + Vector2.LEFT.rotated((corner + float(step) / steps) * PI * 0.5) * by
			points.append(spot)
			colors.append(high.lerp(low, (spot.y - area.position.y) / area.size.y))
	RenderingServer.canvas_item_add_polygon(canvas, points, colors)
	points.append(points[0])
	colors.append(colors[0])
	RenderingServer.canvas_item_add_polyline(canvas, points, colors, 1.0, true)
